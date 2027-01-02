// يربط عدّادات البرنامج بشاشة القفل بدون تعديل كود البرنامج نفسه
(() => {
  const post = m => { try { window.webkit.messageHandlers.madrabi.postMessage(m) } catch (e) {} };
  const ar = (a, e) => typeof T === 'function' ? T(a, e) : a;
  // الكارديو: لو انقفل الجوال وفاتت مراحل، يلحق المرحلة الصحيحة عند الرجوع
  const tick0 = tmTick;
  tmTick = function () {
    if (TM && !TM.paused) while (TM.i < TM.ph.length - 1 && Date.now() - TM.end > 1500) { TM.i++; TM.end += TM.ph[TM.i].s * 1000 }
    tick0();
  };
  // المقطع يوقف تمامًا إذا طلعت من التطبيق أو قفلت الشاشة، ويرجع إذا رجعت
  document.addEventListener('visibilitychange', () => { if (typeof CLV === 'undefined') return;
    Object.values(CLV).forEach(v => {
      if (document.hidden) { v.pause(); if (v.src) { v._s = v.src; v.removeAttribute('src'); v.load() } }
      else if (v._s) { v.src = v._s; v._s = null; if (v.isConnected) v.play().catch(() => {}) } }) });
  // المجموعات الباقية بالترتيب: التمرين الحالي أول، ثم الباقي
  const plan = () => { const a = typeof S !== 'undefined' && S && S.act;
    if (!a || !a.t0 || a.sess.kind !== 'iron' || a.date !== dkey(new Date()) || Date.now() - (a.t1 || a.t0) > 27e5) return null;
    const open = a.done.map((d, i) => d.every(Boolean) ? -1 : i).filter(i => i >= 0); if (!open.length) return null;
    const part = open.find(i => a.done[i].some(Boolean)); let c = FOC !== null ? FOC : part; if (!open.includes(c)) c = open[0];
    const steps = [];
    [c, ...open.filter(i => i !== c)].forEach(i => { const it = a.sess.items[i];
      a.done[i].forEach((d, j) => { if (!d) steps.push({ i, j, id: it.id, rest: it.rest,
        text: tr(EX[it.id].n) + ' · ' + ar(`المجموعة ${j + 1} من ${it.sets}`, `Set ${j + 1} of ${it.sets}`) + (it.w > 0 ? ' · ' + fmt(it.w) + ' ' + ar('كجم', 'kg') : '') }) }) });
    return { wid: a.t0, steps, button: ar('خلصت المجموعة', 'Set done'), rest: ar('راحة', 'Rest'), over: ar('انتهت الراحة', 'Rest is over'),
      allDone: ar('خلصت التمارين', 'All sets done'), open: ar('افتح مدرّبي وأنهِ التمرين', 'Open Madrabi to finish') } };
  // مجموعات انضغطت من شاشة القفل
  // (القائمة ممكن توصل أكثر من مرة، فكل ضغطة تنحسب مرة وحدة حسب وقتها)
  let seen = 0;
  window.__sets = list => { const a = S && S.act; let l = null; const top = Math.max(...list.map(p => p.at));
    const from = Math.max(seen, (a && a.lk) || 0); list = list.filter(p => p.at > from); seen = Math.max(seen, top); if (a) a.lk = Math.max(a.lk || 0, top);
    list.forEach(p => { if (!a || a.t0 !== p.wid || !a.sess.items[p.i] || a.sess.items[p.i].id !== p.id || p.j >= a.done[p.i].length) return;
      a.done[p.i][p.j] = true; a.t1 = p.at; l = p });
    post({ act: 'ack', upto: top });
    if (!l) return; key = null;
    save(); if (FOC !== null && a.done[FOC].every(Boolean)) FOC = firstOpen(a);
    if (l.end > Date.now() + 500) { startRest((l.end - Date.now()) / 1000, l.next); REST_T.end = l.end } else stopRest();
    render() };
  // نهاية أي عدّاد صوتها حديد من التطبيق نفسه، فنسكت صفارة المتصفح عندها
  const beep0 = beep;
  beep = (f, d, n) => { if (f === 988 || f === 1046 || f === 1175 || (f === 660 && d === .18)) return; beep0(f, d, n) };
  let key = null, awake = null;
  const sync = () => {
    let m = null, k = ''; const pl = plan(), pj = pl ? JSON.stringify(pl) : null;
    if (typeof TM !== 'undefined' && TM && !TM.paused) {
      let end = TM.end; const alerts = [];
      for (let i = TM.i; i < TM.ph.length; i++) {
        if (i > TM.i) end += TM.ph[i].s * 1000;
        const nx = TM.ph[i + 1];
        alerts.push(nx ? { at: end, title: ar('كارديو', 'Cardio'), detail: tr(nx.l), end: end + nx.s * 1000 } : { at: end, title: ar('خلصت الكارديو', 'Cardio done'), detail: ar('كفو عليك', 'Well done') });
      }
      k = 'c' + Math.round(end / 1000);
      m = { act: 'start', title: ar('كارديو', 'Cardio'), detail: tr(TM.ph[TM.i].l), end, alerts };
      k += '|' + TM.i;
    } else if (typeof REST_T !== 'undefined' && REST_T && REST_T.end > Date.now()) {
      const d = pl ? pl.steps[0].text : document.getElementById('restNext').textContent || '';
      k = 'r' + REST_T.end + pj;
      m = { act: 'start', title: ar('راحة', 'Rest'), detail: d, end: REST_T.end, alerts: [{ at: REST_T.end, title: ar('انتهت الراحة', 'Rest is over'), detail: d }], plan: pj };
    } else if (pl) {
      k = 'w' + pj; m = { act: 'ready', title: ar('دورك', 'Your set'), detail: pl.steps[0].text, plan: pj };
    }
    if (k !== key) { key = k; post({ ...(m || { act: 'stop' }), sound: S ? S.sound !== false : true }) }
    const on = !!(typeof S !== 'undefined' && S && S.act && S.act.t0);
    if (on !== awake) { awake = on; post({ act: 'awake', on }) }
  };
  setInterval(sync, 200);
  // النسخة الاحتياطية تطلع من قائمة المشاركة
  const def = (n, v) => Object.defineProperty(navigator, n, { value: v, configurable: true });
  def('canShare', d => !!(d && d.files && d.files.length));
  def('share', async d => { const f = d.files[0];
    const b64 = await new Promise(r => { const x = new FileReader(); x.onload = () => r(x.result.split(',')[1]); x.readAsDataURL(f) });
    post({ act: 'share', name: f.name, data: b64 }) });
})();
