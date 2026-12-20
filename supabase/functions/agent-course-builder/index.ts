import {
  errorResponse,
  handleCorsPreflight,
  jsonResponse,
} from "../_shared/cors.ts";
import {
  embedText,
  formatPgVector,
  generateJson,
} from "../_shared/gemini.ts";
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

interface CourseBuilderRequest {
  lesson_id?: string;
  transcript?: string;
}

interface CourseBuilderDraft {
  summary: string;
  key_takeaways: string[];
  questions: Array<{
    question: string;
    options: string[];
    correct_index: number;
    explanation: string;
  }>;
}

/**
 * Splits a transcript into ~500-character overlapping chunks snapped to word
 * boundaries so RAG embeddings retain full semantic context.
 */
function chunkTranscript(
  text: string,
  chunkSize = 500,
  overlap = 100,
): string[] {
  const normalized = text.replace(/\s+/g, " ").trim();
  if (!normalized) return [];
  if (normalized.length <= chunkSize) return [normalized];

  const chunks: string[] = [];
  let start = 0;

  while (start < normalized.length) {
    let end = Math.min(start + chunkSize, normalized.length);

    if (end < normalized.length) {
      const lastSpace = normalized.lastIndexOf(" ", end);
      if (lastSpace > start + Math.floor(chunkSize * 0.5)) {
        end = lastSpace;
      }
    }

    const slice = normalized.slice(start, end).trim();
    if (slice) chunks.push(slice);

    if (end >= normalized.length) break;
    start = Math.max(end - overlap, start + 1);
  }

  return chunks;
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

    const body = (await req.json()) as CourseBuilderRequest;
    const lessonId = body.lesson_id?.trim();

    if (!lessonId) {
      throw new HttpError(400, "lesson_id is required.", "missing_lesson_id");
    }

    // 1. Fetch lesson, module, and parent course
    const { data: lesson, error: lessonError } = await admin
      .from("lessons")
      .select("id, module_id, title, transcript")
      .eq("id", lessonId)
      .single();

    if (lessonError || !lesson) {
      throw new HttpError(404, "Lesson not found.", "lesson_not_found");
    }

    const { data: moduleRow, error: moduleError } = await admin
      .from("modules")
      .select("id, course_id, title")
      .eq("id", lesson.module_id)
      .single();

    if (moduleError || !moduleRow) {
      throw new HttpError(404, "Parent module not found.", "module_not_found");
    }

    const course = await assertCourseOwnership(
      admin,
      moduleRow.course_id as string,
      profile,
    );

    const transcript = (body.transcript?.trim() ||
      (lesson.transcript as string | null)?.trim() ||
      "").trim();

    if (transcript.length < 30) {
      throw new HttpError(
        400,
        "A lesson transcript of at least 30 characters is required to run the Course Builder agent.",
        "missing_transcript",
      );
    }

    // 2. Check monthly AI generation quota BEFORE calling Gemini
    assertAiGenerationQuota(profile);

    // Persist newly supplied transcript on the lesson record (never touches published summary/quiz)
    if (body.transcript?.trim()) {
      await admin
        .from("lessons")
        .update({ transcript })
        .eq("id", lesson.id);
    }

    // 3. Chunk & embed transcript into `lesson_chunks` for pgvector RAG
    const chunks = chunkTranscript(transcript, 500, 100);

    const { error: deleteChunksError } = await admin
      .from("lesson_chunks")
      .delete()
      .eq("lesson_id", lesson.id);

    if (deleteChunksError) {
      throw new HttpError(
        500,
        `Failed to clear previous lesson chunks: ${deleteChunksError.message}`,
        "chunk_delete_failed",
      );
    }

    const chunkRows: Array<{
      lesson_id: string;
      course_id: string;
      content: string;
      embedding: string;
    }> = [];

    for (const content of chunks) {
      const embedding = await embedText(content);
      chunkRows.push({
        lesson_id: lesson.id as string,
        course_id: course.id,
        content,
        embedding: formatPgVector(embedding),
      });
    }

    if (chunkRows.length > 0) {
      const { error: insertChunksError } = await admin
        .from("lesson_chunks")
        .insert(chunkRows);

      if (insertChunksError) {
        throw new HttpError(
          500,
          `Failed to store embedded lesson chunks: ${insertChunksError.message}`,
          "chunk_insert_failed",
        );
      }
    }

    // 4. Draft structured summary + 3-question quiz via Gemini (strict JSON)
    const systemInstruction =
      "You are the Course Builder AI Agent for Creator Course Studio. Given a raw lesson transcript, produce a clear student-facing lesson summary, key takeaways, and exactly 3 multiple-choice quiz questions grounded strictly in the transcript. Return strict JSON only.";

    const prompt = `Course: "${course.title}"
Module: "${moduleRow.title}"
Lesson: "${lesson.title}"

Transcript:
${transcript}

Return strict JSON matching this exact schema:
{
  "summary": "2-4 sentence clear overview of the lesson",
  "key_takeaways": ["takeaway 1", "takeaway 2", "takeaway 3"],
  "questions": [
    {
      "question": "string",
      "options": ["Option A", "Option B", "Option C", "Option D"],
      "correct_index": 0,
      "explanation": "string grounded in the transcript"
    }
  ]
}
Provide exactly 3 questions with 4 options each and correct_index 0..3.`;

    const draft = await generateJson<CourseBuilderDraft>(
      prompt,
      systemInstruction,
    );

    // 5. Save to approval_inbox as pending (NEVER publish directly)
    const { data: inboxItem, error: inboxError } = await admin
      .from("approval_inbox")
      .insert({
        creator_id: course.creator_id,
        course_id: course.id,
        lesson_id: lesson.id,
        agent_type: "course_builder",
        title: `AI Draft: Summary & 3-Question Quiz for "${lesson.title}"`,
        payload: {
          lesson_id: lesson.id,
          lesson_title: lesson.title,
          summary: draft.summary,
          key_takeaways: draft.key_takeaways ?? [],
          questions: draft.questions ?? [],
          chunks_indexed: chunkRows.length,
        },
        status: "pending",
      })
      .select("id")
      .single();

    if (inboxError || !inboxItem) {
      throw new HttpError(
        500,
        `Failed to save Course Builder draft to approval_inbox: ${
          inboxError?.message ?? "unknown error"
        }`,
        "inbox_write_failed",
      );
    }

    const quota = await incrementAiGenerationUsage(admin, profile);

    return jsonResponse({
      approval_id: inboxItem.id,
      lesson_id: lesson.id,
      chunks_indexed: chunkRows.length,
      draft,
      quota,
    });
  } catch (error) {
    if (error instanceof HttpError) {
      return errorResponse(error.message, error.status, error.code);
    }
    const message = error instanceof Error
      ? error.message
      : "Unexpected error in agent-course-builder.";
    return errorResponse(message, 500, "internal_error");
  }
});
