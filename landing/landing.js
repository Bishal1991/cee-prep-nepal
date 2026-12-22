/* CEE Prep Nepal — Landing Page Interactivity */
(function () {
  // 1. Mobile navigation drawer
  const menuBtn = document.getElementById('nav-menu-btn');
  const sheet = document.getElementById('mobile-sheet');
  if (menuBtn && sheet) {
    menuBtn.addEventListener('click', () => {
      const open = sheet.classList.toggle('is-open');
      menuBtn.setAttribute('aria-expanded', String(open));
    });
    sheet.querySelectorAll('a').forEach((link) => {
      link.addEventListener('click', () => {
        sheet.classList.remove('is-open');
        menuBtn.setAttribute('aria-expanded', 'false');
      });
    });
  }

  // 2. Hero Live Playable MEC CEE Questions
  const sampleQuestions = [
    {
      tag: 'MEC CEE 2081 BS · Physics',
      chapter: 'Rotational Dynamics',
      stem: 'A solid sphere rolls without slipping down an inclined plane of angle θ. What is the ratio of its translational kinetic energy to total kinetic energy?',
      options: ['2 : 5', '5 : 7', '2 : 7', '7 : 5'],
      correct: 1,
      explain:
        'For a solid sphere, I = (2/5)mR². Total KE = (1/2)mv²(1 + 2/5) = (7/10)mv². Ratio K_trans / K_total = (1/2) / (7/10) = 5 : 7.',
    },
    {
      tag: 'MEC CEE 2082 BS · Chemistry',
      chapter: 'Chemical Bonding',
      stem: 'Which of the following species has a square planar molecular geometry according to VSEPR theory?',
      options: ['SF₄', 'XeF₄', 'BF₄⁻', 'NH₄⁺'],
      correct: 1,
      explain:
        'XeF₄ has 4 bond pairs and 2 lone pairs (sp³d² octahedral electron geometry). The two lone pairs occupy opposite axial positions, leaving a square planar shape.',
    },
    {
      tag: 'MEC CEE 2080 BS · Botany',
      chapter: 'Plant Physiology',
      stem: 'In C₄ plants such as maize and sugarcane, the primary CO₂ acceptor in mesophyll cells is:',
      options: ['RuBP', 'PEP (Phosphoenolpyruvate)', '3-PGA', 'Oxaloacetic acid'],
      correct: 1,
      explain:
        'In C₄ photosynthesis, PEP carboxylase fixes atmospheric CO₂ onto 3-carbon PEP inside mesophyll cells to form 4-carbon oxaloacetic acid (OAA).',
    },
    {
      tag: 'MEC CEE 2081 BS · Zoology',
      chapter: 'Human Physiology',
      stem: 'In a standard human electrocardiogram (ECG), the QRS complex directly represents:',
      options: [
        'Atrial depolarization',
        'Ventricular depolarization',
        'Ventricular repolarization',
        'Atrial repolarization',
      ],
      correct: 1,
      explain:
        'P wave marks atrial depolarization, the QRS complex marks rapid ventricular depolarization, and the T wave marks ventricular repolarization.',
    },
    {
      tag: 'MEC CEE 2082 BS · MAT',
      chapter: 'Number Series',
      stem: 'Find the missing term in the series: 2, 6, 12, 20, 30, ?',
      options: ['38', '40', '42', '44'],
      correct: 2,
      explain:
        'Consecutive differences increase by +2 (+4, +6, +8, +10, +12), matching n(n + 1). So 30 + 12 = 42.',
    },
  ];

  let activeIdx = 0;
  let pickedOpt = null;

  const tagEl = document.getElementById('demo-tag');
  const metaEl = document.getElementById('demo-meta');
  const qEl = document.getElementById('demo-q');
  const optsEl = document.getElementById('demo-opts');
  const explainEl = document.getElementById('demo-explain');
  const switchBtns = document.querySelectorAll('[data-demo-q]');

  function renderHeroDemo() {
    const q = sampleQuestions[activeIdx];
    if (!q || !optsEl) return;

    tagEl.textContent = q.tag;
    metaEl.textContent = q.chapter;
    qEl.textContent = q.stem;
    optsEl.innerHTML = '';

    q.options.forEach((opt, i) => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'demo-opt';
      if (pickedOpt !== null) {
        btn.disabled = true;
        if (i === q.correct) btn.classList.add('is-correct');
        else if (i === pickedOpt) btn.classList.add('is-wrong');
      }
      const key = String.fromCharCode(65 + i);
      btn.innerHTML = `<span class="demo-opt__key">${key}</span><span>${opt}</span>`;
      btn.addEventListener('click', () => {
        pickedOpt = i;
        renderHeroDemo();
      });
      optsEl.appendChild(btn);
    });

    if (pickedOpt !== null) {
      const right = pickedOpt === q.correct;
      const verdict = right ? '+1.00 Correct' : '−0.25 Incorrect';
      explainEl.hidden = false;
      explainEl.innerHTML = `<strong>${verdict}.</strong> ${q.explain}`;
    } else {
      explainEl.hidden = true;
      explainEl.innerHTML = '';
    }

    switchBtns.forEach((b) => {
      const active = Number(b.dataset.demoQ) === activeIdx;
      b.classList.toggle('is-active', active);
      b.setAttribute('aria-pressed', String(active));
    });
  }

  switchBtns.forEach((b) => {
    b.addEventListener('click', () => {
      activeIdx = Number(b.dataset.demoQ);
      pickedOpt = null;
      renderHeroDemo();
    });
  });

  // Allow keyboard A–D selection when focus is inside the hero demo card
  const heroDemoEl = document.querySelector('.hero-demo');
  if (heroDemoEl) {
    heroDemoEl.addEventListener('keydown', (e) => {
      if (pickedOpt !== null) return;
      const idx = ['a', 'b', 'c', 'd'].indexOf(e.key.toLowerCase());
      if (idx !== -1) {
        pickedOpt = idx;
        renderHeroDemo();
      }
    });
  }

  renderHeroDemo();

  // 3. Dark-Band Product Showcase Tabs
  const tabs = document.querySelectorAll('[data-app-tab]');
  const panes = document.querySelectorAll('[data-app-pane]');
  tabs.forEach((tab) => {
    tab.addEventListener('click', () => {
      const target = tab.dataset.appTab;
      tabs.forEach((t) => {
        const active = t === tab;
        t.classList.toggle('is-active', active);
        t.setAttribute('aria-selected', String(active));
      });
      panes.forEach((p) => p.classList.toggle('is-active', p.dataset.appPane === target));
    });
  });
})();
