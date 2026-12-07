"""
Layer 1 Prediction Engine & Question Bank Validator (Offline Utility)

Usage:
    python scripts/compute_predictions.py scripts/sample_bank.json

Reads a JSON array of tagged memory-based / pre-MEC questions, validates schema
completeness, computes Layer 1 concept probability scores:
    P(c) = 0.45 * FreqNorm + 0.35 * RecencyWeighted + 0.20 * OverdueBoost
and prints the ranked high-yield concepts per subject.
"""

from collections import defaultdict
import json
import sys
from pathlib import Path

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


def validate_questions(questions: list[dict]) -> list[str]:
    errors: list[str] = []
    for idx, q in enumerate(questions, start=1):
        missing = REQUIRED_FIELDS - set(q.keys())
        if missing:
            errors.append(f"Row {idx}: missing fields {sorted(missing)}")
            continue
        if q["source_type"] not in VALID_SOURCES:
            errors.append(f"Row {idx}: invalid source_type '{q['source_type']}'")
        if not isinstance(q["options"], list) or len(q["options"]) != 4:
            errors.append(f"Row {idx}: options must be a list of 4 strings")
        if not (0 <= int(q["correct_index"]) <= 3):
            errors.append(f"Row {idx}: correct_index must be 0..3")
    return errors


def compute_layer1_scores(questions: list[dict]) -> list[dict]:
    past = [
        q for q in questions
        if q.get("source_type") in {"memory_based", "pre_mec"} and q.get("exam_year_bs")
    ]
    if not past:
        return []

    years = sorted({int(q["exam_year_bs"]) for q in past})
    latest_year = years[-1]
    total_years = max(len(years), 1)

    stats: dict[tuple[str, str, str], dict] = defaultdict(
        lambda: {"hits": 0, "years": set(), "recency_sum": 0.0, "last_seen": 0}
    )

    for q in past:
        key = (q["subject"], q["chapter"], q["concept"])
        yr = int(q["exam_year_bs"])
        weight = 2.0 if yr >= latest_year - 2 else 1.0
        entry = stats[key]
        entry["hits"] += 1
        entry["years"].add(yr)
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
            (len(entry["years"]) / total_years) >= 0.5
            and entry["last_seen"] < latest_year
        )
        overdue_boost = 1.0 if is_overdue else 0.0
        score = round(0.45 * freq_norm + 0.35 * recency_norm + 0.20 * overdue_boost, 4)
        ranked.append(
            {
                "subject": subject,
                "chapter": chapter,
                "concept": concept,
                "prediction_score": score,
                "avg_per_year": round(entry["hits"] / total_years, 2),
                "last_seen_year_bs": entry["last_seen"],
                "is_overdue": is_overdue,
            }
        )

    ranked.sort(key=lambda r: r["prediction_score"], reverse=True)
    return ranked


def main() -> None:
    if len(sys.argv) < 2:
        print("Usage: python scripts/compute_predictions.py <questions.json>")
        sys.exit(1)

    path = Path(sys.argv[1])
    questions = json.loads(path.read_text(encoding="utf-8"))
    errors = validate_questions(questions)
    if errors:
        print("Validation errors:")
        for e in errors:
            print(f"  - {e}")
        sys.exit(1)

    ranked = compute_layer1_scores(questions)
    print(f"Validated {len(questions)} questions. Ranked {len(ranked)} concepts:\n")
    for item in ranked:
        tag = " [OVERDUE]" if item["is_overdue"] else ""
        print(
            f"  {item['prediction_score']:.2f} | {item['subject']:9s} | "
            f"{item['concept']} (avg {item['avg_per_year']}/yr, last {item['last_seen_year_bs']} BS){tag}"
        )


if __name__ == "__main__":
    main()
