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

type StudioMode = "outline" | "summary" | "quiz" | "promo_caption";

interface GenAiStudioRequest {
  mode?: string;
  course_id?: string;
  lesson_id?: string | null;
  topic_or_transcript?: string;
}

const VALID_MODES = new Set<StudioMode>([
  "outline",
  "summary",
  "quiz",
  "promo_caption",
]);

function buildPromptForMode(
  mode: StudioMode,
  courseTitle: string,
  input: string,
): { systemInstruction: string; prompt: string; inboxTitle: string } {
  const baseSystem =
    "You are an expert instructional designer and course copywriter helping small Pakistani creators build practical, engaging online courses. Always return strictly valid JSON matching the requested schema with zero markdown or extra commentary.";

  switch (mode) {
    case "outline":
      return {
        systemInstruction: baseSystem,
        inboxTitle: `AI Studio Outline Draft: ${courseTitle}`,
        prompt: `Create a practical, well-paced course outline for the course "${courseTitle}" based on this topic/brief:\n\n${input}\n\nReturn strict JSON matching:\n{\n  "course_title": "string",\n  "modules": [\n    {\n      "title": "Module 1: ...",\n      "lessons": [\n        { "title": "string", "objective": "string" }\n      ]\n    }\n  ]\n}\nInclude 2 to 4 modules with 2 to 4 lessons each.`,
      };

    case "summary":
      return {
        systemInstruction: baseSystem,
        inboxTitle: `AI Studio Lesson Summary Draft`,
        prompt: `Summarize the following lesson content for the course "${courseTitle}" into a concise overview and actionable takeaways:\n\n${input}\n\nReturn strict JSON matching:\n{\n  "headline": "string",\n  "summary": "string (2-3 crisp sentences)",\n  "key_takeaways": ["string", "string", "string"]\n}`,
      };

    case "quiz":
      return {
        systemInstruction: baseSystem,
        inboxTitle: `AI Studio Quiz Draft (MCQs)`,
        prompt: `Write 3 to 5 multiple-choice questions testing real comprehension of the following lesson content for "${courseTitle}":\n\n${input}\n\nReturn strict JSON matching:\n{\n  "questions": [\n    {\n      "question": "string",\n      "options": ["Option A", "Option B", "Option C", "Option D"],\n      "correct_index": 0,\n      "explanation": "string"\n    }\n  ]\n}\nEnsure each question has exactly 4 options and correct_index is an integer 0..3.`,
      };

    case "promo_caption":
      return {
        systemInstruction: baseSystem,
        inboxTitle: `AI Studio Promo Caption Draft: ${courseTitle}`,
        prompt: `Write a high-converting social media promotional post (Instagram / LinkedIn / WhatsApp status friendly for Pakistani learners) for "${courseTitle}" based on:\n\n${input}\n\nReturn strict JSON matching:\n{\n  "hook": "string",\n  "caption": "string",\n  "hashtags": ["#Tag1", "#Tag2"],\n  "cta": "string"\n}`,
      };
  }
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

    const body = (await req.json()) as GenAiStudioRequest;
    const mode = body.mode as StudioMode | undefined;
    const courseId = body.course_id?.trim();
    const lessonId = body.lesson_id?.trim() || null;
    const topicOrTranscript = body.topic_or_transcript?.trim();

    if (!mode || !VALID_MODES.has(mode)) {
      throw new HttpError(
        400,
        'Invalid mode. Must be one of: "outline", "summary", "quiz", "promo_caption".',
        "invalid_mode",
      );
    }

    if (!courseId) {
      throw new HttpError(400, "course_id is required.", "missing_course_id");
    }

    if (!topicOrTranscript || topicOrTranscript.length < 10) {
      throw new HttpError(
        400,
        "topic_or_transcript must be at least 10 characters.",
        "invalid_input",
      );
    }

    const course = await assertCourseOwnership(admin, courseId, profile);

    // Enforce monthly AI generation quota before invoking Gemini
    assertAiGenerationQuota(profile);

    const { systemInstruction, prompt, inboxTitle } = buildPromptForMode(
      mode,
      course.title,
      topicOrTranscript,
    );

    const draft = await generateJson<Record<string, unknown>>(
      prompt,
      systemInstruction,
    );

    // Human-in-the-Loop: always write draft to approval_inbox as pending
    const { data: inboxItem, error: inboxError } = await admin
      .from("approval_inbox")
      .insert({
        creator_id: course.creator_id,
        course_id: course.id,
        lesson_id: lessonId,
        agent_type: "genai_studio",
        title: inboxTitle,
        payload: {
          mode,
          draft,
        },
        status: "pending",
      })
      .select("id")
      .single();

    if (inboxError || !inboxItem) {
      throw new HttpError(
        500,
        `Failed to save draft to approval_inbox: ${inboxError?.message ?? "unknown error"}`,
        "inbox_write_failed",
      );
    }

    const quota = await incrementAiGenerationUsage(admin, profile);

    return jsonResponse({
      approval_id: inboxItem.id,
      mode,
      draft,
      quota,
    });
  } catch (error) {
    if (error instanceof HttpError) {
      return errorResponse(error.message, error.status, error.code);
    }
    const message = error instanceof Error
      ? error.message
      : "Unexpected error in genai-studio.";
    return errorResponse(message, 500, "internal_error");
  }
});
