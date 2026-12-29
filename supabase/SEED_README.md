# LessonSpool — Database Seed & Reproducible Data Dump Guide

This directory contains the version-controlled, idempotent PostgreSQL + `pgvector` schema ([migrations/001_init.sql](./migrations/001_init.sql)) and reproducible QA test dataset ([seed.sql](./seed.sql)) for **LessonSpool**.

---

## 1. What Is Included in `supabase/seed.sql`

All statements use `ON CONFLICT ... DO NOTHING` or `ON CONFLICT ... DO UPDATE`, making the script **100% idempotent** and safe to re-run without duplicating rows or breaking existing records.

### Seeded Accounts (Password for all accounts: `DemoPass123!`)

| Role | Full Name | Email | Plan Tier | UUID |
| :--- | :--- | :--- | :--- | :--- |
| **Creator** | Zainab Tariq | `zainab@creatorstudio.pk` | `creator` (PKR 1,999/mo) | `11111111-1111-4111-8111-111111111111` |
| **Creator** | Usman Ali | `usman@creatorstudio.pk` | `pro` (PKR 4,999/mo) | `12121212-1212-4121-8121-121212121212` |
| **Student** | Hamza Raza | `hamza@student.pk` | `free` (PKR 0/mo) | `22222222-2222-4222-8222-222222222222` |
| **Student** | Ayesha Siddiqui | `ayesha@student.pk` | `free` (PKR 0/mo) | `23232323-2323-4232-8232-232323232323` |
| **Admin** | Bilal Ahmed | `admin@creatorstudio.pk` | `pro` (PKR 4,999/mo) | `33333333-3333-4333-8333-333333333333` |

### Seeded Courses & Invite Codes

| Invite Code | Course Title | Creator | Price (PKR) | Modules | Lessons |
| :--- | :--- | :--- | :--- | :---: | :---: |
| **`PKAI2026`** | *Freelancing & AI Workflows in Pakistan* | Zainab Tariq | PKR 2,499 | 2 | 3 |
| **`FIGMA26`** | *UI/UX & Figma Design Systems for Global Clients* | Zainab Tariq | PKR 1,999 | 2 | 3 |
| **`REELS26`** | *Short-Form Video & Reels Monetization in Pakistan* | Usman Ali | PKR 0 (Free) | 2 | 2 |

---

## 2. How to Run the Schema & Seed Data

### Option A — Supabase Dashboard SQL Editor (Hosted Project)
1. Open your Supabase project dashboard → **SQL Editor**.
2. If initializing a fresh database, paste and run `supabase/migrations/001_init.sql` first.
3. Paste the full contents of `supabase/seed.sql` into a new query tab and click **Run**.

### Option B — Supabase CLI (Local or Linked Project)
```bash
# Local Docker stack (applies migrations/001_init.sql + seed.sql automatically)
supabase db reset

# Or against a direct Postgres connection string via psql
psql "$SUPABASE_DB_URL" -f supabase/migrations/001_init.sql
psql "$SUPABASE_DB_URL" -f supabase/seed.sql
```

### Option C — Exporting a Fresh Snapshot Dump
To dump current non-secret public data from a linked staging/dev database:
```bash
supabase db dump --data-only --schema public -f supabase/data_snapshot.sql
```
*(Never commit `.env` or production user PII dumps.)*

---

## 3. Verifying Row Counts After Seeding

Run this verification query in the **Supabase SQL Editor** or `psql` to confirm all seeded tables match expected minimum row counts:

```sql
SELECT 'profiles'           AS table_name, COUNT(*) AS row_count FROM public.profiles
UNION ALL
SELECT 'courses',                          COUNT(*)              FROM public.courses
UNION ALL
SELECT 'modules',                          COUNT(*)              FROM public.modules
UNION ALL
SELECT 'lessons',                          COUNT(*)              FROM public.lessons
UNION ALL
SELECT 'quizzes',                          COUNT(*)              FROM public.quizzes
UNION ALL
SELECT 'enrollments',                      COUNT(*)              FROM public.enrollments
UNION ALL
SELECT 'lesson_progress',                  COUNT(*)              FROM public.lesson_progress
UNION ALL
SELECT 'approval_inbox',                   COUNT(*)              FROM public.approval_inbox
UNION ALL
SELECT 'tutor_messages',                   COUNT(*)              FROM public.tutor_messages
UNION ALL
SELECT 'notifications',                    COUNT(*)              FROM public.notifications
UNION ALL
SELECT 'moderation_reports',               COUNT(*)              FROM public.moderation_reports
ORDER BY table_name;
```

### Expected Minimum Seed Counts

| Table | Minimum Seeded Rows | Notes |
| :--- | :---: | :--- |
| `approval_inbox` | **4** | `course_builder` (pending), `tutor_escalation` (pending), `engagement` (pending), `genai_studio` (approved) |
| `courses` | **3** | `PKAI2026`, `FIGMA26`, `REELS26` |
| `enrollments` | **4** | Paid PKR enrollments + free `REELS26` enrollment |
| `lesson_progress` | **4** | Completed and mid-playback resume states |
| `lessons` | **8** | Full transcripts, summaries, durations, and MP4 URLs |
| `moderation_reports` | **1** | Resolved sample moderation report |
| `modules` | **6** | 2 ordered modules per course |
| `notifications` | **4** | Unread & read notifications for students and creators |
| `profiles` | **5** | 2 Creators, 2 Students, 1 Admin |
| `quizzes` | **2** | Published MCQ quizzes for `PKAI2026` & `FIGMA26` |
| `tutor_messages` | **2** | 1 high-confidence cited answer + 1 escalated query |
