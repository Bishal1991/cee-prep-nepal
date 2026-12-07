-- 001_initial_schema.sql
-- Nepal MEC CEE Prep Platform — Core Database Schema

-- 1. Syllabus Taxonomy
create table if not exists public.subjects (
  id bigint generated always as identity primary key,
  name text not null unique,          -- Physics, Chemistry, Botany, Zoology, MAT
  mec_quota integer not null check (mec_quota > 0),
  display_order smallint not null
);

create table if not exists public.chapters (
  id bigint generated always as identity primary key,
  subject_id bigint not null references public.subjects(id) on delete cascade,
  name text not null,
  unique (subject_id, name)
);

create table if not exists public.concepts (
  id bigint generated always as identity primary key,
  chapter_id bigint not null references public.chapters(id) on delete cascade,
  name text not null,
  prediction_score numeric(5,4) not null default 0,
  avg_per_year numeric(4,2) not null default 0,
  last_seen_year_bs smallint,
  is_overdue boolean not null default false,
  unique (chapter_id, name)
);

-- 2. Question Bank
create table if not exists public.questions (
  id bigint generated always as identity primary key,
  concept_id bigint not null references public.concepts(id),
  stem text not null,                 -- Markdown + LaTeX ($...$)
  image_url text,                     -- Supabase Storage path for diagrams / MAT figures
  options jsonb not null check (jsonb_typeof(options) = 'array' and jsonb_array_length(options) = 4),
  correct_index smallint not null check (correct_index between 0 and 3),
  explanation text not null,
  source_type text not null check (source_type in ('memory_based', 'pre_mec', 'predicted')),
  exam_year_bs smallint,              -- e.g. 2081 (null for predicted)
  difficulty smallint not null default 2 check (difficulty between 1 and 3),
  status text not null default 'draft' check (status in ('draft', 'published')),
  created_at timestamptz not null default now()
);

-- 3. Exam Sets (Past Papers, Predicted Mocks, High-Yield Drills)
create table if not exists public.exam_sets (
  id bigint generated always as identity primary key,
  title text not null,
  description text,
  set_type text not null check (set_type in ('past_paper', 'predicted_mock', 'high_yield_drill')),
  duration_minutes integer not null default 180 check (duration_minutes > 0),
  negative_mark numeric(3,2) not null default 0.25 check (negative_mark >= 0),
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.exam_set_questions (
  exam_set_id bigint not null references public.exam_sets(id) on delete cascade,
  question_id bigint not null references public.questions(id) on delete cascade,
  position smallint not null check (position > 0),
  primary key (exam_set_id, question_id),
  unique (exam_set_id, position)
);

-- 4. User Attempts & Answers (Feeds Personal ROI Study Radar)
create table if not exists public.user_attempts (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  exam_set_id bigint not null references public.exam_sets(id),
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  score numeric(6,2),
  correct_count smallint not null default 0,
  wrong_count smallint not null default 0,
  skipped_count smallint not null default 0
);

create table if not exists public.user_answers (
  id bigint generated always as identity primary key,
  attempt_id bigint not null references public.user_attempts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  question_id bigint not null references public.questions(id),
  selected_index smallint check (selected_index between 0 and 3),
  is_correct boolean,
  time_spent_sec integer not null default 0 check (time_spent_sec >= 0),
  unique (attempt_id, question_id)
);

-- 5. Community Error Flagging
create table if not exists public.question_flags (
  id bigint generated always as identity primary key,
  question_id bigint not null references public.questions(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  reason text not null check (reason in ('wrong_key', 'typo', 'unclear_diagram', 'out_of_syllabus')),
  note text,
  status text not null default 'open' check (status in ('open', 'resolved', 'dismissed')),
  created_at timestamptz not null default now()
);

-- Key Indexes (Foreign Keys + Hot Queries)
create index if not exists idx_chapters_subject on public.chapters(subject_id);
create index if not exists idx_concepts_chapter on public.concepts(chapter_id);
create index if not exists idx_concepts_pred_score on public.concepts(prediction_score desc);
create index if not exists idx_questions_concept_published on public.questions(concept_id) where status = 'published';
create index if not exists idx_questions_source_year on public.questions(source_type, exam_year_bs);
create index if not exists idx_exam_set_questions_qid on public.exam_set_questions(question_id);
create index if not exists idx_attempts_user on public.user_attempts(user_id, started_at desc);
create index if not exists idx_attempts_exam_set on public.user_attempts(exam_set_id);
create index if not exists idx_answers_user_question on public.user_answers(user_id, question_id);
create index if not exists idx_answers_attempt on public.user_answers(attempt_id);
create index if not exists idx_flags_open on public.question_flags(status, created_at desc) where status = 'open';
create index if not exists idx_flags_question on public.question_flags(question_id);
