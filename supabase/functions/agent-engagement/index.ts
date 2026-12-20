import {
  errorResponse,
  handleCorsPreflight,
  jsonResponse,
} from "../_shared/cors.ts";
import { generateJson } from "../_shared/gemini.ts";
import {
  assertAiGenerationQuota,
  incrementAiGenerationUsage,
} from "../_shared/quota.ts";
import {
  assertCourseOwnership,
  authenticateRequest,
  getSupabaseAdmin,
  HttpError,
} from "../_shared/supabaseAdmin.ts";

interface EngagementRequest {
  course_id?: string;
  inactive_days?: number;
}

interface FlaggedStudent {
  student_id: string;
  student_name: string;
  student_email: string;
  completed_lessons: number;
  total_lessons: number;
  last_activity_at: string | null;
  lowest_quiz_percent: number | null;
  flags: Array<"inactive" | "struggling">;
}

interface EngagementDraft {
  reminder_title: string;
  reminder_body: string;
  weekly_summary_report: string;
  personalized_reminders: Array<{
    student_id: string;
    student_name: string;
    reason: string;
    title: string;
    body: string;
  }>;
}

Deno.serve(async (req: Request) => {
  const preflight = handleCorsPreflight(req);
  if (preflight) return preflight;

  if (req.method !== "POST") {
    return errorResponse("Method not allowed. Use POST.", 405, "method_not_allowed");
  }

  try {
    const admin = getSupabaseAdmin();
    const profile = await authenticateRequest(req, admin);

    const body = (await req.json()) as EngagementRequest;
    const courseId = body.course_id?.trim();
    const inactiveDays = Math.max(1, Math.min(body.inactive_days ?? 7, 60));

    if (!courseId) {
      throw new HttpError(400, "course_id is required.", "missing_course_id");
    }

    const course = await assertCourseOwnership(admin, courseId, profile);

    // Enforce creator AI generation quota before invoking Gemini
    assertAiGenerationQuota(profile);

    // 1. Load enrollments for this course
    const { data: enrollments, error: enrollError } = await admin
      .from("enrollments")
      .select("student_id, enrolled_at")
      .eq("course_id", courseId);

    if (enrollError) {
      throw new HttpError(
        500,
        `Failed to fetch enrollments: ${enrollError.message}`,
        "enrollments_query_failed",
      );
    }

    const enrollmentRows = (enrollments ?? []) as Array<{
      student_id: string;
      enrolled_at: string;
    }>;

    if (enrollmentRows.length === 0) {
      throw new HttpError(
        400,
        "No students are enrolled in this course yet to analyze engagement.",
        "no_enrolled_students",
      );
    }

    const studentIds = enrollmentRows.map((row) => row.student_id);

    // 2. Load student profiles, modules, lessons, progress, and quiz attempts
    const { data: studentProfiles } = await admin
      .from("profiles")
      .select("id, full_name, email")
      .in("id", studentIds);

    const profileMap = new Map<string, { full_name: string; email: string }>();
    for (
      const row of (studentProfiles ?? []) as Array<{
        id: string;
        full_name: string;
        email: string;
      }>
    ) {
      profileMap.set(row.id, {
        full_name: row.full_name || row.email,
        email: row.email,
      });
    }

    const { data: modules } = await admin
      .from("modules")
      .select("id")
      .eq("course_id", courseId);

    const moduleIds = ((modules ?? []) as Array<{ id: string }>).map(
      (m) => m.id,
    );

    let lessonIds: string[] = [];
    if (moduleIds.length > 0) {
      const { data: lessons } = await admin
        .from("lessons")
        .select("id")
        .in("module_id", moduleIds)
        .eq("is_published", true);

      lessonIds = ((lessons ?? []) as Array<{ id: string }>).map((l) => l.id);
    }

    const progressByStudent = new Map<
      string,
      Array<{ lesson_id: string; completed: boolean; updated_at: string }>
    >();

    if (lessonIds.length > 0) {
      const { data: progressRows } = await admin
        .from("lesson_progress")
        .select("student_id, lesson_id, completed, updated_at")
        .in("lesson_id", lessonIds)
        .in("student_id", studentIds);

      for (
        const row of (progressRows ?? []) as Array<{
          student_id: string;
          lesson_id: string;
          completed: boolean;
          updated_at: string;
        }>
      ) {
        const list = progressByStudent.get(row.student_id) ?? [];
        list.push(row);
        progressByStudent.set(row.student_id, list);
      }
    }

    const attemptsByStudent = new Map<
      string,
      Array<{ score: number; total: number; created_at: string }>
    >();

    if (lessonIds.length > 0) {
      const { data: quizzes } = await admin
        .from("quizzes")
        .select("id")
        .in("lesson_id", lessonIds);

      const quizIds = ((quizzes ?? []) as Array<{ id: string }>).map(
        (q) => q.id,
      );

      if (quizIds.length > 0) {
        const { data: attemptRows } = await admin
          .from("quiz_attempts")
          .select("student_id, score, total, created_at")
          .in("quiz_id", quizIds)
          .in("student_id", studentIds);

        for (
          const row of (attemptRows ?? []) as Array<{
            student_id: string;
            score: number;
            total: number;
            created_at: string;
          }>
        ) {
          const list = attemptsByStudent.get(row.student_id) ?? [];
          list.push(row);
          attemptsByStudent.set(row.student_id, list);
        }
      }
    }

    // 3. Classify inactive and struggling students
    const staleCutoffMs = Date.now() - inactiveDays * 24 * 60 * 60 * 1000;
    const totalLessons = lessonIds.length;
    const flaggedStudents: FlaggedStudent[] = [];
    let totalCompletedLessonsAcrossCohort = 0;

    for (const enrollment of enrollmentRows) {
      const sid = enrollment.student_id;
      const studentInfo = profileMap.get(sid) ?? {
        full_name: "Student",
        email: "",
      };
      const progressList = progressByStudent.get(sid) ?? [];
      const completedCount = progressList.filter((p) => p.completed).length;
      totalCompletedLessonsAcrossCohort += completedCount;

      let latestActivityMs: number | null = null;
      let latestActivityIso: string | null = null;
      for (const p of progressList) {
        const ms = Date.parse(p.updated_at);
        if (!Number.isNaN(ms) && (latestActivityMs === null || ms > latestActivityMs)) {
          latestActivityMs = ms;
          latestActivityIso = p.updated_at;
        }
      }

      const isFullyCompleted = totalLessons > 0 && completedCount >= totalLessons;
      const isInactive = !isFullyCompleted &&
        (progressList.length === 0 ||
          (latestActivityMs !== null && latestActivityMs < staleCutoffMs));

      const attempts = attemptsByStudent.get(sid) ?? [];
      let lowestQuizPercent: number | null = null;
      for (const attempt of attempts) {
        if (attempt.total > 0) {
          const pct = Math.round((attempt.score / attempt.total) * 100);
          if (lowestQuizPercent === null || pct < lowestQuizPercent) {
            lowestQuizPercent = pct;
          }
        }
      }

      const isStruggling = lowestQuizPercent !== null && lowestQuizPercent < 50;

      const flags: Array<"inactive" | "struggling"> = [];
      if (isInactive) flags.push("inactive");
      if (isStruggling) flags.push("struggling");

      if (flags.length > 0) {
        flaggedStudents.push({
          student_id: sid,
          student_name: studentInfo.full_name,
          student_email: studentInfo.email,
          completed_lessons: completedCount,
          total_lessons: totalLessons,
          last_activity_at: latestActivityIso,
          lowest_quiz_percent: lowestQuizPercent,
          flags,
        });
      }
    }

    const inactiveStudents = flaggedStudents.filter((s) =>
      s.flags.includes("inactive")
    );
    const strugglingStudents = flaggedStudents.filter((s) =>
      s.flags.includes("struggling")
    );

    const avgCompletionPercent = totalLessons > 0 && enrollmentRows.length > 0
      ? Math.round(
        (totalCompletedLessonsAcrossCohort /
          (totalLessons * enrollmentRows.length)) * 100,
      )
      : 0;

    // 4. Ask Gemini to draft warm reminders & weekly cohort report (strict JSON)
    const systemInstruction =
      "You are the Student Engagement & Retention AI Agent for Creator Course Studio, serving Pakistani creators and students. Draft warm, respectful, motivating reminders and a concise actionable weekly report. Never guilt-trip learners. Always return strict JSON only.";

    const cohortContext = {
      course_title: course.title,
      total_enrolled: enrollmentRows.length,
      total_published_lessons: totalLessons,
      average_completion_percent: avgCompletionPercent,
      inactive_threshold_days: inactiveDays,
      inactive_count: inactiveStudents.length,
      struggling_count: strugglingStudents.length,
      flagged_students: flaggedStudents.slice(0, 15),
    };

    const prompt = `Analyze the following cohort engagement snapshot and draft:
1. A general encouraging reminder notification (title + body) for flagged students.
2. A brief weekly creator summary report highlighting wins, drop-off risks, and 2-3 actionable tips.
3. Personalized reminder drafts for each flagged student (empty array if none are flagged).

Engagement Snapshot:
${JSON.stringify(cohortContext, null, 2)}

Return strict JSON matching this exact schema:
{
  "reminder_title": "Short motivating notification title",
  "reminder_body": "Warm 2-3 sentence reminder encouraging students to resume their next lesson or use the AI Tutor",
  "weekly_summary_report": "Concise paragraph summarizing cohort health, inactive/struggling trends, and next steps for the creator",
  "personalized_reminders": [
    {
      "student_id": "uuid",
      "student_name": "string",
      "reason": "inactive" | "struggling" | "inactive_and_struggling",
      "title": "string",
      "body": "string"
    }
  ]
}`;

    const draft = await generateJson<EngagementDraft>(prompt, systemInstruction);

    const targetStudentIds = flaggedStudents.map((s) => s.student_id);

    // 5. Save to `approval_inbox` as pending (NEVER send notifications directly)
    const { data: inboxItem, error: inboxError } = await admin
      .from("approval_inbox")
      .insert({
        creator_id: course.creator_id,
        course_id: course.id,
        lesson_id: null,
        agent_type: "engagement",
        title:
          `Engagement Digest: ${flaggedStudents.length} student(s) need a nudge in "${course.title}"`,
        payload: {
          course_id: course.id,
          course_title: course.title,
          stats: {
            total_enrolled: enrollmentRows.length,
            average_completion_percent: avgCompletionPercent,
            inactive_count: inactiveStudents.length,
            struggling_count: strugglingStudents.length,
          },
          target_student_ids: targetStudentIds,
          flagged_students: flaggedStudents,
          reminder_title: draft.reminder_title,
          reminder_body: draft.reminder_body,
          weekly_summary_report: draft.weekly_summary_report,
          personalized_reminders: draft.personalized_reminders ?? [],
        },
        status: "pending",
      })
      .select("id")
      .single();

    if (inboxError || !inboxItem) {
      throw new HttpError(
        500,
        `Failed to save Engagement draft to approval_inbox: ${
          inboxError?.message ?? "unknown error"
        }`,
        "inbox_write_failed",
      );
    }

    const quota = await incrementAiGenerationUsage(admin, profile);

    return jsonResponse({
      approval_id: inboxItem.id,
      stats: {
        total_enrolled: enrollmentRows.length,
        average_completion_percent: avgCompletionPercent,
        inactive_count: inactiveStudents.length,
        struggling_count: strugglingStudents.length,
      },
      target_student_ids: targetStudentIds,
      draft,
      quota,
    });
  } catch (error) {
    if (error instanceof HttpError) {
      return errorResponse(error.message, error.status, error.code);
    }
    const message = error instanceof Error
      ? error.message
      : "Unexpected error in agent-engagement.";
    return errorResponse(message, 500, "internal_error");
  }
});
