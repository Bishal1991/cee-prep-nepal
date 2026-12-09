-- seed_cee_bank_v3.sql
-- Expanded, verified Nepal MEC CEE question bank (+52 questions -> 100 total published MCQs)
-- Official MEC CEE proportional ratio: 25 Physics, 25 Chemistry, 20 Botany, 20 Zoology, 10 MAT

-- 1. Additional Syllabus Chapters
insert into public.chapters (subject_id, name)
select s.id, ch.name
from public.subjects s
join (values
  ('Physics', 'Waves, Sound & SHM'),
  ('Physics', 'Nuclear & Atomic Physics'),
  ('Chemistry', 'Electrochemistry & Solutions'),
  ('Chemistry', 'Biomolecules & Polymers'),
  ('Botany', 'Microbiology, Fungi & Bryophytes'),
  ('Zoology', 'Human Endocrinology & Nervous System'),
  ('Zoology', 'Evolution & Human Immunity')
) as ch(subject_name, name) on ch.subject_name = s.name
on conflict (subject_id, name) do nothing;

-- 2. Additional Syllabus Concepts
insert into public.concepts (chapter_id, name)
select c.id, co.name
from public.chapters c
join (values
  ('Waves, Sound & SHM', 'Simple Pendulum & Doppler Effect'),
  ('Nuclear & Atomic Physics', 'Radioactive Decay & Bohr Model'),
  ('Optics & Wave Optics', 'Young Double Slit & Total Internal Reflection'),
  ('Electrochemistry & Solutions', 'Nernst Equation & Colligative Properties'),
  ('Biomolecules & Polymers', 'Carbohydrates, Amino Acids & Polymers'),
  ('Organic Reaction Mechanisms', 'Aromatic Electrophilic Substitution & Isomerism'),
  ('Microbiology, Fungi & Bryophytes', 'Virus Structure, Fungi & Alternation of Generations'),
  ('Genetics & Molecular Biology', 'Mendelian Ratios & Genetic Code'),
  ('Human Endocrinology & Nervous System', 'Pituitary, Thyroid & Synaptic Transmission'),
  ('Evolution & Human Immunity', 'Hardy-Weinberg Equilibrium & Immunoglobulins'),
  ('Logical & Analytical Reasoning', 'Venn Diagrams, Clocks & Calendars')
) as co(chapter_name, name) on co.chapter_name = c.name
on conflict (chapter_id, name) do nothing;

-- 3. Insert 52 Verified Questions (12 Physics, 14 Chemistry, 11 Botany, 11 Zoology, 4 MAT)
with new_q(concept_name, stem, options, correct_index, explanation, source_type, exam_year_bs, difficulty) as (
  values
  -- ================= PHYSICS (+12 -> 25 total) =================
  (
    'Simple Pendulum & Doppler Effect',
    'If the length of a simple pendulum is increased by $300\\%$, its time period increases by:',
    '["$50\\%$", "$100\\%$", "$200\\%$", "$300\\%$"]',
    1,
    'New length $L'' = L + 3L = 4L$. Since $T \\propto \\sqrt{L}$, $T'' = \\sqrt{4}T = 2T$, which is a $100\\%$ increase.',
    'memory_based', 2081, 1
  ),
  (
    'Simple Pendulum & Doppler Effect',
    'A particle executes SHM with amplitude $A$. At what displacement $x$ from the mean position is its kinetic energy equal to its potential energy?',
    '["$A/2$", "$A/\\sqrt{2}$", "$A/4$", "$\\sqrt{3}A/2$"]',
    1,
    'Setting $KE = PE$ gives $\\frac{1}{2}k(A^2 - x^2) = \\frac{1}{2}kx^2 \\implies 2x^2 = A^2 \\implies x = A/\\sqrt{2}$.',
    'memory_based', 2080, 2
  ),
  (
    'Simple Pendulum & Doppler Effect',
    'In the Doppler effect for sound, if a source moves towards a stationary observer at speed $v_s$, the apparent frequency heard by the observer:',
    '["Increases", "Decreases", "Remains unchanged", "Becomes zero"]',
    0,
    'When the source approaches a stationary observer, wavefronts compress and $f'' = f \\frac{v}{v - v_s} > f$, so the apparent frequency increases.',
    'memory_based', 2079, 1
  ),
  (
    'Young Double Slit & Total Internal Reflection',
    'In Young''s double-slit experiment, if the slit separation $d$ is halved and the screen distance $D$ is doubled, the fringe width $\\beta$ becomes:',
    '["Half", "Double", "Four times", "Unchanged"]',
    2,
    'Fringe width $\\beta = \\frac{\\lambda D}{d}$. Replacing $D \\to 2D$ and $d \\to d/2$ gives $\\beta'' = \\frac{\\lambda (2D)}{d/2} = 4\\beta$.',
    'memory_based', 2081, 1
  ),
  (
    'Young Double Slit & Total Internal Reflection',
    'The critical angle for light traveling from a medium of refractive index $\\mu = \\sqrt{2}$ into air is:',
    '["$30^\\circ$", "$45^\\circ$", "$60^\\circ$", "$90^\\circ$"]',
    1,
    'Using $\\sin i_c = 1/\\mu = 1/\\sqrt{2}$, the critical angle is $i_c = 45^\\circ$.',
    'memory_based', 2080, 1
  ),
  (
    'Lens Maker Formula & Power',
    'Two thin lenses of powers $+4\\text{ D}$ and $-2\\text{ D}$ are placed in contact. What is the focal length of the combination?',
    '["$+50\\text{ cm}$", "$-50\\text{ cm}$", "$+25\\text{ cm}$", "$+100\\text{ cm}$"]',
    0,
    'Net power $P = P_1 + P_2 = +4 - 2 = +2\\text{ D}$. Focal length $f = 1/P = 0.5\\text{ m} = +50\\text{ cm}$.',
    'memory_based', 2079, 1
  ),
  (
    'Radioactive Decay & Bohr Model',
    'A radioactive sample has a half-life of $10\\text{ days}$. What fraction of the initial nuclei remains undecayed after $30\\text{ days}$?',
    '["$1/2$", "$1/4$", "$1/8$", "$7/8$"]',
    2,
    'Number of half-lives $n = 30 / 10 = 3$. Remaining fraction $= (1/2)^3 = 1/8$.',
    'memory_based', 2081, 1
  ),
  (
    'Radioactive Decay & Bohr Model',
    'According to Bohr''s model of the hydrogen atom, the radius of the $n$-th stationary orbit is proportional to:',
    '["$n$", "$n^2$", "$1/n$", "$1/n^2$"]',
    1,
    'In Bohr''s model, $r_n = 0.529 \\times \\frac{n^2}{Z}\\text{ \\AA}$, so for hydrogen ($Z=1$), $r_n \\propto n^2$.',
    'memory_based', 2080, 1
  ),
  (
    'Photoelectric Effect & de Broglie',
    'The de Broglie wavelength $\\lambda$ of an electron accelerated from rest through a potential difference $V$ is proportional to:',
    '["$V$", "$\\sqrt{V}$", "$1/V$", "$1/\\sqrt{V}$"]',
    3,
    'Since $\\lambda = \\frac{h}{\\sqrt{2meV}}$, the de Broglie wavelength varies inversely with $\\sqrt{V}$.',
    'predicted', null, 2
  ),
  (
    'Escape Velocity & Orbital Speed',
    'What is the ratio of escape velocity ($v_e$) to the orbital velocity ($v_o$) of a satellite orbiting very close to the Earth''s surface?',
    '["$1 : \\sqrt{2}$", "$\\sqrt{2} : 1$", "$2 : 1$", "$1 : 2$"]',
    1,
    'Near Earth''s surface, $v_e = \\sqrt{2gR}$ and $v_o = \\sqrt{gR}$, so $v_e / v_o = \\sqrt{2} : 1$.',
    'memory_based', 2081, 1
  ),
  (
    'Gas Laws & Kinetic Theory',
    'In an isothermal expansion of an ideal gas, which thermodynamic quantity remains strictly zero?',
    '["Work done ($W$)", "Heat absorbed ($Q$)", "Change in internal energy ($\\Delta U$)", "Change in entropy ($\\Delta S$)"]',
    2,
    'Internal energy $U$ of an ideal gas depends only on temperature $T$. For an isothermal process ($\\Delta T = 0$), $\\Delta U = 0$.',
    'predicted', null, 1
  ),
  (
    'Kirchhoff Laws & Wheatstone Bridge',
    'Kirchhoff''s current law (junction rule) and voltage law (loop rule) are respectively based on the conservation of:',
    '["Energy and charge", "Charge and energy", "Momentum and charge", "Charge and momentum"]',
    1,
    'KCL reflects conservation of electric charge at a junction, while KVL reflects conservation of energy around a closed loop.',
    'memory_based', 2079, 1
  ),

  -- ================= CHEMISTRY (+14 -> 25 total) =================
  (
    'Nernst Equation & Colligative Properties',
    'Which of the following $0.1\\text{ M}$ aqueous solutions will exhibit the highest boiling point elevation (assuming complete dissociation)?',
    '["Glucose", "$\\text{NaCl}$", "$\\text{CaCl}_2$", "$\\text{Al}_2(\\text{SO}_4)_3$"]',
    3,
    'Boiling point elevation $\\Delta T_b = i K_b m$. Van''t Hoff factors: Glucose ($1$), $\\text{NaCl}$ ($2$), $\\text{CaCl}_2$ ($3$), $\\text{Al}_2(\\text{SO}_4)_3$ ($5$, highest).',
    'memory_based', 2081, 2
  ),
  (
    'Nernst Equation & Colligative Properties',
    'How many Faradays of electricity are required to deposit $1\\text{ mole}$ of $\\text{Al}$ from molten $\\text{Al}_2\\text{O}_3$?',
    '["$1\\text{ F}$", "$2\\text{ F}$", "$3\\text{ F}$", "$6\\text{ F}$"]',
    2,
    'Reduction is $\\text{Al}^{3+} + 3e^- \\to \\text{Al}$, requiring $3\\text{ moles}$ of electrons, i.e., $3\\text{ F}$ per mole of $\\text{Al}$.',
    'memory_based', 2080, 1
  ),
  (
    'Nernst Equation & Colligative Properties',
    'In the Nernst equation at $298\\text{ K}$, $E = E^\\circ - \\frac{0.0591}{n}\\log Q$, the constant $0.0591\\text{ V}$ equals:',
    '["$RT/F$", "$2.303 RT/F$", "$F/RT$", "$2.303 F/RT$"]',
    1,
    'Converting $\\ln Q$ to $\\log_{10} Q$ introduces $2.303$, and $\\frac{2.303 \\times 8.314 \\times 298}{96485} \\approx 0.0591\\text{ V}$.',
    'predicted', null, 2
  ),
  (
    'Mole Concept & pH Calculations',
    'What is the molarity of a solution prepared by dissolving $4\\text{ g}$ of $\\text{NaOH}$ (molar mass $40\\text{ g/mol}$) in enough water to make $500\\text{ mL}$ of solution?',
    '["$0.1\\text{ M}$", "$0.2\\text{ M}$", "$0.4\\text{ M}$", "$0.5\\text{ M}$"]',
    1,
    'Moles of $\\text{NaOH} = 4/40 = 0.1\\text{ mol}$. Volume $= 0.5\\text{ L}$. Molarity $M = 0.1 / 0.5 = 0.2\\text{ M}$.',
    'memory_based', 2081, 1
  ),
  (
    'Mole Concept & pH Calculations',
    'A buffer solution of $\\text{CH}_3\\text{COOH}$ ($pK_a = 4.76$) and $\\text{CH}_3\\text{COONa}$ has equal molar concentrations of acid and salt. Its pH is:',
    '["$4.76$", "$7.00$", "$9.24$", "$2.38$"]',
    0,
    'By the Henderson-Hasselbalch equation, $\\text{pH} = pK_a + \\log([\\text{Salt}]/[\\text{Acid}]) = 4.76 + \\log(1) = 4.76$.',
    'memory_based', 2080, 1
  ),
  (
    'Halogen Acids & Periodic Anomalies',
    'Which halogen has the most negative electron gain enthalpy (highest electron affinity)?',
    '["Fluorine ($\\text{F}$)", "Chlorine ($\\text{Cl}$)", "Bromine ($\\text{Br}$)", "Iodine ($\\text{I}$)"]',
    1,
    'Chlorine has a more negative electron gain enthalpy than fluorine because fluorine''s tiny $2p$ subshell causes strong inter-electronic repulsion.',
    'memory_based', 2081, 1
  ),
  (
    'Halogen Acids & Periodic Anomalies',
    'Which of the following molecules has a linear geometry with $sp$ hybridization on the central atom?',
    '["$\\text{H}_2\\text{O}$", "$\\text{SO}_2$", "$\\text{CO}_2$", "$\\text{NH}_3$"]',
    2,
    '$\\text{CO}_2$ ($\\text{O=C=O}$) has $2$ sigma bonds and $0$ lone pairs on carbon, giving $sp$ hybridization and a linear $180^\\circ$ geometry.',
    'memory_based', 2079, 1
  ),
  (
    'Crystal Field Splitting & Hybridization',
    'According to IUPAC rules, what is the coordination number of cobalt in $[\\text{Co(en)}_3]^{3+}$ (where en = ethylenediamine)?',
    '["$3$", "$4$", "$6$", "$2$"]',
    2,
    'Ethylenediamine (en) is a bidentate ligand donating $2$ pairs of electrons each. Three en ligands give a coordination number of $3 \\times 2 = 6$.',
    'memory_based', 2080, 2
  ),
  (
    'Aromatic Electrophilic Substitution & Isomerism',
    'Which of the following substituents on a benzene ring is a meta-directing and deactivating group?',
    '["$-\\text{OH}$", "$-\\text{CH}_3$", "$-\\text{NO}_2$", "$-\\text{NH}_2$"]',
    2,
    '$-\\text{NO}_2$ withdraws electron density strongly by both $-I$ and $-M$ effects, deactivating the ring and directing electrophiles to the meta position.',
    'memory_based', 2081, 1
  ),
  (
    'Aromatic Electrophilic Substitution & Isomerism',
    'Optical isomerism is exhibited by a carbon compound when it possesses:',
    '["A double bond", "A chiral (asymmetric) center without a plane of symmetry", "A benzene ring", "Only primary carbons"]',
    1,
    'A molecule with a chiral carbon (four different groups attached) and no internal plane/center of symmetry is non-superimposable on its mirror image and is optically active.',
    'memory_based', 2079, 1
  ),
  (
    'SN1 vs SN2 & Carbocation Stability',
    'The stability order of alkyl carbocations is:',
    '["$1^\\circ > 2^\\circ > 3^\\circ$", "$3^\\circ > 2^\\circ > 1^\\circ$", "$2^\\circ > 3^\\circ > 1^\\circ$", "$\\text{CH}_3^+ > 1^\\circ > 2^\\circ$"]',
    1,
    'Electron-donating $+I$ effect and hyperconjugation from alkyl groups stabilize carbocations in the order $3^\\circ > 2^\\circ > 1^\\circ > \\text{CH}_3^+$.',
    'memory_based', 2080, 1
  ),
  (
    'Carbohydrates, Amino Acids & Polymers',
    'Which of the following disaccharides is a non-reducing sugar?',
    '["Maltose", "Lactose", "Sucrose", "Cellobiose"]',
    2,
    'In sucrose, the glycosidic bond joins C1 of $\\alpha$-D-glucose to C2 of $\\beta$-D-fructose, locking both anomeric carbons so it cannot reduce Fehling''s or Tollens'' reagent.',
    'memory_based', 2081, 1
  ),
  (
    'Carbohydrates, Amino Acids & Polymers',
    'Nylon-6,6 is a condensation polymer synthesized from hexamethylenediamine and:',
    '["Terephthalic acid", "Adipic acid", "Caprolactam", "Acetic acid"]',
    1,
    'Nylon-6,6 is formed by condensation polymerization of 6-carbon hexamethylenediamine and 6-carbon adipic acid.',
    'predicted', null, 1
  ),
  (
    'First-Order Half-Life & Arrhenius',
    'For a first-order reaction, the half-life $t_{1/2}$ is related to the rate constant $k$ by:',
    '["$t_{1/2} = 0.693 / k$", "$t_{1/2} = 1 / (k[A]_0)$", "$t_{1/2} = [A]_0 / (2k)$", "$t_{1/2} = 0.693 k$"]',
    0,
    'First-order half-life is independent of initial concentration: $t_{1/2} = \\frac{\\ln 2}{k} \\approx \\frac{0.693}{k}$.',
    'memory_based', 2080, 1
  ),

  -- ================= BOTANY (+11 -> 20 total) =================
  (
    'Virus Structure, Fungi & Alternation of Generations',
    'Which group of plants is famously called the "amphibians of the plant kingdom" because they require water for fertilization?',
    '["Algae", "Bryophytes", "Gymnosperms", "Angiosperms"]',
    1,
    'Bryophytes (mosses and liverworts) grow on moist land but need external water for flagellated antherozoids to swim to the archegonium.',
    'memory_based', 2081, 1
  ),
  (
    'Virus Structure, Fungi & Alternation of Generations',
    'The cell wall of true fungi (Eumycota) is primarily composed of:',
    '["Cellulose", "Peptidoglycan", "Chitin", "Silica"]',
    2,
    'Fungal cell walls are made of chitin (a polymer of N-acetylglucosamine), unlike plant cell walls (cellulose) and bacterial walls (peptidoglycan).',
    'memory_based', 2080, 1
  ),
  (
    'Virus Structure, Fungi & Alternation of Generations',
    'Tobacco Mosaic Virus (TMV) contains which type of genetic material?',
    '["Double-stranded DNA", "Single-stranded DNA", "Single-stranded RNA", "Double-stranded RNA"]',
    2,
    'TMV is a rod-shaped plant virus with helically arranged capsomeres enclosing a single-stranded RNA (ssRNA) genome.',
    'memory_based', 2079, 1
  ),
  (
    'Mendelian Ratios & Genetic Code',
    'In a classical Mendelian dihybrid cross between two heterozygous individuals ($RrYy \\times RrYy$), the expected F2 phenotypic ratio is:',
    '["$3:1$", "$1:2:1$", "$9:3:3:1$", "$9:7$"]',
    2,
    'Independent assortment of two dominant-recessive traits produces the classic $9:3:3:1$ phenotypic ratio in F2.',
    'memory_based', 2081, 1
  ),
  (
    'Mendelian Ratios & Genetic Code',
    'Which mRNA codon acts as both the universal initiation (start) codon and codes for methionine in eukaryotes?',
    '["UAA", "UGA", "AUG", "UAG"]',
    2,
    'AUG is the start codon coding for methionine (formylmethionine in prokaryotes), whereas UAA, UAG, and UGA are stop codons.',
    'memory_based', 2080, 1
  ),
  (
    'Meiosis Prophase I & Crossing Over',
    'During mitosis, chromosomes align at the equatorial (metaphase) plate during which phase?',
    '["Prophase", "Metaphase", "Anaphase", "Telophase"]',
    1,
    'In metaphase, spindle fibers attach to kinetochores and align maximally condensed chromosomes at the cell equator — the best stage to study chromosome morphology.',
    'memory_based', 2079, 1
  ),
  (
    'C3 vs C4 Photosynthesis Pathways',
    'Kranz anatomy (prominent chloroplast-rich bundle sheath cells around vascular bundles) is a characteristic feature of:',
    '["C3 plants like wheat", "C4 plants like maize and sugarcane", "Bryophytes", "All aquatic hydrophytes"]',
    1,
    'C4 plants (maize, sugarcane, sorghum) exhibit Kranz anatomy to concentrate $\\text{CO}_2$ around RuBisCO and minimize photorespiration.',
    'memory_based', 2081, 1
  ),
  (
    'Plant Hormones & Photosynthetic Pigments',
    'Which gaseous plant hormone is widely used to accelerate fruit ripening?',
    '["Auxin", "Cytokinin", "Ethylene", "Gibberellin"]',
    2,
    'Ethylene ($\\text{C}_2\\text{H}_4$) is a gaseous phytohormone that triggers climacteric fruit ripening and leaf abscission.',
    'memory_based', 2080, 1
  ),
  (
    'Root Endodermis & Casparian Strips',
    'Which vascular tissue is primarily responsible for the translocation of sucrose from leaves to sinks in angiosperms?',
    '["Xylem vessels", "Phloem sieve tubes", "Sclerenchyma fibers", "Cork cambium"]',
    1,
    'Phloem sieve tube elements (assisted by companion cells) transport organic solutes like sucrose bidirectionally via mass flow.',
    'memory_based', 2079, 1
  ),
  (
    'DNA Replication & Lac Operon',
    'In the *E. coli* lac operon, allolactose (derived from lactose) acts as an:',
    '["Corepressor", "Inducer that inactivates the repressor", "RNA polymerase inhibitor", "Operator silencer"]',
    1,
    'Allolactose binds to the lac repressor protein, changing its shape so it detaches from the operator and allows transcription of *lacZ, lacY, lacA*.',
    'predicted', null, 2
  ),
  (
    'Population Ecology & Double Fertilization',
    'In an ecological pyramid of energy for any terrestrial or aquatic ecosystem, the shape is always:',
    '["Upright", "Inverted", "Spindle-shaped", "Irregular"]',
    0,
    'By the 10% law and the second law of thermodynamics, energy always decreases at higher trophic levels, so the pyramid of energy is strictly upright.',
    'predicted', null, 1
  ),

  -- ================= ZOOLOGY (+11 -> 20 total) =================
  (
    'Pituitary, Thyroid & Synaptic Transmission',
    'Which hormone is secreted by the posterior pituitary (neurohypophysis) to promote water reabsorption in renal collecting ducts?',
    '["Aldosterone", "Antidiuretic hormone (ADH / Vasopressin)", "Calcitonin", "Prolactin"]',
    1,
    'ADH (synthesized in the hypothalamus and released by the posterior pituitary) inserts aquaporin-2 channels into collecting duct cells to conserve water.',
    'memory_based', 2081, 1
  ),
  (
    'Pituitary, Thyroid & Synaptic Transmission',
    'The islets of Langerhans in the pancreas secrete insulin from which specific cell type?',
    '["Alpha ($\\alpha$) cells", "Beta ($\\beta$) cells", "Delta ($\\delta$) cells", "Acinar cells"]',
    1,
    'Pancreatic $\\beta$-cells secrete insulin (lowers blood glucose), while $\\alpha$-cells secrete glucagon (raises blood glucose).',
    'memory_based', 2080, 1
  ),
  (
    'Pituitary, Thyroid & Synaptic Transmission',
    'At the neuromuscular junction, the primary neurotransmitter released by motor neurons to trigger skeletal muscle contraction is:',
    '["Dopamine", "Acetylcholine", "GABA", "Serotonin"]',
    1,
    'Motor neuron terminals release acetylcholine (ACh), which binds nicotinic receptors on the motor end plate to depolarize the sarcolemma.',
    'memory_based', 2079, 1
  ),
  (
    'Hardy-Weinberg Equilibrium & Immunoglobulins',
    'Which class of human immunoglobulin is able to cross the placenta to provide passive immunity to the fetus?',
    '["IgA", "IgM", "IgG", "IgE"]',
    2,
    'IgG is the only monomeric immunoglobulin transported across the placenta via FcRn receptors, conferring maternal passive immunity to the newborn.',
    'memory_based', 2081, 1
  ),
  (
    'Hardy-Weinberg Equilibrium & Immunoglobulins',
    'In a population in Hardy-Weinberg equilibrium, if the frequency of a recessive allele $q$ is $0.2$, what is the frequency of heterozygous carriers ($2pq$)?',
    '["$0.04$", "$0.16$", "$0.32$", "$0.64$"]',
    2,
    'Since $p + q = 1$, $p = 0.8$. Heterozygote frequency $= 2pq = 2(0.8)(0.2) = 0.32$.',
    'memory_based', 2080, 2
  ),
  (
    'Hardy-Weinberg Equilibrium & Immunoglobulins',
    'Which immunoglobulin is most abundant in colostrum (first breast milk) and mucosal secretions?',
    '["IgG", "IgA", "IgD", "IgE"]',
    1,
    'Secretory IgA (dimeric) protects mucosal surfaces of the respiratory, GI, and urogenital tracts and is abundant in colostrum.',
    'predicted', null, 1
  ),
  (
    'Coelom & Symmetry Classification',
    'Flame cells (solenocytes) are the characteristic excretory and osmoregulatory structures of:',
    '["Annelida", "Platyhelminthes", "Arthropoda", "Mollusca"]',
    1,
    'Platyhelminthes (flatworms like *Taenia* and *Planaria*) use protonephridia with ciliated flame cells for excretion and osmoregulation.',
    'memory_based', 2081, 1
  ),
  (
    'Coelom & Symmetry Classification',
    'Which phylum is characterized by a pseudocoelom (false body cavity not completely lined by mesoderm)?',
    '["Platyhelminthes", "Aschelminthes (Nematoda)", "Annelida", "Arthropoda"]',
    1,
    'Roundworms (Nematoda / Aschelminthes, e.g., *Ascaris*) are pseudocoelomates; Platyhelminthes are acoelomates, and Annelida onward are eucoelomates.',
    'memory_based', 2080, 1
  ),
  (
    'Cardiac Cycle & ECG Waves',
    'In a normal human electrocardiogram (ECG), the QRS complex represents:',
    '["Atrial depolarization", "Ventricular depolarization", "Ventricular repolarization", "Atrial repolarization"]',
    1,
    'P wave = atrial depolarization, QRS complex = ventricular depolarization, and T wave = ventricular repolarization.',
    'memory_based', 2081, 1
  ),
  (
    'Cardiac Conduction & Musculoskeletal System',
    'The functional contractile unit of a striated skeletal muscle fiber located between two successive Z-lines is called a:',
    '["Myofibril", "Sarcomere", "Sarcolemma", "Motor unit"]',
    1,
    'A sarcomere extends from one Z-disc to the next and contains overlapping actin (thin) and myosin (thick) filaments.',
    'memory_based', 2079, 1
  ),
  (
    'Plasmodium Lifecycle & Frog Respiration',
    'In earthworm (*Pheretima posthuma*), which specialized structure in the intestine increases the surface area for absorption?',
    '["Gizzard", "Typhlosole", "Clitellum", "Calciferous gland"]',
    1,
    'The typhlosole is a dorsal internal fold of the earthworm intestine (from segment 26 onward) that increases absorptive surface area.',
    'predicted', null, 1
  ),

  -- ================= MAT (+4 -> 10 total) =================
  (
    'Venn Diagrams, Clocks & Calendars',
    'What is the acute angle between the hour hand and the minute hand of a clock at $3:30$?',
    '["$60^\\circ$", "$75^\\circ$", "$90^\\circ$", "$105^\\circ$"]',
    1,
    'Formula: $\\theta = |30H - 5.5M| = |30(3) - 5.5(30)| = |90 - 165| = 75^\\circ$.',
    'memory_based', 2081, 1
  ),
  (
    'Venn Diagrams, Clocks & Calendars',
    'In a class of $50$ students, $30$ study Biology, $25$ study Physics, and $10$ study both. How many students study neither Biology nor Physics?',
    '["$5$", "$10$", "$15$", "$20$"]',
    0,
    'By inclusion-exclusion, $|B \\cup P| = 30 + 25 - 10 = 45$. Students studying neither $= 50 - 45 = 5$.',
    'memory_based', 2080, 1
  ),
  (
    'Alternating & Difference-of-Differences Series',
    'Find the missing number in the series: $2, 6, 12, 20, 30, ?$',
    '["$38$", "$40$", "$42$", "$44$"]',
    2,
    'Differences increase by $+2$: $+4, +6, +8, +10, +12$. Thus $30 + 12 = 42$ (also $n(n+1)$ for $n=6$).',
    'memory_based', 2081, 1
  ),
  (
    'Syllogisms & Blood Relations',
    'Pointing to a photograph, Rita said, "He is the son of the only son of my grandfather." How is the man in the photograph related to Rita?',
    '["Father", "Uncle", "Brother", "Cousin"]',
    2,
    'The only son of Rita''s grandfather is Rita''s father, and the son of Rita''s father is Rita''s brother.',
    'predicted', null, 1
  )
)
insert into public.questions (concept_id, stem, options, correct_index, explanation, source_type, exam_year_bs, difficulty, status)
select co.id, nq.stem, nq.options::jsonb, nq.correct_index, nq.explanation, nq.source_type, nq.exam_year_bs, nq.difficulty, 'published'
from new_q nq
join public.concepts co on co.name = nq.concept_name
where not exists (
  select 1 from public.questions existing where existing.stem = nq.stem
);

-- 4. Create 100-MCQ Half-Length Grand Mock Exam Set (Proportional 25P / 25C / 20B / 20Z / 10M)
insert into public.exam_sets (title, description, set_type, duration_minutes, negative_mark, is_published)
select
  'CEE 100-MCQ Half-Length Grand Mock',
  'Proportional MEC CEE Grand Mock (25 Physics, 25 Chemistry, 20 Botany, 20 Zoology, 10 MAT) in 90 minutes with -0.25 negative marking.',
  'past_paper',
  90,
  0.25,
  true
where not exists (
  select 1 from public.exam_sets where title = 'CEE 100-MCQ Half-Length Grand Mock'
);

insert into public.exam_set_questions (exam_set_id, question_id, position)
select
  (select id from public.exam_sets where title = 'CEE 100-MCQ Half-Length Grand Mock' limit 1),
  q.id,
  row_number() over (order by s.display_order, q.id)
from public.questions q
join public.concepts co on co.id = q.concept_id
join public.chapters ch on ch.id = co.chapter_id
join public.subjects s on s.id = ch.subject_id
where q.status = 'published'
on conflict do nothing;

-- 5. Refresh the AI-Predicted Mini-Mock with newly added predicted questions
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

-- 6. Recompute Layer 1 Prediction Scores across all 100 questions
select public.refresh_concept_predictions();
