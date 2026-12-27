# LessonSpool

**LessonSpool — Turn Raw Videos into Paid Courses with AI.**

- **Live Web App:** https://lessonspool-app.vercel.app
- **Live Landing Page:** https://lessonspool.vercel.app
- **Direct Android APK Download (v1.0.0):** https://github.com/arabi-1/creator-course-studio/releases/latest/download/app-release.apk

A cross-platform Web & Android application (**Flutter + Riverpod**), backed by **Supabase (PostgreSQL + `pgvector` + Storage + Edge Functions)**, **Google Gemini 2.5**, a local **Model Context Protocol (MCP) Server**, and a companion **Landing Page**, built for Pakistani creators to turn raw video lessons into structured paid courses using Generative AI and Human-in-the-Loop AI Agents.

---

## Architecture Overview

```text
+-----------------------------------------------------------------------------+
|                 LessonSpool Flutter App (Web & Android)                     |
|  Auth & Role Router (go_router)  |  Riverpod State  |  Chewie Video Player  |
|   • Creator Studio: Courses, Builder, AI Studio, Approval Inbox, Analytics  |
|   • Student Space:  My Learning, PKR Checkout, Player, AI Tutor, Quizzes    |
|   • Admin Console:  Users (Suspend), Courses (Flag/Delete), Reports         |
+---------------------------+---------------------------------+---------------+
                            | PostgREST / Storage / Auth      | functions.invoke()
                            v                                 v
+------------------------------------------+   +------------------------------+
|           Supabase Platform              |   |   Supabase Edge Functions    |
|  • Auth + Row Level Security (13 tables) |<--|  • genai-studio              |
|  • PostgreSQL + pgvector (vector(768))   |   |  • agent-course-builder      |
|  • RPC: match_lesson_chunks()            |   |  • agent-tutor (RAG)         |
|  • Storage Bucket: course-media          |   |  • agent-engagement          |
+---------------------+--------------------+   +--------------+---------------+
                      ^                                       | GEMINI_API_KEY
                      | Service Role (local stdio)            v (Server Secret)
+---------------------+--------------------+   +------------------------------+
|        Local MCP Server (/mcp-server)    |   |      Google Gemini API       |
|  • get_transcript   • save_draft         |   |  • gemini-2.5-flash (JSON)   |
|  • get_progress     • send_reminder      |   |  • text-embedding-004 (768d) |
+------------------------------------------+   +------------------------------+
```

> **Human-in-the-Loop Safety Invariant:** Every AI Studio generation and AI Agent writes drafts to `public.approval_inbox` with `status = 'pending'`. Agents **never** publish lesson summaries/quizzes or send student notifications without Creator approval.

---

## Clean Layered Structure (SCnD)

```text
lib/
├── core/
│   ├── constants/      # EnvConfig (String.fromEnvironment), AppRoutes, SubscriptionPlan quotas
│   ├── errors/         # AppException, AppAuthException, QuotaExceededException, SDK mappers
│   ├── router/         # GoRouter with reactive auth & role guards (/creator, /student, /admin)
│   ├── supabase/       # supabaseClientProvider
│   └── theme/          # Dark charcoal/obsidian + warm amber/coral + violet AI theme
└── features/
    ├── auth/           # domain/ data/ presentation/ (Login, SignUp with role cards, Splash, Suspended)
    ├── courses/        # Course/Module/Lesson CRUD, course-media uploads, PKR checkout, Chewie player
    ├── ai_studio/      # GenAI Studio client & screen (outline, summary, quiz, promo_caption)
    ├── agents/         # Course Builder, RAG AI Tutor chat, Engagement agent, Approval Inbox, Quiz Taker
    ├── dashboard/      # Creator analytics, quota progress bars, simulated PKR upgrades, Notifications
    └── admin/          # 3-tab Admin Moderation Panel (Users, Courses, Reports)

supabase/
├── migrations/001_init.sql   # Idempotent 13-table schema, pgvector HNSW index, RLS, course-media bucket
├── seed.sql                  # Pakistani creator sample course, 2 modules, 3 lessons, quiz & demo accounts
└── functions/                # Deno/TS Edge Functions + _shared (cors, supabaseAdmin, gemini, quota)

mcp-server/                   # Local Node.js/TypeScript MCP server exposing 4 Supabase tools
landing-page/                 # Responsive dark-mode GitHub Pages landing page (index.html, styles.css)
```

---

## Subscription Tiers & Quota Enforcement (Simulated PKR Billing)

| Plan | Monthly Price | Courses | Students | AI Generations / mo | AI Tutor Questions / mo |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Free** | PKR 0 | 1 | 25 | 3 | 50 |
| **Creator** | PKR 1,999 | 5 | 500 | 50 | 1,000 |
| **Pro** | PKR 4,999 | Unlimited | 2,000 | 200 | 5,000 |

---

## Demo Accounts & Sample Course (`supabase/seed.sql`)

All seeded demo accounts use the password **`DemoPass123!`**:

| Role | Name | Email | Plan |
| :--- | :--- | :--- | :--- |
| **Creator** | Zainab Tariq | `zainab@creatorstudio.pk` | Creator |
| **Student** | Hamza Raza | `hamza@student.pk` | Free |
| **Admin** | Bilal Ahmed | `admin@creatorstudio.pk` | Pro |

- **Sample Course:** *Freelancing & AI Workflows in Pakistan* (PKR 2,499)
- **Student Invite Code:** `PKAI2026`

---

## Running Locally

### 1. Flutter Android App

Copy `.env.example` to `.env` (keep only valid `KEY=VALUE` lines and never commit `.env`), or pass `--dart-define` flags directly:

```bash
# Option A: Pass explicit --dart-define values (recommended)
flutter run \
  --dart-define=SUPABASE_URL=https://<your-project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<your-supabase-anon-key>

# Option B: Load from a clean .env file
flutter run --dart-define-from-file=.env

# Build Android APK
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<your-project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<your-supabase-anon-key>
```

### 2. Deploy Supabase Edge Functions

```bash
supabase login
supabase link --project-ref <YOUR_PROJECT_REF>
supabase secrets set GEMINI_API_KEY=<YOUR_GEMINI_API_KEY>

supabase functions deploy genai-studio
supabase functions deploy agent-course-builder
supabase functions deploy agent-tutor
supabase functions deploy agent-engagement
```

### 3. Local MCP Server Demo (`/mcp-server`)

```bash
cd mcp-server
npm install
npm run build

# Export environment variables (PowerShell)
$env:SUPABASE_URL="https://<your-project-ref>.supabase.co"
$env:SUPABASE_SERVICE_ROLE_KEY="<your-service-role-key>"

# Launch interactive MCP Inspector UI to invoke all 4 tools live
npx @modelcontextprotocol/inspector node dist/index.js
```

### 4. Preview the Static Landing Page (`/landing-page`)

Open `landing-page/index.html` directly in any browser or serve locally:

```bash
npx serve landing-page
```

To host on **GitHub Pages**, enable Pages in repository **Settings → Pages** pointing to the `main` branch `/landing-page` folder (or publish via GitHub Actions).

---

## Verification

```bash
flutter analyze
flutter test
cd mcp-server && npm run build
```
