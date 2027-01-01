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
  let key = '', awake = null;
  const sync = () => {
    let m = null, k = '';
    if (typeof TM !== 'undefined' && TM && !TM.paused) {
      let end = TM.end; const alerts = [];
      for (let i = TM.i; i < TM.ph.length; i++) {
        if (i > TM.i) end += TM.ph[i].s * 1000;
        const nx = TM.ph[i + 1];
        alerts.push({ at: end, text: nx ? tr(nx.l) : ar('خلصت الكارديو', 'Cardio done') });
      }
      k = 'c' + Math.round(end / 1000);
      m = { act: 'start', title: ar('كارديو', 'Cardio'), detail: tr(TM.ph[TM.i].l), end, alerts };
      k += '|' + TM.i;
    } else if (typeof REST_T !== 'undefined' && REST_T && REST_T.end > Date.now()) {
      const d = document.getElementById('restNext').textContent || '';
      k = 'r' + REST_T.end;
      m = { act: 'start', title: ar('راحة', 'Rest'), detail: d, end: REST_T.end, alerts: [{ at: REST_T.end, text: ar('انتهت الراحة. ', 'Rest is over. ') + d }] };
    }
    if (k !== key) { key = k; post(m || { act: 'stop' }) }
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
