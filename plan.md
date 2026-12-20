# Creator Course Studio — Master Build Plan (Option A: Full Scope, Consolidated Backend)

## 1. Project Overview
A mobile-first Android application (Flutter + Riverpod) with a companion static landing page (HTML/CSS) built for small Pakistani creators to turn raw video lessons into structured paid courses using Generative AI and Human-in-the-Loop AI Agents.

- **Actors & Roles:**
  - `creator`: creates courses/modules/lessons, uploads videos, runs AI Studio & Agents, reviews/approves AI drafts in the Approval Inbox, tracks dashboard analytics, manages subscription tier.
  - `student`: enrolls via course code/link, watches lessons with saved playback progress, takes quizzes, asks the AI Tutor (grounded in lesson transcripts), receives in-app notifications.
  - `admin`: views users/courses and flags or removes inappropriate content.
- **UI/UX Direction:** Modern dark-mode creator studio aesthetic (deep charcoal/obsidian surfaces, warm amber/coral and subtle violet accents, rounded cards, clean bottom navigation, and a focused video player screen with a structured module/lesson list below).

## 2. Tech Stack & Architecture
- **Frontend:** Flutter (Dart), Riverpod (`flutter_riverpod`), `go_router`, `supabase_flutter`, `video_player` + `chewie`.
- **Architecture (SCnD Clean Layered Structure):**
  - `lib/core/` (theme, router, constants, Supabase client, error handling)
  - `lib/features/<feature>/domain/` (immutable models, repository interfaces)
  - `lib/features/<feature>/data/` (Supabase repositories, Edge Function clients)
  - `lib/features/<feature>/presentation/` (Riverpod providers/controllers, screens, widgets)
- **Backend & Database:** Supabase (Auth, PostgreSQL with `pgvector`, Storage bucket `course-media`, Edge Functions in Deno/TypeScript).
- **AI Layer:** Google Gemini API (`gemini-2.5-flash` for generation/agents, `text-embedding-004` for RAG embeddings) invoked strictly via Supabase Edge Functions so API keys never ship in the Flutter binary.
- **MCP Server (Local Demo Script):** `/mcp-server` (Node.js/TypeScript using `@modelcontextprotocol/sdk`) exposing the 4 required tools (`get_transcript`, `save_draft`, `get_progress`, `send_reminder`) backed by the same Supabase database.
- **Landing Page:** `/landing-page` (`index.html`, `styles.css`) ready for GitHub Pages.

## 3. Business Model & Quota Enforcement (Simulated PKR Billing)
Enforce real plan limits in the database/Edge Functions on every AI call and course/enrollment action:
- **Free (PKR 0/mo):** 1 course, 25 students, 3 AI lesson generations/mo, 50 tutor questions/mo.
- **Creator (PKR 1,999/mo):** 5 courses, 500 students, 50 AI lesson generations/mo, 1,000 tutor questions/mo.
- **Pro (PKR 4,999/mo):** Unlimited courses, 2,000 students, 200 AI lesson generations/mo, 5,000 tutor questions/mo, custom branding toggle.
- **Simulated Payments:** In-app upgrade flow and student course checkout flow with simulated PKR payment confirmation (no live payment gateway).

## 4. Database Schema (Supabase PostgreSQL + pgvector)
Create a single idempotent SQL migration file at `supabase/migrations/001_init.sql`:
1. Enable extension `vector`.
2. `profiles` (`id` uuid PK references auth.users, `full_name`, `email`, `role` check in ('creator','student','admin'), `plan` check in ('free','creator','pro') default 'free', `ai_generations_used` int default 0, `tutor_questions_used` int default 0, `is_suspended` bool default false, `created_at`).
3. `courses` (`id` uuid PK, `creator_id` uuid FK, `title`, `description`, `price_pkr` int default 0, `invite_code` text unique, `thumbnail_url`, `is_published` bool default false, `is_flagged` bool default false, `created_at`).
4. `modules` (`id` uuid PK, `course_id` uuid FK, `title`, `order_index` int).
5. `lessons` (`id` uuid PK, `module_id` uuid FK, `title`, `video_url`, `duration_seconds` int, `transcript` text, `summary` text, `is_published` bool default false, `order_index` int).
6. `lesson_chunks` (`id` uuid PK, `lesson_id` uuid FK, `course_id` uuid FK, `content` text, `embedding` vector(768)). Include RPC function `match_lesson_chunks(query_embedding vector(768), target_course_id uuid, match_count int)`.
7. `quizzes` (`id` uuid PK, `lesson_id` uuid FK, `questions_json` jsonb, `is_published` bool default false).
8. `quiz_attempts` (`id` uuid PK, `quiz_id` uuid FK, `student_id` uuid FK, `score` int, `total` int, `created_at`).
9. `enrollments` (`id` uuid PK, `course_id` uuid FK, `student_id` uuid FK, `amount_paid_pkr` int, `enrolled_at`, unique(course_id, student_id)).
10. `lesson_progress` (`id` uuid PK, `lesson_id` uuid FK, `student_id` uuid FK, `last_position_seconds` int default 0, `completed` bool default false, `updated_at`, unique(lesson_id, student_id)).
11. `approval_inbox` (`id` uuid PK, `creator_id` uuid FK, `course_id` uuid FK, `lesson_id` uuid nullable, `agent_type` check in ('course_builder','tutor_escalation','engagement','genai_studio'), `title`, `payload` jsonb, `status` check in ('pending','approved','rejected') default 'pending', `created_at`).
12. `notifications` (`id` uuid PK, `user_id` uuid FK, `title`, `body`, `is_read` bool default false, `created_at`).
13. `moderation_reports` (`id` uuid PK, `reporter_id` uuid FK, `course_id` uuid FK, `reason`, `status` default 'open', `created_at`).
14. Row Level Security (RLS) policies enforcing creator/student/admin boundaries + a seed script (`supabase/seed.sql`) with 1 sample Pakistani creator course ("Freelancing & AI Workflows in Pakistan"), 2 modules, 3 sample lessons with public MP4 demo URLs and rich transcripts, and 1 published quiz.

## 5. Edge Functions & AI Agents (`supabase/functions/`)
Every agent writes outputs to `approval_inbox` with `status = 'pending'`. **Agents NEVER publish lessons or send reminders without Creator approval.**
1. `genai-studio`: Generates course outlines, lesson summaries, MCQs (strict JSON), or promo captions. Checks & increments `ai_generations_used` against plan limits.
2. `agent-course-builder`: Takes a `lesson_id` + raw transcript (or audio/text), chunks & embeds transcript into `lesson_chunks`, drafts a structured summary + 3-question quiz, and saves them to `approval_inbox`. When the creator clicks **Approve**, the app publishes the summary/quiz to `lessons`/`quizzes`.
3. `agent-tutor`: Takes `course_id`, `student_id`, and `question`. Checks & increments `tutor_questions_used`. Embeds the question, calls `match_lesson_chunks`, and asks Gemini to answer strictly from the retrieved transcript chunks while citing the lesson title. If confidence is low or answer is not in transcripts, it informs the student and creates a `tutor_escalation` item in the creator's `approval_inbox`.
4. `agent-engagement`: Scans `enrollments`, `lesson_progress`, and `quiz_attempts` for a creator's course to find inactive/struggling students, drafts a personalized reminder message + weekly summary report, and inserts it into `approval_inbox`. Approving inserts a record into `notifications` for the target student(s).

## 6. Phased Execution Order (Strict)
Do NOT build everything in one pass. Follow these exact phases and verify compilation after each:
- **Phase 1:** Project scaffold, clean folder structure, theme, `go_router`, Supabase SQL migration (`001_init.sql`) + seed data (`seed.sql`), and Auth + Role Routing (Creator / Student / Admin).
- **Phase 2:** Course, Module & Lesson CRUD, Supabase Storage upload, Enrolment by invite code/link, Simulated PKR Checkout, Video Player with saved progress & completion tracking.
- **Phase 3:** Supabase Edge Functions (`genai-studio`, `agent-course-builder`, `agent-tutor`, `agent-engagement`) with Gemini API, `pgvector` RAG, and plan-quota enforcement.
- **Phase 4:** Flutter UI for Generative AI Studio, Creator Approval Inbox (Approve/Edit/Reject state machine), Student AI Tutor chat, Quiz taker, Creator Dashboard (analytics + quota bars + simulated PKR plan upgrades), and In-App Notifications.
- **Phase 5:** Admin Moderation Panel, Local MCP Server (`/mcp-server` with the 4 tools), and Static Landing Page (`/landing-page`).
- **Phase 6:** Unit/widget tests for quota logic & approval workflow, error/loading state polish, and final Android build check.

## 7. Engineering Guardrails
- Always return strict JSON from Gemini prompts using `responseMimeType: "application/json"` where structured data is expected.
- Never hardcode API keys; read from `.env` / `--dart-define` and Supabase Secrets.
- Handle empty states, loading spinners, and API error snackbars on every screen.
- Keep repositories behind abstract interfaces so core business logic is unit-testable.

## 8. Git & Commit Workflow (Autonomous)
- Follow **Conventional Commits** (`feat:`, `fix:`, `chore:`, `db:`, `refactor:`, `test:`, `docs:`).
- Make **atomic commits** after every completed logical unit of work (e.g., after creating the SQL migration, after setting up the theme, after each feature's domain/data/presentation layer, and after fixing analyzer errors).
- After each commit, immediately run `git push -u origin main` without asking for confirmation.
- **Security:** Create a `.gitignore` in the first commit that strictly excludes `.env`, `*.env`, `supabase/.temp/`, and any API keys or secrets. Never commit credentials.