-- seed.sql
-- Official Nepal MEC CEE Subjects, Core High-Yield Chapters/Concepts, and Sample Tagged Questions

-- 1. Official MEC Subjects & Quotas (Total = 200 MCQs)
insert into public.subjects (name, mec_quota, display_order) values
  ('Physics', 50, 1),
  ('Chemistry', 50, 2),
  ('Botany', 40, 3),
  ('Zoology', 40, 4),
  ('MAT', 20, 5)
on conflict (name) do nothing;

-- 2. Core High-Yield Chapters
insert into public.chapters (subject_id, name)
select s.id, ch.name
from public.subjects s
join (values
  ('Physics', 'Mechanics & Gravitation'),
  ('Physics', 'Optics & Wave Optics'),
  ('Physics', 'Electricity & Magnetism'),
  ('Physics', 'Modern Physics & Semiconductors'),
  ('Chemistry', 'Organic Reaction Mechanisms'),
  ('Chemistry', 'Chemical Equilibrium & Kinetics'),
  ('Chemistry', 'Coordination Compounds & d-Block'),
  ('Chemistry', 'Biomolecules & Polymers'),
  ('Botany', 'Plant Physiology'),
  ('Botany', 'Genetics & Molecular Biology'),
  ('Botany', 'Plant Anatomy & Taxonomy'),
  ('Zoology', 'Human Physiology'),
  ('Zoology', 'Animal Kingdom & Phyla'),
  ('Zoology', 'Human Reproduction & Embryology'),
  ('MAT', 'Number & Letter Series'),
  ('MAT', 'Logical & Analytical Reasoning')
) as ch(subject_name, name) on ch.subject_name = s.name
on conflict (subject_id, name) do nothing;

-- 3. Core Concepts
insert into public.concepts (chapter_id, name)
select c.id, co.name
from public.chapters c
join (values
  ('Mechanics & Gravitation', 'Escape Velocity & Orbital Speed'),
  ('Optics & Wave Optics', 'Lens Maker Formula & Power'),
  ('Electricity & Magnetism', 'Kirchhoff Laws & Wheatstone Bridge'),
  ('Modern Physics & Semiconductors', 'Photoelectric Effect & de Broglie'),
  ('Organic Reaction Mechanisms', 'SN1 vs SN2 & Carbocation Stability'),
  ('Chemical Equilibrium & Kinetics', 'First-Order Half-Life & Arrhenius'),
  ('Coordination Compounds & d-Block', 'Crystal Field Splitting & Hybridization'),
  ('Plant Physiology', 'C3 vs C4 Photosynthesis Pathways'),
  ('Genetics & Molecular Biology', 'DNA Replication & Lac Operon'),
  ('Human Physiology', 'Cardiac Cycle & ECG Waves'),
  ('Animal Kingdom & Phyla', 'Coelom & Symmetry Classification'),
  ('Number & Letter Series', 'Alternating & Difference-of-Differences Series'),
  ('Logical & Analytical Reasoning', 'Syllogisms & Blood Relations')
) as co(chapter_name, name) on co.chapter_name = c.name
on conflict (chapter_id, name) do nothing;

-- 4. Sample Tagged Questions (Memory-Based + Predicted)
insert into public.questions (concept_id, stem, options, correct_index, explanation, source_type, exam_year_bs, difficulty, status)
select co.id, q.stem, q.options::jsonb, q.correct_index, q.explanation, q.source_type, q.exam_year_bs, q.difficulty, 'published'
from public.concepts co
join (values
  (
    'Escape Velocity & Orbital Speed',
    'If the orbital velocity of a satellite just above Earth''s surface is $v_o$, what is the escape velocity $v_e$ from the same orbit?',
    '["$v_o$", "$\\sqrt{2} v_o$", "$2 v_o$", "$v_o / \\sqrt{2}$"]',
    1,
    'Escape velocity $v_e = \\sqrt{2gR}$ and low-orbit velocity $v_o = \\sqrt{gR}$, hence $v_e = \\sqrt{2} v_o$.',
    'memory_based', 2081, 1
  ),
  (
    'Lens Maker Formula & Power',
    'A convex lens of focal length $20\\text{ cm}$ in air ($\\mu = 1.5$) is immersed in a liquid of refractive index $1.5$. Its new focal length becomes:',
    '["$20\\text{ cm}$", "$40\\text{ cm}$", "$0\\text{ cm}$", "$\\infty$"]',
    3,
    'By the lens maker formula, $\\frac{1}{f} = (\\frac{\\mu_g}{\\mu_l} - 1)(\\frac{1}{R_1} - \\frac{1}{R_2})$. When $\\mu_g = \\mu_l$, $\\frac{1}{f} = 0$, so $f = \\infty$ (behaves as a plane glass plate).',
    'memory_based', 2080, 2
  ),
  (
    'Photoelectric Effect & de Broglie',
    'When the frequency of incident radiation on a metal surface is doubled above threshold, the maximum kinetic energy of photoelectrons:',
    '["Remains unchanged", "Becomes exactly double", "Becomes more than double", "Becomes half"]',
    2,
    'Since $K_{max} = h\\nu - \\phi_0$, doubling $\\nu$ gives $K''_{max} = 2h\\nu - \\phi_0 = 2(h\\nu - \\phi_0) + \\phi_0 > 2K_{max}$.',
    'predicted', null, 2
  ),
  (
    'SN1 vs SN2 & Carbocation Stability',
    'Which of the following alkyl halides undergoes $S_N1$ solvolysis most rapidly in aqueous ethanol?',
    '["Methyl bromide", "Ethyl bromide", "Isopropyl bromide", "tert-Butyl bromide"]',
    3,
    '$S_N1$ rate depends on carbocation stability: $3^\\circ > 2^\\circ > 1^\\circ > \\text{methyl}$. tert-Butyl bromide forms the most stable $3^\\circ$ carbocation.',
    'memory_based', 2081, 1
  ),
  (
    'First-Order Half-Life & Arrhenius',
    'For a first-order reaction, the time required for $75\\%$ completion is how many times its half-life ($t_{1/2}$)?',
    '["$1.5\\,t_{1/2}$", "$2\\,t_{1/2}$", "$3\\,t_{1/2}$", "$4\\,t_{1/2}$"]',
    1,
    'After $1\\,t_{1/2}$, $50\\%$ remains; after $2\\,t_{1/2}$, $25\\%$ remains ($75\\%$ completed). For first-order kinetics, $t_{75\\%} = 2\\,t_{1/2}$.',
    'memory_based', 2079, 2
  ),
  (
    'C3 vs C4 Photosynthesis Pathways',
    'In $C_4$ plants (e.g., maize, sugarcane), the primary $\\text{CO}_2$ acceptor in mesophyll cells is:',
    '["RuBP", "PEP (Phosphoenolpyruvate)", "OAA (Oxaloacetic acid)", "3-PGA"]',
    1,
    'Mesophyll cells of $C_4$ plants use PEP carboxylase to fix $\\text{CO}_2$ onto 3-carbon PEP, forming 4-carbon OAA. RuBP operates in bundle sheath cells.',
    'memory_based', 2080, 1
  ),
  (
    'DNA Replication & Lac Operon',
    'In the *E. coli* lac operon, the inducer molecule that binds to and inactivates the repressor protein is:',
    '["Glucose", "Allolactose", "cAMP", "Tryptophan"]',
    1,
    'Allolactose (an isomer of lactose) binds the lac repressor, causing a conformational change so it detaches from the operator and transcription proceeds.',
    'predicted', null, 2
  ),
  (
    'Cardiac Cycle & ECG Waves',
    'In a standard human ECG, the **QRS complex** directly represents:',
    '["Atrial depolarization", "Ventricular depolarization", "Ventricular repolarization", "Atrial repolarization"]',
    1,
    'P wave = atrial depolarization; QRS complex = ventricular depolarization (just before ventricular systole); T wave = ventricular repolarization.',
    'memory_based', 2081, 1
  ),
  (
    'Coelom & Symmetry Classification',
    'Which of the following phyla is characterized by a **pseudocoelom**?',
    '["Platyhelminthes", "Aschelminthes (Nematoda)", "Annelida", "Mollusca"]',
    1,
    'Platyhelminthes are acoelomates, Aschelminthes (roundworms) are pseudocoelomates, and Annelida onward are true coelomates.',
    'memory_based', 2079, 1
  ),
  (
    'Alternating & Difference-of-Differences Series',
    'Find the missing term in the series: $2, 6, 12, 20, 30, ?$',
    '["38", "40", "42", "44"]',
    2,
    'Differences are $+4, +6, +8, +10, +12$ (or $n(n+1)$ for $n=1..6$). Thus $30 + 12 = 42$.',
    'memory_based', 2081, 1
  )
) as q(concept_name, stem, options, correct_index, explanation, source_type, exam_year_bs, difficulty)
on co.name = q.concept_name;

-- 5. Starter Exam Sets
insert into public.exam_sets (title, description, set_type, duration_minutes, negative_mark, is_published) values
  ('CEE High-Yield Starter Drill', '10-question diagnostic spanning Physics, Chemistry, Botany, Zoology & MAT with -0.25 negative marking.', 'high_yield_drill', 15, 0.25, true),
  ('CEE 2081 Memory-Based Sample', 'Memory-based reconstructed questions from recent CEE cycles.', 'past_paper', 15, 0.25, true);

-- Link all published sample questions into Set 1
insert into public.exam_set_questions (exam_set_id, question_id, position)
select
  (select id from public.exam_sets where title = 'CEE High-Yield Starter Drill' limit 1),
  q.id,
  row_number() over (order by q.id)
from public.questions q
where q.status = 'published'
on conflict do nothing;

-- Link memory-based questions into Set 2
insert into public.exam_set_questions (exam_set_id, question_id, position)
select
  (select id from public.exam_sets where title = 'CEE 2081 Memory-Based Sample' limit 1),
  q.id,
  row_number() over (order by q.id)
from public.questions q
where q.status = 'published' and q.source_type = 'memory_based'
on conflict do nothing;

-- 6. Compute Layer 1 Prediction Scores
select public.refresh_concept_predictions();
