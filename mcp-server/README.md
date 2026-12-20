# Creator Course Studio — Local MCP Server

A local **Model Context Protocol (MCP)** server built with Node.js, TypeScript, `@modelcontextprotocol/sdk`, and `@supabase/supabase-js` that exposes Creator Course Studio's database workflows to any MCP-compatible AI client (Claude Desktop, Cursor, Antigravity, or MCP Inspector).

## Exposed MCP Tools

| Tool | Inputs | Action |
| :--- | :--- | :--- |
| `get_transcript` | `{ lesson_id }` | Reads lesson title, summary, and transcript from `public.lessons`. |
| `save_draft` | `{ creator_id, course_id, lesson_id?, agent_type, title, payload }` | Inserts an AI draft into `public.approval_inbox` with `status = 'pending'` (Human-in-the-Loop). |
| `get_progress` | `{ course_id, student_id? }` | Summarizes `enrollments` and `lesson_progress` completion percentages. |
| `send_reminder` | `{ user_id, title, body }` | Inserts an in-app notification into `public.notifications`. |

## Quick Setup & Viva Demo

1. **Install dependencies & compile TypeScript:**
   ```bash
   cd mcp-server
   npm install
   npm run build
   ```

2. **Provide Supabase credentials via environment variables** (never commit secrets):
   ```powershell
   $env:SUPABASE_URL="https://your-project-ref.supabase.co"
   $env:SUPABASE_SERVICE_ROLE_KEY="your-service-role-key"
   ```
   *(Or load from a local `.env` file in `mcp-server/.env`, which is ignored by `.gitignore`.)*

3. **Run directly (stdio transport) or test with MCP Inspector:**
   ```bash
   # Start server
   npm start

   # Or inspect and invoke all 4 tools live in a browser UI during your viva:
   npx @modelcontextprotocol/inspector node dist/index.js
   ```

4. **Sample Seeded IDs (from `supabase/seed.sql`):**
   - Creator ID (Zainab Tariq): `11111111-1111-4111-8111-111111111111`
   - Student ID (Hamza Raza): `22222222-2222-4222-8222-222222222222`
   - Course ID (*Freelancing & AI Workflows in Pakistan*): `aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa`
   - Lesson 1 ID: `cccccccc-1111-4ccc-8ccc-cccccccccccc`
