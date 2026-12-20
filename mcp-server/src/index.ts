import "dotenv/config";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { z } from "zod";

function createSupabaseAdmin(): SupabaseClient {
  const supabaseUrl = process.env.SUPABASE_URL?.trim();
  const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY?.trim();

  if (!supabaseUrl || !serviceRoleKey) {
    throw new Error(
      "Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY environment variables.",
    );
  }

  return createClient(supabaseUrl, serviceRoleKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });
}

function okResult(data: unknown) {
  return {
    content: [
      {
        type: "text" as const,
        text: JSON.stringify(data, null, 2),
      },
    ],
  };
}

function errResult(message: string) {
  return {
    isError: true,
    content: [
      {
        type: "text" as const,
        text: JSON.stringify({ error: message }, null, 2),
      },
    ],
  };
}

const server = new McpServer({
  name: "creator-course-studio-mcp",
  version: "1.0.0",
});

// ---------------------------------------------------------------------------
// Tool 1: get_transcript
// ---------------------------------------------------------------------------
server.tool(
  "get_transcript",
  "Fetches a lesson's title, summary, and full transcript from Supabase.",
  {
    lesson_id: z.string().uuid("lesson_id must be a valid UUID"),
  },
  async ({ lesson_id }) => {
    try {
      const supabase = createSupabaseAdmin();
      const { data, error } = await supabase
        .from("lessons")
        .select("id, title, summary, transcript, duration_seconds, is_published")
        .eq("id", lesson_id)
        .single();

      if (error || !data) {
        return errResult(error?.message ?? `Lesson ${lesson_id} not found.`);
      }

      return okResult({
        lesson_id: data.id,
        title: data.title,
        summary: data.summary,
        transcript: data.transcript,
        duration_seconds: data.duration_seconds,
        is_published: data.is_published,
      });
    } catch (error) {
      return errResult(error instanceof Error ? error.message : String(error));
    }
  },
);

// ---------------------------------------------------------------------------
// Tool 2: save_draft (Human-in-the-Loop: always status = 'pending')
// ---------------------------------------------------------------------------
server.tool(
  "save_draft",
  "Saves an AI-generated draft to approval_inbox with status = 'pending' for Creator approval.",
  {
    creator_id: z.string().uuid("creator_id must be a valid UUID"),
    course_id: z.string().uuid("course_id must be a valid UUID"),
    lesson_id: z.string().uuid().optional(),
    agent_type: z.enum([
      "course_builder",
      "tutor_escalation",
      "engagement",
      "genai_studio",
    ]),
    title: z.string().min(2),
    payload: z.record(z.unknown()),
  },
  async ({ creator_id, course_id, lesson_id, agent_type, title, payload }) => {
    try {
      const supabase = createSupabaseAdmin();
      const { data, error } = await supabase
        .from("approval_inbox")
        .insert({
          creator_id,
          course_id,
          lesson_id: lesson_id ?? null,
          agent_type,
          title: title.trim(),
          payload,
          status: "pending",
        })
        .select("id, status, title, agent_type, created_at")
        .single();

      if (error || !data) {
        return errResult(error?.message ?? "Failed to insert approval draft.");
      }

      return okResult({
        approval_id: data.id,
        status: data.status,
        agent_type: data.agent_type,
        title: data.title,
        created_at: data.created_at,
      });
    } catch (error) {
      return errResult(error instanceof Error ? error.message : String(error));
    }
  },
);

// ---------------------------------------------------------------------------
// Tool 3: get_progress
// ---------------------------------------------------------------------------
server.tool(
  "get_progress",
  "Returns enrollment and lesson_progress summary for a course (optionally filtered to one student).",
  {
    course_id: z.string().uuid("course_id must be a valid UUID"),
    student_id: z.string().uuid().optional(),
  },
  async ({ course_id, student_id }) => {
    try {
      const supabase = createSupabaseAdmin();

      let enrollQuery = supabase
        .from("enrollments")
        .select("student_id, amount_paid_pkr, enrolled_at")
        .eq("course_id", course_id);

      if (student_id) {
        enrollQuery = enrollQuery.eq("student_id", student_id);
      }

      const { data: enrollments, error: enrollError } = await enrollQuery;
      if (enrollError) {
        return errResult(enrollError.message);
      }

      const { data: modules, error: modError } = await supabase
        .from("modules")
        .select("id")
        .eq("course_id", course_id);

      if (modError) {
        return errResult(modError.message);
      }

      const moduleIds = (modules ?? []).map((m) => m.id as string);
      let lessonIds: string[] = [];

      if (moduleIds.length > 0) {
        const { data: lessons, error: lessonError } = await supabase
          .from("lessons")
          .select("id")
          .in("module_id", moduleIds)
          .eq("is_published", true);

        if (lessonError) {
          return errResult(lessonError.message);
        }
        lessonIds = (lessons ?? []).map((l) => l.id as string);
      }

      const studentIds = (enrollments ?? []).map((e) => e.student_id as string);
      const progressRows: Array<{
        student_id: string;
        lesson_id: string;
        last_position_seconds: number;
        completed: boolean;
        updated_at: string;
      }> = [];

      if (lessonIds.length > 0 && studentIds.length > 0) {
        const { data: progress, error: progError } = await supabase
          .from("lesson_progress")
          .select(
            "student_id, lesson_id, last_position_seconds, completed, updated_at",
          )
          .in("lesson_id", lessonIds)
          .in("student_id", studentIds);

        if (progError) {
          return errResult(progError.message);
        }
        progressRows.push(...(progress ?? []));
      }

      const studentsSummary = (enrollments ?? []).map((enrollment) => {
        const sid = enrollment.student_id as string;
        const rows = progressRows.filter((p) => p.student_id === sid);
        const completedCount = rows.filter((p) => p.completed).length;
        const latestUpdated = rows.reduce<string | null>((latest, row) => {
          if (!latest || row.updated_at > latest) return row.updated_at;
          return latest;
        }, null);

        return {
          student_id: sid,
          enrolled_at: enrollment.enrolled_at,
          amount_paid_pkr: enrollment.amount_paid_pkr,
          completed_lessons: completedCount,
          total_lessons: lessonIds.length,
          completion_percent:
            lessonIds.length > 0
              ? Math.round((completedCount / lessonIds.length) * 100)
              : 0,
          last_activity_at: latestUpdated,
        };
      });

      return okResult({
        course_id,
        total_enrolled: (enrollments ?? []).length,
        total_published_lessons: lessonIds.length,
        students: studentsSummary,
      });
    } catch (error) {
      return errResult(error instanceof Error ? error.message : String(error));
    }
  },
);

// ---------------------------------------------------------------------------
// Tool 4: send_reminder
// ---------------------------------------------------------------------------
server.tool(
  "send_reminder",
  "Inserts an in-app notification reminder for a student into public.notifications.",
  {
    user_id: z.string().uuid("user_id must be a valid UUID"),
    title: z.string().min(2),
    body: z.string().min(2),
  },
  async ({ user_id, title, body }) => {
    try {
      const supabase = createSupabaseAdmin();
      const { data, error } = await supabase
        .from("notifications")
        .insert({
          user_id,
          title: title.trim(),
          body: body.trim(),
          is_read: false,
        })
        .select("id, user_id, title, body, created_at")
        .single();

      if (error || !data) {
        return errResult(error?.message ?? "Failed to send reminder.");
      }

      return okResult({
        notification_id: data.id,
        user_id: data.user_id,
        title: data.title,
        body: data.body,
        created_at: data.created_at,
      });
    } catch (error) {
      return errResult(error instanceof Error ? error.message : String(error));
    }
  },
);

async function main() {
  const transport = new StdioServerTransport();
  await server.connect(transport);
  console.error(
    "Creator Course Studio MCP server running on stdio (4 tools registered).",
  );
}

main().catch((error) => {
  console.error("Fatal MCP server error:", error);
  process.exit(1);
});
