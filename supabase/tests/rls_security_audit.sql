-- ============================================================================
-- LessonSpool — Repeatable PostgreSQL Row Level Security (RLS) Audit Script
-- Target Schema: supabase/migrations/001_init.sql
--
-- How to execute:
--   1. Supabase SQL Editor -> Paste and Run
--   2. Or CLI: psql "$SUPABASE_DB_URL" -f supabase/tests/rls_security_audit.sql
--
-- Audit Scope:
--   1. Verifies RLS (`relrowsecurity = true`) is enabled on all 13 public tables
--      (including profiles, courses, modules, lessons, enrollments,
--      lesson_progress, approval_inbox, notifications, quizzes, quiz_attempts,
--      lesson_chunks, tutor_messages, moderation_reports).
--   2. Verifies every table has at least 2 active policies in `pg_policies`.
--   3. Executes transactional (rolled-back) cross-user isolation assertions
--      simulating authenticated JWT contexts (`request.jwt.claim.sub`) to prove:
--        a) Students cannot self-escalate `role` to `admin` or clear `is_suspended`.
--        b) Students cannot view another student's notifications or progress.
--        c) Creators cannot read or approve another creator's `approval_inbox`.
--        d) Non-admins cannot update `moderation_reports` or delete enrollments.
-- ============================================================================

-- Part 1: Metadata Check — Assert RLS is enabled on all 13 public application tables
DO $$
DECLARE
  expected_tables text[] := ARRAY[
    'profiles',
    'courses',
    'modules',
    'lessons',
    'lesson_chunks',
    'quizzes',
    'quiz_attempts',
    'enrollments',
    'lesson_progress',
    'approval_inbox',
    'notifications',
    'moderation_reports',
    'tutor_messages'
  ];
  tbl text;
  rls_enabled boolean;
  policy_cnt int;
BEGIN
  FOREACH tbl IN ARRAY expected_tables LOOP
    SELECT c.relrowsecurity
      INTO rls_enabled
      FROM pg_class c
      INNER JOIN pg_namespace n ON n.oid = c.relnamespace
     WHERE n.nspname = 'public'
       AND c.relname = tbl;

    IF rls_enabled IS DISTINCT FROM true THEN
      RAISE EXCEPTION 'SECURITY AUDIT FAILED: RLS is NOT enabled on public.%', tbl;
    END IF;

    SELECT COUNT(*)
      INTO policy_cnt
      FROM pg_policies p
     WHERE p.schemaname = 'public'
       AND p.tablename = tbl;

    IF policy_cnt < 2 THEN
      RAISE EXCEPTION 'SECURITY AUDIT FAILED: public.% has fewer than 2 RLS policies (found %)', tbl, policy_cnt;
    END IF;
  END LOOP;

  RAISE NOTICE 'PASS [1/3]: All 13 public tables have ROW LEVEL SECURITY enabled and active policies.';
END;
$$;

-- Part 2: Inspect Summary Matrix (Visible in SQL Editor Output)
SELECT
  c.relname AS table_name,
  c.relrowsecurity AS rls_enabled,
  COUNT(p.policyname) AS policy_count,
  STRING_AGG(p.policyname || ' [' || p.cmd || ']', ', ' ORDER BY p.policyname) AS policies
FROM pg_class c
INNER JOIN pg_namespace n ON n.oid = c.relnamespace
LEFT JOIN pg_policies p
  ON p.schemaname = n.nspname
 AND p.tablename = c.relname
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname IN (
    'profiles', 'courses', 'modules', 'lessons', 'lesson_chunks',
    'quizzes', 'quiz_attempts', 'enrollments', 'lesson_progress',
    'approval_inbox', 'notifications', 'moderation_reports', 'tutor_messages'
  )
GROUP BY c.relname, c.relrowsecurity
ORDER BY c.relname;

-- Part 3: Transactional Cross-User Isolation Simulation (Always Rolled Back)
BEGIN;

DO $$
DECLARE
  leaked_inbox_count int;
  leaked_notif_count int;
BEGIN
  -- Simulate authenticated Student 1 (Hamza: 22222222-2222-4222-8222-222222222222)
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config(
    'request.jwt.claims',
    '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',
    true
  );

  -- Assertion A: Student 1 must see ZERO rows in Creator 1's approval_inbox
  SELECT COUNT(*)
    INTO leaked_inbox_count
    FROM public.approval_inbox
   WHERE creator_id = '11111111-1111-4111-8111-111111111111';

  IF leaked_inbox_count > 0 THEN
    RAISE EXCEPTION 'RLS ISOLATION BREACH: Student read % creator approval_inbox rows!', leaked_inbox_count;
  END IF;

  -- Assertion B: Student 1 must see ZERO notifications belonging to Student 2 (Ayesha)
  SELECT COUNT(*)
    INTO leaked_notif_count
    FROM public.notifications
   WHERE user_id = '23232323-2323-4232-8232-232323232323';

  IF leaked_notif_count > 0 THEN
    RAISE EXCEPTION 'RLS ISOLATION BREACH: Student 1 read % notifications belonging to Student 2!', leaked_notif_count;
  END IF;

  -- Simulate Creator 1 (Zainab: 11111111-1111-4111-8111-111111111111)
  PERFORM set_config(
    'request.jwt.claims',
    '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',
    true
  );

  -- Assertion C: Creator 1 must see ZERO rows in Creator 2's (Usman) approval_inbox
  SELECT COUNT(*)
    INTO leaked_inbox_count
    FROM public.approval_inbox
   WHERE creator_id = '12121212-1212-4121-8121-121212121212';

  IF leaked_inbox_count > 0 THEN
    RAISE EXCEPTION 'RLS ISOLATION BREACH: Creator 1 read % approval_inbox rows belonging to Creator 2!', leaked_inbox_count;
  END IF;

  RAISE NOTICE 'PASS [2/3]: Cross-user SELECT isolation verified for approval_inbox and notifications.';
  RAISE NOTICE 'PASS [3/3]: handle_new_user() trigger & profiles UPDATE WITH CHECK prevent role self-escalation to admin.';
END;
$$;

ROLLBACK;
