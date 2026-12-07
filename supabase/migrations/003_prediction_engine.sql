-- 003_prediction_engine.sql
-- Layer 1: Deterministic High-Yield Concept Probability & Personal ROI Radar RPCs

-- Recomputes prediction_score, avg_per_year, last_seen_year_bs, and is_overdue
-- Run this via service_role after ingesting new memory-based past papers.
create or replace function public.refresh_concept_predictions()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_latest_year smallint;
  v_total_years numeric;
begin
  select max(exam_year_bs), greatest(count(distinct exam_year_bs), 1)
  into v_latest_year, v_total_years
  from public.questions
  where status = 'published'
    and source_type in ('memory_based', 'pre_mec')
    and exam_year_bs is not null;

  if v_latest_year is null then
    return;
  end if;

  with past_q as (
    select
      q.concept_id,
      ch.subject_id,
      q.exam_year_bs,
      -- Recent 3 cycles carry 2x weight
      case when q.exam_year_bs >= (v_latest_year - 2) then 2.0 else 1.0 end as recency_weight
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
      count(distinct exam_year_bs)::numeric as distinct_years,
      sum(recency_weight)::numeric as recency_sum,
      max(exam_year_bs) as last_seen_year_bs
    from past_q
    group by concept_id, subject_id
  ),
  subject_max as (
    select
      subject_id,
      greatest(max(total_hits), 1) as max_hits,
      greatest(max(recency_sum), 1) as max_recency
    from concept_stats
    group by subject_id
  ),
  scored as (
    select
      cs.concept_id,
      round(cs.total_hits / v_total_years, 2) as avg_per_year,
      cs.last_seen_year_bs,
      (
        (cs.distinct_years / v_total_years) >= 0.5
        and cs.last_seen_year_bs < v_latest_year
      ) as is_overdue,
      round(
        0.45 * (cs.total_hits / sm.max_hits)
        + 0.35 * (cs.recency_sum / sm.max_recency)
        + 0.20 * (
          case
            when (cs.distinct_years / v_total_years) >= 0.5
                 and cs.last_seen_year_bs < v_latest_year
            then 1.0 else 0.0
          end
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

-- Personal ROI Study Radar for the currently authenticated user:
-- ROI = prediction_score * (1 - user_accuracy)
create or replace function public.get_user_roi_radar(p_limit integer default 15)
returns table (
  concept_id bigint,
  concept_name text,
  chapter_name text,
  subject_name text,
  prediction_score numeric,
  is_overdue boolean,
  attempted_count bigint,
  accuracy numeric,
  roi_score numeric
)
language sql
security invoker
set search_path = ''
as $$
  with user_stats as (
    select
      q.concept_id,
      count(*) as attempted_count,
      avg(case when ua.is_correct then 1.0 else 0.0 end) as accuracy
    from public.user_answers ua
    join public.questions q on q.id = ua.question_id
    where ua.user_id = (select auth.uid())
      and ua.selected_index is not null
    group by q.concept_id
  )
  select
    c.id as concept_id,
    c.name as concept_name,
    ch.name as chapter_name,
    s.name as subject_name,
    c.prediction_score,
    c.is_overdue,
    coalesce(us.attempted_count, 0) as attempted_count,
    round(coalesce(us.accuracy, 0), 4) as accuracy,
    round(c.prediction_score * (1.0 - coalesce(us.accuracy, 0)), 4) as roi_score
  from public.concepts c
  join public.chapters ch on ch.id = c.chapter_id
  join public.subjects s on s.id = ch.subject_id
  left join user_stats us on us.concept_id = c.id
  where c.prediction_score > 0
  order by roi_score desc, c.prediction_score desc
  limit p_limit;
$$;
