-- 004_past_paper_organization.sql
-- Structured Past-Paper Registry, Board/Year/Style Metadata, Analytical Pattern Views,
-- and Multi-Signal Cross-Board Question Prediction Engine

-- 1. Discrete Past Papers Registry (MEC CEE 2077-2082 BS + Pre-MEC IOM, BPKIHS, MOE, KU)
create table if not exists public.past_papers (
  id bigint generated always as identity primary key,
  code text not null unique,
  title text not null,
  exam_board text not null check (exam_board in ('MEC_CEE', 'IOM', 'BPKIHS', 'MOE', 'KU')),
  exam_year_bs smallint not null check (exam_year_bs between 2050 and 2100),
  exam_year_ad smallint check (exam_year_ad between 1990 and 2050),
  total_marks smallint not null default 200,
  is_memory_based boolean not null default true,
  notes text,
  created_at timestamptz not null default now()
);

create index if not exists idx_past_papers_board_year
  on public.past_papers(exam_board, exam_year_bs desc);

alter table public.past_papers enable row level security;

drop policy if exists "past_papers_read_all" on public.past_papers;
create policy "past_papers_read_all" on public.past_papers
  for select to anon, authenticated
  using (true);

grant select on public.past_papers to anon, authenticated;

-- 2. Extend public.questions with structured past-paper & pattern-prediction metadata
alter table public.questions
  add column if not exists paper_id bigint references public.past_papers(id) on delete set null,
  add column if not exists exam_board text not null default 'MEC_CEE'
    check (exam_board in ('MEC_CEE', 'IOM', 'BPKIHS', 'MOE', 'KU', 'AI_PREDICTED')),
  add column if not exists question_style text not null default 'conceptual'
    check (question_style in (
      'numerical',
      'conceptual',
      'direct_fact',
      'reaction_mechanism',
      'exception_trap',
      'reasoning'
    )),
  add column if not exists subtopic_tag text;

create index if not exists idx_questions_paper_id
  on public.questions(paper_id);

create index if not exists idx_questions_board_year
  on public.questions(exam_board, exam_year_bs);

create index if not exists idx_questions_concept_year
  on public.questions(concept_id, exam_year_bs);

create index if not exists idx_questions_style
  on public.questions(question_style);

-- 3. Analytical View: Per-Paper Coverage & Question-Style Distribution
create or replace view public.v_past_paper_summary
with (security_invoker = true)
as
select
  pp.id as paper_id,
  pp.code,
  pp.title,
  pp.exam_board,
  pp.exam_year_bs,
  pp.exam_year_ad,
  pp.total_marks,
  pp.is_memory_based,
  count(q.id) as harvested_questions,
  count(q.id) filter (where s.name = 'Physics') as physics_count,
  count(q.id) filter (where s.name = 'Chemistry') as chemistry_count,
  count(q.id) filter (where s.name = 'Botany') as botany_count,
  count(q.id) filter (where s.name = 'Zoology') as zoology_count,
  count(q.id) filter (where s.name = 'MAT') as mat_count,
  count(q.id) filter (where q.question_style = 'numerical') as numerical_count,
  count(q.id) filter (where q.question_style = 'conceptual') as conceptual_count,
  count(q.id) filter (where q.question_style = 'direct_fact') as direct_fact_count,
  count(q.id) filter (where q.question_style = 'reaction_mechanism') as reaction_mechanism_count,
  count(q.id) filter (where q.question_style = 'exception_trap') as exception_trap_count,
  count(q.id) filter (where q.question_style = 'reasoning') as reasoning_count
from public.past_papers pp
left join public.questions q
  on q.paper_id = pp.id and q.status = 'published'
left join public.concepts co on co.id = q.concept_id
left join public.chapters ch on ch.id = co.chapter_id
left join public.subjects s on s.id = ch.subject_id
group by pp.id
order by pp.exam_year_bs desc, pp.exam_board, pp.code;

grant select on public.v_past_paper_summary to anon, authenticated;

-- 4. Analytical View: Concept x Year x Board Pattern & Prediction Matrix
create or replace view public.v_concept_year_matrix
with (security_invoker = true)
as
with q_past as (
  select
    q.id,
    q.concept_id,
    q.source_type,
    q.exam_board,
    q.exam_year_bs,
    q.question_style
  from public.questions q
  where q.status = 'published'
),
style_mode as (
  select distinct on (concept_id)
    concept_id,
    question_style as dominant_question_style
  from (
    select concept_id, question_style, count(*) as cnt
    from q_past
    group by concept_id, question_style
  ) sc
  order by concept_id, cnt desc, question_style
)
select
  co.id as concept_id,
  s.name as subject_name,
  ch.name as chapter_name,
  co.name as concept_name,
  count(qp.id) filter (where qp.source_type in ('memory_based', 'pre_mec')) as total_past_hits,
  count(qp.id) filter (where qp.exam_board = 'MEC_CEE') as mec_cee_hits,
  count(qp.id) filter (where qp.exam_board = 'IOM') as iom_hits,
  count(qp.id) filter (where qp.exam_board = 'BPKIHS') as bpkihs_hits,
  count(qp.id) filter (where qp.exam_board = 'MOE') as moe_hits,
  count(qp.id) filter (where qp.exam_board = 'KU') as ku_hits,
  count(qp.id) filter (where qp.source_type = 'predicted') as predicted_bank_count,
  count(distinct qp.exam_year_bs) filter (
    where qp.source_type in ('memory_based', 'pre_mec') and qp.exam_year_bs is not null
  ) as distinct_years_count,
  coalesce(
    array_agg(distinct qp.exam_year_bs order by qp.exam_year_bs) filter (
      where qp.source_type in ('memory_based', 'pre_mec') and qp.exam_year_bs is not null
    ),
    '{}'::smallint[]
  ) as years_appeared_bs,
  coalesce(
    array_agg(distinct qp.exam_board order by qp.exam_board) filter (
      where qp.source_type in ('memory_based', 'pre_mec')
    ),
    '{}'::text[]
  ) as boards_appeared,
  min(qp.exam_year_bs) filter (where qp.source_type in ('memory_based', 'pre_mec')) as first_seen_year_bs,
  max(qp.exam_year_bs) filter (where qp.source_type in ('memory_based', 'pre_mec')) as last_seen_year_bs,
  max(qp.exam_year_bs) filter (where qp.exam_board = 'MEC_CEE') as last_mec_year_bs,
  (
    count(qp.id) filter (where qp.exam_board in ('IOM', 'BPKIHS', 'MOE', 'KU')) > 0
    and (
      count(qp.id) filter (where qp.exam_board = 'MEC_CEE') > 0
      or count(qp.id) filter (where qp.exam_board in ('IOM', 'BPKIHS', 'MOE', 'KU')) >= 2
    )
  ) as cross_board_migration,
  coalesce(sm.dominant_question_style, 'conceptual') as dominant_question_style,
  co.prediction_score,
  co.avg_per_year,
  co.is_overdue
from public.concepts co
join public.chapters ch on ch.id = co.chapter_id
join public.subjects s on s.id = ch.subject_id
left join q_past qp on qp.concept_id = co.id
left join style_mode sm on sm.concept_id = co.id
group by co.id, s.name, s.display_order, ch.name, co.name, sm.dominant_question_style
order by co.prediction_score desc, s.display_order, co.name;

grant select on public.v_concept_year_matrix to anon, authenticated;

-- 5. Upgraded Multi-Signal Pattern Prediction Engine
-- Combines:
--   40% Subject-Normalized Historical Frequency (MEC CEE + Pre-MEC archives)
--   35% Recency-Weighted Momentum (Latest 3 MEC CEE cycles 2.2x, older MEC CEE 1.4x, Pre-MEC 1.0x)
--   15% Cycle Gap / Overdue Boost (Recurring staple skipped in the latest MEC CEE cycle)
--   10% Cross-Board Migration Boost (Asked across multiple boards: IOM/BPKIHS/MOE/KU -> MEC CEE)
create or replace function public.refresh_concept_predictions()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_latest_mec_year smallint;
  v_mec_years numeric;
  v_total_years numeric;
begin
  select
    coalesce(
      max(exam_year_bs) filter (where exam_board = 'MEC_CEE'),
      max(exam_year_bs)
    ),
    greatest(count(distinct exam_year_bs) filter (where exam_board = 'MEC_CEE'), 1),
    greatest(count(distinct exam_year_bs), 1)
  into v_latest_mec_year, v_mec_years, v_total_years
  from public.questions
  where status = 'published'
    and source_type in ('memory_based', 'pre_mec')
    and exam_year_bs is not null;

  if v_latest_mec_year is null then
    return;
  end if;

  with past_q as (
    select
      q.concept_id,
      ch.subject_id,
      q.exam_board,
      q.exam_year_bs,
      case
        when q.exam_board = 'MEC_CEE' and q.exam_year_bs >= (v_latest_mec_year - 2) then 2.2
        when q.exam_board = 'MEC_CEE' then 1.4
        else 1.0
      end as recency_weight
    from public.questions q
    join public.concepts c on c.id = q.concept_id
    join public.chapters ch on ch.id = c.chapter_id
    where q.status = 'published'
      and q.source_type in ('memory_based', 'pre_mec')
      and q.exam_year_bs is not null
  ),
  concept_stats as (
    select
      concept_id,
      subject_id,
      count(*)::numeric as total_hits,
      count(*) filter (where exam_board = 'MEC_CEE')::numeric as mec_hits,
      count(distinct exam_year_bs)::numeric as distinct_years,
      count(distinct exam_year_bs) filter (where exam_board = 'MEC_CEE')::numeric as distinct_mec_years,
      count(distinct exam_board)::numeric as distinct_boards,
      sum(recency_weight)::numeric as recency_sum,
      max(exam_year_bs) as last_seen_year_bs
    from past_q
    group by concept_id, subject_id
  ),
  subject_max as (
    select
      subject_id,
      greatest(max(total_hits), 1) as max_hits,
      greatest(max(recency_sum), 1) as max_recency,
      greatest(max(distinct_boards), 1) as max_boards
    from concept_stats
    group by subject_id
  ),
  scored as (
    select
      cs.concept_id,
      round(cs.total_hits / v_total_years, 2) as avg_per_year,
      cs.last_seen_year_bs,
      (
        (cs.distinct_years >= 2 or (cs.distinct_mec_years / v_mec_years) >= 0.4)
        and cs.last_seen_year_bs < v_latest_mec_year
      ) as is_overdue,
      round(
        least(
          1.0,
          0.40 * (cs.total_hits / sm.max_hits)
          + 0.35 * (cs.recency_sum / sm.max_recency)
          + 0.15 * (
            case
              when (cs.distinct_years >= 2 or (cs.distinct_mec_years / v_mec_years) >= 0.4)
                   and cs.last_seen_year_bs < v_latest_mec_year
              then 1.0 else 0.0
            end
          )
          + 0.10 * (
            case
              when cs.distinct_boards >= 3 then 1.0
              when cs.distinct_boards = 2 then 0.65
              else 0.20
            end
          )
        ),
        4
      ) as prediction_score
    from concept_stats cs
    join subject_max sm on sm.subject_id = cs.subject_id
  )
  update public.concepts c
  set
    prediction_score = coalesce(s.prediction_score, 0),
    avg_per_year = coalesce(s.avg_per_year, 0),
    last_seen_year_bs = s.last_seen_year_bs,
    is_overdue = coalesce(s.is_overdue, false)
  from scored s
  where c.id = s.concept_id;
end;
$$;

revoke execute on function public.refresh_concept_predictions() from public, anon, authenticated;
grant execute on function public.refresh_concept_predictions() to service_role;
