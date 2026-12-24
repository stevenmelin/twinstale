// iPhone audio unlock (also with the silent switch on), notch insets, and fullscreen where allowed.
(function () {
  var real = window.fetch;
  // Phones report 3x screens; 2x looks the same in motion and costs less than half as much to draw.
  var dpr = window.devicePixelRatio || 1;
  if (dpr > 2) Object.defineProperty(window, "devicePixelRatio", { get: function () { return 2; }, configurable: true });
  var ctxs = [];
  ["AudioContext", "webkitAudioContext"].forEach(function (n) {
    var O = window[n]; if (!O) return;
    window[n] = class extends O { constructor(o) { super(o); ctxs.push(this); } };
  });
  function unlock() {
    try { if (navigator.audioSession) navigator.audioSession.type = "playback"; } catch (e) { console.warn("audio session:", e.message); }
    ctxs.forEach(function (c) { if (c.state !== "running") c.resume().catch(function (e) { console.warn("audio:", e.message); }); });
  }
  ["touchend", "pointerup", "keydown"].forEach(function (e) { window.addEventListener(e, unlock, { capture: true, passive: true }); });
  document.addEventListener("visibilitychange", function () { ctxs.forEach(function (c) { (document.hidden ? c.suspend() : c.resume()).catch(function () {}); }); });
  window.gameInsets = function () {
    var d = document.createElement("div"); d.style.cssText = "position:fixed;visibility:hidden;padding-left:env(safe-area-inset-left,0px);padding-right:env(safe-area-inset-right,0px)";
    document.body.appendChild(d); var s = getComputedStyle(d), w = window.innerWidth || 1, o = parseFloat(s.paddingLeft) / w + "," + parseFloat(s.paddingRight) / w; d.remove(); return o;
  };
  // Music: decoded by the browser in the background, looped seamlessly, one or two tracks in memory at a time.
  var mctx = null, cur = null, at = {}, want = "", LEN = {"battle": 47.45331, "bells": 70.23499, "camp": 82.68959, "ruins": 66.79553, "trixsey": 120.24787, "victory": 10.2027}, PADDING = 0.25;
  function stopTrack(t, fade) {
    if (!t) return; var n = mctx.currentTime; at[t.name] = (t.offset + n - t.began) % t.len;
    t.gain.gain.cancelScheduledValues(n); t.gain.gain.setValueAtTime(t.gain.gain.value, n); t.gain.gain.linearRampToValueAtTime(0, n + fade); t.src.stop(n + fade + 0.05);
  }
  window.gameMusic = function (name, vol, fade) {
    if (!mctx) mctx = new (window.AudioContext || window.webkitAudioContext)();
    if (cur && cur.name === name) { cur.gain.gain.setTargetAtTime(vol, mctx.currentTime, 0.1); return; }
    want = name; if (!name) { stopTrack(cur, fade); cur = null; return; }
    real.call(window, "music/" + name + ".mp3").then(function (r) { if (!r.ok) throw new Error(name + " answered " + r.status); return r.arrayBuffer(); })
      .then(function (b) { return new Promise(function (ok, no) { mctx.decodeAudioData(b, ok, no); }); })
      .then(function (buf) {
        if (want !== name || (cur && cur.name === name)) return; stopTrack(cur, fade);
        var loop = name !== "victory", len = LEN[name] || buf.duration, off = loop ? (at[name] || 0) : 0, s = mctx.createBufferSource(), g = mctx.createGain(), n = mctx.currentTime;
        s.buffer = buf; s.loop = loop; if (loop) { s.loopStart = PADDING; s.loopEnd = PADDING + len; }
        g.gain.setValueAtTime(0, n); g.gain.linearRampToValueAtTime(vol, n + Math.min(fade, 1.4)); s.connect(g); g.connect(mctx.destination); s.start(n, loop ? PADDING + off : 0);
        cur = { name: name, src: s, gain: g, began: n, offset: off, len: len };
      }).catch(function (e) { console.error("music:", e && e.message || e); });
  };
  // The engine file is stored in pieces so any host accepts it; join them as they download.
  window.fetch = function (u, o) {
    var url = typeof u === "string" ? u : u.url;
    if (!/index\.wasm$/.test(url) || !window.WASM_PARTS) return real.call(window, u, o);
    var urls = []; for (var i = 0; i < window.WASM_PARTS; i++) urls.push(url.replace("index.wasm", "engine" + i + ".bin"));
    return Promise.all(urls.map(function (x) { return real(x).then(function (r) { if (!r.ok) throw new Error(x + " answered " + r.status); return r; }); })).then(function (rs) {
      var k = 0, rd = null;
      var st = new ReadableStream({ pull: function (c) {
        if (!rd) { if (k >= rs.length) { c.close(); return; } rd = rs[k++].body.getReader(); }
        var self = this; return rd.read().then(function (x) { if (x.done) { rd = null; return self.pull(c); } c.enqueue(x.value); });
      } });
      return new Response(st, { headers: { "Content-Type": "application/wasm" } });
    });
  };
})();
