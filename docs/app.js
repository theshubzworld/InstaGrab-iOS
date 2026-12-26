(() => {
  const THEME_KEY = 'instagrab-site-theme';
  const VALID_THEMES = ['paper', 'matcha', 'dark', 'espresso'];

  function applyTheme(raw) {
    const theme = raw === 'light' ? 'paper' : VALID_THEMES.includes(raw) ? raw : 'paper';
    document.documentElement.dataset.theme = theme;
    try {
      localStorage.setItem(THEME_KEY, theme);
    } catch { /* ignore storage errors */ }

    document.querySelectorAll('[data-set-theme]').forEach((btn) => {
      btn.classList.toggle('active', btn.dataset.setTheme === theme);
    });
    document.querySelectorAll('[data-swatch-theme]').forEach((btn) => {
      btn.classList.toggle('active', btn.dataset.swatchTheme === theme);
    });
  }

  applyTheme(document.documentElement.dataset.theme || 'paper');
  document.querySelectorAll('[data-set-theme]').forEach((btn) => {
    btn.addEventListener('click', () => applyTheme(btn.dataset.setTheme));
  });
  document.querySelectorAll('[data-swatch-theme]').forEach((btn) => {
    btn.addEventListener('click', () => applyTheme(btn.dataset.swatchTheme));
  });

  // Mobile nav toggle
  const menuBtn = document.querySelector('.menu-toggle');
  const nav = document.getElementById('site-nav');
  if (menuBtn && nav) {
    menuBtn.addEventListener('click', () => {
      const open = nav.classList.toggle('open');
      menuBtn.setAttribute('aria-expanded', String(open));
    });
    nav.querySelectorAll('a').forEach((a) => {
      a.addEventListener('click', () => {
        nav.classList.remove('open');
        menuBtn.setAttribute('aria-expanded', 'false');
      });
    });
  }

  // Reference panel tabs
  document.querySelectorAll('.tab-btn').forEach((btn) => {
    btn.addEventListener('click', () => {
      document.querySelectorAll('.tab-btn').forEach((b) => b.classList.remove('active'));
      document.querySelectorAll('.tab-pane').forEach((p) => p.classList.remove('active'));
      btn.classList.add('active');
      const target = document.getElementById(btn.dataset.tab);
      if (target) target.classList.add('active');
    });
  });

  // Interactive Studio Monitor demo
  const simInput = document.getElementById('simInput');
  const simStatus = document.getElementById('simRadar');
  const simDrawer = document.getElementById('simDrawer');
  let simMode = 'reel';

  const DEMOS = {
    reel: {
      url: 'https://www.instagram.com/reel/C8x9kLm2PqR/',
      badge: '1080p MP4 · Ready',
      title: '@theshubzworld · Reel (0:24)',
      detail: 'Direct HTTPS CDN stream · Keychain RapidAPI key isolated from media host',
      cta: 'Queue & Save to Photos',
      done: 'Saved to Offline Library + Photos',
    },
    carousel: {
      url: 'https://www.instagram.com/p/C9mN4vQ8kLp/',
      badge: '4 slides · Select',
      title: '@shubz.ai.labs · Mixed Carousel',
      detail: 'Slide 1 (Video) · Slide 2 (Photo) · Slide 3 (Photo) · Slide 4 (Video)',
      cta: 'Download 4 of 4 Selected',
      done: '4 slides queued in background URLSession',
    },
    share: {
      url: 'Instagram → Share → More → InstaGrab',
      badge: 'Quick Grab ON',
      title: 'iOS Share Extension · App Group Sync',
      detail: 'Single Reels queue immediately without leaving Instagram; albums show slide picker first',
      cta: 'Test Quick Grab',
      done: 'Queued via shared App Group container',
    },
    library: {
      url: 'Offline Library · Grid + Filmstrip Viewer',
      badge: '100% Offline',
      title: 'Local Thumbnail Grid & Zoom Viewer',
      detail: 'Filter by All / Videos / Photos / Favourites · Pinch-to-zoom · Export to Files',
      cta: 'Export to Photos',
      done: 'Exported via add-only Photos permission',
    },
  };

  function renderSim() {
    if (!simDrawer || !simInput) return;
    const item = DEMOS[simMode] || DEMOS.reel;
    simInput.value = item.url;
    if (simStatus) {
      simStatus.textContent = item.badge;
      simStatus.className = 'sim-radar ok';
    }
    document.querySelectorAll('[data-sim]').forEach((b) => {
      b.classList.toggle('active', b.dataset.sim === simMode);
    });
    document.querySelectorAll('.dock-tab').forEach((t) => {
      t.classList.toggle('active', t.dataset.mode === simMode);
    });

    simDrawer.innerHTML = '';
    const head = document.createElement('div');
    head.style.cssText = 'font-weight:700;margin-bottom:4px;color:#fffdf8;';
    head.textContent = item.title;

    const sub = document.createElement('div');
    sub.style.cssText = 'font-size:0.8rem;color:#c5c7d6;';
    sub.textContent = item.detail;

    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'sim-apply';
    btn.textContent = item.cta;
    btn.onclick = () => {
      btn.textContent = item.done;
      if (simStatus) simStatus.textContent = 'Saved';
    };

    simDrawer.append(head, sub, btn);
  }

  document.querySelectorAll('[data-sim]').forEach((btn) => {
    btn.addEventListener('click', () => {
      simMode = btn.dataset.sim;
      renderSim();
    });
  });

  document.querySelectorAll('.dock-tab').forEach((tab) => {
    tab.addEventListener('click', () => {
      simMode = tab.dataset.mode || 'reel';
      renderSim();
    });
  });

  renderSim();

  // Live GitHub Repo / Release hydration
  fetch('https://api.github.com/repos/theshubzworld/InstaGrab-iOS')
    .then((r) => (r.ok ? r.json() : null))
    .then((repo) => {
      if (!repo) return;
      const starsEl = document.querySelector('[data-repo-stars]');
      if (starsEl && typeof repo.stargazers_count === 'number' && repo.stargazers_count > 0) {
        starsEl.textContent = `${repo.stargazers_count} stars · BYOK`;
      }
    })
    .catch(() => { /* keep static fallback */ });

  fetch('https://api.github.com/repos/theshubzworld/InstaGrab-iOS/releases/latest')
    .then((r) => (r.ok ? r.json() : null))
    .then((rel) => {
      if (!rel || !rel.tag_name) return;
      document.querySelectorAll('[data-latest-version]').forEach((el) => {
        el.textContent = rel.tag_name;
      });
      const statusEl = document.querySelector('[data-release-status]');
      if (statusEl) {
        statusEl.textContent = `Latest release: ${rel.tag_name} · iOS 17+ · Apache 2.0`;
      }
    })
    .catch(() => { /* keep v1.0.1 fallback */ });
})();
