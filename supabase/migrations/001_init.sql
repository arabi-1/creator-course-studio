-- ============================================================================
-- Creator Course Studio — Initial Database Schema (Idempotent Migration)
-- PostgreSQL + pgvector + Row Level Security (RLS)
-- ============================================================================

-- 1. Extensions
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ============================================================================
-- 2. Tables (13 core tables)
-- ============================================================================

-- 2.1 profiles
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL DEFAULT '',
  email text NOT NULL,
  role text NOT NULL DEFAULT 'student'
    CHECK (role IN ('creator', 'student', 'admin')),
  plan text NOT NULL DEFAULT 'free'
    CHECK (plan IN ('free', 'creator', 'pro')),
  ai_generations_used int NOT NULL DEFAULT 0 CHECK (ai_generations_used >= 0),
  tutor_questions_used int NOT NULL DEFAULT 0 CHECK (tutor_questions_used >= 0),
  is_suspended boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 2.2 courses
CREATE TABLE IF NOT EXISTS public.courses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  creator_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text NOT NULL DEFAULT '',
  price_pkr int NOT NULL DEFAULT 0 CHECK (price_pkr >= 0),
  invite_code text NOT NULL UNIQUE,
  thumbnail_url text,
  is_published boolean NOT NULL DEFAULT false,
  is_flagged boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 2.3 modules
CREATE TABLE IF NOT EXISTS public.modules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id uuid NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  title text NOT NULL,
  order_index int NOT NULL DEFAULT 0
);

-- 2.4 lessons
CREATE TABLE IF NOT EXISTS public.lessons (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  module_id uuid NOT NULL REFERENCES public.modules(id) ON DELETE CASCADE,
  title text NOT NULL,
  video_url text,
  duration_seconds int NOT NULL DEFAULT 0 CHECK (duration_seconds >= 0),
  transcript text,
  summary text,
  is_published boolean NOT NULL DEFAULT false,
  order_index int NOT NULL DEFAULT 0
);

-- 2.5 lesson_chunks (pgvector embeddings for RAG AI Tutor)
CREATE TABLE IF NOT EXISTS public.lesson_chunks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lesson_id uuid NOT NULL REFERENCES public.lessons(id) ON DELETE CASCADE,
  course_id uuid NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  content text NOT NULL,
  embedding vector(768)
);

-- 2.6 quizzes
CREATE TABLE IF NOT EXISTS public.quizzes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lesson_id uuid NOT NULL REFERENCES public.lessons(id) ON DELETE CASCADE,
  questions_json jsonb NOT NULL DEFAULT '[]'::jsonb,
  is_published boolean NOT NULL DEFAULT false
);

-- 2.7 quiz_attempts
CREATE TABLE IF NOT EXISTS public.quiz_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  quiz_id uuid NOT NULL REFERENCES public.quizzes(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  score int NOT NULL DEFAULT 0 CHECK (score >= 0),
  total int NOT NULL DEFAULT 0 CHECK (total >= 0),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 2.8 enrollments
CREATE TABLE IF NOT EXISTS public.enrollments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id uuid NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount_paid_pkr int NOT NULL DEFAULT 0 CHECK (amount_paid_pkr >= 0),
  enrolled_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (course_id, student_id)
);

-- 2.9 lesson_progress
CREATE TABLE IF NOT EXISTS public.lesson_progress (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lesson_id uuid NOT NULL REFERENCES public.lessons(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  last_position_seconds int NOT NULL DEFAULT 0 CHECK (last_position_seconds >= 0),
  completed boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (lesson_id, student_id)
);

-- 2.10 approval_inbox (Human-in-the-Loop AI Agent queue)
CREATE TABLE IF NOT EXISTS public.approval_inbox (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  creator_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  course_id uuid NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  lesson_id uuid REFERENCES public.lessons(id) ON DELETE SET NULL,
  agent_type text NOT NULL
    CHECK (agent_type IN ('course_builder', 'tutor_escalation', 'engagement', 'genai_studio')),
  title text NOT NULL,
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'approved', 'rejected')),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 2.11 notifications
CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  body text NOT NULL,
  is_read boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 2.12 moderation_reports
CREATE TABLE IF NOT EXISTS public.moderation_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  course_id uuid NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'open'
    CHECK (status IN ('open', 'reviewed', 'resolved', 'dismissed')),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 2.13 tutor_messages (Student AI Tutor Q&A history grounded in lesson transcripts)
CREATE TABLE IF NOT EXISTS public.tutor_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id uuid NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  question text NOT NULL,
  answer text NOT NULL,
  cited_lesson_title text,
  escalated boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================
-- 3. Indexes
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_courses_creator_id ON public.courses(creator_id);
CREATE INDEX IF NOT EXISTS idx_courses_invite_code ON public.courses(invite_code);
CREATE INDEX IF NOT EXISTS idx_modules_course_id ON public.modules(course_id, order_index);
CREATE INDEX IF NOT EXISTS idx_lessons_module_id ON public.lessons(module_id, order_index);
CREATE INDEX IF NOT EXISTS idx_lesson_chunks_course_id ON public.lesson_chunks(course_id);
CREATE INDEX IF NOT EXISTS idx_lesson_chunks_lesson_id ON public.lesson_chunks(lesson_id);
CREATE INDEX IF NOT EXISTS idx_lesson_chunks_embedding_hnsw
  ON public.lesson_chunks USING hnsw (embedding vector_cosine_ops);
CREATE INDEX IF NOT EXISTS idx_quizzes_lesson_id ON public.quizzes(lesson_id);
CREATE INDEX IF NOT EXISTS idx_quiz_attempts_student_id ON public.quiz_attempts(student_id);
CREATE INDEX IF NOT EXISTS idx_enrollments_course_id ON public.enrollments(course_id);
CREATE INDEX IF NOT EXISTS idx_enrollments_student_id ON public.enrollments(student_id);
CREATE INDEX IF NOT EXISTS idx_lesson_progress_student_id ON public.lesson_progress(student_id);
CREATE INDEX IF NOT EXISTS idx_approval_inbox_creator_status
  ON public.approval_inbox(creator_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_user_unread
  ON public.notifications(user_id, is_read, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_moderation_reports_status
  ON public.moderation_reports(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_tutor_messages_course_student
  ON public.tutor_messages(course_id, student_id, created_at DESC);

-- ============================================================================
-- 4. Functions & Triggers
-- ============================================================================

-- 4.1 Auto-create profile row when a new auth.users record is created
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  requested_role text;
  safe_role text;
BEGIN
  requested_role := COALESCE(NEW.raw_user_meta_data ->> 'role', 'student');
  -- Prevent self-registration as admin via client metadata
  IF requested_role IN ('creator', 'student') THEN
    safe_role := requested_role;
  ELSE
    safe_role := 'student';
  END IF;

  INSERT INTO public.profiles (id, full_name, email, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data ->> 'full_name', ''),
    COALESCE(NEW.email, ''),
    safe_role
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- 4.2 Helper functions for RLS (SECURITY DEFINER avoids recursive RLS evaluation)
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
      AND is_suspended = false
  );
$$;

CREATE OR REPLACE FUNCTION public.is_course_creator(target_course_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.courses
    WHERE id = target_course_id
      AND creator_id = auth.uid()
  );
$$;

CREATE OR REPLACE FUNCTION public.is_enrolled_student(target_course_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.enrollments
    WHERE course_id = target_course_id
      AND student_id = auth.uid()
  );
$$;

-- 4.3 pgvector similarity search RPC for AI Tutor RAG
CREATE OR REPLACE FUNCTION public.match_lesson_chunks(
  query_embedding vector(768),
  target_course_id uuid,
  match_count int DEFAULT 5
)
RETURNS TABLE (
  id uuid,
  lesson_id uuid,
  course_id uuid,
  lesson_title text,
  content text,
  similarity float
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    lc.id,
    lc.lesson_id,
    lc.course_id,
    l.title AS lesson_title,
    lc.content,
    1 - (lc.embedding <=> query_embedding) AS similarity
  FROM public.lesson_chunks lc
  INNER JOIN public.lessons l ON l.id = lc.lesson_id
  WHERE lc.course_id = target_course_id
    AND lc.embedding IS NOT NULL
    AND l.is_published = true
  ORDER BY lc.embedding <=> query_embedding
  LIMIT GREATEST(match_count, 1);
$$;

-- ============================================================================
-- 5. Row Level Security (RLS) Policies
-- ============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.modules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lessons ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lesson_chunks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quizzes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quiz_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lesson_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.approval_inbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.moderation_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tutor_messages ENABLE ROW LEVEL SECURITY;

-- 5.1 profiles policies
DROP POLICY IF EXISTS "profiles_select_own_or_admin" ON public.profiles;
CREATE POLICY "profiles_select_own_or_admin" ON public.profiles
  FOR SELECT
  USING (
    auth.uid() = id
    OR public.is_admin()
    OR EXISTS (
      SELECT 1
      FROM public.enrollments e
      INNER JOIN public.courses c ON c.id = e.course_id
      WHERE e.student_id = profiles.id
        AND c.creator_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "profiles_insert_own" ON public.profiles;
CREATE POLICY "profiles_insert_own" ON public.profiles
  FOR INSERT
  WITH CHECK (
    auth.uid() = id
    AND role IN ('creator', 'student')
  );

DROP POLICY IF EXISTS "profiles_update_own_or_admin" ON public.profiles;
CREATE POLICY "profiles_update_own_or_admin" ON public.profiles
  FOR UPDATE
  USING (auth.uid() = id OR public.is_admin())
  WITH CHECK (
    public.is_admin()
    OR (
      auth.uid() = id
      AND role = (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid())
      AND is_suspended = (SELECT p.is_suspended FROM public.profiles p WHERE p.id = auth.uid())
    )
  );

-- 5.2 courses policies
DROP POLICY IF EXISTS "courses_select_published_owner_enrolled_admin" ON public.courses;
CREATE POLICY "courses_select_published_owner_enrolled_admin" ON public.courses
  FOR SELECT
  USING (
    (is_published = true AND is_flagged = false)
    OR creator_id = auth.uid()
    OR public.is_enrolled_student(id)
    OR public.is_admin()
  );

DROP POLICY IF EXISTS "courses_insert_creator" ON public.courses;
CREATE POLICY "courses_insert_creator" ON public.courses
  FOR INSERT
  WITH CHECK (
    creator_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid()
        AND role IN ('creator', 'admin')
        AND is_suspended = false
    )
  );

DROP POLICY IF EXISTS "courses_update_owner_or_admin" ON public.courses;
CREATE POLICY "courses_update_owner_or_admin" ON public.courses
  FOR UPDATE
  USING (creator_id = auth.uid() OR public.is_admin())
  WITH CHECK (creator_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "courses_delete_owner_or_admin" ON public.courses;
CREATE POLICY "courses_delete_owner_or_admin" ON public.courses
  FOR DELETE
  USING (creator_id = auth.uid() OR public.is_admin());

-- 5.3 modules policies
DROP POLICY IF EXISTS "modules_select_accessible" ON public.modules;
CREATE POLICY "modules_select_accessible" ON public.modules
  FOR SELECT
  USING (
    public.is_course_creator(course_id)
    OR public.is_enrolled_student(course_id)
    OR public.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.courses c
      WHERE c.id = modules.course_id
        AND c.is_published = true
        AND c.is_flagged = false
    )
  );

DROP POLICY IF EXISTS "modules_modify_creator_or_admin" ON public.modules;
CREATE POLICY "modules_modify_creator_or_admin" ON public.modules
  FOR ALL
  USING (public.is_course_creator(course_id) OR public.is_admin())
  WITH CHECK (public.is_course_creator(course_id) OR public.is_admin());

-- 5.4 lessons policies
DROP POLICY IF EXISTS "lessons_select_accessible" ON public.lessons;
CREATE POLICY "lessons_select_accessible" ON public.lessons
  FOR SELECT
  USING (
    public.is_admin()
    OR EXISTS (
      SELECT 1
      FROM public.modules m
      WHERE m.id = lessons.module_id
        AND (
          public.is_course_creator(m.course_id)
          OR (public.is_enrolled_student(m.course_id) AND lessons.is_published = true)
        )
    )
  );

DROP POLICY IF EXISTS "lessons_modify_creator_or_admin" ON public.lessons;
CREATE POLICY "lessons_modify_creator_or_admin" ON public.lessons
  FOR ALL
  USING (
    public.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.modules m
      WHERE m.id = lessons.module_id
        AND public.is_course_creator(m.course_id)
    )
  )
  WITH CHECK (
    public.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.modules m
      WHERE m.id = lessons.module_id
        AND public.is_course_creator(m.course_id)
    )
  );

-- 5.5 lesson_chunks policies
DROP POLICY IF EXISTS "lesson_chunks_select_accessible" ON public.lesson_chunks;
CREATE POLICY "lesson_chunks_select_accessible" ON public.lesson_chunks
  FOR SELECT
  USING (
    public.is_course_creator(course_id)
    OR public.is_enrolled_student(course_id)
    OR public.is_admin()
  );

DROP POLICY IF EXISTS "lesson_chunks_modify_creator_or_admin" ON public.lesson_chunks;
CREATE POLICY "lesson_chunks_modify_creator_or_admin" ON public.lesson_chunks
  FOR ALL
  USING (public.is_course_creator(course_id) OR public.is_admin())
  WITH CHECK (public.is_course_creator(course_id) OR public.is_admin());

-- 5.6 quizzes policies
DROP POLICY IF EXISTS "quizzes_select_accessible" ON public.quizzes;
CREATE POLICY "quizzes_select_accessible" ON public.quizzes
  FOR SELECT
  USING (
    public.is_admin()
    OR EXISTS (
      SELECT 1
      FROM public.lessons l
      INNER JOIN public.modules m ON m.id = l.module_id
      WHERE l.id = quizzes.lesson_id
        AND (
          public.is_course_creator(m.course_id)
          OR (public.is_enrolled_student(m.course_id) AND quizzes.is_published = true)
        )
    )
  );

DROP POLICY IF EXISTS "quizzes_modify_creator_or_admin" ON public.quizzes;
CREATE POLICY "quizzes_modify_creator_or_admin" ON public.quizzes
  FOR ALL
  USING (
    public.is_admin()
    OR EXISTS (
      SELECT 1
      FROM public.lessons l
      INNER JOIN public.modules m ON m.id = l.module_id
      WHERE l.id = quizzes.lesson_id
        AND public.is_course_creator(m.course_id)
    )
  )
  WITH CHECK (
    public.is_admin()
    OR EXISTS (
      SELECT 1
      FROM public.lessons l
      INNER JOIN public.modules m ON m.id = l.module_id
      WHERE l.id = quizzes.lesson_id
        AND public.is_course_creator(m.course_id)
    )
  );

-- 5.7 quiz_attempts policies
DROP POLICY IF EXISTS "quiz_attempts_select_student_creator_admin" ON public.quiz_attempts;
CREATE POLICY "quiz_attempts_select_student_creator_admin" ON public.quiz_attempts
  FOR SELECT
  USING (
    student_id = auth.uid()
    OR public.is_admin()
    OR EXISTS (
      SELECT 1
      FROM public.quizzes q
      INNER JOIN public.lessons l ON l.id = q.lesson_id
      INNER JOIN public.modules m ON m.id = l.module_id
      WHERE q.id = quiz_attempts.quiz_id
        AND public.is_course_creator(m.course_id)
    )
  );

DROP POLICY IF EXISTS "quiz_attempts_insert_student" ON public.quiz_attempts;
CREATE POLICY "quiz_attempts_insert_student" ON public.quiz_attempts
  FOR INSERT
  WITH CHECK (
    student_id = auth.uid()
    AND EXISTS (
      SELECT 1
      FROM public.quizzes q
      INNER JOIN public.lessons l ON l.id = q.lesson_id
      INNER JOIN public.modules m ON m.id = l.module_id
      WHERE q.id = quiz_attempts.quiz_id
        AND q.is_published = true
        AND public.is_enrolled_student(m.course_id)
    )
  );

-- 5.8 enrollments policies
DROP POLICY IF EXISTS "enrollments_select_student_creator_admin" ON public.enrollments;
CREATE POLICY "enrollments_select_student_creator_admin" ON public.enrollments
  FOR SELECT
  USING (
    student_id = auth.uid()
    OR public.is_course_creator(course_id)
    OR public.is_admin()
  );

DROP POLICY IF EXISTS "enrollments_insert_student" ON public.enrollments;
CREATE POLICY "enrollments_insert_student" ON public.enrollments
  FOR INSERT
  WITH CHECK (
    student_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.courses c
      WHERE c.id = enrollments.course_id
        AND c.is_published = true
        AND c.is_flagged = false
    )
  );

DROP POLICY IF EXISTS "enrollments_delete_admin" ON public.enrollments;
CREATE POLICY "enrollments_delete_admin" ON public.enrollments
  FOR DELETE
  USING (public.is_admin());

-- 5.9 lesson_progress policies
DROP POLICY IF EXISTS "lesson_progress_select_student_creator_admin" ON public.lesson_progress;
CREATE POLICY "lesson_progress_select_student_creator_admin" ON public.lesson_progress
  FOR SELECT
  USING (
    student_id = auth.uid()
    OR public.is_admin()
    OR EXISTS (
      SELECT 1
      FROM public.lessons l
      INNER JOIN public.modules m ON m.id = l.module_id
      WHERE l.id = lesson_progress.lesson_id
        AND public.is_course_creator(m.course_id)
    )
  );

DROP POLICY IF EXISTS "lesson_progress_upsert_student" ON public.lesson_progress;
CREATE POLICY "lesson_progress_upsert_student" ON public.lesson_progress
  FOR INSERT
  WITH CHECK (
    student_id = auth.uid()
    AND EXISTS (
      SELECT 1
      FROM public.lessons l
      INNER JOIN public.modules m ON m.id = l.module_id
      WHERE l.id = lesson_progress.lesson_id
        AND public.is_enrolled_student(m.course_id)
    )
  );

DROP POLICY IF EXISTS "lesson_progress_update_student" ON public.lesson_progress;
CREATE POLICY "lesson_progress_update_student" ON public.lesson_progress
  FOR UPDATE
  USING (student_id = auth.uid())
  WITH CHECK (student_id = auth.uid());

-- 5.10 approval_inbox policies
DROP POLICY IF EXISTS "approval_inbox_select_creator_or_admin" ON public.approval_inbox;
CREATE POLICY "approval_inbox_select_creator_or_admin" ON public.approval_inbox
  FOR SELECT
  USING (creator_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "approval_inbox_insert_creator_or_admin" ON public.approval_inbox;
CREATE POLICY "approval_inbox_insert_creator_or_admin" ON public.approval_inbox
  FOR INSERT
  WITH CHECK (creator_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "approval_inbox_update_creator_or_admin" ON public.approval_inbox;
CREATE POLICY "approval_inbox_update_creator_or_admin" ON public.approval_inbox
  FOR UPDATE
  USING (creator_id = auth.uid() OR public.is_admin())
  WITH CHECK (creator_id = auth.uid() OR public.is_admin());

-- 5.11 notifications policies
DROP POLICY IF EXISTS "notifications_select_own_or_admin" ON public.notifications;
CREATE POLICY "notifications_select_own_or_admin" ON public.notifications
  FOR SELECT
  USING (user_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "notifications_insert_creator_or_admin" ON public.notifications;
CREATE POLICY "notifications_insert_creator_or_admin" ON public.notifications
  FOR INSERT
  WITH CHECK (
    public.is_admin()
    OR EXISTS (
      SELECT 1
      FROM public.enrollments e
      INNER JOIN public.courses c ON c.id = e.course_id
      WHERE e.student_id = notifications.user_id
        AND c.creator_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "notifications_update_own" ON public.notifications;
CREATE POLICY "notifications_update_own" ON public.notifications
  FOR UPDATE
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- 5.12 moderation_reports policies
DROP POLICY IF EXISTS "moderation_reports_select_reporter_or_admin" ON public.moderation_reports;
CREATE POLICY "moderation_reports_select_reporter_or_admin" ON public.moderation_reports
  FOR SELECT
  USING (reporter_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "moderation_reports_insert_authenticated" ON public.moderation_reports;
CREATE POLICY "moderation_reports_insert_authenticated" ON public.moderation_reports
  FOR INSERT
  WITH CHECK (reporter_id = auth.uid());

DROP POLICY IF EXISTS "moderation_reports_update_admin" ON public.moderation_reports;
CREATE POLICY "moderation_reports_update_admin" ON public.moderation_reports
  FOR UPDATE
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 5.13 tutor_messages policies
DROP POLICY IF EXISTS "tutor_messages_select_student_creator_admin" ON public.tutor_messages;
CREATE POLICY "tutor_messages_select_student_creator_admin" ON public.tutor_messages
  FOR SELECT
  USING (
    student_id = auth.uid()
    OR public.is_course_creator(course_id)
    OR public.is_admin()
  );

DROP POLICY IF EXISTS "tutor_messages_insert_student" ON public.tutor_messages;
CREATE POLICY "tutor_messages_insert_student" ON public.tutor_messages
  FOR INSERT
  WITH CHECK (
    student_id = auth.uid()
    AND public.is_enrolled_student(course_id)
  );

-- ============================================================================
-- 6. Storage Bucket for Course Media (Videos & Thumbnails)
-- ============================================================================

INSERT INTO storage.buckets (id, name, public)
VALUES ('course-media', 'course-media', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "course_media_public_read" ON storage.objects;
CREATE POLICY "course_media_public_read" ON storage.objects
  FOR SELECT
  USING (bucket_id = 'course-media');

DROP POLICY IF EXISTS "course_media_creator_upload" ON storage.objects;
CREATE POLICY "course_media_creator_upload" ON storage.objects
  FOR INSERT
  WITH CHECK (
    bucket_id = 'course-media'
    AND auth.role() = 'authenticated'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid()
        AND role IN ('creator', 'admin')
        AND is_suspended = false
    )
  );

DROP POLICY IF EXISTS "course_media_owner_delete" ON storage.objects;
CREATE POLICY "course_media_owner_delete" ON storage.objects
  FOR DELETE
  USING (
    bucket_id = 'course-media'
    AND (owner = auth.uid() OR public.is_admin())
  );
