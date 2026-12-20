import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  type AuthenticatedProfile,
  HttpError,
  type PlanTier,
} from "./supabaseAdmin.ts";

export interface PlanQuotaLimits {
  aiGenerations: number;
  tutorQuestions: number;
}

export const PLAN_LIMITS: Record<PlanTier, PlanQuotaLimits> = {
  free: {
    aiGenerations: 3,
    tutorQuestions: 50,
  },
  creator: {
    aiGenerations: 50,
    tutorQuestions: 1000,
  },
  pro: {
    aiGenerations: 200,
    tutorQuestions: 5000,
  },
};

export interface QuotaUsageSnapshot {
  used: number;
  limit: number;
  plan: PlanTier;
}

export function getPlanLimits(plan: PlanTier): PlanQuotaLimits {
  return PLAN_LIMITS[plan] ?? PLAN_LIMITS.free;
}

/**
 * Verifies the user has remaining quota BEFORE invoking Gemini.
 * Throws HTTP 429 when the monthly plan limit is reached.
 */
export function assertAiGenerationQuota(
  profile: AuthenticatedProfile,
): PlanQuotaLimits {
  const limits = getPlanLimits(profile.plan);
  if (profile.ai_generations_used >= limits.aiGenerations) {
    throw new HttpError(
      429,
      `Monthly AI generation limit reached (${profile.ai_generations_used}/${limits.aiGenerations} on ${profile.plan} plan). Upgrade your plan to continue.`,
      "ai_quota_exceeded",
    );
  }
  return limits;
}

export function assertTutorQuestionQuota(
  profile: AuthenticatedProfile,
): PlanQuotaLimits {
  const limits = getPlanLimits(profile.plan);
  if (profile.tutor_questions_used >= limits.tutorQuestions) {
    throw new HttpError(
      429,
      `Monthly AI Tutor question limit reached (${profile.tutor_questions_used}/${limits.tutorQuestions} on ${profile.plan} plan). Upgrade your plan to continue.`,
      "tutor_quota_exceeded",
    );
  }
  return limits;
}

/**
 * Increments `profiles.ai_generations_used` and returns the updated snapshot.
 */
export async function incrementAiGenerationUsage(
  admin: SupabaseClient,
  profile: AuthenticatedProfile,
): Promise<QuotaUsageSnapshot> {
  const limits = getPlanLimits(profile.plan);
  const nextUsed = profile.ai_generations_used + 1;

  const { error } = await admin
    .from("profiles")
    .update({ ai_generations_used: nextUsed })
    .eq("id", profile.id);

  if (error) {
    throw new HttpError(
      500,
      `Failed to update AI generation quota: ${error.message}`,
      "quota_update_failed",
    );
  }

  return {
    used: nextUsed,
    limit: limits.aiGenerations,
    plan: profile.plan,
  };
}

/**
 * Increments `profiles.tutor_questions_used` and returns the updated snapshot.
 */
export async function incrementTutorQuestionUsage(
  admin: SupabaseClient,
  profile: AuthenticatedProfile,
): Promise<QuotaUsageSnapshot> {
  const limits = getPlanLimits(profile.plan);
  const nextUsed = profile.tutor_questions_used + 1;

  const { error } = await admin
    .from("profiles")
    .update({ tutor_questions_used: nextUsed })
    .eq("id", profile.id);

  if (error) {
    throw new HttpError(
      500,
      `Failed to update AI Tutor quota: ${error.message}`,
      "quota_update_failed",
    );
  }

  return {
    used: nextUsed,
    limit: limits.tutorQuestions,
    plan: profile.plan,
  };
}
