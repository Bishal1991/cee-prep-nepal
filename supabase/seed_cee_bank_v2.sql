-- seed_cee_bank_v2.sql
-- Expanded, verified Nepal MEC CEE question bank (+38 questions across all 5 subjects)

-- 1. Additional Syllabus Chapters
insert into public.chapters (subject_id, name)
select s.id, ch.name
from public.subjects s
join (values
  ('Physics', 'Heat & Thermodynamics'),
  ('Chemistry', 'Stoichiometry & Ionic Equilibrium'),
  ('Chemistry', 'Periodic Trends & Inorganic Chemistry'),
  ('Chemistry', 'Hydrocarbons & Carbonyl Compounds'),
  ('Botany', 'Cell Division & Cytology'),
  ('Botany', 'Ecology & Plant Reproduction'),
  ('Zoology', 'Type Studies (Plasmodium, Frog, Earthworm)'),
  ('MAT', 'Quantitative Aptitude & Word Problems'),
  ('MAT', 'Coding-Decoding & Direction Sense')
) as ch(subject_name, name) on ch.subject_name = s.name
on conflict (subject_id, name) do nothing;

-- 2. Additional Syllabus Concepts
insert into public.concepts (chapter_id, name)
select c.id, co.name
from public.chapters c
join (values
  ('Mechanics & Gravitation', 'Projectile Motion & Range'),
  ('Mechanics & Gravitation', 'Work, Energy & Spring PE'),
  ('Heat & Thermodynamics', 'Gas Laws & Kinetic Theory'),
  ('Electricity & Magnetism', 'Resistance Stretching & Galvanometer Shunt'),
  ('Electricity & Magnetism', 'Transformers & Capacitors'),
  ('Stoichiometry & Ionic Equilibrium', 'Mole Concept & pH Calculations'),
  ('Periodic Trends & Inorganic Chemistry', 'Halogen Acids & Periodic Anomalies'),
  ('Hydrocarbons & Carbonyl Compounds', 'Name Reactions & Functional Group Tests'),
  ('Cell Division & Cytology', 'Meiosis Prophase I & Crossing Over'),
  ('Ecology & Plant Reproduction', 'Population Ecology & Double Fertilization'),
  ('Plant Physiology', 'Plant Hormones & Photosynthetic Pigments'),
  ('Plant Anatomy & Taxonomy', 'Root Endodermis & Casparian Strips'),
  ('Animal Kingdom & Phyla', 'Protozoa, Mollusca & Echinodermata Traits'),
  ('Type Studies (Plasmodium, Frog, Earthworm)', 'Plasmodium Lifecycle & Frog Respiration'),
  ('Human Physiology', 'Cardiac Conduction & Musculoskeletal System'),
  ('Quantitative Aptitude & Word Problems', 'Age Ratios & Train Speed-Distance'),
  ('Coding-Decoding & Direction Sense', 'Letter Shift Coding & Direction Displacement')
) as co(chapter_name, name) on co.chapter_name = c.name
on conflict (chapter_id, name) do nothing;

-- 3. Insert 38 Verified Questions (idempotent by stem check)
with new_q(concept_name, stem, options, correct_index, explanation, source_type, exam_year_bs, difficulty) as (
  values
  -- PHYSICS (10)
  (
    'Projectile Motion & Range',
    'If the velocity of a projectile at maximum height is half of its initial velocity $u$, what is its horizontal range?',
    '["$u^2 / g$", "$\\frac{\\sqrt{3}u^2}{2g}$", "$\\frac{\\sqrt{3}u^2}{g}$", "$\\frac{2u^2}{g}$"]',
    1,
    'At maximum height, $v = u\\cos\\theta = u/2 \\implies \\theta = 60^\\circ$. Horizontal range $R = \\frac{u^2 \\sin(120^\\circ)}{g} = \\frac{\\sqrt{3}u^2}{2g}$.',
    'memory_based', 2081, 2
  ),
  (
    'Work, Energy & Spring PE',
    'Two bodies of masses $4\\text{ kg}$ and $16\\text{ kg}$ move with the same kinetic energy. What is the ratio of their linear momenta?',
    '["$1:2$", "$2:1$", "$4:1$", "$1:4$"]',
    0,
    'Momentum $p = \\sqrt{2mK}$. For equal kinetic energy $K$, $p_1 / p_2 = \\sqrt{m_1 / m_2} = \\sqrt{4/16} = 1:2$.',
    'memory_based', 2080, 1
  ),
  (
    'Work, Energy & Spring PE',
    'A spring of force constant $100\\text{ N/m}$ stores $0.5\\text{ J}$ of elastic potential energy. The extension produced in the spring is:',
    '["$10\\text{ cm}$", "$1\\text{ cm}$", "$0.1\\text{ cm}$", "$2\\text{ cm}$"]',
    0,
    'Using $PE = \\frac{1}{2}kx^2$, we get $0.5 = 50x^2 \\implies x^2 = 0.01 \\implies x = 0.1\\text{ m} = 10\\text{ cm}$.',
    'memory_based', 2079, 1
  ),
  (
    'Projectile Motion & Range',
    'A projectile is launched with initial kinetic energy $E$ at an angle of $60^\\circ$ with the vertical. Its kinetic energy at the highest point is:',
    '["$E/4$", "$3E/4$", "$E/2$", "$0$"]',
    1,
    'An angle of $60^\\circ$ with the vertical equals $30^\\circ$ with the horizontal. At the top, $K = E\\cos^2(30^\\circ) = E(\\sqrt{3}/2)^2 = 3E/4$.',
    'memory_based', 2080, 2
  ),
  (
    'Gas Laws & Kinetic Theory',
    'At constant temperature, by what percentage must the pressure of an ideal gas be increased to decrease its volume by $10\\%$?',
    '["$9.5\\%$", "$11.11\\%$", "$10\\%$", "$12.5\\%$"]',
    1,
    'By Boyle''s law, $P_1 V_1 = P_2 (0.9 V_1) \\implies P_2 = P_1 / 0.9 \\approx 1.111 P_1$, a $11.11\\%$ increase.',
    'memory_based', 2081, 2
  ),
  (
    'Gas Laws & Kinetic Theory',
    'If the pressure of an ideal gas in a closed vessel is $P$, its translational kinetic energy per unit volume is:',
    '["$\\frac{3}{2}P$", "$P$", "$\\frac{1}{2}P$", "$3P$"]',
    0,
    'From kinetic theory, $P = \\frac{2}{3}(E/V)$, therefore translational kinetic energy per unit volume $E/V = \\frac{3}{2}P$.',
    'memory_based', 2079, 1
  ),
  (
    'Resistance Stretching & Galvanometer Shunt',
    'If a metallic wire is stretched uniformly so its length increases by $0.1\\%$, the percentage increase in its resistance is:',
    '["$0.2\\%$", "$0.1\\%$", "$0.3\\%$", "$0.4\\%$"]',
    0,
    'At constant volume, $R \\propto l^2$. For small changes, $\\Delta R / R = 2(\\Delta l / l) = 2 \\times 0.1\\% = 0.2\\%$.',
    'memory_based', 2081, 1
  ),
  (
    'Resistance Stretching & Galvanometer Shunt',
    'A galvanometer of resistance $0.8\\,\\Omega$ gives full-scale deflection at $1\\text{ A}$. What shunt resistance is needed to extend its range to $10\\text{ A}$?',
    '["$0.9\\,\\Omega$", "$0.09\\,\\Omega$", "$9\\,\\Omega$", "$0.8\\,\\Omega$"]',
    1,
    'Shunt $S = \\frac{I_g G}{I - I_g} = \\frac{1 \\times 0.8}{10 - 1} = \\frac{0.8}{9} \\approx 0.089\\,\\Omega \\approx 0.09\\,\\Omega$.',
    'memory_based', 2080, 2
  ),
  (
    'Transformers & Capacitors',
    'An ideal transformer has primary voltage $200\\text{ V}$ and turns ratio $N_p : N_s = 1 : 3$. What is the secondary voltage?',
    '["$100\\text{ V}$", "$66.7\\text{ V}$", "$300\\text{ V}$", "$600\\text{ V}$"]',
    3,
    'For an ideal transformer, $V_s / V_p = N_s / N_p = 3/1$, so $V_s = 3 \\times 200 = 600\\text{ V}$.',
    'memory_based', 2079, 1
  ),
  (
    'Transformers & Capacitors',
    'A $10\\,\\mu\\text{F}$ air-filled parallel plate capacitor is completely filled with a dielectric slab of dielectric constant $K = 5$. Its new capacitance is:',
    '["$2\\,\\mu\\text{F}$", "$15\\,\\mu\\text{F}$", "$50\\,\\mu\\text{F}$", "$100\\,\\mu\\text{F}$"]',
    2,
    'Filling the entire plate separation with a dielectric multiplies capacitance by $K$: $C'' = K C = 5 \\times 10 = 50\\,\\mu\\text{F}$.',
    'predicted', null, 1
  ),

  -- CHEMISTRY (9)
  (
    'Mole Concept & pH Calculations',
    'How many moles are present in $22\\text{ g}$ of carbon dioxide ($\\text{CO}_2$, molar mass $44\\text{ g/mol}$)?',
    '["$0.25\\text{ mol}$", "$0.5\\text{ mol}$", "$1.0\\text{ mol}$", "$2.0\\text{ mol}$"]',
    1,
    'Number of moles $n = \\text{mass} / \\text{molar mass} = 22 / 44 = 0.5\\text{ mol}$.',
    'memory_based', 2080, 1
  ),
  (
    'Mole Concept & pH Calculations',
    'What is the pH of a $1 \\times 10^{-4}\\text{ M}$ aqueous solution of a strong monoprotic acid at $25^\\circ\\text{C}$?',
    '["$2$", "$3$", "$4$", "$10$"]',
    2,
    'A strong monoprotic acid dissociates completely, so $[\\text{H}^+] = 10^{-4}\\text{ M}$ and $\\text{pH} = -\\log(10^{-4}) = 4$.',
    'memory_based', 2081, 1
  ),
  (
    'Halogen Acids & Periodic Anomalies',
    'Among the hydrogen halides, which of the following is the weakest acid in aqueous solution?',
    '["$\\text{HF}$", "$\\text{HCl}$", "$\\text{HBr}$", "$\\text{HI}$"]',
    0,
    'Acid strength increases down group 17 ($\\text{HF} < \\text{HCl} < \\text{HBr} < \\text{HI}$) because the H–F bond has the highest bond dissociation enthalpy.',
    'memory_based', 2080, 1
  ),
  (
    'Crystal Field Splitting & Hybridization',
    'What is the spin-only magnetic moment of $\\text{Fe}^{3+}$ ($Z = 26$) in Bohr Magnetons (BM)?',
    '["$1.73\\text{ BM}$", "$3.87\\text{ BM}$", "$4.90\\text{ BM}$", "$5.92\\text{ BM}$"]',
    3,
    '$\\text{Fe}^{3+}$ has a $3d^5$ configuration with $n = 5$ unpaired electrons. $\\mu = \\sqrt{n(n+2)} = \\sqrt{35} \\approx 5.92\\text{ BM}$.',
    'memory_based', 2081, 2
  ),
  (
    'Name Reactions & Functional Group Tests',
    'Which of the following aldehydes undergoes the Cannizzaro reaction when heated with concentrated $\\text{NaOH}$?',
    '["Formaldehyde ($\\text{HCHO}$)", "Acetaldehyde ($\\text{CH}_3\\text{CHO}$)", "Propanal", "Butanal"]',
    0,
    'Cannizzaro reaction occurs in aldehydes lacking an $\\alpha$-hydrogen. Formaldehyde ($\\text{HCHO}$) has no $\\alpha$-hydrogen.',
    'memory_based', 2079, 1
  ),
  (
    'Name Reactions & Functional Group Tests',
    'Terminal alkynes can be distinguished from internal alkynes using which reagent?',
    '["Bromine water", "Ammoniacal $\\text{AgNO}_3$", "Cold dilute $\\text{KMnO}_4$", "Lucas reagent"]',
    1,
    'Terminal alkynes possess an acidic sp-hybridized C–H proton and form a white silver acetylide precipitate with ammoniacal $\\text{AgNO}_3$.',
    'memory_based', 2080, 2
  ),
  (
    'First-Order Half-Life & Arrhenius',
    'What is the SI-derived concentration unit of the rate constant $k$ for a zero-order reaction?',
    '["$\\text{mol L}^{-1}\\text{ s}^{-1}$", "$\\text{s}^{-1}$", "$\\text{L mol}^{-1}\\text{ s}^{-1}$", "$\\text{L}^2\\text{ mol}^{-2}\\text{ s}^{-1}$"]',
    0,
    'For zero-order kinetics, $\\text{Rate} = k[A]^0 = k$, so $k$ has the same units as reaction rate: $\\text{mol L}^{-1}\\text{ s}^{-1}$.',
    'memory_based', 2081, 1
  ),
  (
    'Crystal Field Splitting & Hybridization',
    'What is the oxidation state of iron in potassium ferrocyanide, $\\text{K}_4[\\text{Fe(CN)}_6]$?',
    '["$+1$", "$+2$", "$+3$", "$+4$"]',
    1,
    'Let Fe oxidation state be $x$: $4(+1) + x + 6(-1) = 0 \\implies x = +2$.',
    'memory_based', 2079, 1
  ),
  (
    'Name Reactions & Functional Group Tests',
    'Which class of amines gives a foul-smelling isocyanide product in the Carbylamine test?',
    '["Primary amines only", "Secondary amines only", "Tertiary amines only", "All aliphatic amines"]',
    0,
    'Only primary ($1^\\circ$) aliphatic and aromatic amines react with $\\text{CHCl}_3$ and alcoholic $\\text{KOH}$ to form foul-smelling isocyanides.',
    'predicted', null, 1
  ),

  -- BOTANY (7)
  (
    'Meiosis Prophase I & Crossing Over',
    'Crossing over (exchange of genetic material between non-sister chromatids) occurs during which sub-stage of Prophase I?',
    '["Leptotene", "Zygotene", "Pachytene", "Diakinesis"]',
    2,
    'Synapsis occurs in zygotene, while crossing over catalyzed by recombinase occurs in pachytene of Meiosis I.',
    'memory_based', 2081, 1
  ),
  (
    'Plant Hormones & Photosynthetic Pigments',
    'Which photosynthetic pigment acts as the universal primary reaction-center pigment in oxygenic photosynthesis?',
    '["Chlorophyll b", "Chlorophyll a", "Beta-carotene", "Xanthophyll"]',
    1,
    'Chlorophyll a forms the reaction centers (P680 and P700) that convert light energy into chemical energy; other pigments are accessory.',
    'memory_based', 2080, 1
  ),
  (
    'DNA Replication & Lac Operon',
    'Okazaki fragments are short DNA segments synthesized during:',
    '["Transcription", "Translation", "DNA replication on the lagging strand", "Reverse transcription"]',
    2,
    'Because DNA polymerase synthesizes only in the $5'' \\to 3''$ direction, the lagging strand is made discontinuously as Okazaki fragments.',
    'memory_based', 2081, 1
  ),
  (
    'Root Endodermis & Casparian Strips',
    'Suberized Casparian strips that regulate apoplastic water entry into the stele are found in the root:',
    '["Epidermis", "Cortex", "Endodermis", "Pericycle"]',
    2,
    'Casparian strips are waterproof suberin bands on radial and tangential walls of endodermal cells, forcing symplastic transport.',
    'memory_based', 2079, 1
  ),
  (
    'Population Ecology & Double Fertilization',
    'Double fertilization (syngamy + triple fusion) is a unique defining feature of:',
    '["Gymnosperms", "Angiosperms", "Pteridophytes", "Bryophytes"]',
    1,
    'Only angiosperms perform double fertilization, producing a diploid zygote ($2n$) and a triploid primary endosperm nucleus ($3n$).',
    'memory_based', 2080, 1
  ),
  (
    'Population Ecology & Double Fertilization',
    'The maximum sustainable population size that a given habitat can support indefinitely is called its:',
    '["Biotic potential", "Carrying capacity", "Standing crop", "Ecological niche"]',
    1,
    'Carrying capacity ($K$) is the upper limit of population size in the logistic growth model $\\frac{dN}{dt} = rN(\\frac{K-N}{K})$.',
    'memory_based', 2081, 1
  ),
  (
    'Plant Hormones & Photosynthetic Pigments',
    'Which phytohormone is known as the "stress hormone" because it triggers stomatal closure during drought?',
    '["Auxin", "Gibberellin", "Abscisic acid (ABA)", "Cytokinin"]',
    2,
    'Abscisic acid (ABA) induces $\\text{K}^+$ efflux from guard cells during water stress, causing stomata to close and conserve water.',
    'predicted', null, 1
  ),

  -- ZOOLOGY (7)
  (
    'Protozoa, Mollusca & Echinodermata Traits',
    'The classical classification of Phylum Protozoa into classes is primarily based on their:',
    '["Mode of nutrition", "Locomotory organelles", "Excretory structures", "Habitat"]',
    1,
    'Protozoa are grouped by locomotory organelles: pseudopodia (Rhizopoda), flagella (Mastigophora), cilia (Ciliata), or none (Sporozoa).',
    'memory_based', 2081, 1
  ),
  (
    'Protozoa, Mollusca & Echinodermata Traits',
    'The Organ of Bojanus functions in excretion and osmoregulation in which phylum?',
    '["Arthropoda", "Annelida", "Mollusca", "Echinodermata"]',
    2,
    'Organ of Bojanus (metanephridia) is the characteristic excretory organ found in mollusks such as bivalves (*Unio*, *Pila*).',
    'memory_based', 2080, 2
  ),
  (
    'Protozoa, Mollusca & Echinodermata Traits',
    'A water vascular (ambulacral) system with tube feet is a distinctive feature of:',
    '["Porifera", "Echinodermata", "Cnidaria", "Platyhelminthes"]',
    1,
    'Echinoderms (e.g., starfish) possess a unique coelomic water vascular system used for locomotion, feeding, and respiration.',
    'memory_based', 2079, 1
  ),
  (
    'Plasmodium Lifecycle & Frog Respiration',
    'The infective stage of *Plasmodium vivax* transmitted to humans by a female *Anopheles* mosquito is the:',
    '["Trophozoite", "Sporozoite", "Merozoite", "Gametocyte"]',
    1,
    'Sporozoites stored in the salivary glands of an infected female *Anopheles* mosquito enter human blood during a bite and infect liver cells.',
    'memory_based', 2081, 1
  ),
  (
    'Cardiac Conduction & Musculoskeletal System',
    'Which structure acts as the natural pacemaker of the human heart?',
    '["AV node", "SA node", "Bundle of His", "Purkinje fibers"]',
    1,
    'The sinoatrial (SA) node in the right atrium generates the fastest intrinsic action potentials (70–75 bpm), setting the heart rate.',
    'memory_based', 2080, 1
  ),
  (
    'Cardiac Conduction & Musculoskeletal System',
    'Which of the following is a primary muscle of mastication (jaw closure)?',
    '["Biceps brachii", "Masseter", "Deltoid", "Sartorius"]',
    1,
    'The masseter (along with temporalis and pterygoids) elevates the mandible during chewing and is innervated by the mandibular nerve ($V_3$).',
    'memory_based', 2079, 1
  ),
  (
    'Plasmodium Lifecycle & Frog Respiration',
    'Which of the following is NOT a respiratory organ in a fully metamorphosed adult frog?',
    '["Moist skin", "Lungs", "Gills", "Buccopharyngeal lining"]',
    2,
    'Adult frogs use cutaneous (skin), pulmonary (lungs), and buccopharyngeal respiration. Gills exist only in larval tadpoles.',
    'predicted', null, 1
  ),

  -- MAT (5)
  (
    'Age Ratios & Train Speed-Distance',
    'The present ages of A and B are in the ratio $3:4$. After $5$ years, the ratio becomes $4:5$. What is the present age of A?',
    '["$10\\text{ years}$", "$15\\text{ years}$", "$20\\text{ years}$", "$25\\text{ years}$"]',
    1,
    'Let ages be $3x$ and $4x$. Then $\\frac{3x+5}{4x+5} = \\frac{4}{5} \\implies 15x + 25 = 16x + 20 \\implies x = 5$. Thus A = $3(5) = 15$ years.',
    'memory_based', 2081, 1
  ),
  (
    'Age Ratios & Train Speed-Distance',
    'A train moving at $60\\text{ km/hr}$ crosses a stationary pole in $9\\text{ seconds}$. What is the length of the train?',
    '["$120\\text{ m}$", "$150\\text{ m}$", "$180\\text{ m}$", "$200\\text{ m}$"]',
    1,
    'Convert speed: $60 \\times \\frac{5}{18} = \\frac{50}{3}\\text{ m/s}$. Length = $\\text{speed} \\times \\text{time} = \\frac{50}{3} \\times 9 = 150\\text{ m}$.',
    'memory_based', 2080, 1
  ),
  (
    'Alternating & Difference-of-Differences Series',
    'Complete the letter-pair series: $\\text{AZ}, \\text{CX}, \\text{EV}, ?$',
    '["GT", "HS", "FU", "IR"]',
    0,
    'First letters advance by $+2$ ($A \\to C \\to E \\to G$) while second letters move back by $-2$ ($Z \\to X \\to V \\to T$), giving GT.',
    'memory_based', 2081, 1
  ),
  (
    'Letter Shift Coding & Direction Displacement',
    'In a certain code, MEDICAL is written as NFEJDBM. How is NURSE written in the same code?',
    '["OVSTF", "OVSUF", "NVSTF", "OVTSE"]',
    0,
    'Each letter is shifted forward by $+1$ in the alphabet: $N \\to O, U \\to V, R \\to S, S \\to T, E \\to F \\implies$ OVSTF.',
    'memory_based', 2079, 1
  ),
  (
    'Letter Shift Coding & Direction Displacement',
    'A student walks $5\\text{ km}$ North, turns right and walks $4\\text{ km}$, then turns right again and walks $5\\text{ km}$. Which direction are they facing and how far are they from the start?',
    '["South, $4\\text{ km}$", "North, $4\\text{ km}$", "East, $9\\text{ km}$", "West, $4\\text{ km}$"]',
    0,
    'North $5\\text{ km}$, East $4\\text{ km}$, then South $5\\text{ km}$ cancels the North-South leg, leaving them $4\\text{ km}$ East of start and facing South.',
    'memory_based', 2080, 1
  )
)
insert into public.questions (concept_id, stem, options, correct_index, explanation, source_type, exam_year_bs, difficulty, status)
select co.id, nq.stem, nq.options::jsonb, nq.correct_index, nq.explanation, nq.source_type, nq.exam_year_bs, nq.difficulty, 'published'
from new_q nq
join public.concepts co on co.name = nq.concept_name
where not exists (
  select 1 from public.questions existing where existing.stem = nq.stem
);

-- 4. Create Full-Subject Mini-Mock Exam Set (All 48 published questions across 5 subjects)
insert into public.exam_sets (title, description, set_type, duration_minutes, negative_mark, is_published)
select
  'CEE Full-Subject Mini-Mock (48 Qs)',
  'Balanced 5-subject CEE practice test (Physics, Chemistry, Botany, Zoology & MAT) with verified explanations and -0.25 negative marking.',
  'past_paper',
  45,
  0.25,
  true
where not exists (
  select 1 from public.exam_sets where title = 'CEE Full-Subject Mini-Mock (48 Qs)'
);

insert into public.exam_set_questions (exam_set_id, question_id, position)
select
  (select id from public.exam_sets where title = 'CEE Full-Subject Mini-Mock (48 Qs)' limit 1),
  q.id,
  row_number() over (order by s.display_order, q.id)
from public.questions q
join public.concepts co on co.id = q.concept_id
join public.chapters ch on ch.id = co.chapter_id
join public.subjects s on s.id = ch.subject_id
where q.status = 'published'
on conflict do nothing;

-- Also refresh the AI-Predicted Mini-Mock to include all published predicted questions
insert into public.exam_set_questions (exam_set_id, question_id, position)
select
  es.id,
  q.id,
  (select coalesce(max(position), 0) from public.exam_set_questions where exam_set_id = es.id)
    + row_number() over (order by q.id)
from public.exam_sets es
join public.questions q on q.status = 'published' and q.source_type = 'predicted'
where es.title = 'AI-Predicted High-Yield Mini-Mock'
  and not exists (
    select 1 from public.exam_set_questions eq
    where eq.exam_set_id = es.id and eq.question_id = q.id
  )
on conflict do nothing;

-- 5. Recompute Layer 1 Prediction Scores across the expanded bank
select public.refresh_concept_predictions();
