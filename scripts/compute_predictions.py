"""
Multi-Signal Pattern Prediction Engine & Question Bank Validator (Offline Utility)

Usage:
    python scripts/compute_predictions.py [data/past_papers/master_bank_600.json]

Validates schema & clean-Unicode formatting (no raw '$' or '\\' LaTeX escapes),
then computes the 4-signal Layer 1 concept probability score matching
public.refresh_concept_predictions() in 004_past_paper_organization.sql:
    P(c) = 0.40 * FreqNorm
         + 0.35 * RecencyWeighted (latest 3 MEC CEE cycles 2.2x, older MEC CEE 1.4x, Pre-MEC 1.0x)
         + 0.15 * OverdueGapBoost
         + 0.10 * CrossBoardMigrationBoost
"""

from collections import Counter, defaultdict
import json
import sys
from pathlib import Path

DEFAULT_BANK = Path(__file__).resolve().parent.parent / "data" / "past_papers" / "master_bank_600.json"

REQUIRED_FIELDS = {
    "subject",
    "chapter",
    "concept",
    "stem",
    "options",
    "correct_index",
    "explanation",
    "source_type",
}
VALID_SOURCES = {"memory_based", "pre_mec", "predicted"}
VALID_BOARDS = {"MEC_CEE", "IOM", "BPKIHS", "MOE", "KU", "AI_PREDICTED"}
VALID_STYLES = {
    "numerical",
    "conceptual",
    "direct_fact",
    "reaction_mechanism",
    "exception_trap",
    "reasoning",
}


def validate_questions(questions: list[dict]) -> list[str]:
    errors: list[str] = []
    seen_stems: set[str] = set()
    for idx, q in enumerate(questions, start=1):
        missing = REQUIRED_FIELDS - set(q.keys())
        if missing:
            errors.append(f"Row {idx}: missing fields {sorted(missing)}")
            continue
        if q["source_type"] not in VALID_SOURCES:
            errors.append(f"Row {idx}: invalid source_type '{q['source_type']}'")
        if "exam_board" in q and q["exam_board"] not in VALID_BOARDS:
            errors.append(f"Row {idx}: invalid exam_board '{q['exam_board']}'")
        if "question_style" in q and q["question_style"] not in VALID_STYLES:
            errors.append(f"Row {idx}: invalid question_style '{q['question_style']}'")
        if not isinstance(q["options"], list) or len(q["options"]) != 4:
            errors.append(f"Row {idx}: options must be a list of 4 strings")
        if not (0 <= int(q["correct_index"]) <= 3):
            errors.append(f"Row {idx}: correct_index must be 0..3")
        for field_name, val in [("stem", q["stem"]), ("explanation", q["explanation"])] + [
            ("option", o) for o in q.get("options", [])
        ]:
            if "$" in str(val) or "\\" in str(val):
                errors.append(f"Row {idx}: raw LaTeX '$' or '\\\\' found in {field_name}")
        stem_key = q["stem"].strip().lower()
        if stem_key in seen_stems:
            errors.append(f"Row {idx}: duplicate stem '{q['stem'][:60]}'")
        seen_stems.add(stem_key)
    return errors


def compute_layer1_scores(questions: list[dict]) -> list[dict]:
    past = [
        q for q in questions
        if q.get("source_type") in {"memory_based", "pre_mec"} and q.get("exam_year_bs")
    ]
    if not past:
        return []

    all_years = sorted({int(q["exam_year_bs"]) for q in past})
    mec_years = sorted(
        {
            int(q["exam_year_bs"])
            for q in past
            if q.get("exam_board", "MEC_CEE") == "MEC_CEE"
        }
    )
    latest_mec_year = mec_years[-1] if mec_years else all_years[-1]
    mec_year_count = max(len(mec_years), 1)
    total_years = max(len(all_years), 1)

    stats: dict[tuple[str, str, str], dict] = defaultdict(
        lambda: {
            "hits": 0,
            "mec_hits": 0,
            "years": set(),
            "mec_years": set(),
            "boards": set(),
            "styles": Counter(),
            "recency_sum": 0.0,
            "last_seen": 0,
        }
    )

    for q in past:
        key = (q["subject"], q["chapter"], q["concept"])
        yr = int(q["exam_year_bs"])
        board = q.get("exam_board") or ("MEC_CEE" if q["source_type"] == "memory_based" else "IOM")
        style = q.get("question_style", "conceptual")

        if board == "MEC_CEE" and yr >= latest_mec_year - 2:
            weight = 2.2
        elif board == "MEC_CEE":
            weight = 1.4
        else:
            weight = 1.0

        entry = stats[key]
        entry["hits"] += 1
        if board == "MEC_CEE":
            entry["mec_hits"] += 1
            entry["mec_years"].add(yr)
        entry["years"].add(yr)
        entry["boards"].add(board)
        entry["styles"][style] += 1
        entry["recency_sum"] += weight
        entry["last_seen"] = max(entry["last_seen"], yr)

    max_hits_by_subject: dict[str, int] = defaultdict(lambda: 1)
    max_recency_by_subject: dict[str, float] = defaultdict(lambda: 1.0)
    for (subject, _, _), entry in stats.items():
        max_hits_by_subject[subject] = max(max_hits_by_subject[subject], entry["hits"])
        max_recency_by_subject[subject] = max(
            max_recency_by_subject[subject], entry["recency_sum"]
        )

    ranked = []
    for (subject, chapter, concept), entry in stats.items():
        freq_norm = entry["hits"] / max_hits_by_subject[subject]
        recency_norm = entry["recency_sum"] / max_recency_by_subject[subject]
        is_overdue = (
            (len(entry["years"]) >= 2 or (len(entry["mec_years"]) / mec_year_count) >= 0.4)
            and entry["last_seen"] < latest_mec_year
        )
        overdue_boost = 1.0 if is_overdue else 0.0
        n_boards = len(entry["boards"])
        board_boost = 1.0 if n_boards >= 3 else (0.65 if n_boards == 2 else 0.20)
        score = round(
            min(
                1.0,
                0.40 * freq_norm
                + 0.35 * recency_norm
                + 0.15 * overdue_boost
                + 0.10 * board_boost,
            ),
            4,
        )
        dominant_style = entry["styles"].most_common(1)[0][0] if entry["styles"] else "conceptual"
        ranked.append(
            {
                "subject": subject,
                "chapter": chapter,
                "concept": concept,
                "prediction_score": score,
                "total_past_hits": entry["hits"],
                "mec_cee_hits": entry["mec_hits"],
                "pre_mec_hits": entry["hits"] - entry["mec_hits"],
                "avg_per_year": round(entry["hits"] / total_years, 2),
                "last_seen_year_bs": entry["last_seen"],
                "years_appeared_bs": sorted(entry["years"]),
                "boards_appeared": sorted(entry["boards"]),
                "dominant_question_style": dominant_style,
                "is_overdue": is_overdue,
            }
        )

    ranked.sort(key=lambda r: r["prediction_score"], reverse=True)
    return ranked


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    path = Path(sys.argv[1]) if len(sys.argv) >= 2 else DEFAULT_BANK
    if not path.exists():
        print(f"File not found: {path}")
        sys.exit(1)

    questions = json.loads(path.read_text(encoding="utf-8"))
    errors = validate_questions(questions)
    if errors:
        print("Validation errors:")
        for e in errors:
            print(f"  - {e}")
        sys.exit(1)

    ranked = compute_layer1_scores(questions)
    print(f"Validated {len(questions)} clean-Unicode questions. Ranked {len(ranked)} concepts:\n")
    for item in ranked[:25]:
        tag = " [OVERDUE]" if item["is_overdue"] else ""
        boards = ",".join(item["boards_appeared"])
        print(
            f"  {item['prediction_score']:.3f} | {item['subject']:9s} | "
            f"{item['concept']} (hits={item['total_past_hits']}, last={item['last_seen_year_bs']} BS, "
            f"style={item['dominant_question_style']}, boards={boards}){tag}"
        )


if __name__ == "__main__":
    main()
