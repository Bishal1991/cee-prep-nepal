-- 002_rls_policies.sql
-- Row-Level Security (RLS) policies for all public tables.
-- Uses (select auth.uid()) so Postgres evaluates auth.uid() once per query.

alter table public.subjects enable row level security;
alter table public.chapters enable row level security;
alter table public.concepts enable row level security;
alter table public.questions enable row level security;
alter table public.exam_sets enable row level security;
alter table public.exam_set_questions enable row level security;
alter table public.user_attempts enable row level security;
alter table public.user_answers enable row level security;
alter table public.question_flags enable row level security;

-- Public Read-Only Content (anonymous + authenticated users can browse)
create policy "subjects_read_all"
  on public.subjects for select
  to anon, authenticated
  using (true);

create policy "chapters_read_all"
  on public.chapters for select
  to anon, authenticated
  using (true);

create policy "concepts_read_all"
  on public.concepts for select
  to anon, authenticated
  using (true);

create policy "questions_read_published"
  on public.questions for select
  to anon, authenticated
  using (status = 'published');

create policy "exam_sets_read_published"
  on public.exam_sets for select
  to anon, authenticated
  using (is_published = true);

create policy "exam_set_questions_read_published"
  on public.exam_set_questions for select
  to anon, authenticated
  using (
    exists (
      select 1 from public.exam_sets es
      where es.id = exam_set_id and es.is_published = true
    )
  );

-- User-Owned Attempts
create policy "attempts_select_own"
  on public.user_attempts for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "attempts_insert_own"
  on public.user_attempts for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "attempts_update_own"
  on public.user_attempts for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- User-Owned Answers
create policy "answers_select_own"
  on public.user_answers for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "answers_insert_own"
  on public.user_answers for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "answers_update_own"
  on public.user_answers for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Community Flags (users can submit and view their own reports)
create policy "flags_select_own"
  on public.question_flags for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "flags_insert_own"
  on public.question_flags for insert
  to authenticated
  with check ((select auth.uid()) = user_id);
