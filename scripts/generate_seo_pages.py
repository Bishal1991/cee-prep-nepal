#!/usr/bin/env python3
"""
Generate static, 100% crawlable SEO HTML pages and sitemap.xml for CEE Prep Nepal
from data/past_papers/index.json and data/past_papers/by_paper/*.json.

Cloudflare Pages serves static files in web/ (built into build/web/) BEFORE applying
the SPA fallback rule `/* /index.html 200` in web/_redirects. This lets Google index
rich, fast HTML pages for every past paper and subject while keeping the Flutter Web
PWA interactive at `/`.

Usage:
    python scripts/generate_seo_pages.py
"""

from __future__ import annotations

import html
import json
from collections import Counter, defaultdict
from datetime import date
from pathlib import Path

BASE_URL = "https://cee-prep-nepal.pages.dev"
ROOT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT_DIR / "data" / "past_papers"
WEB_DIR = ROOT_DIR / "web"

SUBJECT_META = {
    "Physics": {
        "slug": "physics",
        "cee_weight": 50,
        "summary": "Mechanics, Optics, Electricity & Magnetism, Modern Physics, Heat & Thermodynamics, and Waves.",
        "keywords": "MEC CEE Physics MCQs, CEE Physics past questions, Nepal MBBS entrance physics numericals",
    },
    "Chemistry": {
        "slug": "chemistry",
        "cee_weight": 50,
        "summary": "Physical, Inorganic, and Organic Chemistry including reaction mechanisms, exceptions, and numericals.",
        "keywords": "MEC CEE Chemistry MCQs, CEE Organic Chemistry reactions, Nepal medical entrance chemistry",
    },
    "Botany": {
        "slug": "botany",
        "cee_weight": 40,
        "summary": "Plant Anatomy, Physiology, Genetics, Ecology, Taxonomy, Cell Biology, and Biomolecules.",
        "keywords": "MEC CEE Botany MCQs, CEE Biology past questions, Nepal MBBS entrance botany",
    },
    "Zoology": {
        "slug": "zoology",
        "cee_weight": 40,
        "summary": "Human Physiology, Animal Kingdom, Embryology, Evolution, Parasitology, and Immunology.",
        "keywords": "MEC CEE Zoology MCQs, CEE Human Physiology questions, Nepal MBBS entrance zoology",
    },
    "MAT": {
        "slug": "mat",
        "cee_weight": 20,
        "summary": "Mental Agility Test covering Verbal Reasoning, Numerical Series, Spatial Logic, and Analytical Puzzles.",
        "keywords": "MEC CEE MAT questions, Mental Agility Test Nepal CEE, CEE MAT past paper MCQs",
    },
}

SHARED_CSS = """
:root {
  --primary: #0F766E;
  --primary-dark: #115E59;
  --primary-soft: #F0FDFA;
  --primary-border: #99F6E4;
  --canvas: #F8F9F8;
  --surface: #FFFFFF;
  --border: #E5E7EB;
  --ink: #0F172A;
  --ink-secondary: #475569;
  --muted: #64748B;
  --warning-soft: #FEF3C7;
  --warning: #B45309;
  --success-soft: #D1FAE5;
  --success: #047857;
}
* { box-sizing: border-box; }
body {
  margin: 0;
  background: var(--canvas);
  color: var(--ink);
  font-family: "Plus Jakarta Sans", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
  line-height: 1.6;
  -webkit-font-smoothing: antialiased;
}
.mono {
  font-family: "JetBrains Mono", ui-monospace, SFMono-Regular, monospace;
  font-variant-numeric: tabular-nums;
}
a { color: var(--primary); text-decoration: none; }
a:hover { text-decoration: underline; }
.topbar {
  background: var(--surface);
  border-bottom: 1px solid var(--border);
  position: sticky;
  top: 0;
  z-index: 20;
}
.topbar-inner {
  max-width: 1020px;
  margin: 0 auto;
  padding: 12px 24px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  flex-wrap: wrap;
}
.brand {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  font-weight: 700;
  font-size: 15.5px;
  letter-spacing: -0.2px;
  color: var(--ink);
}
.brand:hover { text-decoration: none; }
.brand-badge {
  width: 28px;
  height: 28px;
  border-radius: 7px;
  overflow: hidden;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}
.brand-badge img {
  width: 100%;
  height: 100%;
  display: block;
}
.nav-links {
  display: flex;
  align-items: center;
  gap: 18px;
  font-size: 13.5px;
  font-weight: 600;
  flex-wrap: wrap;
}
.nav-links a { color: var(--muted); transition: color 0.15s ease; }
.nav-links a:hover, .nav-links a.active { color: var(--ink); text-decoration: none; }
.btn-primary {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  background: var(--primary);
  color: #fff !important;
  padding: 9px 16px;
  border-radius: 8px;
  font-weight: 600;
  font-size: 13.5px;
  text-decoration: none !important;
  transition: background 0.15s ease, transform 0.15s ease;
}
.btn-primary:hover { background: var(--primary-dark); transform: translateY(-1px); }
.btn-outline {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  background: var(--surface);
  color: var(--ink) !important;
  border: 1px solid var(--border);
  padding: 9px 16px;
  border-radius: 8px;
  font-weight: 600;
  font-size: 13.5px;
  text-decoration: none !important;
  transition: border-color 0.15s ease, transform 0.15s ease;
}
.btn-outline:hover { border-color: #CBD5E1; transform: translateY(-1px); }
.container {
  max-width: 1020px;
  margin: 0 auto;
  padding: 28px 24px 64px;
}
.breadcrumb {
  font-size: 12.5px;
  color: var(--muted);
  margin-bottom: 18px;
}
.hero {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 12px;
  padding: 28px;
  margin-bottom: 24px;
}
.hero-pill {
  display: inline-block;
  background: var(--primary-soft);
  border: 1px solid var(--primary-border);
  color: var(--primary);
  padding: 3px 10px;
  border-radius: 6px;
  font-size: 12px;
  font-weight: 600;
  font-family: "JetBrains Mono", monospace;
  margin-bottom: 12px;
}
.hero h1 {
  margin: 0 0 8px;
  font-size: clamp(22px, 3.2vw, 30px);
  line-height: 1.2;
  letter-spacing: -0.6px;
  color: var(--ink);
}
.hero p {
  margin: 0 0 20px;
  color: var(--ink-secondary);
  font-size: 14.5px;
  max-width: 680px;
}
.hero-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
}
.hero .btn-white {
  display: inline-flex;
  align-items: center;
  background: var(--primary);
  color: #fff !important;
  padding: 10px 18px;
  border-radius: 8px;
  font-weight: 600;
  font-size: 13.5px;
  text-decoration: none !important;
  transition: background 0.15s ease, transform 0.15s ease;
}
.hero .btn-white:hover { background: var(--primary-dark); transform: translateY(-1px); }
.stats-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(140px, 1fr));
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 10px;
  overflow: hidden;
  margin-bottom: 28px;
}
.stat-card {
  padding: 14px 16px;
  border-right: 1px solid var(--border);
  border-bottom: 1px solid var(--border);
}
.stat-label { font-size: 12px; color: var(--muted); font-weight: 600; }
.stat-value {
  font-family: "JetBrains Mono", monospace;
  font-variant-numeric: tabular-nums;
  font-size: 20px;
  font-weight: 700;
  color: var(--ink);
  margin-top: 4px;
}
.card-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(295px, 1fr));
  gap: 14px;
  margin-bottom: 28px;
}
.card {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 10px;
  padding: 18px;
  display: flex;
  flex-direction: column;
  gap: 8px;
  transition: border-color 0.15s ease, transform 0.15s ease;
}
.card:hover { border-color: #CBD5E1; transform: translateY(-2px); }
.card h2, .card h3 { margin: 0; font-size: 16px; line-height: 1.35; letter-spacing: -0.2px; }
.card h2 a { color: var(--ink); }
.card h2 a:hover { color: var(--primary); text-decoration: none; }
.card p { margin: 0; font-size: 13px; color: var(--muted); }
.chips { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 2px; }
.chip {
  font-size: 11.5px;
  font-weight: 600;
  padding: 2px 8px;
  border-radius: 6px;
  background: var(--primary-soft);
  border: 1px solid var(--primary-border);
  color: var(--primary);
}
.chip.neutral {
  background: var(--canvas);
  border: 1px solid var(--border);
  color: var(--ink-secondary);
}
.chip.warn { background: var(--warning-soft); border: 1px solid #FDE68A; color: var(--warning); }
.section-title {
  font-size: 18px;
  font-weight: 700;
  margin: 32px 0 12px;
  letter-spacing: -0.3px;
}
.q-card {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 10px;
  padding: 20px;
  margin-bottom: 12px;
}
.q-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  align-items: center;
  margin-bottom: 10px;
  font-size: 12px;
  color: var(--muted);
}
.q-stem {
  font-size: 15.5px;
  font-weight: 600;
  color: var(--ink);
  margin: 0 0 14px;
  line-height: 1.55;
}
.q-options {
  list-style: none;
  padding: 0;
  margin: 0 0 12px;
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  gap: 8px;
}
.q-options li {
  background: var(--canvas);
  border: 1px solid var(--border);
  border-radius: 8px;
  padding: 9px 12px;
  font-size: 13.5px;
}
details.answer-box {
  background: var(--primary-soft);
  border: 1px solid var(--primary-border);
  border-radius: 8px;
  padding: 10px 14px;
  font-size: 13.5px;
}
details.answer-box summary {
  cursor: pointer;
  font-weight: 600;
  color: var(--primary);
  list-style: none;
}
details.answer-box summary::-webkit-details-marker { display: none; }
details.answer-box .ans-body { margin-top: 8px; color: var(--ink); }
.topic-list {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 10px;
  margin-bottom: 24px;
}
.topic-item {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 8px;
  padding: 11px 14px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 10px;
  font-size: 13.5px;
}
.footer {
  border-top: 1px solid var(--border);
  background: var(--surface);
  padding: 24px;
  font-size: 13px;
  color: var(--muted);
}
.footer-inner {
  max-width: 1020px;
  margin: 0 auto;
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  gap: 16px;
}
"""


def esc(text: object) -> str:
    return html.escape(str(text), quote=True)


def slugify_paper(paper_code: str) -> str:
    return paper_code.strip().lower().replace("_", "-")


def render_page(
    *,
    title: str,
    description: str,
    canonical_path: str,
    body_html: str,
    json_ld: dict,
    keywords: str = "",
    active_nav: str = "",
) -> str:
    canonical_url = f"{BASE_URL}{canonical_path}"
    kw_tag = f'\n  <meta name="keywords" content="{esc(keywords)}">' if keywords else ""
    ld_json = json.dumps(json_ld, ensure_ascii=False, indent=2)

    papers_cls = ' class="active"' if active_nav == "papers" else ""
    subjects_cls = ' class="active"' if active_nav == "subjects" else ""

    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{esc(title)}</title>
  <meta name="description" content="{esc(description)}">{kw_tag}
  <meta name="robots" content="index, follow, max-image-preview:large, max-snippet:-1">
  <link rel="canonical" href="{esc(canonical_url)}">

  <meta name="theme-color" content="#0F766E">
  <meta property="og:type" content="website">
  <meta property="og:url" content="{esc(canonical_url)}">
  <meta property="og:site_name" content="CEE Prep Nepal">
  <meta property="og:locale" content="en_NP">
  <meta property="og:title" content="{esc(title)}">
  <meta property="og:description" content="{esc(description)}">
  <meta property="og:image" content="{BASE_URL}/og-image.png">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">

  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="{esc(title)}">
  <meta name="twitter:description" content="{esc(description)}">
  <meta name="twitter:image" content="{BASE_URL}/og-image.png">

  <link rel="icon" href="/favicon.ico" sizes="48x48">
  <link rel="icon" type="image/svg+xml" href="/favicon.svg">
  <link rel="icon" type="image/png" sizes="48x48" href="/favicon.png">
  <link rel="icon" type="image/png" sizes="96x96" href="/icons/favicon-96.png">
  <link rel="icon" type="image/png" sizes="192x192" href="/icons/Icon-192.png">
  <link rel="apple-touch-icon" sizes="180x180" href="/icons/apple-touch-icon.png">
  <link rel="manifest" href="/manifest.json">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@500;600;700&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
  <script type="application/ld+json">
{ld_json}
  </script>
  <style>{SHARED_CSS}</style>
</head>
<body>
  <header class="topbar">
    <div class="topbar-inner">
      <a class="brand" href="/">
        <span class="brand-badge" aria-hidden="true"><img src="/favicon.svg" alt="" width="28" height="28"></span>
        <span>CEE Prep Nepal</span>
      </a>
      <nav class="nav-links" aria-label="Primary">
        <a href="/papers/"{papers_cls}>Past Papers</a>
        <a href="/subjects/"{subjects_cls}>Subjects</a>
        <a class="btn-primary" href="/app/">Launch Mock Simulator &rarr;</a>
      </nav>
    </div>
  </header>

  <main class="container">
{body_html}
  </main>

  <footer class="footer">
    <div class="footer-inner">
      <div>
        <strong>CEE Prep Nepal</strong> &mdash; Free MEC CEE Past Paper Analyzer, Mock Simulator (-0.25) &amp; Personal ROI Study Radar.
      </div>
      <div class="nav-links">
        <a href="/app/">Exam Simulator</a>
        <a href="/papers/">All Past Papers</a>
        <a href="/subjects/physics/">Physics</a>
        <a href="/subjects/chemistry/">Chemistry</a>
        <a href="/subjects/botany/">Botany</a>
        <a href="/subjects/zoology/">Zoology</a>
        <a href="/subjects/mat/">MAT</a>
      </div>
    </div>
  </footer>
</body>
</html>
"""


def render_question_card(idx: int, q: dict) -> str:
    letters = ["A", "B", "C", "D"]
    options = q.get("options", [])
    correct_idx = q.get("correct_index", 0)
    correct_letter = letters[correct_idx] if 0 <= correct_idx < len(letters) else "A"
    correct_text = options[correct_idx] if 0 <= correct_idx < len(options) else ""
    explanation = q.get("explanation", "")
    paper_code = q.get("paper_code", "")
    subject = q.get("subject", "")
    concept = q.get("concept", "")
    style = str(q.get("question_style", "")).replace("_", " ").title()

    opts_html = "\n".join(
        f'      <li><strong>{letters[i]}.</strong> {esc(opt)}</li>'
        for i, opt in enumerate(options[:4])
    )

    return f"""    <article class="q-card">
      <div class="q-meta">
        <span class="chip">{esc(subject)}</span>
        <span class="chip neutral">{esc(concept)}</span>
        {f'<span class="chip neutral">{esc(paper_code)}</span>' if paper_code else ''}
        {f'<span>{esc(style)}</span>' if style else ''}
      </div>
      <p class="q-stem">Q{idx}. {esc(q.get("stem", ""))}</p>
      <ul class="q-options">
{opts_html}
      </ul>
      <details class="answer-box">
        <summary>Show Answer &amp; Explanation</summary>
        <div class="ans-body">
          <strong>Correct Answer: {correct_letter}. {esc(correct_text)}</strong>
          {f'<p style="margin:6px 0 0;">{esc(explanation)}</p>' if explanation else ''}
        </div>
      </details>
    </article>"""


def write_file(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def main() -> None:
    index_data = json.loads((DATA_DIR / "index.json").read_text(encoding="utf-8"))
    papers = index_data["papers"]
    total_questions = index_data["total_questions"]
    subject_totals = index_data["subject_totals"]
    today = date.today().isoformat()

    sitemap_entries: list[tuple[str, str, str]] = [
        ("/", "weekly", "1.0"),
        ("/papers/", "weekly", "0.9"),
        ("/subjects/", "weekly", "0.9"),
    ]

    # Collect all questions across papers for subject pages
    questions_by_subject: dict[str, list[dict]] = defaultdict(list)

    # 1. Generate individual paper pages
    for idx_p, paper_meta in enumerate(papers):
        paper_file = DATA_DIR / paper_meta["file"]
        paper_data = json.loads(paper_file.read_text(encoding="utf-8"))
        questions = paper_data.get("questions", [])
        for q in questions:
            sub = q.get("subject")
            if sub in SUBJECT_META:
                questions_by_subject[sub].append(q)

        code = paper_meta["paper_code"]
        slug = slugify_paper(code)
        canonical_path = f"/papers/{slug}/"
        sitemap_entries.append((canonical_path, "monthly", "0.85"))

        paper_title = paper_meta["title"]
        q_count = paper_meta["question_count"]
        year_bs = paper_meta.get("exam_year_bs")
        year_ad = paper_meta.get("exam_year_ad")
        year_badge = f"{year_bs} BS ({year_ad} AD)" if year_bs else "High-Yield Predicted Set"

        page_title = f"{paper_title} — {q_count} Solved MCQs | CEE Prep Nepal"
        page_desc = (
            f"Practice {q_count} verified MCQs with answers and explanations from {paper_title}. "
            f"Covers Physics, Chemistry, Botany, Zoology & MAT for Nepal MEC CEE medical entrance."
        )

        # Subject breakdown chips
        sub_breakdown = paper_meta.get("subject_breakdown", {})
        stats_cards = [
            f'<div class="stat-card"><div class="stat-label">Total MCQs</div><div class="stat-value">{q_count}</div></div>'
        ]
        for sub_name in ["Physics", "Chemistry", "Botany", "Zoology", "MAT"]:
            cnt = sub_breakdown.get(sub_name, 0)
            if cnt > 0:
                stats_cards.append(
                    f'<div class="stat-card"><div class="stat-label">{esc(sub_name)}</div><div class="stat-value">{cnt}</div></div>'
                )

        q_cards_html = "\n".join(
            render_question_card(i + 1, q) for i, q in enumerate(questions)
        )

        # Related papers navigation
        related_links = []
        for other in papers:
            if other["paper_code"] == code:
                continue
            o_slug = slugify_paper(other["paper_code"])
            related_links.append(
                f'<a class="chip neutral" href="/papers/{o_slug}/">{esc(other["paper_code"])} ({other["question_count"]} Qs)</a>'
            )

        body = f"""    <nav class="breadcrumb" aria-label="Breadcrumb">
      <a href="/">Home</a> &rsaquo; <a href="/papers/">Past Papers</a> &rsaquo; <span>{esc(code)}</span>
    </nav>

    <section class="hero">
      <div class="hero-pill">{esc(year_badge)} &bull; {q_count} Verified MCQs</div>
      <h1>{esc(paper_title)}</h1>
      <p>Review every recalled question with detailed explanations below, or launch the timed MEC CEE simulator with -0.25 negative marking and Personal ROI Radar tracking.</p>
      <div class="hero-actions">
        <a class="btn-white" href="/app/">Take Timed Mock in App &rarr;</a>
        <a class="btn-outline" href="/papers/">Browse All 15 Past Papers</a>
      </div>
    </section>

    <section class="stats-grid" aria-label="Subject Breakdown">
      {''.join(stats_cards)}
    </section>

    <h2 class="section-title">Solved Questions &amp; Explanations ({q_count} MCQs)</h2>
{q_cards_html}

    <h2 class="section-title">Explore More Nepal Medical Entrance Past Papers</h2>
    <div class="chips" style="gap:8px;">
      {''.join(related_links)}
    </div>"""

        json_ld = {
            "@context": "https://schema.org",
            "@graph": [
                {
                    "@type": "BreadcrumbList",
                    "itemListElement": [
                        {"@type": "ListItem", "position": 1, "name": "Home", "item": f"{BASE_URL}/"},
                        {"@type": "ListItem", "position": 2, "name": "Past Papers", "item": f"{BASE_URL}/papers/"},
                        {"@type": "ListItem", "position": 3, "name": paper_title, "item": f"{BASE_URL}{canonical_path}"},
                    ],
                },
                {
                    "@type": "Quiz",
                    "name": paper_title,
                    "description": page_desc,
                    "educationalAlignment": {
                        "@type": "AlignmentObject",
                        "educationalFramework": "Nepal MEC Common Entrance Examination (CEE)",
                        "targetName": "MBBS / BDS / BSc Nursing / BPH Entrance",
                    },
                    "inLanguage": "en",
                    "isAccessibleForFree": True,
                    "numberOfQuestions": q_count,
                },
            ],
        }

        html_out = render_page(
            title=page_title,
            description=page_desc,
            canonical_path=canonical_path,
            body_html=body,
            json_ld=json_ld,
            keywords=f"{code}, {paper_title}, MEC CEE past paper, Nepal MBBS entrance questions with answers",
            active_nav="papers",
        )
        write_file(WEB_DIR / "papers" / slug / "index.html", html_out)

    # 2. Generate /papers/ directory hub
    paper_cards = []
    for p in papers:
        slug = slugify_paper(p["paper_code"])
        yr = f'{p["exam_year_bs"]} BS ({p["exam_year_ad"]})' if p.get("exam_year_bs") else "AI-Predicted"
        sb = p.get("subject_breakdown", {})
        sub_summary = " • ".join(f"{k}: {v}" for k, v in sb.items() if v > 0)
        paper_cards.append(f"""      <article class="card">
        <div class="chips">
          <span class="chip">{esc(yr)}</span>
          <span class="chip neutral">{p["question_count"]} MCQs</span>
        </div>
        <h2><a href="/papers/{slug}/">{esc(p["title"])}</a></h2>
        <p>{esc(sub_summary)}</p>
        <div style="margin-top:auto;padding-top:8px;">
          <a href="/papers/{slug}/"><strong>View {p["question_count"]} Solved MCQs &rarr;</strong></a>
        </div>
      </article>""")

    papers_hub_body = f"""    <nav class="breadcrumb" aria-label="Breadcrumb">
      <a href="/">Home</a> &rsaquo; <span>Past Papers</span>
    </nav>

    <section class="hero">
      <div class="hero-pill">{total_questions} Verified MCQs &bull; 15 Dated Papers + AI-Predicted Bank</div>
      <h1>Nepal MEC CEE, IOM, BPKIHS, KU &amp; MOE Past Papers</h1>
      <p>Browse solved memory-based medical entrance past papers from 2073 BS to 2082 BS with instant answer explanations, or practice under real -0.25 negative marking in the interactive simulator.</p>
      <div class="hero-actions">
        <a class="btn-white" href="/app/">Open Interactive Exam Simulator &rarr;</a>
        <a class="btn-outline" href="/subjects/">Browse by Subject</a>
      </div>
    </section>

    <section class="card-grid">
{''.join(paper_cards)}
    </section>"""

    papers_hub_ld = {
        "@context": "https://schema.org",
        "@type": "CollectionPage",
        "name": "Nepal MEC CEE & Medical Entrance Past Papers (2073–2082 BS)",
        "url": f"{BASE_URL}/papers/",
        "description": f"Complete archive of {total_questions} solved memory-based MCQs across 15 Nepal medical entrance past papers including MEC CEE 2077–2082 BS, TU IOM, BPKIHS, KU, and MOE.",
    }

    write_file(
        WEB_DIR / "papers" / "index.html",
        render_page(
            title=f"MEC CEE Past Papers (2077–2082 BS) & IOM/BPKIHS Archive — {total_questions} Solved MCQs",
            description=f"Browse {total_questions} verified MCQs with explanations across 15 Nepal medical entrance past papers: MEC CEE 2077–2082 BS, TU IOM, BPKIHS, KU, and MOE.",
            canonical_path="/papers/",
            body_html=papers_hub_body,
            json_ld=papers_hub_ld,
            keywords="MEC CEE past papers, CEE 2082 question paper, CEE 2081 past paper, IOM MBBS past questions, BPKIHS past paper",
            active_nav="papers",
        ),
    )

    # 3. Generate Subject pages + /subjects/ hub
    subject_cards_hub = []
    for sub_name, meta in SUBJECT_META.items():
        slug = meta["slug"]
        canonical_path = f"/subjects/{slug}/"
        sitemap_entries.append((canonical_path, "weekly", "0.85"))

        sub_qs = questions_by_subject[sub_name]
        # Sort newest exam year first
        sub_qs.sort(key=lambda x: (x.get("exam_year_bs") or 2090, x.get("id", 0)), reverse=True)
        total_sub = subject_totals.get(sub_name, len(sub_qs))

        concept_counts = Counter(q.get("concept", "General") for q in sub_qs)
        top_concepts = concept_counts.most_common(12)

        subject_cards_hub.append(f"""      <article class="card">
        <div class="chips">
          <span class="chip">CEE Weight: {meta["cee_weight"]} Marks</span>
          <span class="chip neutral">{total_sub} Verified MCQs</span>
        </div>
        <h2><a href="{canonical_path}">CEE {esc(sub_name)} Past Questions &amp; High-Yield Topics</a></h2>
        <p>{esc(meta["summary"])}</p>
        <div style="margin-top:auto;padding-top:8px;">
          <a href="{canonical_path}"><strong>Explore {esc(sub_name)} MCQs &rarr;</strong></a>
        </div>
      </article>""")

        topic_items_html = "\n".join(
            f'      <div class="topic-item"><span><strong>{esc(c_name)}</strong></span><span class="chip neutral">{cnt} Qs</span></div>'
            for c_name, cnt in top_concepts
        )

        sample_qs = sub_qs[:30]
        sample_html = "\n".join(
            render_question_card(i + 1, q) for i, q in enumerate(sample_qs)
        )

        other_sub_links = "".join(
            f'<a class="chip neutral" href="/subjects/{m["slug"]}/">{esc(s)} ({subject_totals.get(s, 0)} Qs)</a>'
            for s, m in SUBJECT_META.items()
            if s != sub_name
        )

        sub_title = f"MEC CEE {sub_name} MCQs & High-Yield Topics ({total_sub} Past Questions) | CEE Prep Nepal"
        sub_desc = (
            f"Practice {total_sub} verified Nepal MEC CEE {sub_name} past paper MCQs with explanations. "
            f"Official weightage: {meta['cee_weight']}/200 marks. Covers {meta['summary']}"
        )

        sub_body = f"""    <nav class="breadcrumb" aria-label="Breadcrumb">
      <a href="/">Home</a> &rsaquo; <a href="/subjects/">Subjects</a> &rsaquo; <span>{esc(sub_name)}</span>
    </nav>

    <section class="hero">
      <div class="hero-pill">MEC CEE Weightage: {meta["cee_weight"]} / 200 Marks &bull; {total_sub} Verified MCQs</div>
      <h1>MEC CEE {esc(sub_name)} Past Questions &amp; High-Yield Topics</h1>
      <p>{esc(meta["summary"])} Review the most frequently tested concepts and latest memory-based MCQs below, or drill all {total_sub} {esc(sub_name)} questions in our interactive simulator.</p>
      <div class="hero-actions">
        <a class="btn-white" href="/app/">Practice All {total_sub} {esc(sub_name)} MCQs &rarr;</a>
        <a class="btn-outline" href="/papers/">Browse Past Papers</a>
      </div>
    </section>

    <h2 class="section-title">Highest-Yield {esc(sub_name)} Topics (By Past Paper Frequency)</h2>
    <div class="topic-list">
{topic_items_html}
    </div>

    <h2 class="section-title">Latest Verified {esc(sub_name)} Past Paper MCQs (Showing {len(sample_qs)} of {total_sub})</h2>
{sample_html}

    <section class="card" style="margin-top:24px;text-align:center;align-items:center;padding:24px;">
      <h3>Want to drill all {total_sub} {esc(sub_name)} MCQs with ROI Radar tracking?</h3>
      <p>Use Custom Mock Builder or Topic-Wise Study Mode in the free CEE Prep Nepal web app.</p>
      <a class="btn-primary" href="/app/" style="margin-top:8px;">Open {esc(sub_name)} Study Mode &rarr;</a>
    </section>

    <h2 class="section-title">Other MEC CEE Subjects</h2>
    <div class="chips" style="gap:8px;">
      {other_sub_links}
    </div>"""

        sub_ld = {
            "@context": "https://schema.org",
            "@type": "BreadcrumbList",
            "itemListElement": [
                {"@type": "ListItem", "position": 1, "name": "Home", "item": f"{BASE_URL}/"},
                {"@type": "ListItem", "position": 2, "name": "Subjects", "item": f"{BASE_URL}/subjects/"},
                {"@type": "ListItem", "position": 3, "name": sub_name, "item": f"{BASE_URL}{canonical_path}"},
            ],
        }

        write_file(
            WEB_DIR / "subjects" / slug / "index.html",
            render_page(
                title=sub_title,
                description=sub_desc,
                canonical_path=canonical_path,
                body_html=sub_body,
                json_ld=sub_ld,
                keywords=meta["keywords"],
                active_nav="subjects",
            ),
        )

    subjects_hub_body = f"""    <nav class="breadcrumb" aria-label="Breadcrumb">
      <a href="/">Home</a> &rsaquo; <span>Subjects</span>
    </nav>

    <section class="hero">
      <div class="hero-pill">MEC CEE 200 Marks Syllabus &bull; -0.25 Negative Marking</div>
      <h1>MEC CEE Syllabus &amp; Subject-Wise Past Paper MCQs</h1>
      <p>Master Physics (50), Chemistry (50), Botany (40), Zoology (40), and MAT (20) with high-yield topic frequency analysis and {total_questions} verified past paper questions.</p>
      <div class="hero-actions">
        <a class="btn-white" href="/app/">Build Custom Subject Mock &rarr;</a>
        <a class="btn-outline" href="/papers/">View Past Papers by Year</a>
      </div>
    </section>

    <section class="card-grid">
{''.join(subject_cards_hub)}
    </section>"""

    write_file(
        WEB_DIR / "subjects" / "index.html",
        render_page(
            title="MEC CEE Subjects & Syllabus — Physics, Chemistry, Botany, Zoology & MAT MCQs",
            description=f"Study MEC CEE subject-wise past paper MCQs and high-yield topics across Physics (50), Chemistry (50), Botany (40), Zoology (40), and MAT (20). {total_questions} verified questions.",
            canonical_path="/subjects/",
            body_html=subjects_hub_body,
            json_ld={
                "@context": "https://schema.org",
                "@type": "CollectionPage",
                "name": "MEC CEE Subjects & High-Yield MCQs",
                "url": f"{BASE_URL}/subjects/",
            },
            keywords="MEC CEE syllabus, CEE Physics Chemistry Botany Zoology MAT, Nepal MBBS entrance subjects",
            active_nav="subjects",
        ),
    )

    # 4. Generate web/sitemap.xml
    url_blocks = []
    for path, changefreq, priority in sitemap_entries:
        url_blocks.append(
            f"""  <url>
    <loc>{BASE_URL}{path}</loc>
    <lastmod>{today}</lastmod>
    <changefreq>{changefreq}</changefreq>
    <priority>{priority}</priority>
  </url>"""
        )

    sitemap_xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "\n".join(url_blocks)
        + "\n</urlset>\n"
    )
    write_file(WEB_DIR / "sitemap.xml", sitemap_xml)

    print(
        f"Generated {len(papers)} paper pages, {len(SUBJECT_META)} subject pages, "
        f"2 hub pages, and sitemap.xml ({len(sitemap_entries)} URLs)."
    )


if __name__ == "__main__":
    main()
