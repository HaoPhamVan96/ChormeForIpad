/* Glide: chèn bộ điều khiển xem phim (⟲10 ▶ ⟳10 to, chạm 2 lần mép để tua) vào trang đang xem.
   Chạy bằng Phím tắt iPad ("Chạy JavaScript trên trang web") hoặc bookmarklet. Chạy lần nữa để tắt. */
(function () {
  var W = window, D = document;
  var STEP = (typeof GLIDE_STEP === 'number' && GLIDE_STEP > 0) ? GLIDE_STEP : 10;
  var RATES = [1, 1.25, 1.5, 1.75, 2, 0.5, 0.75];

  function main() {
    // Chạy lần nữa = tắt (Phím tắt có thể chạy mỗi lần trong một ngữ cảnh JS riêng, nên tìm qua DOM)
    var ex = D.querySelector('[data-glide]');
    if (ex) { ex.dispatchEvent(new CustomEvent('glide-off')); if (ex.isConnected) ex.remove(); return; }
    var out = { best: null, frames: [] };
    scan(W, [], out);
    if (out.best) { mount(out.best.v, out.best.chain); return; }
    if (out.frames.length) { framePanel(out.frames); return; }
    toast('Chưa thấy video trên trang này. Bấm phát video trước rồi chạy Glide lần nữa.');
  }

  // ---------- Tìm video (kể cả iframe cùng tên miền) ----------
  function scan(win, chain, out) {
    var d;
    try { d = win.document; if (!d || !d.documentElement) return; } catch (e) { return; }
    var vs = d.querySelectorAll('video');
    for (var i = 0; i < vs.length; i++) {
      var v = vs[i], r = v.getBoundingClientRect();
      var s = r.width * r.height + (v.paused ? 0 : 1e9) + (v.readyState > 0 ? 1e6 : 0) + (v.muted ? 0 : 1e4);
      if (!out.best || s > out.best.s) out.best = { v: v, chain: chain, s: s };
    }
    var fs = d.querySelectorAll('iframe');
    for (var j = 0; j < fs.length; j++) {
      var f = fs[j], same = false;
      try { same = !!f.contentDocument; } catch (e) {}
      if (same) { scan(f.contentWindow, chain.concat([f]), out); continue; }
      var src = f.src || f.getAttribute('data-src') || '';
      var fr = f.getBoundingClientRect(), area = fr.width * fr.height;
      if (/^https?:/i.test(src) && (area > 60000 || /player|embed|video|stream|play/i.test(src))) {
        out.frames.push({ src: src, area: area });
      }
    }
  }

  // ---------- CSS chế độ xem phim (đặt vào từng tài liệu trên đường tới video) ----------
  var CINEMA =
    'html.__gc,html.__gc body{background:#000!important;overflow:hidden!important}' +
    'html.__gc *{visibility:hidden!important}' +
    'html.__gc .__gv,html.__gc .__gv *{visibility:visible!important}' +
    'html.__gc .__ga{transform:none!important;filter:none!important;perspective:none!important;contain:none!important;' +
    'will-change:auto!important;clip-path:none!important;-webkit-mask:none!important;mask:none!important;' +
    'backdrop-filter:none!important;-webkit-backdrop-filter:none!important}' +
    'html.__gc .__gv{position:fixed!important;left:var(--gx,0px)!important;top:var(--gy,0px)!important;' +
    'width:var(--gw,100vw)!important;height:var(--gh,100vh)!important;right:auto!important;bottom:auto!important;' +
    'max-width:none!important;max-height:none!important;min-width:0!important;min-height:0!important;margin:0!important;' +
    'padding:0!important;border:0!important;border-radius:0!important;z-index:2147483646!important;background:#000!important;' +
    'object-fit:contain!important;transform:none!important;opacity:1!important}' +
    'html.__gc.__gfill video.__gv{object-fit:cover!important}';

  function addCss(root, css) {
    try {
      if ('adoptedStyleSheets' in root && W.CSSStyleSheet && CSSStyleSheet.prototype.replaceSync) {
        var sh = new CSSStyleSheet(); sh.replaceSync(css);
        root.adoptedStyleSheets = Array.prototype.concat.call([], root.adoptedStyleSheets, [sh]);
        return function () {
          root.adoptedStyleSheets = Array.prototype.filter.call(root.adoptedStyleSheets, function (x) { return x !== sh; });
        };
      }
    } catch (e) {}
    var st = (root.ownerDocument || root).createElement('style');
    st.textContent = css;
    (root.head || root.documentElement || root).appendChild(st);
    return function () { st.remove(); };
  }

  function mark(el) {
    var d = el.ownerDocument, undo = addCss(d, CINEMA);
    el.classList.add('__gv');
    for (var p = el.parentElement; p; p = p.parentElement) p.classList.add('__ga');
    d.documentElement.classList.add('__gc');
    return function () {
      var old = d.querySelectorAll('.__gv,.__ga');
      for (var i = 0; i < old.length; i++) old[i].classList.remove('__gv', '__ga');
      d.documentElement.classList.remove('__gc', '__gfill');
      d.documentElement.style.removeProperty('--gx'); d.documentElement.style.removeProperty('--gy');
      d.documentElement.style.removeProperty('--gw'); d.documentElement.style.removeProperty('--gh');
      undo();
    };
  }

  // ---------- Biểu tượng ----------
  function svg(p, fill) {
    return '<svg viewBox="0 0 24 24" ' + (fill ? 'fill="currentColor"' : 'fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"') + '>' + p + '</svg>';
  }
  var I = {
    x: svg('<path d="M6 6l12 12M18 6 6 18"/>'),
    pip: svg('<rect x="3" y="5" width="18" height="14" rx="2"/><rect x="12" y="11.5" width="6" height="4.5" rx="1" fill="currentColor"/>'),
    fill: svg('<path d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5"/>'),
    fit: svg('<path d="M9 4v5H4M15 4v5h5M9 20v-5H4M15 20v-5h5"/>'),
    fs: svg('<path d="M3 8V3h5M21 8V3h-5M3 16v5h5M21 16v5h-5"/><rect x="7" y="7" width="10" height="10" rx="1.5"/>'),
    lock: svg('<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>'),
    unlock: svg('<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 7.5-2"/>'),
    back: svg('<path d="M4.5 12a7.5 7.5 0 1 0 2.4-5.5"/><path d="M4 3.5v4h4"/>'),
    fwd: svg('<path d="M19.5 12a7.5 7.5 0 1 1-2.4-5.5"/><path d="M20 3.5v4h-4"/>'),
    play: svg('<path d="M8 5.5v13a1 1 0 0 0 1.5.86l10.5-6.5a1 1 0 0 0 0-1.72L9.5 4.64A1 1 0 0 0 8 5.5z"/>', true),
    pause: svg('<rect x="6.5" y="5" width="4" height="14" rx="1.2"/><rect x="13.5" y="5" width="4" height="14" rx="1.2"/>', true)
  };

  var UI_CSS =
    ':host{all:initial}' +
    '*{box-sizing:border-box;-webkit-tap-highlight-color:transparent;font-family:-apple-system,system-ui,sans-serif}' +
    '.wrap{position:absolute;left:0;top:0;transform-origin:0 0;color:#fff;overflow:hidden;user-select:none;-webkit-user-select:none}' +
    '.tap{position:absolute;inset:0;touch-action:none}' +
    '.shade{position:absolute;inset:0;pointer-events:none;background:linear-gradient(rgba(0,0,0,.6),rgba(0,0,0,.12) 28%,rgba(0,0,0,.12) 62%,rgba(0,0,0,.75));transition:opacity .25s}' +
    '.top,.mid,.bot{position:absolute;left:0;right:0;transition:opacity .25s}' +
    '.top{top:0;display:flex;align-items:center;gap:12px;padding:22px 30px 0}' +
    '.mid{top:50%;transform:translateY(-50%);display:flex;justify-content:center;align-items:center;gap:min(12vw,120px)}' +
    '.bot{bottom:0;padding:0 40px 28px}' +
    '.off .top,.off .mid,.off .bot,.off .shade,.lk .top,.lk .mid,.lk .bot,.lk .shade{opacity:0;pointer-events:none}' +
    'button{all:unset;box-sizing:border-box;cursor:pointer;display:grid;place-items:center;color:#fff;transition:transform .15s}' +
    'button:active{transform:scale(.9)}' +
    'button:focus-visible{outline:2px solid #ffa43d;outline-offset:2px}' +
    '.g{width:46px;height:46px;border-radius:50%;background:rgba(40,40,46,.55);-webkit-backdrop-filter:blur(18px);backdrop-filter:blur(18px);border:1px solid rgba(255,255,255,.16)}' +
    '.g svg{width:20px;height:20px}' +
    '.ttl{font-size:15px;font-weight:600;max-width:40vw;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;opacity:.92;margin-left:4px}' +
    '.sp{flex:1}' +
    '.c{position:relative;width:84px;height:84px;border-radius:50%;background:rgba(0,0,0,.32);-webkit-backdrop-filter:blur(14px);backdrop-filter:blur(14px);border:1px solid rgba(255,255,255,.14);box-shadow:0 6px 24px rgba(0,0,0,.35)}' +
    '.c svg{width:46px;height:46px}' +
    '.c i{position:absolute;font:700 14px -apple-system,system-ui,sans-serif;font-style:normal;margin-top:2px}' +
    '.c.p{width:108px;height:108px}.c.p svg{width:50px;height:50px}' +
    '.bar{height:44px;display:flex;align-items:center;touch-action:none;cursor:pointer}' +
    '.trk{position:relative;flex:1;height:6px;border-radius:9px;background:rgba(255,255,255,.26);transition:height .15s}' +
    '.bar.on .trk{height:10px}' +
    '.fl{position:absolute;left:0;top:0;bottom:0;border-radius:9px;background:linear-gradient(90deg,#ffa43d,#ff6b3d,#e83a5c)}' +
    '.kn{position:absolute;top:50%;width:16px;height:16px;margin:-8px 0 0 -8px;border-radius:50%;background:#fff;box-shadow:0 2px 8px rgba(0,0,0,.4);transition:width .15s,height .15s,margin .15s}' +
    '.bar.on .kn{width:26px;height:26px;margin:-13px 0 0 -13px}' +
    '.tm{display:flex;justify-content:space-between;font:600 13px -apple-system,system-ui,sans-serif;font-variant-numeric:tabular-nums;opacity:.82}' +
    '.row{display:flex;align-items:center;gap:12px;margin-top:10px}' +
    '.pill{height:38px;padding:0 16px;border-radius:99px;font:600 14px -apple-system,system-ui,sans-serif;background:rgba(40,40,46,.55);-webkit-backdrop-filter:blur(18px);backdrop-filter:blur(18px);border:1px solid rgba(255,255,255,.16)}' +
    '.hint{font-size:12.5px;opacity:.55;margin-left:auto}' +
    '.rip{position:absolute;top:-25%;bottom:-25%;width:55%;border-radius:50%;background:rgba(255,255,255,.12);display:flex;align-items:center;opacity:0;pointer-events:none;transition:opacity .2s}' +
    '.rip.l{left:-20%;justify-content:flex-end;padding-right:12%}.rip.r{right:-20%;padding-left:12%}' +
    '.rip.show{opacity:1}' +
    '.rip b{font:700 17px -apple-system,system-ui,sans-serif;text-shadow:0 2px 6px rgba(0,0,0,.5)}' +
    '.big{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);font:700 44px -apple-system,system-ui,sans-serif;font-variant-numeric:tabular-nums;text-shadow:0 2px 10px rgba(0,0,0,.5);pointer-events:none;display:none}' +
    '.unl{position:absolute;top:30px;right:40px;display:none;height:46px;padding:0 18px;gap:8px;grid-auto-flow:column;border-radius:99px;font:600 15px -apple-system,system-ui,sans-serif;background:rgba(40,40,46,.6);-webkit-backdrop-filter:blur(18px);backdrop-filter:blur(18px);border:1px solid rgba(255,255,255,.16)}' +
    '.unl svg{width:18px;height:18px}' +
    '.lk:not(.off) .unl{display:grid}' +
    '.panel{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);width:min(560px,90%);padding:26px;border-radius:22px;background:rgba(24,25,31,.94);border:1px solid rgba(255,255,255,.12);box-shadow:0 30px 70px rgba(0,0,0,.6)}' +
    '.panel h3{margin:0 0 8px;font:700 20px -apple-system,system-ui,sans-serif}' +
    '.panel p{margin:0 0 18px;font:15px/1.5 -apple-system,system-ui,sans-serif;opacity:.75}' +
    '.panel .act{display:flex;justify-content:space-between;align-items:center;gap:14px;width:100%;min-height:52px;padding:0 18px;margin-top:10px;border-radius:14px;background:rgba(255,255,255,.08);font:600 15px -apple-system,system-ui,sans-serif}' +
    '.panel .act span{opacity:.6;font-weight:500;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}' +
    '.panel .main{background:linear-gradient(90deg,#ffa43d,#ff6b3d,#e83a5c)}' +
    '.toast{position:absolute;left:50%;bottom:60px;transform:translateX(-50%);max-width:min(520px,90%);padding:14px 20px;border-radius:16px;background:rgba(24,25,31,.94);border:1px solid rgba(255,255,255,.12);font:15px/1.45 -apple-system,system-ui,sans-serif;text-align:center;box-shadow:0 20px 50px rgba(0,0,0,.5)}';

  // Lớp phủ trên cùng, khớp với vùng đang nhìn thấy (kể cả khi trang bị thu phóng)
  function makeHost(full) {
    var host = D.createElement('div');
    host.style.cssText = 'position:fixed;left:0;top:0;width:100vw;height:100vh;z-index:2147483647;margin:0;padding:0;border:0;' + (full ? '' : 'pointer-events:none;');
    host.style.setProperty('visibility', 'visible', 'important');
    host.style.setProperty('display', 'block', 'important');
    host.setAttribute('data-glide', '1');
    var root = host.attachShadow({ mode: 'open' });
    addCss(root, UI_CSS);
    var wrap = D.createElement('div');
    wrap.className = 'wrap';
    root.appendChild(wrap);
    D.documentElement.appendChild(host);
    function fit() {
      var vv = W.visualViewport, s = vv ? vv.scale : 1;
      var x = vv ? vv.offsetLeft : 0, y = vv ? vv.offsetTop : 0;
      var w = vv ? vv.width : W.innerWidth, h = vv ? vv.height : W.innerHeight;
      host.style.left = x + 'px'; host.style.top = y + 'px';
      host.style.width = w + 'px'; host.style.height = h + 'px';
      wrap.style.width = (w * s) + 'px'; wrap.style.height = (h * s) + 'px';
      wrap.style.transform = 'scale(' + (1 / s) + ')';
      if (host.onfit) host.onfit(x, y, w, h);
    }
    fit();
    if (W.visualViewport) { W.visualViewport.addEventListener('resize', fit); W.visualViewport.addEventListener('scroll', fit); }
    W.addEventListener('resize', fit);
    host.fit = fit;
    host.kill = function () {
      if (W.visualViewport) { W.visualViewport.removeEventListener('resize', fit); W.visualViewport.removeEventListener('scroll', fit); }
      W.removeEventListener('resize', fit);
      host.remove();
    };
    return { host: host, wrap: wrap, root: root };
  }

  function toast(msg) {
    var h = makeHost(false);
    var t = D.createElement('div');
    t.className = 'toast';
    t.textContent = msg;
    h.wrap.appendChild(t);
    setTimeout(h.host.kill, 4500);
  }

  // Video nằm trong khung của trang khác: mở thẳng khung đó
  function framePanel(frames) {
    frames.sort(function (a, b) { return b.area - a.area; });
    var h = makeHost(true);
    var close = function () { h.host.kill(); };
    h.host.addEventListener('glide-off', close);
    var p = D.createElement('div');
    p.className = 'panel';
    var hh = D.createElement('h3'); hh.textContent = 'Video nằm trong khung của trang khác';
    var pp = D.createElement('p');
    pp.textContent = 'Safari không cho Glide điều khiển video trong khung này. Mở thẳng trình phát rồi chạy Glide lần nữa.';
    p.appendChild(hh); p.appendChild(pp);
    frames.slice(0, 3).forEach(function (f, i) {
      var b = D.createElement('button');
      b.className = 'act' + (i === 0 ? ' main' : '');
      var a = D.createElement('b'); a.textContent = i === 0 ? 'Mở trình phát' : 'Khung khác';
      var s = D.createElement('span');
      try { s.textContent = new URL(f.src).hostname; } catch (e) { s.textContent = f.src; }
      b.appendChild(a); b.appendChild(s);
      b.onclick = function () { location.href = f.src; };
      p.appendChild(b);
    });
    var c = D.createElement('button');
    c.className = 'act';
    c.textContent = 'Đóng';
    c.onclick = close;
    p.appendChild(c);
    h.wrap.appendChild(p);
  }

  // ---------- Bộ điều khiển chính ----------
  function mount(v, chain) {
    var els = chain.concat([v]);
    var undos = els.map(mark);
    // Ẩn thanh điều khiển gốc của video trong lúc dùng Glide, trả lại khi tắt
    var hadControls = v.hasAttribute('controls');
    if (hadControls) { v.removeAttribute('controls'); undos.push(function () { v.setAttribute('controls', ''); }); }
    var topEl = els[0], topDoc = D.documentElement;
    var h = makeHost(true), wrap = h.wrap, root = h.root;
    h.host.onfit = function (x, y, w, hh) {
      topDoc.style.setProperty('--gx', x + 'px'); topDoc.style.setProperty('--gy', y + 'px');
      topDoc.style.setProperty('--gw', w + 'px'); topDoc.style.setProperty('--gh', hh + 'px');
    };
    h.host.fit();

    var canPip = !!(v.webkitSupportsPresentationMode && v.webkitSupportsPresentationMode('picture-in-picture')) || !!v.requestPictureInPicture;
    var fsEl = D.documentElement, canFs = !!(fsEl.requestFullscreen || fsEl.webkitRequestFullscreen);
    var title = (D.title || location.hostname).trim();

    wrap.innerHTML =
      '<div class="tap"></div><div class="shade"></div>' +
      '<div class="rip l"><b></b></div><div class="rip r"><b></b></div><div class="big"></div>' +
      '<div class="top"><button class="g" data-a="close" aria-label="Thoát">' + I.x + '</button>' +
      (canPip ? '<button class="g" data-a="pip" aria-label="Hình trong hình">' + I.pip + '</button>' : '') +
      '<button class="g" data-a="fill" aria-label="Lấp kín">' + I.fill + '</button>' +
      (canFs ? '<button class="g" data-a="fs" aria-label="Toàn màn hình">' + I.fs + '</button>' : '') +
      '<div class="ttl"></div><div class="sp"></div>' +
      '<button class="g" data-a="lock" aria-label="Khoá">' + I.lock + '</button></div>' +
      '<div class="mid"><button class="c" data-a="back" aria-label="Lùi">' + I.back + '<i>' + STEP + '</i></button>' +
      '<button class="c p" data-a="play" aria-label="Phát / dừng"></button>' +
      '<button class="c" data-a="fwd" aria-label="Tới">' + I.fwd + '<i>' + STEP + '</i></button></div>' +
      '<div class="bot"><div class="bar"><div class="trk"><div class="fl"></div><div class="kn"></div></div></div>' +
      '<div class="tm"><span class="cur">0:00</span><span class="rem">-0:00</span></div>' +
      '<div class="row"><button class="pill" data-a="rate">1×</button><span class="hint">Chạm 2 lần mép trái / phải để tua ' + STEP + ' giây · vuốt xuống để thoát</span></div></div>' +
      '<button class="unl" data-a="unlock">' + I.unlock + 'Mở khoá</button>';
    var $ = function (s) { return wrap.querySelector(s); };
    $('.ttl').textContent = title;
    var bPlay = $('[data-a=play]'), bFill = $('[data-a=fill]'), bRate = $('[data-a=rate]');
    var fl = $('.fl'), kn = $('.kn'), bar = $('.bar'), cur = $('.cur'), rem = $('.rem'), big = $('.big');
    var ripL = $('.rip.l'), ripR = $('.rip.r');

    var locked = false, shown = true, hideT = 0, scrub = null, fill = false;
    var lastPaused = null;

    function fmt(s) {
      if (!isFinite(s) || s < 0) s = 0;
      s = Math.floor(s);
      var hh = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), ss = s % 60;
      return (hh ? hh + ':' + (m < 10 ? '0' : '') : '') + m + ':' + (ss < 10 ? '0' : '') + ss;
    }
    function dur() { var d = v.duration; return isFinite(d) && d > 0 ? d : 0; }
    function paused() { return v.paused || v.ended; }
    function seekTo(t) {
      var d = dur();
      if (d) t = Math.min(t, d - 0.25);
      else if (v.seekable && v.seekable.length) t = Math.min(t, v.seekable.end(v.seekable.length - 1));
      try { v.currentTime = Math.max(0, t); } catch (e) {}
    }
    function toggle() {
      if (paused()) { var p = v.play(); if (p && p.catch) p.catch(function () {}); } else v.pause();
      render(); poke();
    }

    function show(auto) {
      shown = true;
      wrap.classList.remove('off');
      clearTimeout(hideT);
      if (auto) hideT = setTimeout(function () { shown = false; wrap.classList.add('off'); }, 3500);
    }
    function poke() { show(!paused() || locked); }
    function hide() { clearTimeout(hideT); shown = false; wrap.classList.add('off'); }

    var ripT = 0, ripSide = 0, ripAmt = 0;
    function seek(dir) {
      seekTo((v.currentTime || 0) + dir * STEP);
      ripAmt = (ripSide === dir && ripT) ? ripAmt + STEP : STEP;
      ripSide = dir;
      var el = dir < 0 ? ripL : ripR, other = dir < 0 ? ripR : ripL;
      other.classList.remove('show');
      el.firstChild.textContent = (dir < 0 ? '« −' : '+') + ripAmt + ' giây' + (dir < 0 ? '' : ' »');
      el.classList.add('show');
      clearTimeout(ripT);
      ripT = setTimeout(function () { el.classList.remove('show'); ripT = 0; }, 800);
      if (shown) poke();
      render();
    }

    function render() {
      var p = paused();
      if (p !== lastPaused) { bPlay.innerHTML = p ? I.play : I.pause; lastPaused = p; }
      var d = dur(), t = scrub != null ? scrub : (v.currentTime || 0);
      var f = d ? Math.min(Math.max(t / d, 0), 1) : 0;
      fl.style.width = (f * 100) + '%';
      kn.style.left = (f * 100) + '%';
      cur.textContent = fmt(t);
      rem.textContent = d ? '-' + fmt(d - t) : (v.duration === Infinity ? 'TRỰC TIẾP' : '');
      var r = v.playbackRate || 1;
      bRate.textContent = (Math.round(r * 100) / 100) + '×';
    }

    // Nút
    wrap.addEventListener('click', function (e) {
      var b = e.target.closest && e.target.closest('button');
      if (!b) return;
      var a = b.getAttribute('data-a');
      if (a === 'close') return off();
      if (a === 'play') return toggle();
      if (a === 'back') return seek(-1);
      if (a === 'fwd') return seek(1);
      if (a === 'fill') { setFill(!fill); return poke(); }
      if (a === 'lock') { locked = true; wrap.classList.add('lk'); return poke(); }
      if (a === 'unlock') { locked = false; wrap.classList.remove('lk'); return poke(); }
      if (a === 'rate') {
        var i = RATES.indexOf(Math.round((v.playbackRate || 1) * 100) / 100);
        v.playbackRate = RATES[(i + 1) % RATES.length];
        render(); return poke();
      }
      if (a === 'pip') {
        try {
          if (v.webkitSupportsPresentationMode && v.webkitSupportsPresentationMode('picture-in-picture')) {
            v.webkitSetPresentationMode(v.webkitPresentationMode === 'picture-in-picture' ? 'inline' : 'picture-in-picture');
          } else if (v.requestPictureInPicture) v.requestPictureInPicture();
        } catch (x) {}
        return poke();
      }
      if (a === 'fs') {
        try {
          var fe = D.fullscreenElement || D.webkitFullscreenElement;
          if (fe) (D.exitFullscreen || D.webkitExitFullscreen).call(D);
          else (fsEl.requestFullscreen || fsEl.webkitRequestFullscreen).call(fsEl);
        } catch (x) {}
        return poke();
      }
    });

    function setFill(on) {
      fill = on;
      v.ownerDocument.documentElement.classList.toggle('__gfill', on);
      bFill.innerHTML = on ? I.fit : I.fill;
    }

    // Cử chỉ: chạm / chạm 2 lần / chụm / vuốt xuống
    var tap = $('.tap'), pts = {}, n = 0, pinch0 = 0, pinchNow = 0, lastTap = 0, singleT = 0, seekUntil = 0, seekZone = 0;
    function dist() {
      var a = [], k;
      for (k in pts) a.push(pts[k]);
      return a.length < 2 ? 0 : Math.hypot(a[0].x - a[1].x, a[0].y - a[1].y);
    }
    tap.addEventListener('pointerdown', function (e) {
      try { tap.setPointerCapture(e.pointerId); } catch (x) {}
      pts[e.pointerId] = { x: e.clientX, y: e.clientY, x0: e.clientX, y0: e.clientY, t: Date.now() };
      n++;
      if (n === 2) { pinch0 = pinchNow = dist(); }
    });
    tap.addEventListener('pointermove', function (e) {
      var p = pts[e.pointerId];
      if (!p) return;
      p.x = e.clientX; p.y = e.clientY;
      if (n >= 2 && pinch0) pinchNow = dist();
    });
    function up(e) {
      var p = pts[e.pointerId];
      if (!p) return;
      delete pts[e.pointerId];
      n = Math.max(0, n - 1);
      if (pinch0) {
        if (n === 0) {
          var r = pinchNow / pinch0;
          if (!locked && r > 1.12 && !fill) setFill(true);
          if (!locked && r < 0.9 && fill) setFill(false);
          pinch0 = 0;
        }
        return;
      }
      if (e.type === 'pointercancel') return;
      var dx = p.x - p.x0, dy = p.y - p.y0, dt = Date.now() - p.t;
      if (!locked && dy > 140 && Math.abs(dx) < dy * 0.6) return off();
      if (Math.abs(dx) < 14 && Math.abs(dy) < 14 && dt < 450) onTap(p.x);
    }
    tap.addEventListener('pointerup', up);
    tap.addEventListener('pointercancel', up);
    tap.addEventListener('gesturestart', function (e) { e.preventDefault(); });
    tap.addEventListener('dblclick', function (e) { e.preventDefault(); });

    function onTap(x) {
      if (locked) { if (shown) hide(); else poke(); return; }
      var w = wrap.clientWidth, zone = x < w * 0.38 ? -1 : (x > w * 0.62 ? 1 : 0), now = Date.now();
      if (zone && zone === seekZone && now < seekUntil) { seek(zone); seekUntil = now + 700; return; }
      if (lastTap && now - lastTap < 300) {
        clearTimeout(singleT); lastTap = 0;
        if (zone) { seek(zone); seekZone = zone; seekUntil = now + 700; } else toggle();
        return;
      }
      lastTap = now;
      singleT = setTimeout(function () { lastTap = 0; if (shown) hide(); else poke(); }, 300);
    }

    // Thanh tua
    function barTime(e) {
      var r = bar.getBoundingClientRect(), d = dur();
      return d ? Math.min(Math.max((e.clientX - r.left) / r.width, 0), 1) * d : 0;
    }
    bar.addEventListener('pointerdown', function (e) {
      if (!dur()) return;
      try { bar.setPointerCapture(e.pointerId); } catch (x) {}
      scrub = barTime(e);
      bar.classList.add('on'); big.style.display = 'block'; big.textContent = fmt(scrub);
      show(false); render();
    });
    bar.addEventListener('pointermove', function (e) {
      if (scrub == null) return;
      scrub = barTime(e); big.textContent = fmt(scrub); render();
    });
    function barEnd(e) {
      if (scrub == null) return;
      var t = e.type === 'pointercancel' ? null : barTime(e);
      scrub = null; bar.classList.remove('on'); big.style.display = 'none';
      if (t != null) seekTo(t);
      poke(); render();
    }
    bar.addEventListener('pointerup', barEnd);
    bar.addEventListener('pointercancel', barEnd);

    // Bàn phím rời
    function key(e) {
      var k = e.key;
      if (k === ' ' || k === 'k') toggle();
      else if (k === 'ArrowLeft' || k === 'j') seek(-1);
      else if (k === 'ArrowRight' || k === 'l') seek(1);
      else if (k === 'Escape') off();
      else if (k === 'f') setFill(!fill);
      else return;
      e.preventDefault(); e.stopPropagation();
    }
    W.addEventListener('keydown', key, true);

    var onPlayState = function () { render(); poke(); };
    v.addEventListener('play', onPlayState);
    v.addEventListener('pause', onPlayState);
    var tick = setInterval(function () {
      if (!v.isConnected) return off();
      render();
    }, 250);

    function off() {
      clearInterval(tick); clearTimeout(hideT); clearTimeout(singleT); clearTimeout(ripT);
      W.removeEventListener('keydown', key, true);
      v.removeEventListener('play', onPlayState);
      v.removeEventListener('pause', onPlayState);
      try { if (D.fullscreenElement || D.webkitFullscreenElement) (D.exitFullscreen || D.webkitExitFullscreen).call(D); } catch (x) {}
      undos.forEach(function (u) { try { u(); } catch (x) {} });
      h.host.kill();
    }
    h.host.addEventListener('glide-off', off);

    render();
    poke();
  }

  // Chạy sau khi mọi biến ở trên đã khai báo
  try { main(); } catch (e) { try { alert('Glide lỗi: ' + (e && e.message)); } catch (x) {} }
  try { if (typeof completion === 'function') completion(true); } catch (e) {}
})();
