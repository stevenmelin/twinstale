// iPhone audio unlock (also with the silent switch on), notch insets, and fullscreen where allowed.
(function () {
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
  // The engine file is stored in pieces so any host accepts it; join them as they download.
  var real = window.fetch;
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
