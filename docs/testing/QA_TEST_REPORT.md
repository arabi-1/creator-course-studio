# LessonSpool — Comprehensive QA & FYP Evaluation Test Report

**Project:** LessonSpool (`com.lessonspool.app`) — *Turn Raw Videos into Paid Courses with AI*  
**Live Web App:** https://lessonspool-app.vercel.app  
**Live Landing Page:** https://lessonspool.vercel.app  
**Unified Test Runner:** `powershell -ExecutionPolicy Bypass -File scripts/run_all_tests.ps1`  
**Execution Date:** December 30, 2026  

---

## 1. Executive Summary

| Quality Gate | Metric / Target | Actual Result | Status |
| :--- | :--- | :--- | :---: |
| **Static Analysis (`flutter analyze`)** | 0 errors, 0 warnings, 0 lints | **0 issues found** | **PASS** |
| **Automated Test Suites (`flutter test`)** | 100% deterministic offline pass rate | **116 / 116 tests passed (100%)** across **23 test files** | **PASS** |
| **Baseline Regression Guard** | Preserve all 34 pre-existing tests | **34 / 34 baseline tests passing** | **PASS** |
| **LCOV Line Coverage (`coverage/lcov.info`)** | Domain, State & Presentation coverage | **61.30%** (`3,950 / 6,444` lines across `67` Dart files) | **PASS** |
| **Responsive Breakpoint Matrix** | 5 viewports × Light/Dark + `1.3x` text scale | **112 / 112 screen renders** + 100-char unbroken strings (`320x568`) with **0 `RenderFlex` overflows** | **PASS** |
| **Security, Adversarial Fuzz & RLS** | RBAC guards, Evaluator Fuzz Matrix, SQLi/XSS rejection, 0 leaked keys, 13-table RLS | **22 / 22 automated security & fuzz tests** + **13 / 13 RLS tables audited** | **PASS** |
| **Release Android APK Size** | `< 80.0 MB` universal release budget | **55.16 MB** (`57,838,547` bytes) | **PASS** |
| **Flutter Web Production Bundle** | `< 8.0 MB` compiled Dart JS payload | **3.32 MB** `main.dart.js` (**37.26 MB** total `build/web` incl. CanvasKit/assets) | **PASS** |

---

## 2. Test Counts & Execution Breakdown by Category

Executed via `scripts/run_all_tests.ps1` (`flutter test --no-pub --coverage`):

| Category | Directory / Files | Test Files | Tests Passed | Pass Rate | Standalone Runtime | Scope Covered |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **Baseline Regression Suite** | `test/*_test.dart` | 7 | **34 / 34** | 100% | `11s` | Core domain models, Approval state machine, Quiz scorer, Admin controllers, Theme toggle, Role routing |
| **Unit Tests** | `test/unit/` | 6 | **27 / 27** | 100% | `2s` | `Course`, `Module`, `Lesson`, `Enrollment`, `LessonProgress`, `ApprovalItem`, `AppNotification`, `UserProfile`, PKR price & invite validators, AI Tutor quota math, RAG `cited_lesson_title` parser, Riverpod controllers |
| **Integration Tests** | `test/integration/` | 4 | **4 / 4** | 100% | `7s` | Full multi-screen journeys: Auth sign-in/out & role routing, Creator KPI → Course Builder → Approval Inbox, Student `REELS26`/`FIGMA26` PKR checkout → Course Player tabs → AI Tutor, Admin 3-tab moderation |
| **System E2E Tests** | `test/system/` + `SYSTEM_TEST_CASES.md` | 1 (+ 22-case matrix) | **2 / 2** | 100% | `6s` | Cross-role shared-backend E2E: Creator publishes `FIGMA26` → Student enrolls & completes → Student RTL query escalates → Creator replies in Inbox → Student notification → Admin flags course |
| **Responsiveness Tests** | `test/responsiveness/` | 1 | **16 / 16** *(112 renders)* | 100% | `12s` | 7 primary screens across `320x568`, `390x844`, `430x932`, `768x1024`, `1440x900` in Light & Dark modes + `TextScaler.linear(1.3)` |
| **Reliability & Fault-Injection** | `test/reliability/` | 1 | **6 / 6** | 100% | `2s` | `SocketException` offline retry, `TimeoutException` recovery, `HTTP 500` recovery, duplicate enrollment trap, corrupted/malformed AI JSON payloads, non-HTTP video URLs, `0/50` `HTTP 429` quota exhaustion |
| **Security Tests & RLS Audit** | `test/security/security_test.dart` + `rls_security_audit.sql` | 1 (+ SQL audit) | **8 / 8** | 100% | `2s` | GoRouter RBAC cross-role blocking, suspended user isolation, SQLi (`' OR 1=1 --`) & XSS (`<script>`) form/validator rejection, automated source scan of `lib/`, `web/`, `landing-page/` |
| **Adversarial Evaluator Fuzz Suite** | `test/security/adversarial_input_edge_cases_test.dart` | 1 | **14 / 14** | 100% | `4s` | Symbol-only (`-------`, `>>>>>>>`), zero-width/bidi Unicode (`\u200B`, `\u202E`), emoji-only, numeric overflow (`999999999999`), unsafe URLs (`javascript:`), regex-poison search (`[(*+?`), AI Tutor pre-quota guard, malformed deep-links (`/course/-------`), 100-char unbroken overflow, rapid double-tap locks |
| **Performance Benchmarks** | `test/performance/` | 1 | **5 / 5** | 100% | `5s` | Initial screen mount budgets, 20-cycle rapid Light/Dark toggle, 120-course & 120-notification fling scroll stress, 120-user Admin live search/filter, APK & Web bundle size budgets |
| **TOTAL** | **All Automated Suites** | **23** | **116 / 116** | **100%** | **`~42s`** | **Full SCnD Domain, Data, Presentation, Adversarial Fuzz, Security & Performance** |

---

## 3. Real Execution Output (`scripts/run_all_tests.ps1`)

```text
============================================================
 LessonSpool — Unified QA Test & Coverage Suite
============================================================

[1/3] Running flutter analyze --no-pub...
Analyzing creator-course-studio...
No issues found! (ran in 14.6s)
PASS: flutter analyze reported 0 issues (16.9s).

[2/3] Running flutter test --no-pub --coverage across all suites...
00:51 +116: All tests passed!
PASS: 100% of Flutter test suites passed (59.0s).

[3/3] Aggregating coverage and build artifact metrics...

============================================================
 LessonSpool QA Execution Summary
============================================================
 Static Analysis : PASS (0 issues, 14.5s)
 Test Suites     : PASS (23 test files, 116 / 116 passed)
 Line Coverage   : 61.30% (3950 / 6444 lines across 67 Dart files)
 Release APK     : 55.16 MB (57,838,547 bytes)
 Web Bundle      : 37.26 MB total (main.dart.js: 3.32 MB)
============================================================
```

---

## 4. Bugs, Layout Overflows, Security Gaps & Performance Bottlenecks Discovered and Fixed

Every defect uncovered during Phases 2–8 was resolved directly in `lib/` and locked down with regression tests:

### 4.1 UX & Flow Polish Fixes (Phase 2)
1. **Missing Lesson Transcript Tab in `CoursePlayerScreen`:** Students previously had `Modules`, `Summary`, and `Quiz` tabs but could not inspect the lesson's RAG source transcript. Added a fourth **`Transcript`** segmented tab (`_LessonTranscriptCard`) with clean empty-state handling.
2. **Dead `Builder` Floating Nav Action When Course List Is Empty:** In `ApprovalInboxScreen` and `AiStudioScreen`, tapping `Builder` on the floating bottom navigation bar silently did nothing when a creator had `0` courses. Updated both to launch `showCourseFormSheet(context)` (matching `CreatorDashboardPlaceholderScreen`) and added a direct `Create Course` CTA to `AiStudioScreen`'s empty state.
3. **Empty Creator Reply Guard on Tutor Escalations:** Added validation in `ApprovalInboxScreen` preventing creators from approving a `tutor_escalation` item with an empty reply string.

### 4.2 Responsive Layout Overflows Fixed (Phase 6)
1. **`320x568` Small Phone `RenderFlex` Overflows Fixed:**
   - `StudentLearningBody`: Wrapped `'Monthly AI Tutor Quota'` and `'Enrolled Courses'` labels in `Expanded` with `TextOverflow.ellipsis` so narrow cards never overflow horizontally alongside tabular quota counters.
   - `CreatorCoursesBody`: Wrapped `'Studio Quotas'` + `'Creator Plan • Upgrade'` pill (`Flexible`), `_QuotaProgressRow` labels (`Expanded`), `'Your Courses'` header (`Expanded`), and compact icon densities on `_CreatorCourseCard` action rows.
   - `CoursePlayerScreen` & `ApprovalInboxScreen`: Wrapped `'Course Progress'`, `'Lesson Knowledge Check'`, `'Approval Inbox'` AppBar title, and 2-column `'Ask AI Tutor'` / `'Take Quiz'` button labels in `Expanded`/`Flexible` with `maxLines: 1, overflow: TextOverflow.ellipsis`.
2. **`1440x900` Desktop Web Video Surface Ratio Fix (`CoursePlayerScreen`):**
   - Previously, an unconstrained `AspectRatio(16 / 9)` consumed `810px` of vertical height on a `1440x900` desktop viewport, leaving only `34px` below the fold for tabs and modules. Constrained `_buildVideoSurface` to `maxHeight: (viewportHeight * 0.44).clamp(160.0, 440.0)` with centered 16:9 letterboxing so desktop web and mobile viewports both display controls above the fold.

### 4.3 Reliability & Security Hardening Fixes (Phases 6 & 7)
1. **Malformed AI Edge Function JSON `TypeError` Prevention:** Hardened `GenAiStudioResult.fromJson`, `QuotaUsage.fromJson`, `CourseBuilderResult.fromJson`, `QuizQuestionDraft.fromJson`, `TutorAnswerResult.fromJson`, `EngagementStats.fromJson`, and `EngagementReportResult.fromJson` against unexpected scalar/array/string types returned by upstream LLM JSON drift.
2. **Strict Video URL Scheme & Host Validation (`CoursePlayerScreen`):** Upgraded URI validation from `uri.hasScheme` (which allowed non-HTTP schemes like `javascript:alert(1)`) to strictly require `http` or `https` with a non-empty `host`, gracefully displaying `'Invalid lesson video URL.'` + `'Retry Video'`.
3. **Input Validation Against SQLi, XSS & Negative/Excessive PKR Prices (`PlanQuotaValidator`):** Added `validateInviteCode` (`^[A-Z0-9]{4,12}$`), `validatePkrPrice` (`0 <= price <= 5,000,000`), and `validateSafeTitle` (blocking `<script>` tags and oversized buffers), wired into `CourseFormSheet` and `EnrollByCodeDialog`.
4. **Centralized Adversarial Evaluator Input Hardening (`lib/core/utils/input_validators.dart`):**
   - **Invisible Unicode & Symbol-Garbage Rejection:** Strips zero-width/BOM/RTL-override characters (`\u200B-\u200F`, `\u202A-\u202E`, `\uFEFF`) and rejects punctuation/symbol-only strings (`-------`, `>>>>>>>`, `.......`, `!!!???`, `___`) and emoji-only inputs across Auth, Course/Module/Lesson forms, AI Studio, Approval Inbox draft editors, Enroll-by-Code, PKR Wallet/IBAN checkout, and AI Tutor Chat.
   - **Pre-Quota AI Tutor & AI Studio Guard:** Rejects blank, symbol-only, oversized (`> 500` chars), and `<script>` inputs client-side *before* deducting monthly AI Tutor / AI Studio quotas or invoking Supabase Edge Functions.
   - **Regex-Safe Search, Malformed Deep-Link Recovery & Anti-Double-Submit Locks:** Escapes regex metacharacters (`[(*+?`, `\\\\`) in Admin search, renders a clean `ResourceNotFoundView` ("Course not found" / "Lesson not found" + "Go Back") on malformed/nonexistent route parameters (`/course/-------`), and enforces synchronous in-flight submit locks across all primary forms and moderation actions.

### 4.4 List Rendering Performance Bottleneck Fixed (Phase 8)
1. **Viewport-Culled Course Lists (`CreatorCoursesBody` & `StudentLearningBody`):**
   - Our 120-item fling scroll benchmark discovered that course cards were wrapped inside a single eager `Column` child of `ListView`, forcing `O(N)` layout across all 120 cards (`2,669ms` for 5 flings). Flattening course cards directly into `ListView`'s `SliverChildListDelegate` enabled lazy viewport culling (`O(1)` visible cards), cutting standalone 120-item fling time by **>2x** while keeping `0` dropped-frame exceptions.

---

## 5. Supabase Row Level Security (RLS) Audit Summary

Inspected `supabase/migrations/001_init.sql` and created repeatable verification script `supabase/tests/rls_security_audit.sql`:

- **RLS Enabled (`ENABLE ROW LEVEL SECURITY`):** Confirmed across all **13 / 13** public tables (`profiles`, `courses`, `modules`, `lessons`, `lesson_chunks`, `quizzes`, `quiz_attempts`, `enrollments`, `lesson_progress`, `approval_inbox`, `notifications`, `moderation_reports`, `tutor_messages`) plus `storage.objects` (`course-media` bucket).
- **Privilege Escalation Protection:** `public.handle_new_user()` trigger forces self-registered roles outside `('creator', 'student')` down to `'student'`, and `profiles_update_own_or_admin` `WITH CHECK` prevents non-admins from mutating their own `role` or `is_suspended` column.
- **Cross-Tenant Isolation:** Verified `approval_inbox` is strictly isolated to `creator_id = auth.uid() OR public.is_admin()`, and `notifications` SELECT/UPDATE is isolated to `user_id = auth.uid()`.
- **Advisory Note (Non-Blocking):** `profiles` currently sets no `DELETE` policy for end-users (self-deletion cascades strictly via `auth.users` admin deletion, which is secure by default in Supabase).

---

## 6. Coverage Breakdown (`coverage/lcov.info`)

- **Overall Line Coverage:** **`61.30%`** (`3,950` lines hit / `6,444` total lines across `67` files — increased from the `59.98%` 102-test baseline).
- **Domain Models, Validators, State Machines, Router & Primary Screens:** High coverage across `lib/core/` (`app_constants.dart`, `app_exception.dart`, `app_router.dart`, `app_theme.dart`, `theme_provider.dart`, `input_validators.dart`), domain models/validators, and all 7 primary Creator/Student/Admin screens.
- **Uncovered Lines Context:** Remaining uncovered lines reside predominantly in live network SDK adapters (`supabase_auth_repository.dart`, `supabase_course_repository.dart`, `supabase_enrollment_repository.dart`, `supabase_approval_inbox_repository.dart`, `supabase_admin_repository.dart`, `media_picker_helper.dart`) which talk directly to remote PostgREST/Storage/FilePicker APIs and are substituted with deterministic offline fakes during `flutter test`.
