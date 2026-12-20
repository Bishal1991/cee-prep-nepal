"""
Syncs organized question banks from data/past_papers/master_bank.json:
  1. Separates past-year questions -> data/past_papers/past_year_bank.json
  2. Separates regular/predicted questions -> data/regular_questions/predicted_bank.json & AI-PREDICTED.json
  3. Organizes all questions by Subject -> Topic (chapter) -> Subtopic (concept) -> data/by_topic/
  4. Updates data/past_papers/index.json
  5. Generates idempotent Supabase seed -> supabase/seed_cee_bank_v6_1000.sql

Usage:
    python scripts/export_supabase_seed.py
"""

from collections import Counter, defaultdict
import json
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = REPO_ROOT / "data"
PAST_DIR = DATA_DIR / "past_papers"
REGULAR_DIR = DATA_DIR / "regular_questions"
TOPIC_DIR = DATA_DIR / "by_topic"

MASTER_PATH = PAST_DIR / "master_bank.json"
PAST_ONLY_PATH = PAST_DIR / "past_year_bank.json"
INDEX_PATH = PAST_DIR / "index.json"
REGULAR_BANK_PATH = REGULAR_DIR / "predicted_bank.json"
AI_PRED_PATH = REGULAR_DIR / "AI-PREDICTED.json"
SEED_OUT = REPO_ROOT / "supabase" / "seed_cee_bank_v6_1000.sql"

SUBJECTS = ["Physics", "Chemistry", "Botany", "Zoology", "MAT"]


def sql_str(val: str | None) -> str:
    if val is None:
        return "null::text"
    return "'" + str(val).replace("'", "''") + "'"


def is_past_year(q: dict) -> bool:
    return q.get("source_type") in {"memory_based", "pre_mec"} and q.get("paper_code") is not None


def main() -> None:
    bank = json.loads(MASTER_PATH.read_text(encoding="utf-8"))
    REGULAR_DIR.mkdir(parents=True, exist_ok=True)
    TOPIC_DIR.mkdir(parents=True, exist_ok=True)

    # Remove legacy AI-PREDICTED.json inside by_paper/ if present
    legacy_ai = PAST_DIR / "by_paper" / "AI-PREDICTED.json"
    if legacy_ai.exists():
        legacy_ai.unlink()

    # 1. Separate Past-Year vs Regular/Predicted banks
    past_qs = [q for q in bank if is_past_year(q)]
    regular_qs = [q for q in bank if not is_past_year(q)]

    PAST_ONLY_PATH.write_text(json.dumps(past_qs, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    REGULAR_BANK_PATH.write_text(json.dumps(regular_qs, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # 2. Write data/regular_questions/AI-PREDICTED.json
    ai_sub_counts = {s: sum(1 for q in regular_qs if q["subject"] == s) for s in SUBJECTS}
    ai_style_counts = dict(Counter(q.get("question_style", "conceptual") for q in regular_qs))
    ai_payload = {
        "paper_code": "AI-PREDICTED",
        "title": "AI-Predicted High-Yield Bank (Regular Practice)",
        "exam_board": "AI_PREDICTED",
        "exam_year_bs": None,
        "exam_year_ad": None,
        "question_count": len(regular_qs),
        "subject_breakdown": ai_sub_counts,
        "style_breakdown": ai_style_counts,
        "questions": regular_qs,
    }
    AI_PRED_PATH.write_text(json.dumps(ai_payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # 3. Organize into Subject -> Topic (chapter) -> Subtopic (concept)
    topic_index = {
        "total_questions": len(bank),
        "past_year_questions": len(past_qs),
        "regular_questions": len(regular_qs),
        "subjects": [],
    }

    for sub in SUBJECTS:
        sub_qs = [q for q in bank if q["subject"] == sub]
        by_topic: dict[str, dict[str, list[dict]]] = defaultdict(lambda: defaultdict(list))
        for q in sub_qs:
            by_topic[q["chapter"]][q["concept"]].append(q)

        topics_list = []
        sub_topic_summary = []
        for topic_name in sorted(by_topic.keys()):
            subtopics_list = []
            subtopic_summary = []
            topic_past = 0
            topic_reg = 0
            for subtopic_name in sorted(by_topic[topic_name].keys()):
                items = by_topic[topic_name][subtopic_name]
                py = [x for x in items if is_past_year(x)]
                reg = [x for x in items if not is_past_year(x)]
                topic_past += len(py)
                topic_reg += len(reg)
                cid = items[0].get("concept_id")
                tags = sorted({x.get("subtopic_tag") for x in items if x.get("subtopic_tag")})
                subtopics_list.append({
                    "subtopic": subtopic_name,
                    "concept_id": cid,
                    "total_count": len(items),
                    "past_year_count": len(py),
                    "regular_count": len(reg),
                    "subtopic_tags": tags,
                    "past_year_questions": py,
                    "regular_questions": reg,
                })
                subtopic_summary.append({
                    "subtopic": subtopic_name,
                    "concept_id": cid,
                    "total_count": len(items),
                    "past_year_count": len(py),
                    "regular_count": len(reg),
                })
            topics_list.append({
                "topic": topic_name,
                "total_count": topic_past + topic_reg,
                "past_year_count": topic_past,
                "regular_count": topic_reg,
                "subtopics": subtopics_list,
            })
            sub_topic_summary.append({
                "topic": topic_name,
                "total_count": topic_past + topic_reg,
                "past_year_count": topic_past,
                "regular_count": topic_reg,
                "subtopics": subtopic_summary,
            })

        sub_file = TOPIC_DIR / f"{sub.lower()}.json"
        sub_payload = {
            "subject": sub,
            "total_questions": len(sub_qs),
            "past_year_count": sum(1 for x in sub_qs if is_past_year(x)),
            "regular_count": sum(1 for x in sub_qs if not is_past_year(x)),
            "topics": topics_list,
        }
        sub_file.write_text(json.dumps(sub_payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

        topic_index["subjects"].append({
            "subject": sub,
            "file": f"{sub.lower()}.json",
            "total_questions": sub_payload["total_questions"],
            "past_year_count": sub_payload["past_year_count"],
            "regular_count": sub_payload["regular_count"],
            "topics": sub_topic_summary,
        })

    (TOPIC_DIR / "index.json").write_text(json.dumps(topic_index, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # 4. Sync data/past_papers/index.json
    index_data = json.loads(INDEX_PATH.read_text(encoding="utf-8"))
    index_data["total_questions"] = len(bank)
    index_data["past_year_questions"] = len(past_qs)
    index_data["regular_questions"] = len(regular_qs)
    index_data["subject_totals"] = {s: sum(1 for q in bank if q["subject"] == s) for s in SUBJECTS}
    for entry in index_data["papers"]:
        code = entry["paper_code"]
        if code == "AI-PREDICTED":
            pqs = regular_qs
            entry["file"] = "../regular_questions/AI-PREDICTED.json"
        else:
            pqs = [q for q in past_qs if q.get("paper_code") == code]
            entry["file"] = f"by_paper/{code}.json"
        entry["question_count"] = len(pqs)
        entry["subject_breakdown"] = {s: sum(1 for q in pqs if q["subject"] == s) for s in SUBJECTS}
        entry["style_breakdown"] = dict(Counter(q.get("question_style", "conceptual") for q in pqs))
    INDEX_PATH.write_text(json.dumps(index_data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # 5. Generate idempotent Supabase SQL seed for all questions in master_bank.json
    lines = [
        "-- seed_cee_bank_v6_1000.sql",
        f"-- Auto-generated idempotent sync from data/past_papers/master_bank.json ({len(bank)} MCQs: {len(past_qs)} past-year + {len(regular_qs)} regular/predicted)",
        "-- Safe to run multiple times: inserts only missing questions (matched by stem) and refreshes Layer 1 predictions.",
        "",
        "with all_q(concept_name, stem, options, correct_index, explanation, source_type, exam_board, exam_year_bs, paper_code, difficulty, question_style, subtopic_tag) as (",
        "  values",
    ]

    rows = []
    for q in bank:
        opts_json = json.dumps(q["options"], ensure_ascii=False)
        yr = f"{int(q['exam_year_bs'])}::smallint" if q.get("exam_year_bs") is not None else "null::smallint"
        row = (
            f"  ({sql_str(q['concept'])}, {sql_str(q['stem'])}, {sql_str(opts_json)}, "
            f"{int(q['correct_index'])}, {sql_str(q['explanation'])}, {sql_str(q['source_type'])}, "
            f"{sql_str(q.get('exam_board', 'MEC_CEE'))}, {yr}, {sql_str(q.get('paper_code'))}, "
            f"{int(q.get('difficulty', 1))}, {sql_str(q.get('question_style', 'conceptual'))}, {sql_str(q.get('subtopic_tag'))})"
        )
        rows.append(row)

    lines.append(",\n".join(rows))
    lines.extend([
        ")",
        "insert into public.questions (",
        "  concept_id, stem, options, correct_index, explanation, source_type,",
        "  exam_board, exam_year_bs, paper_id, difficulty, question_style, subtopic_tag, status",
        ")",
        "select",
        "  co.id, aq.stem, aq.options::jsonb, aq.correct_index, aq.explanation, aq.source_type,",
        "  aq.exam_board, aq.exam_year_bs, pp.id, aq.difficulty, aq.question_style, aq.subtopic_tag, 'published'",
        "from all_q aq",
        "join public.concepts co on co.name = aq.concept_name",
        "left join public.past_papers pp on pp.code = aq.paper_code",
        "where not exists (select 1 from public.questions ex where ex.stem = aq.stem);",
        "",
        "-- Create or refresh AI-Predicted 200-MCQ Full Mock Set",
        "insert into public.exam_sets (title, description, set_type, duration_minutes, negative_mark, is_published)",
        "select",
        "  'MECEE-BL 2083 AI-Predicted Full Mock (200 MCQs)',",
        "  'Full 200-MCQ AI-predicted high-yield mock (50 Phy, 50 Chem, 40 Bot, 40 Zoo, 20 MAT) targeting overdue & recurring MEC CEE concepts.',",
        "  'predicted_mock', 180, 0.25, true",
        "where not exists (",
        "  select 1 from public.exam_sets where title = 'MECEE-BL 2083 AI-Predicted Full Mock (200 MCQs)'",
        ");",
        "",
        "delete from public.exam_set_questions",
        "where exam_set_id = (select id from public.exam_sets where title = 'MECEE-BL 2083 AI-Predicted Full Mock (200 MCQs)' limit 1);",
        "",
        "with ranked_pred as (",
        "  select q.id, s.display_order,",
        "    row_number() over (partition by s.name order by q.id) as sub_rn",
        "  from public.questions q",
        "  join public.concepts co on co.id = q.concept_id",
        "  join public.chapters ch on ch.id = co.chapter_id",
        "  join public.subjects s on s.id = ch.subject_id",
        "  where q.status = 'published' and q.source_type = 'predicted'",
        "),",
        "picked as (",
        "  select id, display_order, sub_rn from ranked_pred",
        "  where (display_order = 1 and sub_rn <= 50)",
        "     or (display_order = 2 and sub_rn <= 50)",
        "     or (display_order = 3 and sub_rn <= 40)",
        "     or (display_order = 4 and sub_rn <= 40)",
        "     or (display_order = 5 and sub_rn <= 20)",
        ")",
        "insert into public.exam_set_questions (exam_set_id, question_id, position)",
        "select",
        "  (select id from public.exam_sets where title = 'MECEE-BL 2083 AI-Predicted Full Mock (200 MCQs)' limit 1),",
        "  id,",
        "  row_number() over (order by display_order, sub_rn)",
        "from picked;",
        "",
        "-- Refresh Multi-Signal Pattern Prediction Scores",
        "select public.refresh_concept_predictions();",
        "",
    ])

    SEED_OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"Separated past-year ({len(past_qs)}) & regular ({len(regular_qs)}) banks; built data/by_topic/ & {SEED_OUT.name}")


if __name__ == "__main__":
    main()
