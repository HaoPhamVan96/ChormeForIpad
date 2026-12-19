import WebKit

/// Cầu nối JS ↔ app: tìm thẻ <video> trong mọi frame, báo trạng thái về app,
/// nhận lệnh tua / phát / tốc độ, và biến nút "toàn màn hình" của trang thành chế độ xem phim của app.
final class VideoBridge: NSObject, WKScriptMessageHandler {
    static let handlerName = "glide"
    static let shared = VideoBridge()

    /// Một userContentController dùng chung cho mọi tab (kể cả tab mở bằng window.open)
    static let sharedController: WKUserContentController = {
        let c = WKUserContentController()
        c.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        c.add(shared, name: handlerName)
        return c
    }()

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let webView = message.webView, let tab = TabRegistry.tab(for: webView) else { return }
        tab.handleBridge(message.body, frame: message.frameInfo)
    }

    static let script = #"""
(function () {
  if (window.__glide) return;
  var handler = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.glide;
  if (!handler) return;
  var post = function (m) { try { handler.postMessage(m); } catch (e) {} };
  var G = { fid: Math.random().toString(36).slice(2), active: null, last: 0, fit: 'contain' };
  try { Object.defineProperty(window, '__glide', { value: G }); } catch (e) { window.__glide = G; }

  function isVideo(n) { return !!n && n.tagName === 'VIDEO'; }

  function pick() {
    var vids = document.querySelectorAll('video'), best = null, bestScore = -1;
    for (var i = 0; i < vids.length; i++) {
      var v = vids[i], r = v.getBoundingClientRect();
      var score = r.width * r.height + (v.paused ? 0 : 1e9) + (v.duration > 0 ? 1e7 : 0) + (v.muted ? 0 : 1e5);
      if (score > bestScore) { bestScore = score; best = v; }
    }
    return best;
  }

  function current() {
    if (!G.active || !G.active.isConnected) G.active = pick();
    return G.active;
  }

  function report(v, force) {
    v = v || current();
    if (!v) return;
    var now = Date.now();
    if (!force && now - G.last < 450) return;
    G.last = now;
    var d = v.duration;
    if (d === Infinity) d = -1; else if (!(d > 0)) d = 0;
    if (d === 0 && v.paused) return;
    post({ type: 'state', fid: G.fid, playing: !v.paused && !v.ended, muted: !!v.muted,
           t: v.currentTime || 0, d: d, rate: v.playbackRate || 1 });
  }

  ['play', 'playing', 'pause', 'ended', 'seeked', 'ratechange', 'durationchange', 'loadedmetadata', 'volumechange']
    .forEach(function (name) {
      document.addEventListener(name, function (e) {
        var v = e.target;
        if (!isVideo(v)) return;
        if (name === 'play' || name === 'playing') {
          if (!G.active || !G.active.isConnected || G.active.paused || !v.muted || G.active.muted) G.active = v;
        } else if (!G.active || !G.active.isConnected) {
          G.active = v;
        }
        if (v === G.active) report(v, true);
      }, true);
    });
  document.addEventListener('timeupdate', function (e) {
    if (isVideo(e.target) && e.target === current()) report(e.target, false);
  }, true);

  // ---- Chế độ xem phim: video phủ kín khung, ẩn mọi thứ khác của trang ----
  var CSS =
    'html.__gc,html.__gc body{background:#000!important;overflow:hidden!important}' +
    'html.__gc *{visibility:hidden!important}' +
    'html.__gc .__gv,html.__gc .__gv *{visibility:visible!important}' +
    'html.__gc .__ga{transform:none!important;filter:none!important;perspective:none!important;contain:none!important;' +
      'will-change:auto!important;clip-path:none!important;-webkit-mask:none!important;mask:none!important;' +
      'backdrop-filter:none!important;-webkit-backdrop-filter:none!important;overflow:visible!important}' +
    'html.__gc .__gv{position:fixed!important;left:0!important;top:0!important;right:auto!important;bottom:auto!important;' +
      'width:100vw!important;height:100vh!important;max-width:none!important;max-height:none!important;' +
      'min-width:0!important;min-height:0!important;margin:0!important;padding:0!important;border:0!important;' +
      'border-radius:0!important;z-index:2147483647!important;background:#000!important;object-fit:contain!important;' +
      'transform:none!important;opacity:1!important}' +
    'html.__gc.__gfill video.__gv{object-fit:cover!important}';

  var styled = false;
  function ensureStyle() {
    if (styled) return;
    styled = true;
    try {
      if ('adoptedStyleSheets' in document && window.CSSStyleSheet && CSSStyleSheet.prototype.replaceSync) {
        var s = new CSSStyleSheet();
        s.replaceSync(CSS);
        document.adoptedStyleSheets = Array.prototype.concat.call([], document.adoptedStyleSheets, [s]);
        return;
      }
    } catch (e) {}
    var st = document.createElement('style');
    st.textContent = CSS;
    (document.head || document.documentElement).appendChild(st);
  }

  function mark(el, on) {
    var old = document.querySelectorAll('.__gv,.__ga');
    for (var i = 0; i < old.length; i++) old[i].classList.remove('__gv', '__ga');
    var root = document.documentElement;
    if (!on || !el) { root.classList.remove('__gc', '__gfill'); return; }
    ensureStyle();
    el.classList.add('__gv');
    for (var p = el.parentElement; p; p = p.parentElement) p.classList.add('__ga');
    root.classList.add('__gc');
    root.classList.toggle('__gfill', G.fit === 'cover');
  }

  function toParent(msg) {
    if (window === window.top) return;
    try { window.parent.postMessage(msg, '*'); } catch (e) {}
  }

  function setCinema(on, v) {
    mark(on ? v : null, on && !!v);
    toParent({ __glide: 'cinema', on: !!on });
  }

  window.addEventListener('message', function (e) {
    var m = e.data;
    if (!m || m.__glide !== 'cinema') return;
    var frames = document.querySelectorAll('iframe,frame'), hit = null;
    for (var i = 0; i < frames.length; i++) {
      if (frames[i].contentWindow === e.source) { hit = frames[i]; break; }
    }
    if (!hit) return;
    mark(m.on ? hit : null, !!m.on);
    toParent({ __glide: 'cinema', on: !!m.on });
  });

  // ---- Nút "toàn màn hình" của trang -> chế độ xem phim của app ----
  function requestCinema(target) {
    var v = null;
    if (isVideo(target)) v = target;
    else if (target && target.querySelector) v = target.querySelector('video');
    if (v) G.active = v;
    report(current(), true);
    post({ type: 'fullscreen', fid: G.fid, on: true });
  }
  function fsReq() { requestCinema(this); return Promise.resolve(); }
  function fsExit() { post({ type: 'fullscreen', fid: G.fid, on: false }); return Promise.resolve(); }
  try {
    var EP = Element.prototype;
    EP.requestFullscreen = fsReq;
    EP.webkitRequestFullscreen = fsReq;
    EP.webkitRequestFullScreen = fsReq;
    var VP = HTMLVideoElement.prototype;
    VP.webkitEnterFullscreen = function () { requestCinema(this); };
    VP.webkitEnterFullScreen = VP.webkitEnterFullscreen;
    var DP = Document.prototype;
    DP.exitFullscreen = fsExit;
    DP.webkitExitFullscreen = fsExit;
    DP.webkitCancelFullScreen = fsExit;
  } catch (e) {}

  // Nút toàn màn hình của trình phát gốc (thuộc tính controls) vẫn mở trình phát hệ thống: thoát ra ngay và dùng chế độ của app
  document.addEventListener('webkitbeginfullscreen', function (e) {
    var v = e.target;
    if (!isVideo(v)) return;
    var wasPlaying = !v.paused;
    setTimeout(function () {
      try { v.webkitExitFullscreen(); } catch (x) {}
      if (wasPlaying) setTimeout(function () { if (v.paused) { var p = v.play(); if (p && p.catch) p.catch(function () {}); } }, 350);
    }, 0);
    requestCinema(v);
  }, true);

  function seekTo(v, t) {
    var d = v.duration;
    if (d === Infinity && v.seekable && v.seekable.length) {
      t = Math.min(t, v.seekable.end(v.seekable.length - 1));
    } else if (d > 0) {
      t = Math.min(t, d - 0.25);
    }
    v.currentTime = Math.max(0, t);
  }

  G.cmd = function (name, arg) {
    var v = current();
    if (name === 'cinema') { setCinema(!!arg, v); return; }
    if (name === 'fit') {
      G.fit = arg ? 'cover' : 'contain';
      document.documentElement.classList.toggle('__gfill', !!arg);
      return;
    }
    if (!v) return;
    switch (name) {
      case 'toggle':
        if (v.paused || v.ended) { var p = v.play(); if (p && p.catch) p.catch(function () {}); } else { v.pause(); }
        break;
      case 'seek': seekTo(v, (v.currentTime || 0) + arg); break;
      case 'seekTo': seekTo(v, arg); break;
      case 'rate': v.playbackRate = arg; break;
      case 'pip':
        try {
          if (v.webkitSupportsPresentationMode && v.webkitSupportsPresentationMode('picture-in-picture')) {
            v.webkitSetPresentationMode(v.webkitPresentationMode === 'picture-in-picture' ? 'inline' : 'picture-in-picture');
          } else if (v.requestPictureInPicture) {
            v.requestPictureInPicture();
          }
        } catch (e) {}
        break;
    }
    report(v, true);
  };
})();
"""#
}

/// Tra BrowserTab từ WKWebView (tham chiếu yếu hai chiều)
enum TabRegistry {
    private static let map = NSMapTable<WKWebView, BrowserTab>.weakToWeakObjects()

    static func register(_ webView: WKWebView, _ tab: BrowserTab) {
        map.setObject(tab, forKey: webView)
    }

    static func tab(for webView: WKWebView) -> BrowserTab? {
        map.object(forKey: webView)
    }
}
