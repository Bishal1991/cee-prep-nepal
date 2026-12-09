"""
Nepal Medical Entrance (MEC CEE + IOM / BPKIHS / MOE / KU) Historical Pattern Analyzer
& Next-Exam Question Predictor (CEE 2083 BS Forecast)

Usage:
    python scripts/analyze_patterns.py

Reads data/past_papers/master_bank_600.json and writes:
  - data/past_papers/pattern_analysis_report.json
  - data/past_papers/README.md
while printing an actionable pattern summary per subject.
"""

from collections import Counter, defaultdict
import json
import sys
from pathlib import Path

from compute_predictions import compute_layer1_scores, validate_questions

REPO_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = REPO_ROOT / "data" / "past_papers"
MASTER_PATH = DATA_DIR / "master_bank_600.json"
SUBJECTS = ["Physics", "Chemistry", "Botany", "Zoology", "MAT"]


def analyze() -> dict:
    questions = json.loads(MASTER_PATH.read_text(encoding="utf-8"))
    errors = validate_questions(questions)
    if errors:
        raise ValueError(f"Master bank failed validation: {errors[:5]}")

    ranked = compute_layer1_scores(questions)

    # 1. Board x Year volume matrix
    by_board_year = Counter(
        (q.get("exam_board", "MEC_CEE"), q.get("exam_year_bs"))
        for q in questions
        if q.get("exam_year_bs") is not None
    )

    # 2. Subject x Question Style breakdown
    style_by_subject: dict[str, dict[str, int]] = {}
    for sub in SUBJECTS:
        sub_qs = [q for q in questions if q["subject"] == sub]
        c = Counter(q.get("question_style", "conceptual") for q in sub_qs)
        style_by_subject[sub] = dict(sorted(c.items(), key=lambda x: -x[1]))

    # 3. Overdue high-yield concepts (skipped in 2082 BS despite multi-year recurrence)
    overdue_targets = [r for r in ranked if r["is_overdue"]][:20]

    # 4. Cross-Board Migration Candidates (high Pre-MEC heritage + multi-board presence)
    cross_board_staples = [
        r for r in ranked
        if r["pre_mec_hits"] >= 2 and len(r["boards_appeared"]) >= 3
    ][:20]

    # 5. Top 5 predicted concepts per subject for upcoming MEC CEE 2083 BS
    top_by_subject: dict[str, list[dict]] = {}
    for sub in SUBJECTS:
        top_by_subject[sub] = [r for r in ranked if r["subject"] == sub][:6]

    report = {
        "dataset_summary": {
            "total_questions": len(questions),
            "dated_past_questions": sum(1 for q in questions if q.get("exam_year_bs") is not None),
            "ai_predicted_questions": sum(1 for q in questions if q.get("source_type") == "predicted"),
            "distinct_concepts": len(ranked),
            "year_span_bs": "2073-2082 BS (2016-2025 AD)",
            "boards_covered": ["MEC_CEE", "IOM", "BPKIHS", "MOE", "KU"],
        },
        "board_year_counts": [
            {"exam_board": b, "exam_year_bs": y, "count": cnt}
            for (b, y), cnt in sorted(by_board_year.items(), key=lambda x: (-x[0][1], x[0][0]))
        ],
        "question_style_by_subject": style_by_subject,
        "overdue_2083_prime_targets": overdue_targets,
        "cross_board_migration_staples": cross_board_staples,
        "top_predictions_by_subject": top_by_subject,
        "all_ranked_concepts": ranked,
    }

    (DATA_DIR / "pattern_analysis_report.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    write_readme(report)
    return report


def write_readme(report: dict) -> None:
    lines = [
        "# Organized Nepal Medical Entrance Past Papers (`2073–2082 BS`)",
        "",
        "Structured, clean-Unicode past-paper dataset and multi-signal pattern prediction matrix for Nepal's **Medical Education Commission Common Entrance Examination (MECEE-BL / CEE)** and historical **IOM, BPKIHS, MOE, and KU** medical entrance examinations.",
        "",
        "## Dataset Structure",
        "",
        "- `master_bank_600.json` — Complete 600-MCQ bank (`150 Physics, 150 Chemistry, 120 Botany, 120 Zoology, 60 MAT`) with full taxonomy and pattern metadata.",
        "- `index.json` — Registry of all 15 dated past papers (`2073–2082 BS`) plus `AI-PREDICTED` with subject and question-style counts.",
        "- `by_paper/<PAPER_CODE>.json` — Individual organized past papers (`MEC-CEE-2082.json` .. `MEC-CEE-2077.json`, `IOM-2076.json` .. `IOM-2073.json`, `BPKIHS-2075.json`, `BPKIHS-2074.json`, `MOE-2075.json`, `MOE-2074.json`, `KU-2075.json`).",
        "- `pattern_analysis_report.json` — Machine-readable output of `python scripts/analyze_patterns.py` (concept × year × board matrices, overdue gap targets, cross-board migration staples, and dominant question styles).",
        "",
        "## Per-Paper Breakdown",
        "",
        "| Paper Code | Board | Year (BS) | Harvested MCQs |",
        "| :--- | :--- | :---: | :---: |",
    ]
    for item in report["board_year_counts"]:
        code = f"{item['exam_board'].replace('_', '-')}-{item['exam_year_bs']}"
        lines.append(f"| `{code}` | `{item['exam_board']}` | {item['exam_year_bs']} BS | {item['count']} |")

    lines += [
        "",
        "## Top Predicted High-Yield Concepts per Subject (Next CEE Forecast)",
        "",
        "| Subject | Concept | Score | Hits | Last Seen | Dominant Style | Overdue? |",
        "| :--- | :--- | :---: | :---: | :---: | :--- | :---: |",
    ]
    for sub in SUBJECTS:
        for c in report["top_predictions_by_subject"][sub][:3]:
            ov = "Yes" if c["is_overdue"] else "No"
            lines.append(
                f"| **{sub}** | {c['concept']} | `{c['prediction_score']:.3f}` | "
                f"{c['total_past_hits']} | {c['last_seen_year_bs']} BS | `{c['dominant_question_style']}` | {ov} |"
            )

    lines += [
        "",
        "## Running Pattern Analysis & Prediction Locally",
        "",
        "```bash",
        "python scripts/compute_predictions.py",
        "python scripts/analyze_patterns.py",
        "```",
        "",
    ]
    (DATA_DIR / "README.md").write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    report = analyze()
    ds = report["dataset_summary"]
    print(
        f"=== Nepal CEE Pattern Analysis ({ds['total_questions']} MCQs | "
        f"{ds['dated_past_questions']} Dated Past Questions | {ds['year_span_bs']}) ===\n"
    )
    print("1. Question-Style Signature by Subject:")
    for sub, styles in report["question_style_by_subject"].items():
        summary = ", ".join(f"{k}={v}" for k, v in styles.items())
        print(f"   - {sub:9s}: {summary}")

    print("\n2. Top Overdue Prime Targets for Next CEE (Skipped in 2082 BS):")
    for c in report["overdue_2083_prime_targets"][:10]:
        print(
            f"   - [{c['subject']:9s}] {c['concept']} "
            f"(score={c['prediction_score']:.3f}, hits={c['total_past_hits']}, "
            f"last={c['last_seen_year_bs']} BS, expect={c['dominant_question_style']})"
        )

    print("\n3. Cross-Board Migration Staples (IOM/BPKIHS/MOE/KU -> MEC CEE):")
    for c in report["cross_board_migration_staples"][:8]:
        b_str = "+".join(c["boards_appeared"])
        print(
            f"   - [{c['subject']:9s}] {c['concept']} "
            f"(pre-MEC={c['pre_mec_hits']}, MEC={c['mec_cee_hits']}, boards={b_str})"
        )


if __name__ == "__main__":
    main()
