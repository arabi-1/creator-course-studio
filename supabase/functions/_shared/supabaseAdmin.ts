import {
  createClient,
  type SupabaseClient,
} from "https://esm.sh/@supabase/supabase-js@2";

export type UserRole = "creator" | "student" | "admin";
export type PlanTier = "free" | "creator" | "pro";

export interface AuthenticatedProfile {
  id: string;
  full_name: string;
  email: string;
  role: UserRole;
  plan: PlanTier;
  ai_generations_used: number;
  tutor_questions_used: number;
  is_suspended: boolean;
}

export class HttpError extends Error {
  readonly status: number;
  readonly code?: string;

  constructor(status: number, message: string, code?: string) {
    super(message);
    this.name = "HttpError";
    this.status = status;
    this.code = code;
  }
}

/**
 * Initializes a service-role Supabase client for server-side quota enforcement,
 * pgvector chunk writes, and approval_inbox inserts.
 */
export function getSupabaseAdmin(): SupabaseClient {
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !serviceRoleKey) {
    throw new HttpError(
      500,
      "Server misconfiguration: SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is missing.",
      "server_config_error",
    );
  }

  return createClient(supabaseUrl, serviceRoleKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });
}

/**
 * Authenticates the caller via the Authorization Bearer JWT header and loads
 * their profile from `public.profiles`.
 */
export async function authenticateRequest(
  req: Request,
  admin: SupabaseClient,
): Promise<AuthenticatedProfile> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.toLowerCase().startsWith("bearer ")) {
    throw new HttpError(
      401,
      "Missing or invalid Authorization header.",
      "unauthorized",
    );
  }

  const token = authHeader.slice(7).trim();
  if (!token) {
    throw new HttpError(401, "Empty access token.", "unauthorized");
  }

  const { data: userData, error: userError } = await admin.auth.getUser(token);
  if (userError || !userData.user) {
    throw new HttpError(
      401,
      "Invalid or expired session token. Please sign in again.",
      "unauthorized",
    );
  }

  const { data: profile, error: profileError } = await admin
    .from("profiles")
    .select(
      "id, full_name, email, role, plan, ai_generations_used, tutor_questions_used, is_suspended",
    )
    .eq("id", userData.user.id)
    .single();

  if (profileError || !profile) {
    throw new HttpError(
      404,
      "Authenticated user profile not found.",
      "profile_not_found",
    );
  }

  if (profile.is_suspended) {
    throw new HttpError(
      403,
      "Your account is suspended and cannot invoke AI features.",
      "account_suspended",
    );
  }

  return profile as AuthenticatedProfile;
}

/**
 * Verifies that the authenticated user owns `courseId` (or is an admin).
 */
export async function assertCourseOwnership(
  admin: SupabaseClient,
  courseId: string,
  profile: AuthenticatedProfile,
): Promise<{ id: string; creator_id: string; title: string }> {
  const { data: course, error } = await admin
    .from("courses")
    .select("id, creator_id, title")
    .eq("id", courseId)
    .single();

  if (error || !course) {
    throw new HttpError(404, "Course not found.", "course_not_found");
  }

  if (profile.role !== "admin" && course.creator_id !== profile.id) {
    throw new HttpError(
      403,
      "You do not have permission to run creator AI tools on this course.",
      "forbidden",
    );
  }

  return course as { id: string; creator_id: string; title: string };
}
