# Organized Nepal Medical Entrance Past Papers (`2073–2082 BS`)

Structured, clean-Unicode past-paper dataset and multi-signal pattern prediction matrix for Nepal's **Medical Education Commission Common Entrance Examination (MECEE-BL / CEE)** and historical **IOM, BPKIHS, MOE, and KU** medical entrance examinations.

## Dataset Structure

- `master_bank_600.json` — Complete 600-MCQ bank (`150 Physics, 150 Chemistry, 120 Botany, 120 Zoology, 60 MAT`) with full taxonomy and pattern metadata.
- `index.json` — Registry of all 15 dated past papers (`2073–2082 BS`) plus `AI-PREDICTED` with subject and question-style counts.
- `by_paper/<PAPER_CODE>.json` — Individual organized past papers (`MEC-CEE-2082.json` .. `MEC-CEE-2077.json`, `IOM-2076.json` .. `IOM-2073.json`, `BPKIHS-2075.json`, `BPKIHS-2074.json`, `MOE-2075.json`, `MOE-2074.json`, `KU-2075.json`).
- `pattern_analysis_report.json` — Machine-readable output of `python scripts/analyze_patterns.py` (concept × year × board matrices, overdue gap targets, cross-board migration staples, and dominant question styles).

## Per-Paper Breakdown

| Paper Code | Board | Year (BS) | Harvested MCQs |
| :--- | :--- | :---: | :---: |
| `MEC-CEE-2082` | `MEC_CEE` | 2082 BS | 39 |
| `MEC-CEE-2081` | `MEC_CEE` | 2081 BS | 72 |
| `MEC-CEE-2080` | `MEC_CEE` | 2080 BS | 89 |
| `MEC-CEE-2079` | `MEC_CEE` | 2079 BS | 105 |
| `MEC-CEE-2078` | `MEC_CEE` | 2078 BS | 74 |
| `MEC-CEE-2077` | `MEC_CEE` | 2077 BS | 26 |
| `IOM-2076` | `IOM` | 2076 BS | 27 |
| `BPKIHS-2075` | `BPKIHS` | 2075 BS | 14 |
| `IOM-2075` | `IOM` | 2075 BS | 26 |
| `KU-2075` | `KU` | 2075 BS | 15 |
| `MOE-2075` | `MOE` | 2075 BS | 16 |
| `BPKIHS-2074` | `BPKIHS` | 2074 BS | 16 |
| `IOM-2074` | `IOM` | 2074 BS | 24 |
| `MOE-2074` | `MOE` | 2074 BS | 17 |
| `IOM-2073` | `IOM` | 2073 BS | 21 |

## Top Predicted High-Yield Concepts per Subject (Next CEE Forecast)

| Subject | Concept | Score | Hits | Last Seen | Dominant Style | Overdue? |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: |
| **Physics** | Magnetic Effects, Lorentz Force & AC Circuits | `0.907` | 11 | 2080 BS | `conceptual` | Yes |
| **Physics** | Units, Dimensions & Kinematics | `0.850` | 12 | 2082 BS | `conceptual` | No |
| **Physics** | Elasticity, Surface Tension & Fluids | `0.829` | 12 | 2082 BS | `conceptual` | No |
| **Chemistry** | s-Block & p-Block Compounds | `0.843` | 15 | 2082 BS | `conceptual` | No |
| **Chemistry** | Name Reactions & Functional Group Tests | `0.797` | 13 | 2082 BS | `reaction_mechanism` | No |
| **Chemistry** | Volumetric Analysis, Normality & Solubility Product | `0.755` | 10 | 2081 BS | `numerical` | Yes |
| **Botany** | Morphology, Inflorescence & Angiosperm Families | `0.950` | 13 | 2081 BS | `direct_fact` | Yes |
| **Botany** | Algae, Lichens, Pteridophytes & Gymnosperms | `0.946` | 14 | 2078 BS | `direct_fact` | Yes |
| **Botany** | Cell Organelles, Membranes & Biomolecules | `0.754` | 12 | 2082 BS | `direct_fact` | No |
| **Zoology** | Digestion, Respiration & Renal Excretion | `0.850` | 19 | 2082 BS | `direct_fact` | No |
| **Zoology** | Porifera, Cnidaria, Annelida, Arthropoda & Chordata | `0.797` | 15 | 2081 BS | `direct_fact` | Yes |
| **Zoology** | Origin of Life, Human Evolution & Diseases | `0.692` | 13 | 2081 BS | `direct_fact` | Yes |
| **MAT** | Alternating & Difference-of-Differences Series | `0.770` | 12 | 2082 BS | `reasoning` | No |
| **MAT** | Letter Shift Coding & Direction Displacement | `0.769` | 10 | 2081 BS | `reasoning` | Yes |
| **MAT** | Percentages, Profit-Loss, Time & Work | `0.683` | 11 | 2082 BS | `reasoning` | No |

## Running Pattern Analysis & Prediction Locally

```bash
python scripts/compute_predictions.py
python scripts/analyze_patterns.py
```
