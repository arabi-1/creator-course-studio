-- ============================================================================
-- Creator Course Studio — Realistic Pakistani Creator Sample Data (Idempotent)
-- Demo Accounts (password for all three: DemoPass123!)
--   Creator: zainab@creatorstudio.pk  (plan: creator)
--   Student: hamza@student.pk         (plan: free)
--   Admin:   admin@creatorstudio.pk   (plan: pro)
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

-- 2. Ensure Profiles exist with exact roles & plans
INSERT INTO public.profiles (id, full_name, email, role, plan, ai_generations_used, tutor_questions_used)
VALUES
  (
    '11111111-1111-4111-8111-111111111111',
    'Zainab Tariq',
    'zainab@creatorstudio.pk',
    'creator',
    'creator',
    4,
    0
  ),
  (
    '22222222-2222-4222-8222-222222222222',
    'Hamza Raza',
    'hamza@student.pk',
    'student',
    'free',
    0,
    3
  ),
  (
    '33333333-3333-4333-8333-333333333333',
    'Bilal Ahmed',
    'admin@creatorstudio.pk',
    'admin',
    'pro',
    0,
    0
  )
ON CONFLICT (id) DO UPDATE
SET
  full_name = EXCLUDED.full_name,
  role = EXCLUDED.role,
  plan = EXCLUDED.plan;

-- 3. Sample Course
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
VALUES (
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  '11111111-1111-4111-8111-111111111111',
  'Freelancing & AI Workflows in Pakistan',
  'A practical, studio-recorded playbook for Pakistani freelancers and solo agencies to land international USD clients, receive payments smoothly via Payoneer and SadaBiz, and double delivery speed with structured Generative AI workflows.',
  2499,
  'PKAI2026',
  'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80',
  true,
  false
)
ON CONFLICT (id) DO NOTHING;

-- 4. Sample Modules (2 modules)
INSERT INTO public.modules (id, course_id, title, order_index)
VALUES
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
  )
ON CONFLICT (id) DO NOTHING;

-- 5. Sample Lessons (3 lessons with public MP4 demo URLs & rich transcripts)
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
  )
ON CONFLICT (id) DO NOTHING;

-- 6. Sample Published Quiz (for Lesson 1)
INSERT INTO public.quizzes (id, lesson_id, questions_json, is_published)
VALUES (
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
)
ON CONFLICT (id) DO NOTHING;

-- 7. Sample Enrollment & Lesson Progress for Demo Student (Hamza Raza)
INSERT INTO public.enrollments (id, course_id, student_id, amount_paid_pkr)
VALUES (
  'eeeeeeee-1111-4eee-8eee-eeeeeeeeeeee',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  '22222222-2222-4222-8222-222222222222',
  2499
)
ON CONFLICT (course_id, student_id) DO NOTHING;

INSERT INTO public.lesson_progress (id, lesson_id, student_id, last_position_seconds, completed)
VALUES (
  'ffffffff-1111-4fff-8fff-ffffffffffff',
  'cccccccc-1111-4ccc-8ccc-cccccccccccc',
  '22222222-2222-4222-8222-222222222222',
  420,
  true
)
ON CONFLICT (lesson_id, student_id) DO NOTHING;

-- 8. Sample Pending Approval Inbox Item (Human-in-the-Loop demo)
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
VALUES (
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
)
ON CONFLICT (id) DO NOTHING;

-- 9. Sample Welcome Notification for Demo Student
INSERT INTO public.notifications (id, user_id, title, body, is_read)
VALUES (
  '88888888-1111-4888-8888-888888888888',
  '22222222-2222-4222-8222-222222222222',
  'Welcome to Freelancing & AI Workflows in Pakistan!',
  'Assalam-o-Alaikum Hamza! You have completed Lesson 1. Continue to Lesson 2 to learn USD payment rails and PSEB tax benefits.',
  false
)
ON CONFLICT (id) DO NOTHING;
