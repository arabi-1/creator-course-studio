# LessonSpool — Business Model & Unit Economics

**Tagline:** *Turn Raw Videos into Paid Courses with AI — Built for Pakistani Creators.*

---

## 1. Market Problem & Value Proposition

Independent educators, freelancers, design mentors, and technical coaches across Pakistan (Lahore, Karachi, Islamabad, Peshawar, Faisalabad) currently face two broken extremes when monetizing their skills:
1. **Unstructured Free Channels:** Sharing Google Drive folders and WhatsApp broadcast links gives zero video resume tracking, zero piracy/access control, manual quiz grading, and exhausting repetitive Q&A on WhatsApp.
2. **Expensive USD SaaS Platforms:** Global LMS tools (Teachable, Kajabi, Thinkific) charge **USD 39–149/month** (~PKR 11,000–41,500/month) plus international card processing hurdles that price out emerging local creators.

**LessonSpool** bridges this gap with a **PKR-native, AI-assisted mobile & web course studio** where creators upload raw lesson videos, let Human-in-the-Loop AI Agents generate summaries, quizzes, and retention nudges, and enroll students using 8-character invite codes paired with local PKR payment rails.

---

## 2. Revenue Streams

LessonSpool operates a **Hybrid SaaS Subscription + Zero-Commission Direct Creator Payout** model, expanding into optional managed checkout fees in Phase 2 of commercialization.

### Stream A — Tiered PKR SaaS Subscriptions (Primary Revenue)

Enforced in both client domain rules (`SubscriptionPlan` / `PlanQuotaValidator`) and server-side Supabase Edge Functions (`supabase/functions/_shared/quota.ts`):

| Plan Tier | Monthly Price | Published Courses | Active Students | AI Studio / Builder Generations | RAG AI Tutor Questions | Custom Branding |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **Free** | **PKR 0 / mo** | 1 course | Up to 25 | 3 / month | 50 / month | No |
| **Creator** | **PKR 1,999 / mo** | Up to 5 courses | Up to 500 | 50 / month | 1,000 / month | No |
| **Pro** | **PKR 4,999 / mo** | Unlimited | Up to 2,000 | 200 / month | 5,000 / month | Yes |

### Stream B — Student Course Sales & Direct PKR Wallet Monetization

- **Course Pricing Flexibility:** Creators price cohorts freely in **PKR** (e.g., `PKR 0` lead-magnet mini-courses like `REELS26`, `PKR 1,999` skill intensives like `FIGMA26`, or `PKR 2,499–15,000` flagship bootcamps like `PKAI2026`).
- **Local PKR Checkout Rails:** Supports simulated and direct domestic wallet rails familiar to Pakistani learners—**JazzCash**, **Easypaisa**, **SadaPay / NayaPay**, and **RAAST IBFT**—eliminating USD FX conversion fees and credit-card rejection rates.
- **0% Platform Commission on Creator & Pro Tiers:** Creators on paid SaaS plans keep **100% of their course tuition** via direct wallet transfers, creating a compelling financial advantage over 5%–10% transaction-fee competitors.

---

## 3. AI & Infrastructure Unit Economics

LessonSpool uses **Google Gemini 2.5 Flash** (`gemini-2.5-flash`) for structured JSON drafting and **`text-embedding-004`** (768-dimension vectors stored in Supabase `pgvector`) for grounded RAG tutoring.

### Monthly Variable Cost per Active Paid Tier (at 100% Quota Utilization)

| Tier | Monthly Price (PKR) | Approx. USD Equiv. | Max AI Gen Cost (`gemini-2.5-flash`) | Max RAG Tutor + Embedding Cost | Storage & DB Marginal Share | Est. Gross Margin |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Free** | PKR 0 | ~$0.00 | < $0.01 (3 calls) | < $0.03 (50 RAG turns) | ~$0.05 | Customer Acquisition Lead |
| **Creator** | PKR 1,999 | ~$7.15 | ~$0.08 (50 calls) | ~$0.45 (1,000 RAG turns) | ~$0.60 | **~84% Gross Margin** |
| **Pro** | PKR 4,999 | ~$17.85 | ~$0.32 (200 calls) | ~$2.25 (5,000 RAG turns) | ~$1.50 | **~77% Gross Margin** |

### Why Unit Economics Stay Healthy
1. **Strict Server-Side Quota Caps (`HTTP 429`):** Every Edge Function increments `profiles.ai_generations_used` or `profiles.tutor_questions_used` atomically before invoking Gemini, preventing runaway API spend.
2. **Embed-Once, Query-Many RAG Architecture:** Lesson transcripts are chunked (~500 characters) and embedded **once** by `agent-course-builder`. Student questions embed only a short query string and retrieve the top-5 chunks via an indexed `pgvector` HNSW cosine search (`match_lesson_chunks`), keeping token context compact (< 1,500 input tokens/turn).
3. **Human-in-the-Loop Quality Gate:** `approval_inbox` prevents low-quality automated spam notifications, protecting platform sender reputation and learner retention.

---

## 4. Commercialization & Monetization Roadmap

| Horizon | Milestone | Monetization Mechanism |
| :--- | :--- | :--- |
| **Stage 1 (Current MVP / FYP)** | Simulated PKR wallet checkout + Invite-code cohorts + SaaS quota tiers | Free → Creator (PKR 1,999) → Pro (PKR 4,999) subscription upgrades |
| **Stage 2 (6 Months)** | Live PayFast / Safepay / JazzCash Merchant API escrow integration | **3.5% managed checkout convenience fee** on Free tier; **0% platform fee** on Creator & Pro tiers |
| **Stage 3 (12 Months)** | AI Top-Up Packs & Custom Domain White-Labeling | One-click **PKR 499 add-on packs** (+1,000 Tutor questions or +50 AI Studio generations) |
| **Stage 4 (18+ Months)** | B2B Training Academies & Coaching Institutes | **Academy Enterprise Plan (PKR 14,999/mo)** with multi-instructor seats, cohort analytics exports, and WhatsApp Business notification webhooks |
