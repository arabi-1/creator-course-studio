-- ============================================================================
-- LessonSpool — Idempotent Reproducible Seed & Data Dump (supabase/seed.sql)
-- Matches supabase/migrations/001_init.sql schema across:
--   auth.users, profiles, courses, modules, lessons, quizzes, quiz_attempts,
--   enrollments, lesson_progress, approval_inbox, notifications,
--   tutor_messages, moderation_reports
--
-- Demo Accounts (password for all seeded accounts: DemoPass123!)
--   Creator 1: zainab@creatorstudio.pk  (plan: creator)
--   Creator 2: usman@creatorstudio.pk   (plan: pro)
--   Student 1: hamza@student.pk         (plan: free)
--   Student 2: ayesha@student.pk        (plan: free)
--   Admin:     admin@creatorstudio.pk   (plan: pro)
--
-- Sample Invite Codes:
--   PKAI2026 — Freelancing & AI Workflows in Pakistan (PKR 2,499)
--   FIGMA26  — UI/UX & Figma Design Systems for Global Clients (PKR 1,999)
--   REELS26  — Short-Form Video & Reels Monetization in Pakistan (PKR 0 / Free)
-- ============================================================================

-- 1. Demo Auth Users (idempotent insert into auth.users)
INSERT INTO auth.users (
  id,
  instance_id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  confirmation_token,
  recovery_token,
  email_change_token_new,
  email_change,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at
)
VALUES
  (
    '11111111-1111-4111-8111-111111111111',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'zainab@creatorstudio.pk',
    crypt('DemoPass123!', gen_salt('bf')),
    now(),
    '',
    '',
    '',
    '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Zainab Tariq","role":"creator"}'::jsonb,
    now(),
    now()
  ),
  (
    '12121212-1212-4121-8121-121212121212',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'usman@creatorstudio.pk',
    crypt('DemoPass123!', gen_salt('bf')),
    now(),
    '',
    '',
    '',
    '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Usman Ali","role":"creator"}'::jsonb,
    now(),
    now()
  ),
  (
    '22222222-2222-4222-8222-222222222222',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'hamza@student.pk',
    crypt('DemoPass123!', gen_salt('bf')),
    now(),
    '',
    '',
    '',
    '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Hamza Raza","role":"student"}'::jsonb,
    now(),
    now()
  ),
  (
    '23232323-2323-4232-8232-232323232323',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'ayesha@student.pk',
    crypt('DemoPass123!', gen_salt('bf')),
    now(),
    '',
    '',
    '',
    '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Ayesha Siddiqui","role":"student"}'::jsonb,
    now(),
    now()
  ),
  (
    '33333333-3333-4333-8333-333333333333',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'admin@creatorstudio.pk',
    crypt('DemoPass123!', gen_salt('bf')),
    now(),
    '',
    '',
    '',
    '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Bilal Ahmed","role":"student"}'::jsonb,
    now(),
    now()
  )
ON CONFLICT (id) DO NOTHING;

-- 2. Profiles (exact roles, PKR subscription tiers, and quota counters)
INSERT INTO public.profiles (
  id,
  full_name,
  email,
  role,
  plan,
  ai_generations_used,
  tutor_questions_used,
  is_suspended
)
VALUES
  (
    '11111111-1111-4111-8111-111111111111',
    'Zainab Tariq',
    'zainab@creatorstudio.pk',
    'creator',
    'creator',
    6,
    0,
    false
  ),
  (
    '12121212-1212-4121-8121-121212121212',
    'Usman Ali',
    'usman@creatorstudio.pk',
    'creator',
    'pro',
    11,
    0,
    false
  ),
  (
    '22222222-2222-4222-8222-222222222222',
    'Hamza Raza',
    'hamza@student.pk',
    'student',
    'free',
    0,
    4,
    false
  ),
  (
    '23232323-2323-4232-8232-232323232323',
    'Ayesha Siddiqui',
    'ayesha@student.pk',
    'student',
    'free',
    0,
    2,
    false
  ),
  (
    '33333333-3333-4333-8333-333333333333',
    'Bilal Ahmed',
    'admin@creatorstudio.pk',
    'admin',
    'pro',
    0,
    0,
    false
  )
ON CONFLICT (id) DO UPDATE
SET
  full_name = EXCLUDED.full_name,
  email = EXCLUDED.email,
  role = EXCLUDED.role,
  plan = EXCLUDED.plan,
  is_suspended = EXCLUDED.is_suspended;

-- 3. Courses (PKAI2026, FIGMA26, REELS26)
INSERT INTO public.courses (
  id,
  creator_id,
  title,
  description,
  price_pkr,
  invite_code,
  thumbnail_url,
  is_published,
  is_flagged
)
VALUES
  (
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    '11111111-1111-4111-8111-111111111111',
    'Freelancing & AI Workflows in Pakistan',
    'A practical, studio-recorded playbook for Pakistani freelancers and solo agencies to land international USD clients, receive payments smoothly via Payoneer and SadaBiz, and double delivery speed with structured Generative AI workflows.',
    2499,
    'PKAI2026',
    'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80',
    true,
    false
  ),
  (
    'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb',
    '11111111-1111-4111-8111-111111111111',
    'UI/UX & Figma Design Systems for Global Clients',
    'Master component tokens, Auto Layout 5.0, Light/Dark variables, and developer handoff workflows in Figma so you can command USD 1,500+ product design projects from Lahore, Karachi, and Islamabad.',
    1999,
    'FIGMA26',
    'https://images.unsplash.com/photo-1561070791-2526d30994b5?auto=format&fit=crop&w=1200&q=80',
    true,
    false
  ),
  (
    'aaaaaaaa-cccc-4aaa-8aaa-cccccccccccc',
    '12121212-1212-4121-8121-121212121212',
    'Short-Form Video & Reels Monetization in Pakistan',
    'Turn raw smartphone recordings into high-retention Instagram Reels, YouTube Shorts, and TikTok educational series that funnel viewers directly into your paid LessonSpool cohorts.',
    0,
    'REELS26',
    'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?auto=format&fit=crop&w=1200&q=80',
    true,
    false
  )
ON CONFLICT (id) DO UPDATE
SET
  title = EXCLUDED.title,
  description = EXCLUDED.description,
  price_pkr = EXCLUDED.price_pkr,
  invite_code = EXCLUDED.invite_code,
  thumbnail_url = EXCLUDED.thumbnail_url,
  is_published = EXCLUDED.is_published;

-- 4. Modules (6 modules across 3 courses)
INSERT INTO public.modules (id, course_id, title, order_index)
VALUES
  -- PKAI2026 modules
  (
    'bbbbbbbb-1111-4bbb-8bbb-bbbbbbbbbbbb',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'Module 1: High-Value Freelance Positioning from Pakistan',
    1
  ),
  (
    'bbbbbbbb-2222-4bbb-8bbb-bbbbbbbbbbbb',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'Module 2: Automating Client Delivery with Generative AI',
    2
  ),
  -- FIGMA26 modules
  (
    'bbbbbbbb-3333-4bbb-8bbb-bbbbbbbbbbbb',
    'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb',
    'Module 1: Design Tokens, Typography & Auto Layout Mastery',
    1
  ),
  (
    'bbbbbbbb-4444-4bbb-8bbb-bbbbbbbbbbbb',
    'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb',
    'Module 2: Multi-Brand Components & Engineering Handoff',
    2
  ),
  -- REELS26 modules
  (
    'bbbbbbbb-5555-4bbb-8bbb-bbbbbbbbbbbb',
    'aaaaaaaa-cccc-4aaa-8aaa-cccccccccccc',
    'Module 1: 3-Second Hooks & Mobile Lighting on a PKR Budget',
    1
  ),
  (
    'bbbbbbbb-6666-4bbb-8bbb-bbbbbbbbbbbb',
    'aaaaaaaa-cccc-4aaa-8aaa-cccccccccccc',
    'Module 2: Converting Viewers into Paid Course Cohorts',
    2
  )
ON CONFLICT (id) DO UPDATE
SET
  title = EXCLUDED.title,
  order_index = EXCLUDED.order_index;

-- 5. Lessons (8 rich lessons with transcripts, summaries, and sample MP4s)
INSERT INTO public.lessons (
  id,
  module_id,
  title,
  video_url,
  duration_seconds,
  transcript,
  summary,
  is_published,
  order_index
)
VALUES
  -- PKAI2026 lessons
  (
    'cccccccc-1111-4ccc-8ccc-cccccccccccc',
    'bbbbbbbb-1111-4bbb-8bbb-bbbbbbbbbbbb',
    'Crafting a Niche Offer That Beats Race-to-the-Bottom Bidding',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
    420,
    'Assalam-o-Alaikum everyone, welcome to Lesson 1 of Freelancing and AI Workflows in Pakistan. Most beginners on Upwork and Fiverr in Lahore, Karachi, and Islamabad make one costly mistake: they sell generic services like "I will do web development" or "I will write blog posts" for five dollars. International clients do not hire generic generalists at premium rates; they hire specialists who solve a measurable revenue problem. In this lesson, we break down the Niche Offer Formula: Target Industry + Specific Deliverable + Clear Turnaround Time. For example, instead of offering generic WordPress design, position yourself as building high-converting Shopify landing pages for UK skincare brands in 5 business days. We also cover pricing Psychology: always anchor your proposal in value, present three tiers (Starter, Growth, Retainer), and clearly define revision limits so scope creep never eats into your margins.',
    'Learn how to escape low-budget bidding wars on Upwork and Fiverr by packaging a specialized offer using the Target Industry + Deliverable + Turnaround Time formula and tiered value pricing.',
    true,
    1
  ),
  (
    'cccccccc-2222-4ccc-8ccc-cccccccccccc',
    'bbbbbbbb-1111-4bbb-8bbb-bbbbbbbbbbbb',
    'Receiving International USD Payments & Managing PKR Taxes Smartly',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
    510,
    'In Lesson 2, we tackle the operational backbone every Pakistani freelancer needs: getting paid smoothly in USD, GBP, or EUR and staying compliant. First, set up dedicated foreign receiving accounts through Payoneer, Elevate Pay, or your local bank Freelancer Digital Account with Roshan/PRC documentation. Always request Proceeds Realization Certificates (PRCs) for inward remittances tied to IT and IT-enabled services (ITeS) — registering with PSEB as a freelancer can reduce your export income tax rate to 0.25 percent under the IT export regime instead of the standard 1 percent withholding rate. Second, never mix client retainers with personal spending; keep a separate PKR buffer covering three months of expenses and account for FX spread before quoting fixed-price projects. Finally, send clean itemized invoices with milestone schedules: 50 percent upfront before kickoff and 50 percent upon final handoff.',
    'Step-by-step guide to USD/GBP payment rails for Pakistani freelancers, PSEB registration benefits, Proceeds Realization Certificates (PRCs), and milestone invoicing best practices.',
    true,
    2
  ),
  (
    'cccccccc-3333-4ccc-8ccc-cccccccccccc',
    'bbbbbbbb-2222-4bbb-8bbb-bbbbbbbbbbbb',
    'Building Repeatable Client Research & Proposal Pipelines with Gemini',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
    600,
    'Welcome to Module 2! Now that your offer and payment rails are solid, let us multiply your output without sacrificing quality. The biggest mistake freelancers make with AI is copy-pasting raw generic prompts straight into Upwork proposals — clients spot robotic fluff within three seconds. Instead, build a three-step Human-in-the-Loop AI Workflow using Gemini. Step 1: Context Extraction — feed the client brief and public website copy into Gemini with a structured JSON prompt to extract their top three pain points, target audience, and missing quick wins. Step 2: Loom Audit Outline — generate a crisp 90-second video script referencing one specific observation from their business so you immediately prove expertise. Step 3: Human Review & Polish — add your own case study metrics and natural conversational tone before sending. Creators and freelancers using this workflow report cutting proposal prep from 45 minutes to under 10 minutes while doubling interview reply rates.',
    'Use a 3-step Human-in-the-Loop Gemini workflow (Context Extraction, 90-second Loom Audit Outline, and Human Polish) to cut proposal prep time by 75% while boosting client replies.',
    true,
    1
  ),
  -- FIGMA26 lessons
  (
    'cccccccc-4444-4ccc-8ccc-cccccccccccc',
    'bbbbbbbb-3333-4bbb-8bbb-bbbbbbbbbbbb',
    'Semantic Color Variables & Light/Dark Mode Tokens in Figma',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4',
    480,
    'Welcome to UI/UX and Figma Design Systems for Global Clients. International SaaS startups expect clean variable architecture, never hardcoded hex values scattered across frames. Start with two variable collections in Figma: Primitive Palette (such as Slate 900, Teal 800, Coral 500) and Semantic Tokens (surface-primary, surface-card, text-muted, accent-cta). When you bind every frame to semantic tokens, switching an entire 40-screen mobile app between Light Mode and Dark Mode takes one click without breaking WCAG AA contrast ratios (minimum 4.5:1 for normal body text and 3:1 for large headings and UI components). Always test your typography scale using an 8-point baseline grid with Plus Jakarta Sans or Inter.',
    'Structure Figma Variables into Primitive and Semantic collections for instant Light/Dark theming while maintaining WCAG AA 4.5:1 contrast compliance on an 8pt grid.',
    true,
    1
  ),
  (
    'cccccccc-5555-4ccc-8ccc-cccccccccccc',
    'bbbbbbbb-3333-4bbb-8bbb-bbbbbbbbbbbb',
    'Responsive Auto Layout Cards & Minimum Touch Targets',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMeltdowns.mp4',
    540,
    'In Lesson 2 of FIGMA26, we build resilient responsive components using Auto Layout wrapping, min/max width constraints, and fill-container rules. Mobile screens range from compact 320px Android devices up to 430px flagships and 768px tablets. Never fix the pixel width of text containers; set text layers to Fill Container so Urdu/English mixed strings wrap gracefully instead of clipping or overflowing. Keep every interactive button and icon tap target at least 48 by 48 dp on Android and 44 by 44 pt on iOS.',
    'Prevent mobile layout overflows from 320px to 1440px using Auto Layout Fill Container rules, min/max constraints, and 48x48dp accessible touch targets.',
    true,
    2
  ),
  (
    'cccccccc-6666-4ccc-8ccc-cccccccccccc',
    'bbbbbbbb-4444-4bbb-8bbb-bbbbbbbbbbbb',
    'Developer-Ready Specs & Flutter ThemeExtension Handoff',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/SubaruOutbackOnStreetAndDirt.mp4',
    615,
    'Module 2 focuses on shipping designs that Flutter and React engineers love implementing. Document every component state — Default, Hover, Focused, Loading, Empty, and Error — right inside your component matrix. Export spacing, border radii, and semantic color names as JSON tokens that map 1-to-1 to Flutter ThemeExtension fields so engineers never guess padding or disabled opacity.',
    'Deliver complete component state matrices (Default, Loading, Empty, Error) and JSON design tokens mapped directly to Flutter ThemeExtension properties.',
    true,
    1
  ),
  -- REELS26 lessons
  (
    'cccccccc-7777-4ccc-8ccc-cccccccccccc',
    'bbbbbbbb-5555-4bbb-8bbb-bbbbbbbbbbbb',
    'Scripting High-Retention 45-Second Educational Hooks',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/WeAreGoingOnBullrun.mp4',
    390,
    'Assalam-o-Alaikum creators! Welcome to REELS26. Your first three seconds decide whether 70 percent of viewers swipe away or watch till the end. Use the Problem-Proof-Payoff structure in Urdu/Hindi + English (Minglish): open with a specific mistake your audience makes right now, flash a real visual result on screen by second four, and deliver three tight steps without throat-clearing intros. Natural window light at 45 degrees plus a PKR 2,500 lapel mic beats an expensive DSLR with echoey room audio every single time.',
    'Boost short-form watch time using the 3-second Problem-Proof-Payoff Minglish hook formula alongside budget window lighting and crisp lapel audio.',
    true,
    1
  ),
  (
    'cccccccc-8888-4ccc-8ccc-cccccccccccc',
    'bbbbbbbb-6666-4bbb-8bbb-bbbbbbbbbbbb',
    'Funneling Reels Viewers into Paid LessonSpool Cohorts',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',
    450,
    'Views alone do not pay bills in Pakistan where platform ad-revenue payouts on short videos are minimal. Instead, treat Reels as the top of your education funnel: offer a free starter mini-course via a LessonSpool invite code like REELS26, deliver genuine value inside two structured modules, and invite engaged completers into your flagship PKR 1,999 or PKR 2,499 cohort paid directly via SadaPay, JazzCash, or Easypaisa.',
    'Monetize short-form views in Pakistan by pairing a free LessonSpool invite-code mini-course with a flagship PKR paid cohort.',
    true,
    1
  )
ON CONFLICT (id) DO UPDATE
SET
  title = EXCLUDED.title,
  video_url = EXCLUDED.video_url,
  duration_seconds = EXCLUDED.duration_seconds,
  transcript = EXCLUDED.transcript,
  summary = EXCLUDED.summary,
  is_published = EXCLUDED.is_published,
  order_index = EXCLUDED.order_index;

-- 6. Published Quizzes (PKAI2026 Lesson 1 & FIGMA26 Lesson 1)
INSERT INTO public.quizzes (id, lesson_id, questions_json, is_published)
VALUES
  (
    'dddddddd-1111-4ddd-8ddd-dddddddddddd',
    'cccccccc-1111-4ccc-8ccc-cccccccccccc',
    '[
      {
        "question": "What are the three components of the Niche Offer Formula taught in Lesson 1?",
        "options": [
          "Lowest price + Unlimited revisions + 24/7 availability",
          "Target Industry + Specific Deliverable + Clear Turnaround Time",
          "Multiple skills + Long portfolio + Hourly billing",
          "Cold emails + Free samples + Discount coupons"
        ],
        "correct_index": 1,
        "explanation": "A strong niche offer pairs a specific industry with a concrete deliverable and a predictable turnaround time."
      },
      {
        "question": "Why should you present three pricing tiers (Starter, Growth, Retainer) in client proposals?",
        "options": [
          "To confuse clients into picking the cheapest option",
          "To anchor value and let clients self-select based on scope rather than haggling",
          "Because Upwork requires three tiers on every job post",
          "To avoid writing project deliverables"
        ],
        "correct_index": 1,
        "explanation": "Tiered value pricing shifts the conversation from yes/no to which package best fits the client''s goals."
      },
      {
        "question": "What helps prevent scope creep from eroding your freelance profit margins?",
        "options": [
          "Skipping written contracts with repeat clients",
          "Promising unlimited revisions on every package",
          "Clearly defining deliverables and revision limits upfront",
          "Charging strictly in local cash"
        ],
        "correct_index": 2,
        "explanation": "Explicit scope boundaries and revision caps protect your time and profitability."
      }
    ]'::jsonb,
    true
  ),
  (
    'dddddddd-2222-4ddd-8ddd-dddddddddddd',
    'cccccccc-4444-4ccc-8ccc-cccccccccccc',
    '[
      {
        "question": "Which two Figma Variable collections are recommended for scalable Light/Dark theming?",
        "options": [
          "Random Hex and Inline Styles",
          "Primitive Palette and Semantic Tokens",
          "PNG Exports and SVG Icons",
          "Desktop Only and Print CMYK"
        ],
        "correct_index": 1,
        "explanation": "Binding frames to Semantic Tokens backed by a Primitive Palette enables one-click Light/Dark switching."
      },
      {
        "question": "What is the minimum WCAG AA contrast ratio required for normal body text?",
        "options": [
          "1.5 : 1",
          "2.0 : 1",
          "4.5 : 1",
          "10.0 : 1"
        ],
        "correct_index": 2,
        "explanation": "WCAG AA requires at least 4.5:1 contrast for normal body text and 3:1 for large text."
      }
    ]'::jsonb,
    true
  )
ON CONFLICT (id) DO UPDATE
SET
  questions_json = EXCLUDED.questions_json,
  is_published = EXCLUDED.is_published;

-- 7. Enrollments across PKAI2026, FIGMA26, and REELS26
INSERT INTO public.enrollments (id, course_id, student_id, amount_paid_pkr)
VALUES
  (
    'eeeeeeee-1111-4eee-8eee-eeeeeeeeeeee',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    '22222222-2222-4222-8222-222222222222',
    2499
  ),
  (
    'eeeeeeee-2222-4eee-8eee-eeeeeeeeeeee',
    'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb',
    '22222222-2222-4222-8222-222222222222',
    1999
  ),
  (
    'eeeeeeee-3333-4eee-8eee-eeeeeeeeeeee',
    'aaaaaaaa-cccc-4aaa-8aaa-cccccccccccc',
    '23232323-2323-4232-8232-232323232323',
    0
  ),
  (
    'eeeeeeee-4444-4eee-8eee-eeeeeeeeeeee',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    '23232323-2323-4232-8232-232323232323',
    2499
  )
ON CONFLICT (course_id, student_id) DO UPDATE
SET amount_paid_pkr = EXCLUDED.amount_paid_pkr;

-- 8. Lesson Progress Records
INSERT INTO public.lesson_progress (
  id,
  lesson_id,
  student_id,
  last_position_seconds,
  completed
)
VALUES
  (
    'ffffffff-1111-4fff-8fff-ffffffffffff',
    'cccccccc-1111-4ccc-8ccc-cccccccccccc',
    '22222222-2222-4222-8222-222222222222',
    420,
    true
  ),
  (
    'ffffffff-2222-4fff-8fff-ffffffffffff',
    'cccccccc-2222-4ccc-8ccc-cccccccccccc',
    '22222222-2222-4222-8222-222222222222',
    245,
    false
  ),
  (
    'ffffffff-3333-4fff-8fff-ffffffffffff',
    'cccccccc-4444-4ccc-8ccc-cccccccccccc',
    '22222222-2222-4222-8222-222222222222',
    480,
    true
  ),
  (
    'ffffffff-4444-4fff-8fff-ffffffffffff',
    'cccccccc-7777-4ccc-8ccc-cccccccccccc',
    '23232323-2323-4232-8232-232323232323',
    390,
    true
  )
ON CONFLICT (lesson_id, student_id) DO UPDATE
SET
  last_position_seconds = EXCLUDED.last_position_seconds,
  completed = EXCLUDED.completed;

-- 9. Approval Inbox Items (pending + approved Human-in-the-Loop AI drafts)
INSERT INTO public.approval_inbox (
  id,
  creator_id,
  course_id,
  lesson_id,
  agent_type,
  title,
  payload,
  status
)
VALUES
  (
    '99999999-1111-4999-8999-999999999999',
    '11111111-1111-4111-8111-111111111111',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'cccccccc-3333-4ccc-8ccc-cccccccccccc',
    'course_builder',
    'AI Draft: Summary & 3-Question Quiz for Lesson 3',
    '{
      "summary": "Build a repeatable 3-step Human-in-the-Loop Gemini pipeline to extract client pain points, record tailored 90-second Loom audits, and polish proposals in under 10 minutes.",
      "questions": [
        {
          "question": "What is Step 1 of the Human-in-the-Loop proposal workflow?",
          "options": [
            "Sending an automated mass email",
            "Context Extraction from the client brief and website using structured JSON",
            "Copying a generic template directly into Upwork",
            "Offering a 50% discount"
          ],
          "correct_index": 1
        }
      ]
    }'::jsonb,
    'pending'
  ),
  (
    '99999999-2222-4999-8999-999999999999',
    '11111111-1111-4111-8111-111111111111',
    'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb',
    'cccccccc-5555-4ccc-8ccc-cccccccccccc',
    'tutor_escalation',
    'Escalated Tutor Question: Urdu RTL Auto Layout Mirroring',
    '{
      "student_id": "22222222-2222-4222-8222-222222222222",
      "student_name": "Hamza Raza",
      "question": "How do we mirror directional chevrons automatically for Urdu RTL screens in Figma Auto Layout?",
      "ai_draft_answer": "This specific RTL icon-mirroring plugin workflow was not covered in the Lesson 2 transcript. Escalating to Zainab Tariq for an authoritative reply."
    }'::jsonb,
    'pending'
  ),
  (
    '99999999-3333-4999-8999-999999999999',
    '11111111-1111-4111-8111-111111111111',
    'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb',
    'cccccccc-4444-4ccc-8ccc-cccccccccccc',
    'genai_studio',
    'Approved Promo Caption: Launch Cohort for FIGMA26',
    '{
      "mode": "promo_caption",
      "hook": "Stop charging USD 50 for full mobile app UIs!",
      "caption": "Join UI/UX & Figma Design Systems (code: FIGMA26) on LessonSpool and master semantic tokens + Flutter handoff.",
      "hashtags": ["#FigmaPakistan", "#LessonSpool", "#UIUXLahore"]
    }'::jsonb,
    'approved'
  ),
  (
    '99999999-4444-4999-8999-999999999999',
    '12121212-1212-4121-8121-121212121212',
    'aaaaaaaa-cccc-4aaa-8aaa-cccccccccccc',
    NULL,
    'engagement',
    'Engagement Nudge: Cohort Check-In for REELS26',
    '{
      "target_student_ids": ["23232323-2323-4232-8232-232323232323"],
      "reminder_title": "Ready to film your 45-second hook, Ayesha?",
      "reminder_body": "You finished Module 1 of REELS26! Watch Lesson 2 next to set up your free-to-paid cohort funnel."
    }'::jsonb,
    'pending'
  )
ON CONFLICT (id) DO UPDATE
SET
  title = EXCLUDED.title,
  payload = EXCLUDED.payload,
  status = EXCLUDED.status;

-- 10. Tutor Messages (Grounded RAG Q&A history)
INSERT INTO public.tutor_messages (
  id,
  course_id,
  student_id,
  question,
  answer,
  cited_lesson_title,
  escalated
)
VALUES
  (
    '77777777-1111-4777-8777-777777777777',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    '22222222-2222-4222-8222-222222222222',
    'How can Pakistani freelancers reduce their IT export withholding tax to 0.25%?',
    'Register with the Pakistan Software Export Board (PSEB) as an IT/ITeS freelancer and collect Proceeds Realization Certificates (PRCs) from your bank or payment provider for inward USD/GBP remittances.',
    'Receiving International USD Payments & Managing PKR Taxes Smartly',
    false
  ),
  (
    '77777777-2222-4777-8777-777777777777',
    'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb',
    '22222222-2222-4222-8222-222222222222',
    'How do we mirror directional chevrons automatically for Urdu RTL screens in Figma Auto Layout?',
    'I could not find RTL icon-mirroring details in the published FIGMA26 transcripts, so I have escalated your question to your instructor Zainab Tariq.',
    NULL,
    true
  )
ON CONFLICT (id) DO UPDATE
SET
  answer = EXCLUDED.answer,
  cited_lesson_title = EXCLUDED.cited_lesson_title,
  escalated = EXCLUDED.escalated;

-- 11. In-App Notifications (Creator & Student notifications)
INSERT INTO public.notifications (id, user_id, title, body, is_read)
VALUES
  (
    '88888888-1111-4888-8888-888888888888',
    '22222222-2222-4222-8222-222222222222',
    'Welcome to Freelancing & AI Workflows in Pakistan!',
    'Assalam-o-Alaikum Hamza! You have completed Lesson 1. Continue to Lesson 2 to learn USD payment rails and PSEB tax benefits.',
    false
  ),
  (
    '88888888-2222-4888-8888-888888888888',
    '22222222-2222-4222-8222-222222222222',
    'Enrolled in UI/UX & Figma Design Systems (FIGMA26)',
    'Your simulated PKR 1,999 SadaPay enrollment is confirmed. Start Module 1 to set up Semantic Color Variables.',
    true
  ),
  (
    '88888888-3333-4888-8888-888888888888',
    '23232323-2323-4232-8232-232323232323',
    'Welcome to Short-Form Video & Reels Monetization (REELS26)!',
    'Assalam-o-Alaikum Ayesha! Your free cohort seat is active. Watch Lesson 1 on 3-second Minglish hooks.',
    false
  ),
  (
    '88888888-4444-4888-8888-888888888888',
    '11111111-1111-4111-8111-111111111111',
    '2 Pending AI Drafts in Your Approval Inbox',
    'Course Builder and AI Tutor Escalation queued new items across PKAI2026 and FIGMA26 awaiting your review.',
    false
  )
ON CONFLICT (id) DO UPDATE
SET
  title = EXCLUDED.title,
  body = EXCLUDED.body,
  is_read = EXCLUDED.is_read;

-- 12. Moderation Report Sample (for Admin Moderation Panel verification)
INSERT INTO public.moderation_reports (id, reporter_id, course_id, reason, status)
VALUES (
  '66666666-1111-4666-8666-666666666666',
  '23232323-2323-4232-8232-232323232323',
  'aaaaaaaa-cccc-4aaa-8aaa-cccccccccccc',
  'Audio volume dips slightly around 03:15 in Lesson 2 — verified clean educational content.',
  'resolved'
)
ON CONFLICT (id) DO UPDATE
SET
  reason = EXCLUDED.reason,
  status = EXCLUDED.status;
