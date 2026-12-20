import { HttpError } from "./supabaseAdmin.ts";

const GEMINI_API_BASE =
  "https://generativelanguage.googleapis.com/v1beta/models";
const GENERATION_MODEL = "gemini-2.5-flash";
const EMBEDDING_MODEL = "text-embedding-004";
const EXPECTED_EMBEDDING_DIMENSIONS = 768;

function getGeminiApiKey(): string {
  const apiKey = Deno.env.get("GEMINI_API_KEY")?.trim();
  if (!apiKey) {
    throw new HttpError(
      500,
      "Server misconfiguration: GEMINI_API_KEY secret is not set.",
      "gemini_key_missing",
    );
  }
  return apiKey;
}

interface GeminiGenerateResponse {
  candidates?: Array<{
    content?: {
      parts?: Array<{ text?: string }>;
    };
  }>;
  error?: {
    message?: string;
    code?: number;
  };
}

interface GeminiEmbedResponse {
  embedding?: {
    values?: number[];
  };
  error?: {
    message?: string;
    code?: number;
  };
}

async function callGeminiGenerate(
  prompt: string,
  systemInstruction: string,
  options: { responseMimeType?: string; temperature?: number },
): Promise<string> {
  const apiKey = getGeminiApiKey();
  const url =
    `${GEMINI_API_BASE}/${GENERATION_MODEL}:generateContent?key=${apiKey}`;

  const payload = {
    system_instruction: {
      parts: [{ text: systemInstruction }],
    },
    contents: [
      {
        role: "user",
        parts: [{ text: prompt }],
      },
    ],
    generationConfig: {
      temperature: options.temperature ?? 0.3,
      ...(options.responseMimeType
        ? { responseMimeType: options.responseMimeType }
        : {}),
    },
  };

  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload),
  });

  const data = (await response.json()) as GeminiGenerateResponse;
  if (!response.ok) {
    const errMsg = data?.error?.message ??
      `Gemini API failed with HTTP ${response.status}.`;
    throw new HttpError(502, `Gemini generation failed: ${errMsg}`, "ai_error");
  }

  const text = (data.candidates?.[0]?.content?.parts ?? [])
    .map((part) => part.text ?? "")
    .join("")
    .trim();

  if (!text) {
    throw new HttpError(
      502,
      "Gemini returned an empty response. Please try again.",
      "ai_empty_response",
    );
  }

  return text;
}

/**
 * Generates strict JSON from Gemini (`gemini-2.5-flash`) using
 * `responseMimeType: "application/json"`.
 */
export async function generateJson<T>(
  prompt: string,
  systemInstruction: string,
): Promise<T> {
  const raw = await callGeminiGenerate(prompt, systemInstruction, {
    responseMimeType: "application/json",
    temperature: 0.25,
  });

  const cleaned = raw
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/```\s*$/i, "")
    .trim();

  try {
    return JSON.parse(cleaned) as T;
  } catch {
    throw new HttpError(
      502,
      "Gemini returned malformed JSON. Please retry the generation.",
      "ai_invalid_json",
    );
  }
}

/**
 * Generates plain text from Gemini (`gemini-2.5-flash`).
 */
export async function generateText(
  prompt: string,
  systemInstruction: string,
): Promise<string> {
  return await callGeminiGenerate(prompt, systemInstruction, {
    temperature: 0.4,
  });
}

/**
 * Generates a 768-dimension embedding vector via `text-embedding-004`,
 * matching `vector(768)` in `supabase/migrations/001_init.sql`.
 */
export async function embedText(text: string): Promise<number[]> {
  const trimmed = text.trim();
  if (!trimmed) {
    throw new HttpError(
      400,
      "Cannot generate an embedding for empty text.",
      "empty_embedding_input",
    );
  }

  const apiKey = getGeminiApiKey();
  const url = `${GEMINI_API_BASE}/${EMBEDDING_MODEL}:embedContent?key=${apiKey}`;

  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      model: `models/${EMBEDDING_MODEL}`,
      content: {
        parts: [{ text: trimmed }],
      },
      outputDimensionality: EXPECTED_EMBEDDING_DIMENSIONS,
    }),
  });

  const data = (await response.json()) as GeminiEmbedResponse;
  if (!response.ok) {
    const errMsg = data?.error?.message ??
      `Gemini embedding API failed with HTTP ${response.status}.`;
    throw new HttpError(502, `Embedding failed: ${errMsg}`, "embedding_error");
  }

  const values = data.embedding?.values;
  if (!Array.isArray(values) || values.length !== EXPECTED_EMBEDDING_DIMENSIONS) {
    throw new HttpError(
      502,
      `Expected ${EXPECTED_EMBEDDING_DIMENSIONS}-dimension embedding, got ${
        values?.length ?? 0
      }.`,
      "embedding_dimension_mismatch",
    );
  }

  return values;
}

/**
 * Formats a float array as a PostgreSQL `pgvector` literal (e.g. `[0.1,0.2,...]`).
 */
export function formatPgVector(embedding: number[]): string {
  return `[${embedding.join(",")}]`;
}
