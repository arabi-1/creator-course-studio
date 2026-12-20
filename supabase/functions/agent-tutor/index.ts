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
  assertTutorQuestionQuota,
  incrementTutorQuestionUsage,
} from "../_shared/quota.ts";
import {
  authenticateRequest,
  getSupabaseAdmin,
  HttpError,
} from "../_shared/supabaseAdmin.ts";

interface AgentTutorRequest {
  course_id?: string;
  question?: string;
}

interface MatchedChunk {
  id: string;
  lesson_id: string;
  course_id: string;
  lesson_title: string;
  content: string;
  similarity: number;
}

interface TutorModelOutput {
  answer: string;
  cited_lesson_title: string | null;
  confidence: "high" | "low";
  should_escalate: boolean;
}

const MIN_SIMILARITY_THRESHOLD = 0.45;

Deno.serve(async (req: Request) => {
  const preflight = handleCorsPreflight(req);
  if (preflight) return preflight;

  if (req.method !== "POST") {
    return errorResponse("Method not allowed. Use POST.", 405, "method_not_allowed");
  }

  try {
    const admin = getSupabaseAdmin();
    const profile = await authenticateRequest(req, admin);

    const body = (await req.json()) as AgentTutorRequest;
    const courseId = body.course_id?.trim();
    const question = body.question?.trim();

    if (!courseId) {
      throw new HttpError(400, "course_id is required.", "missing_course_id");
    }

    if (!question || question.length < 3) {
      throw new HttpError(
        400,
        "Please enter a question of at least 3 characters.",
        "invalid_question",
      );
    }

    // 1. Verify course exists & caller has access (enrolled student, creator, or admin)
    const { data: course, error: courseError } = await admin
      .from("courses")
      .select("id, creator_id, title")
      .eq("id", courseId)
      .single();

    if (courseError || !course) {
      throw new HttpError(404, "Course not found.", "course_not_found");
    }

    const isOwnerOrAdmin = profile.role === "admin" ||
      course.creator_id === profile.id;

    if (!isOwnerOrAdmin) {
      const { data: enrollment } = await admin
        .from("enrollments")
        .select("id")
        .eq("course_id", courseId)
        .eq("student_id", profile.id)
        .maybeSingle();

      if (!enrollment) {
        throw new HttpError(
          403,
          "You must be enrolled in this course to use the AI Tutor.",
          "not_enrolled",
        );
      }
    }

    // 2. Enforce monthly tutor question quota BEFORE invoking Gemini
    assertTutorQuestionQuota(profile);

    // 3. Embed question and query pgvector RPC `match_lesson_chunks`
    const queryEmbedding = await embedText(question);
    const { data: matchedData, error: matchError } = await admin.rpc(
      "match_lesson_chunks",
      {
        query_embedding: formatPgVector(queryEmbedding),
        target_course_id: courseId,
        match_count: 5,
      },
    );

    if (matchError) {
      throw new HttpError(
        500,
        `Vector search failed: ${matchError.message}`,
        "vector_search_failed",
      );
    }

    const chunks = ((matchedData ?? []) as MatchedChunk[]).filter(
      (chunk) => typeof chunk.similarity === "number" &&
        chunk.similarity >= MIN_SIMILARITY_THRESHOLD,
    );

    let tutorOutput: TutorModelOutput;

    if (chunks.length === 0) {
      tutorOutput = {
        answer:
          "I couldn't find an answer to this question in the course lesson transcripts yet. I've forwarded your question to the course creator so they can respond directly!",
        cited_lesson_title: null,
        confidence: "low",
        should_escalate: true,
      };
    } else {
      const contextBlocks = chunks
        .map(
          (chunk, index) =>
            `[Excerpt ${index + 1} | Lesson: "${chunk.lesson_title}" | Similarity: ${chunk.similarity.toFixed(2)}]\n${chunk.content}`,
        )
        .join("\n\n");

      const systemInstruction =
        "You are the grounded AI Tutor for Creator Course Studio. You MUST answer the student's question STRICTLY using the provided lesson transcript excerpts. Do NOT invent facts outside the transcripts. Always cite the exact lesson_title you drew from. If the excerpts do not clearly answer the question, set confidence to \"low\", set should_escalate to true, and politely explain that you are escalating the question to the course creator. Return strict JSON only.";

      const prompt = `Course: "${course.title}"
Student Question: ${question}

Retrieved Lesson Transcript Excerpts:
${contextBlocks}

Return strict JSON matching this exact schema:
{
  "answer": "Clear, helpful student-facing answer grounded strictly in the excerpts, citing the lesson title naturally.",
  "cited_lesson_title": "Exact lesson title from the most relevant excerpt, or null if not answered",
  "confidence": "high" | "low",
  "should_escalate": boolean
}`;

      const generated = await generateJson<TutorModelOutput>(
        prompt,
        systemInstruction,
      );

      const confidence = generated.confidence === "high" ? "high" : "low";
      const shouldEscalate = Boolean(generated.should_escalate) ||
        confidence === "low";

      tutorOutput = {
        answer: generated.answer?.trim() ||
          "I couldn't verify a confident answer from the course transcripts, so I've escalated your question to the creator.",
        cited_lesson_title: generated.cited_lesson_title ??
          chunks[0]?.lesson_title ??
          null,
        confidence,
        should_escalate: shouldEscalate,
      };
    }

    // 4. Persist turn into `tutor_messages`
    const { data: savedMessage, error: messageError } = await admin
      .from("tutor_messages")
      .insert({
        course_id: course.id,
        student_id: profile.id,
        question,
        answer: tutorOutput.answer,
        cited_lesson_title: tutorOutput.cited_lesson_title,
        escalated: tutorOutput.should_escalate,
      })
      .select("id")
      .single();

    if (messageError || !savedMessage) {
      throw new HttpError(
        500,
        `Failed to store tutor message: ${messageError?.message ?? "unknown error"}`,
        "tutor_message_write_failed",
      );
    }

    // 5. Escalate low-confidence / unanswered questions to creator's `approval_inbox`
    let escalationApprovalId: string | null = null;
    if (tutorOutput.should_escalate) {
      const topChunk = chunks[0] ?? null;
      const { data: escalationItem, error: escalationError } = await admin
        .from("approval_inbox")
        .insert({
          creator_id: course.creator_id,
          course_id: course.id,
          lesson_id: topChunk?.lesson_id ?? null,
          agent_type: "tutor_escalation",
          title: `Student Question Escalation: ${
            profile.full_name || profile.email
          }`,
          payload: {
            student_id: profile.id,
            student_name: profile.full_name || profile.email,
            student_email: profile.email,
            question,
            ai_draft_answer: tutorOutput.answer,
            cited_lesson_title: tutorOutput.cited_lesson_title,
            top_similarity: topChunk?.similarity ?? 0,
            tutor_message_id: savedMessage.id,
          },
          status: "pending",
        })
        .select("id")
        .single();

      if (!escalationError && escalationItem) {
        escalationApprovalId = escalationItem.id as string;
      }
    }

    // 6. Increment student's monthly tutor question usage
    const quota = await incrementTutorQuestionUsage(admin, profile);

    return jsonResponse({
      message_id: savedMessage.id,
      answer: tutorOutput.answer,
      cited_lesson_title: tutorOutput.cited_lesson_title,
      confidence: tutorOutput.confidence,
      should_escalate: tutorOutput.should_escalate,
      escalation_approval_id: escalationApprovalId,
      matched_chunks_count: chunks.length,
      quota,
    });
  } catch (error) {
    if (error instanceof HttpError) {
      return errorResponse(error.message, error.status, error.code);
    }
    const message = error instanceof Error
      ? error.message
      : "Unexpected error in agent-tutor.";
    return errorResponse(message, 500, "internal_error");
  }
});
