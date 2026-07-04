/* NADIR · STATION — logique applicative.
   Implémente le flux du prototype NADIR.dc.html avec de vraies données :
   géolocalisation → prévision Open-Meteo → minimum thermique → alarme (web). */
'use strict';
(() => {

  const $ = (id) => document.getElementById(id);
  const SCREENS = ['splash', 'idle', 'working', 'done', 'error', 'ring'];
  const STORE_KEY = 'nadir.alarm';
  const RING_GRACE_MS = 10 * 60 * 1000; // alarme dépassée de <10 min à l'ouverture → sonne quand même

  // Géométrie de la courbe (reprise du design)
  const CURVE = { x0: 24, x1: 332, yTop: 28, yBot: 138, labelY: 34 };

  /* ---------- utilitaires ---------- */

  const pad = (n) => String(n).padStart(2, '0');
  const fmtHHMM = (d) => pad(d.getHours()) + ':' + pad(d.getMinutes());
  const wait = (ms) => new Promise((res) => T.timeout(res, ms));
  // Une étape réelle dure au moins `ms` pour préserver la chorégraphie du prototype
  const atLeast = (ms, promise) => Promise.all([promise, wait(ms)]).then(([v]) => v);

  // Registre de timers de séquence (annulés à chaque changement d'état)
  const T = {
    ids: [],
    timeout(fn, ms) { const id = setTimeout(fn, ms); this.ids.push(id); return id; },
    interval(fn, ms) { const id = setInterval(fn, ms); this.ids.push(-id); return id; },
    clearAll() {
      this.ids.forEach((id) => (id < 0 ? clearInterval(-id) : clearTimeout(id)));
      this.ids = [];
    },
  };

  /* ---------- horloge & batterie ---------- */

  function tickClock() { $('clock').textContent = fmtHHMM(new Date()); }
  tickClock();
  setInterval(tickClock, 1000);

  if (navigator.getBattery) {
    navigator.getBattery().then((b) => {
      const upd = () => {
        $('battery-pct').textContent = Math.round(b.level * 100) + '%';
        $('battery-fill').style.width = `calc((100% - 4px) * ${b.level})`;
      };
      upd();
      b.addEventListener('levelchange', upd);
    }).catch(() => {});
  }

  /* ---------- navigation entre écrans ---------- */

  let phase = 'splash';
  function showPhase(name) {
    T.clearAll();
    phase = name;
    SCREENS.forEach((s) => { $('screen-' + s).hidden = (s !== name); });
  }

  /* ---------- journal terminal & segments ---------- */

  function resetLogs() { $('logs').textContent = ''; }
  function pushLog(text) {
    const row = document.createElement('div');
    row.className = 'log-row';
    const label = document.createElement('span');
    label.textContent = text;
    const status = document.createElement('span');
    status.className = 'log-status';
    row.append(label, status);
    $('logs').appendChild(row);
  }
  function markLog(i, glyph) {
    const row = $('logs').children[i];
    if (row) row.lastElementChild.textContent = glyph;
  }

  function resetSegs() { [...$('segs').children].forEach((s) => s.classList.remove('on')); }
  function fillSegs() {
    const segs = [...$('segs').children];
    let i = 0;
    const id = T.interval(() => {
      if (i >= segs.length) { clearInterval(id); return; }
      segs[i++].classList.add('on');
    }, 70);
  }

  /* ---------- audio (préparé sur geste utilisateur, requis par iOS) ---------- */

  let audioCtx = null;
  function ensureAudio() {
    try {
      audioCtx = audioCtx || new (window.AudioContext || window.webkitAudioContext)();
      if (audioCtx.state === 'suspended') audioCtx.resume();
    } catch { /* pas d'audio disponible */ }
  }
  function beep() {
    if (!audioCtx || audioCtx.state !== 'running') return;
    for (let k = 0; k < 3; k++) {
      const t0 = audioCtx.currentTime + k * 0.18;
      const osc = audioCtx.createOscillator();
      const gain = audioCtx.createGain();
      osc.type = 'square';
      osc.frequency.value = 880;
      gain.gain.setValueAtTime(0.0001, t0);
      gain.gain.exponentialRampToValueAtTime(0.18, t0 + 0.01);
      gain.gain.exponentialRampToValueAtTime(0.0001, t0 + 0.12);
      osc.connect(gain).connect(audioCtx.destination);
      osc.start(t0); osc.stop(t0 + 0.14);
    }
  }

  /* ---------- alarme : persistance, planification, sonnerie ---------- */

  let ringTimer = null;
  let beeperId = null;

  function readAlarm() {
    try { return JSON.parse(localStorage.getItem(STORE_KEY)); } catch { return null; }
  }
  function saveAlarm(plan) {
    localStorage.setItem(STORE_KEY, JSON.stringify(plan));
    scheduleRing(plan.t);
  }
  function clearAlarm() {
    localStorage.removeItem(STORE_KEY);
    if (ringTimer) { clearTimeout(ringTimer); ringTimer = null; }
  }
  function scheduleRing(t) {
    if (ringTimer) clearTimeout(ringTimer);
    ringTimer = setTimeout(() => maybeRing(), Math.max(0, t - Date.now()));
  }

  // Chien de garde : rattrape les timers gelés en arrière-plan
  setInterval(maybeRing, 5000);
  document.addEventListener('visibilitychange', maybeRing);

  function maybeRing() {
    if (phase === 'ring') return;
    const a = readAlarm();
    if (a && Date.now() >= a.t) startRing(a);
  }

  function startRing(a) {
    showPhase('ring');
    $('ring-time').textContent = a.hhmm;
    ensureAudio();
    beep();
    beeperId = setInterval(() => {
      beep();
      if (navigator.vibrate) navigator.vibrate([180, 90, 180]);
    }, 900);
    if ('Notification' in window && Notification.permission === 'granted' && document.hidden) {
      try {
        new Notification('NADIR · POINT LE PLUS FROID', {
          body: `${a.hhmm} — ouvre les fenêtres. La chaleur sort, le frais entre.`,
          icon: 'assets/nadir-logo.png',
        });
      } catch { /* notification refusée */ }
    }
  }
  function stopRing() {
    if (beeperId) { clearInterval(beeperId); beeperId = null; }
    if (navigator.vibrate) navigator.vibrate(0);
    clearAlarm();
    goIdle();
  }

  /* ---------- services réels ---------- */

  function locate() {
    return new Promise((resolve, reject) => {
      if (!navigator.geolocation) { reject(new Error('geo')); return; }
      navigator.geolocation.getCurrentPosition(
        (pos) => resolve({ lat: pos.coords.latitude, lon: pos.coords.longitude }),
        () => reject(new Error('geo')),
        { enableHighAccuracy: false, timeout: 9000, maximumAge: 120000 }
      );
    });
  }

  function fmtCoords({ lat, lon }) {
    const la = Math.abs(lat).toFixed(2).padStart(5, '0');
    const lo = Math.abs(lon).toFixed(2).padStart(6, '0');
    return `${la}°${lat >= 0 ? 'N' : 'S'} ${lo}°${lon >= 0 ? 'E' : 'W'}`;
  }

  async function fetchForecast({ lat, lon }) {
    const url = 'https://api.open-meteo.com/v1/forecast'
      + `?latitude=${lat.toFixed(4)}&longitude=${lon.toFixed(4)}`
      + '&minutely_15=temperature_2m&hourly=temperature_2m&timezone=auto&forecast_days=2';
    const resp = await fetch(url);
    if (!resp.ok) throw new Error('weather');
    const j = await resp.json();
    const block = (j.minutely_15 && j.minutely_15.time && j.minutely_15.time.length)
      ? j.minutely_15 : j.hourly;
    if (!block || !block.time || !block.time.length) throw new Error('weather');
    const series = [];
    for (let i = 0; i < block.time.length; i++) {
      const temp = block.temperature_2m[i];
      if (temp == null) continue;
      series.push({ d: new Date(block.time[i]), temp });
    }
    if (!series.length) throw new Error('weather');
    return series;
  }

  async function reverseGeocode({ lat, lon }) {
    const ctl = new AbortController();
    const kill = setTimeout(() => ctl.abort(), 5000);
    try {
      const resp = await fetch(
        `https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=${lat}&longitude=${lon}&localityLanguage=fr`,
        { signal: ctl.signal }
      );
      const j = await resp.json();
      const city = j.city || j.locality || j.principalSubdivision;
      if (!city) throw new Error('nogeo');
      return `${city.toUpperCase()}, ${(j.countryCode || '').toUpperCase()}`.replace(/, $/, '');
    } finally {
      clearTimeout(kill);
    }
  }

  /* ---------- calcul du minimum thermique ---------- */

  // La nuit visée : 22h → 08h. Avant 07h30, la nuit en cours (affichée depuis 00h,
  // début des données) ; sinon la nuit à venir.
  function nightWindow(now) {
    const day = (h, m = 0, offset = 0) =>
      new Date(now.getFullYear(), now.getMonth(), now.getDate() + offset, h, m);
    if (now < day(7, 30)) return { start: day(0), end: day(8) };
    return { start: day(22), end: day(8, 0, 1) };
  }

  function computePlan(series, geo, place, now = new Date()) {
    const win = nightWindow(now);
    const pts = series.filter((p) => p.d >= win.start && p.d <= win.end);
    const eligible = pts.filter((p) => p.d.getTime() >= now.getTime() + 60000);
    if (pts.length < 3 || !eligible.length) return null;

    let min = eligible[0];
    eligible.forEach((p) => { if (p.temp < min.temp) min = p; });

    // Raffinement à la minute : sommet de la parabole passant par les voisins du minimum
    const i = series.indexOf(min);
    let alarmAt = new Date(min.d);
    if (i > 0 && i < series.length - 1) {
      const [a, b, c] = [series[i - 1].temp, series[i].temp, series[i + 1].temp];
      const denom = a - 2 * b + c;
      if (denom > 0) {
        const stepMs = series[i + 1].d - series[i].d;
        const offset = Math.max(-0.5, Math.min(0.5, (a - c) / (2 * denom)));
        alarmAt = new Date(min.d.getTime() + Math.round(offset * stepMs / 60000) * 60000);
      }
    }

    // Température actuelle : point le plus proche de maintenant
    let nowPt = series[0];
    series.forEach((p) => {
      if (Math.abs(p.d - now) < Math.abs(nowPt.d - now)) nowPt = p;
    });

    // Projection de la courbe dans la géométrie du design
    const span = win.end - win.start;
    const temps = pts.map((p) => p.temp);
    const tMax = Math.max(...temps);
    const tMin = Math.min(...temps);
    const x = (d) => CURVE.x0 + ((d - win.start) / span) * (CURVE.x1 - CURVE.x0);
    const y = (t) => tMax === tMin
      ? (CURVE.yTop + CURVE.yBot) / 2
      : CURVE.yBot - ((t - tMin) / (tMax - tMin)) * (CURVE.yBot - CURVE.yTop);
    const curvePts = pts.map((p) => [+x(p.d).toFixed(1), +y(p.temp).toFixed(1)]);

    // Libellés d'heures : un toutes les 3 h à partir du début de fenêtre
    const xlabels = [];
    for (let h = new Date(win.start); h < win.end; h = new Date(h.getTime() + 3 * 3600e3)) {
      const lx = x(h);
      if (lx <= CURVE.x1 - 12) xlabels.push({ x: +lx.toFixed(0), text: pad(h.getHours()) + 'h' });
    }

    const hhmm = fmtHHMM(alarmAt);
    const tMinR = Math.round(min.temp);
    return {
      demo: false,
      t: alarmAt.getTime(),
      hhmm,
      tMin: tMinR,
      tNow: Math.round(nowPt.temp),
      place,
      coords: fmtCoords(geo),
      pts: curvePts,
      min: { x: +x(min.d).toFixed(1), y: +y(min.temp).toFixed(1) },
      label: `${hhmm} · ${tMinR}°`,
      setAt: Date.now(),
    };
  }

  /* ---------- données de démo (valeurs du design) ---------- */

  function demoPlan() {
    return {
      demo: true,
      t: Date.now() + 8 * 3600e3,
      hhmm: '04:17',
      tMin: 11,
      tNow: 24,
      place: 'LYON, FR',
      coords: '45.76°N 004.83°E',
      pts: [[24, 28], [54, 44], [84, 60], [114, 78], [146, 94], [178, 110], [208, 124], [230, 138], [254, 124], [292, 88], [332, 54]],
      min: { x: 230, y: 138 },
      label: '04:17 · 11°',
      xlabels: [{ x: 20, text: '22h' }, { x: 120, text: '01h' }, { x: 212, text: '04h' }, { x: 306, text: '07h' }],
      setAt: Date.now(),
    };
  }

  /* ---------- écran DONE ---------- */

  function renderCurve(plan) {
    const line = $('curve-line');
    line.setAttribute('points', plan.pts.map((p) => p.join(',')).join(' '));

    const mk = $('curve-marker-line');
    mk.setAttribute('x1', plan.min.x); mk.setAttribute('x2', plan.min.x);
    mk.setAttribute('y2', plan.min.y);

    const dot = $('curve-dot');
    dot.setAttribute('cx', plan.min.x); dot.setAttribute('cy', plan.min.y);

    const label = $('curve-label');
    label.textContent = plan.label;
    if (plan.min.x > 245) {
      label.setAttribute('x', plan.min.x - 8);
      label.setAttribute('text-anchor', 'end');
    } else {
      label.setAttribute('x', plan.min.x + 8);
      label.setAttribute('text-anchor', 'start');
    }
    label.setAttribute('y', CURVE.labelY);

    const xg = $('curve-xlabels');
    xg.textContent = '';
    (plan.xlabels || []).forEach((l) => {
      const t = document.createElementNS('http://www.w3.org/2000/svg', 'text');
      t.setAttribute('x', l.x); t.setAttribute('y', 154);
      t.textContent = l.text;
      xg.appendChild(t);
    });

    // La courbe se trace une fois : relance de l'animation `draw`
    const len = Math.ceil(line.getTotalLength() + 2);
    line.style.strokeDasharray = len;
    line.style.strokeDashoffset = len;
    line.style.animation = 'none';
    void line.getBoundingClientRect();
    line.style.animation = '';
  }

  function goDone(already, plan) {
    showPhase('done');

    $('done-top-label').textContent = already ? 'DÉJÀ RÉGLÉE' : 'ALARME RÉGLÉE · CETTE NUIT';
    $('done-note').textContent = already
      ? 'REVIENS DEMAIN SOIR · UNE SEULE NUIT'
      : "S'AJOUTE À TES ALARMES · SONNE MÊME EN SILENCIEUX";

    $('bigtime-text').textContent = plan.hhmm;
    $('bigtime-clip').textContent = plan.hhmm;
    $('place').textContent = plan.place || plan.coords;

    const d = plan.tMin - plan.tNow;
    $('temp-delta').textContent =
      (d < 0 ? '−' + Math.abs(d) : d > 0 ? '+' + d : '0') + '° VS MAINTENANT';

    renderCurve(plan);

    // Température qui roule jusqu'au minimum
    const disp = $('temp-disp');
    const knob = $('lever-knob');
    if (already) {
      disp.textContent = plan.tMin;
      knob.classList.add('no-trans', 'on');
      knob.textContent = 'ON';
      requestAnimationFrame(() => knob.classList.remove('no-trans'));
    } else {
      knob.classList.remove('on');
      knob.textContent = 'OFF';
      let t = plan.tNow;
      disp.textContent = t;
      if (t > plan.tMin) {
        T.interval(function roll() {
          t = Math.max(plan.tMin, t - 1);
          disp.textContent = t;
          if (t === plan.tMin) T.clearAll.call({ ids: [] }); // l'intervalle propre est nettoyé ci-dessous
        }, 55);
        // arrêt propre : l'intervalle vit dans T et se nettoie au prochain changement d'état ;
        // on fige la valeur quand le minimum est atteint
      }
      T.timeout(() => { knob.classList.add('on'); knob.textContent = 'ON'; }, 950);
    }

    lastDonePlan = plan;
  }

  /* ---------- écran ERROR ---------- */

  const ERRORS = {
    weather: {
      title: 'Météo\nindisponible.',
      copy: 'Impossible de récupérer la prévision de la nuit. Vérifie ta connexion, puis règle à nouveau.',
      list: '› GÉOLOC ........... ✓\n› MÉTÉO NUIT ....... ✕\n› ALARME ........... ○',
    },
    geo: {
      title: 'Position\nintrouvable.',
      copy: "Impossible d'obtenir ta position. Autorise la géolocalisation pour NADIR, puis règle à nouveau.",
      list: '› GÉOLOC ........... ✕\n› MÉTÉO NUIT ....... ○\n› ALARME ........... ○',
    },
  };

  function goError(kind) {
    showPhase('error');
    const e = ERRORS[kind] || ERRORS.weather;
    $('err-title').innerHTML = e.title.replace('\n', '<br>');
    $('err-copy').textContent = e.copy;
    $('err-list').textContent = e.list;
  }

  /* ---------- séquence principale ---------- */

  let lastRunDemo = false;
  let lastDonePlan = null;

  function goIdle() {
    showPhase('idle');
  }

  async function run(demo) {
    lastRunDemo = demo;
    showPhase('working');
    const seq = T.ids; // les timers de cette séquence ; showPhase() suivant les annule
    resetLogs();
    resetSegs();
    $('coords').textContent = '··.··°N ···.··°E';
    const cancelled = () => T.ids !== seq && phase !== 'working';

    // 01 · géolocalisation
    pushLog('› GÉOLOCALISATION');
    let geo;
    try {
      geo = await atLeast(650, demo
        ? Promise.resolve({ lat: 45.76, lon: 4.83 })
        : locate());
    } catch { if (phase === 'working') goError('geo'); return; }
    if (phase !== 'working' || cancelled()) return;
    markLog(0, '✓');
    $('coords').textContent = fmtCoords(geo);

    // 02 · prévision de la nuit (+ lieu, non bloquant)
    pushLog('› PRÉVISION NUIT');
    const placePromise = demo
      ? Promise.resolve('LYON, FR')
      : reverseGeocode(geo).catch(() => fmtCoords(geo));
    let series;
    try {
      series = await atLeast(750, demo ? Promise.resolve(null) : fetchForecast(geo));
    } catch { if (phase === 'working') goError('weather'); return; }
    if (phase !== 'working' || cancelled()) return;
    markLog(1, '✓');

    // 03 · minimum thermique
    pushLog('› MINIMUM THERMIQUE');
    fillSegs();
    const place = await placePromise;
    const plan = demo ? demoPlan() : computePlan(series, geo, place);
    if (!plan) { if (phase === 'working') goError('weather'); return; }
    await wait(850);
    if (phase !== 'working') return;
    markLog(2, '✓');

    // 04 · programmation de l'alarme
    pushLog('› PROGRAMMATION');
    if (!demo) {
      saveAlarm(plan);
      if ('Notification' in window && Notification.permission === 'default') {
        Notification.requestPermission().catch(() => {});
      }
    }
    await wait(800);
    if (phase !== 'working') return;
    markLog(3, '✓');

    await wait(400);
    if (phase !== 'working') return;
    goDone(false, plan);
  }

  /* ---------- interactions ---------- */

  $('btn-arm').addEventListener('click', () => { ensureAudio(); run(false); });
  $('btn-retry').addEventListener('click', () => { ensureAudio(); run(lastRunDemo); });
  $('btn-stop').addEventListener('click', stopRing);

  $('lever').addEventListener('click', () => {
    const knob = $('lever-knob');
    const wasReal = lastDonePlan && !lastDonePlan.demo;
    knob.classList.remove('on');
    knob.textContent = 'OFF';
    setTimeout(() => {
      if (wasReal) clearAlarm();
      if (phase === 'done') goIdle();
    }, 480);
  });

  document.querySelectorAll('.chip').forEach((chip) => {
    chip.addEventListener('click', () => {
      ensureAudio();
      const action = chip.dataset.demo;
      if (action === 'idle') goIdle();
      else if (action === 'run') run(true);
      else if (action === 'done') goDone(false, demoPlan());
      else if (action === 'already') goDone(true, demoPlan());
      else if (action === 'error') goError('weather');
    });
  });

  $('screen-splash').addEventListener('click', resolveEntry);

  /* ---------- démarrage ---------- */

  let entered = false;
  function resolveEntry() {
    if (entered) return;
    entered = true;
    const a = readAlarm();
    if (a && a.t > Date.now()) {
      scheduleRing(a.t);
      goDone(true, a);
    } else if (a && Date.now() - a.t < RING_GRACE_MS) {
      startRing(a);
    } else {
      clearAlarm();
      goIdle();
    }
  }

  setTimeout(resolveEntry, 1700);

})();
