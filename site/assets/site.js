/* oddity site: theme, copy, tabs, contents, search, hero explorer. No dependencies. */
(function () {
  "use strict";
  var script = document.currentScript;
  var ROOT = script ? script.src.replace(/assets\/site\.js.*$/, "") : "";
  var doc = document.documentElement;

  function ready(fn) {
    if (document.readyState !== "loading") fn();
    else document.addEventListener("DOMContentLoaded", fn);
  }

  /* ---- theme ---- */
  function currentTheme() {
    if (doc.dataset.theme) return doc.dataset.theme;
    return window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
  }
  function initTheme() {
    var btn = document.querySelector("[data-theme-toggle]");
    if (!btn) return;
    function label() {
      var t = currentTheme();
      btn.setAttribute("aria-label", t === "dark" ? "Switch to light theme" : "Switch to dark theme");
      btn.setAttribute("title", t === "dark" ? "Light theme" : "Dark theme");
    }
    label();
    btn.addEventListener("click", function () {
      var next = currentTheme() === "dark" ? "light" : "dark";
      doc.dataset.theme = next;
      try { localStorage.setItem("oddity-theme", next); } catch (e) {}
      label();
    });
  }

  /* ---- copy buttons ---- */
  function codeText(pre) {
    var lines = pre.innerText.replace(/\n$/, "").split("\n");
    return lines.filter(function (l) { return !/^#>/.test(l); }).join("\n").replace(/\n+$/, "");
  }
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    return new Promise(function (resolve, reject) {
      var ta = document.createElement("textarea");
      ta.value = text; ta.setAttribute("readonly", ""); ta.style.position = "fixed"; ta.style.opacity = "0";
      document.body.appendChild(ta); ta.select();
      try { document.execCommand("copy") ? resolve() : reject(); } catch (e) { reject(e); }
      document.body.removeChild(ta);
    });
  }
  function initCopy() {
    document.querySelectorAll(".code").forEach(function (block) {
      var pre = block.querySelector("pre");
      if (!pre) return;
      var btn = document.createElement("button");
      btn.type = "button"; btn.className = "copy";
      var hasOut = /(^|\n)#>/.test(pre.innerText);
      btn.textContent = "Copy";
      btn.setAttribute("aria-label", hasOut ? "Copy code without output" : "Copy code");
      btn.addEventListener("click", function () {
        copyText(codeText(pre)).then(function () {
          btn.textContent = "Copied"; btn.setAttribute("data-done", "");
          setTimeout(function () { btn.textContent = "Copy"; btn.removeAttribute("data-done"); }, 1600);
        }, function () { btn.textContent = "Select and copy"; });
      });
      block.appendChild(btn);
    });
  }

  /* ---- tabs ---- */
  function initTabs() {
    document.querySelectorAll("[data-tabs]").forEach(function (box) {
      var tabs = Array.prototype.slice.call(box.querySelectorAll('[role="tab"]'));
      function select(tab, focus) {
        tabs.forEach(function (t) {
          var on = t === tab;
          t.setAttribute("aria-selected", on ? "true" : "false");
          t.tabIndex = on ? 0 : -1;
          document.getElementById(t.getAttribute("aria-controls")).hidden = !on;
        });
        if (focus) tab.focus();
      }
      tabs.forEach(function (t, i) {
        t.addEventListener("click", function () { select(t); });
        t.addEventListener("keydown", function (e) {
          var j = null;
          if (e.key === "ArrowRight") j = (i + 1) % tabs.length;
          if (e.key === "ArrowLeft") j = (i - 1 + tabs.length) % tabs.length;
          if (e.key === "Home") j = 0;
          if (e.key === "End") j = tabs.length - 1;
          if (j !== null) { e.preventDefault(); select(tabs[j], true); }
        });
      });
    });
  }

  /* ---- contents (phone) and on-this-page highlight ---- */
  function initSidebar() {
    var btn = document.querySelector(".side-toggle");
    var side = document.getElementById("sidebar");
    if (!btn || !side) return;
    btn.addEventListener("click", function () {
      var open = btn.getAttribute("aria-expanded") !== "true";
      btn.setAttribute("aria-expanded", open ? "true" : "false");
      side.classList.toggle("open", open);
    });
  }
  function initToc() {
    var links = Array.prototype.slice.call(document.querySelectorAll(".toc a"));
    if (!links.length || !("IntersectionObserver" in window)) return;
    var map = {};
    links.forEach(function (a) { map[a.getAttribute("href").slice(1)] = a; });
    var heads = links.map(function (a) { return document.getElementById(a.getAttribute("href").slice(1)); }).filter(Boolean);
    var visible = {};
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) { visible[en.target.id] = en.isIntersecting; });
      var current = null;
      for (var i = 0; i < heads.length; i++) {
        if (heads[i].getBoundingClientRect().top < window.innerHeight * 0.35) current = heads[i].id;
      }
      links.forEach(function (a) { a.classList.remove("on"); });
      if (current && map[current]) map[current].classList.add("on");
    }, { rootMargin: "0px 0px -60% 0px" });
    heads.forEach(function (h) { io.observe(h); });
  }

  /* ---- search ---- */
  function initSearch() {
    var dlg = document.getElementById("search");
    var input = document.getElementById("search-input");
    var list = document.getElementById("search-results");
    if (!dlg || !input || !list) return;
    var openers = document.querySelectorAll("[data-search-open]");
    var active = -1, results = [];

    function open() {
      if (typeof dlg.showModal === "function") dlg.showModal(); else dlg.setAttribute("open", "");
      input.select();
      run();
    }
    function close() { if (dlg.open) dlg.close(); }
    openers.forEach(function (b) { b.addEventListener("click", open); });
    document.addEventListener("keydown", function (e) {
      var tag = (e.target.tagName || "").toLowerCase();
      var typing = tag === "input" || tag === "textarea" || e.target.isContentEditable;
      if ((e.key === "/" && !typing) || ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k")) {
        e.preventDefault(); open();
      }
    });
    dlg.addEventListener("click", function (e) { if (e.target === dlg) close(); });

    function esc(s) { return s.replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }
    function mark(text, terms) {
      var out = esc(text);
      terms.forEach(function (t) {
        if (t.length < 2) return;
        var re = new RegExp("(" + t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + ")", "ig");
        out = out.replace(re, "<mark>$1</mark>");
      });
      return out;
    }
    function score(entry, terms) {
      var t = entry.t.toLowerCase(), x = (entry.x || "").toLowerCase(), p = (entry.p || "").toLowerCase();
      var total = 0;
      for (var i = 0; i < terms.length; i++) {
        var q = terms[i], s = 0;
        if (t === q) s = 120;
        else if (t.indexOf(q) === 0) s = 80;
        else if (new RegExp("(^|[^a-z0-9])" + q.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).test(t)) s = 60;
        else if (t.indexOf(q) > -1) s = 40;
        else if (p.indexOf(q) > -1) s = 15;
        else if (x.indexOf(q) > -1) s = 6 + Math.min(6, x.split(q).length - 1);
        if (!s) return 0;
        total += s;
      }
      if (entry.k === "Topic") total += 25;
      if (entry.k === "Argument") total += 5;
      if (!entry.p) total += 4;
      return total;
    }
    function snippet(entry, terms) {
      if (entry.p) return entry.p;
      var x = entry.x || "";
      var lx = x.toLowerCase(), pos = -1;
      for (var i = 0; i < terms.length && pos < 0; i++) pos = lx.indexOf(terms[i]);
      if (pos < 0) return x.slice(0, 110);
      var start = Math.max(0, pos - 40);
      return (start ? "…" : "") + x.slice(start, start + 120) + "…";
    }
    function run() {
      var idx = window.ODDITY_INDEX || [];
      var q = input.value.trim().toLowerCase();
      list.innerHTML = "";
      active = -1; results = [];
      if (!q) {
        list.innerHTML = '<li class="search-empty">Try <code>contamination</code>, <code>predict</code>, <code>step_oddity_filter</code> or <code>yardstick</code>.</li>';
        return;
      }
      var terms = q.split(/\s+/).filter(Boolean);
      var seen = {};
      results = idx.map(function (e) { return { e: e, s: score(e, terms) }; })
        .filter(function (r) { return r.s > 0; })
        .sort(function (a, b) { return b.s - a.s; })
        .filter(function (r) { if (seen[r.e.u]) return false; seen[r.e.u] = 1; return true; })
        .slice(0, 12);
      if (!results.length) {
        list.innerHTML = '<li class="search-empty">Nothing matches “' + esc(input.value.trim()) + '”. Try a function name, or browse the <a href="' + ROOT + 'reference/index.html">reference</a>.</li>';
        return;
      }
      results.forEach(function (r, i) {
        var li = document.createElement("li");
        li.setAttribute("role", "option"); li.id = "sr-" + i;
        li.setAttribute("aria-selected", "false");
        var title = r.e.k === "Argument" ? r.e.t + " (argument)" : r.e.t;
        li.innerHTML = '<a href="' + ROOT + r.e.u + '" tabindex="-1"><span class="r-t">' + mark(title, terms) +
          '</span><span class="r-p">' + mark(snippet(r.e, terms), terms) + '</span><span class="r-k">' + esc(r.e.k) + "</span></a>";
        li.addEventListener("mousemove", function () { setActive(i); });
        list.appendChild(li);
      });
      setActive(0);
    }
    function setActive(i) {
      var items = list.querySelectorAll('[role="option"]');
      if (!items.length) return;
      active = (i + items.length) % items.length;
      items.forEach(function (it, j) { it.setAttribute("aria-selected", j === active ? "true" : "false"); });
      input.setAttribute("aria-activedescendant", "sr-" + active);
      items[active].scrollIntoView({ block: "nearest" });
    }
    input.addEventListener("input", run);
    input.addEventListener("keydown", function (e) {
      if (e.key === "ArrowDown") { e.preventDefault(); setActive(active + 1); }
      else if (e.key === "ArrowUp") { e.preventDefault(); setActive(active - 1); }
      else if (e.key === "Enter") {
        e.preventDefault();
        var a = list.querySelector('[aria-selected="true"] a');
        if (a) { close(); window.location.href = a.href; }
      }
    });
  }

  /* ---- hero explorer ---- */
  function initExplorer() {
    var fig = document.getElementById("explorer");
    var dataEl = document.getElementById("hero-data");
    if (!fig || !dataEl) return;
    var D = JSON.parse(dataEl.textContent);
    var svg = fig.querySelector("svg");
    var pts = Array.prototype.slice.call(svg.querySelectorAll(".pt"));
    var n = D.s.length;
    var order = D.s.map(function (_, i) { return i; }).sort(function (a, b) { return D.s[b] - D.s[a]; });
    var rankOf = []; order.forEach(function (i, r) { rankOf[i] = r; });
    var q = function (sel) { return fig.querySelector(sel); };
    var ro = {};
    fig.querySelectorAll("[data-ro]").forEach(function (el) { ro[el.getAttribute("data-ro")] = el; });
    var cross = { x: q(".cx"), y: q(".cy") };
    var mkB = q(".mk-b"), mkR = q(".mk-r"), tB = q(".mk-tb"), tR = q(".mk-tr"), ring = q(".ring");
    var slider = document.getElementById("cont");
    var thr = D.thr[4], cj = 4;
    var sel = order[0];

    function f2(v) { return (v < 0 ? "−" : "") + Math.abs(v).toFixed(2); }
    function set(el, attrs) { for (var k in attrs) el.setAttribute(k, attrs[k]); }

    function select(i) {
      sel = i;
      var x = D.px[i], y = D.py[i];
      var yb = D.bb + D.k * D.c1[i], xr = D.br + D.k * D.c2[i];
      set(cross.x, { x1: x, x2: x, y1: y, y2: yb });
      set(cross.y, { x1: x, x2: xr, y1: y, y2: y });
      set(mkB, { cx: x, cy: yb }); set(mkR, { cx: xr, cy: y });
      set(ring, { cx: x, cy: y });
      tB.textContent = D.c1[i].toFixed(2); set(tB, { x: x, y: yb + 18 });
      tR.textContent = D.c2[i].toFixed(2);
      var vbw = svg.viewBox.baseVal.width, tw = tR.getComputedTextLength ? tR.getComputedTextLength() : 30;
      if (xr + 9 + tw > vbw - 2) set(tR, { x: xr - 9, y: y - 10, "text-anchor": "end" });
      else set(tR, { x: xr + 9, y: y + 4, "text-anchor": "start" });
      pts.forEach(function (p) { p.classList.remove("on"); });
      pts[i].classList.add("on");
      ro.rank.textContent = rankOf[i] + 1;
      ro.x.textContent = f2(D.x[i]); ro.y.textContent = f2(D.y[i]);
      ro.c1.textContent = D.c1[i].toFixed(2); ro.c2.textContent = D.c2[i].toFixed(2);
      ro.s.textContent = D.s[i].toFixed(2);
      ro.lab.textContent = D.first[i] <= cj ? "outlier" : "inlier";
    }
    function setThreshold() {
      var c = +slider.value / 100;
      var j = D.cont.findIndex(function (v) { return Math.abs(v - c) < 1e-9; });
      thr = D.thr[j]; cj = j;
      var count = 0;
      pts.forEach(function (p, i) {
        var hit = D.first[i] <= j;
        if (hit) count++;
        p.classList.toggle("hit", hit);
      });
      ro.cont.textContent = c.toFixed(2);
      ro.thr.textContent = thr.toFixed(2);
      ro.n.textContent = count;
      slider.setAttribute("aria-valuetext", "contamination " + c.toFixed(2) + ", threshold " + thr.toFixed(2) + ", " + count + " rows above it");
      select(sel);
    }
    function nearest(evt) {
      var pt = svg.createSVGPoint();
      pt.x = evt.clientX; pt.y = evt.clientY;
      var m = svg.getScreenCTM();
      if (!m) return -1;
      var p = pt.matrixTransform(m.inverse());
      var best = -1, bd = 26 * 26;
      for (var i = 0; i < n; i++) {
        var dx = D.px[i] - p.x, dy = D.py[i] - p.y, d = dx * dx + dy * dy;
        if (d < bd) { bd = d; best = i; }
      }
      return best;
    }
    svg.addEventListener("pointermove", function (e) {
      var i = nearest(e);
      if (i >= 0) { svg.classList.add("focus"); select(i); }
    });
    svg.addEventListener("pointerleave", function () { svg.classList.remove("focus"); });
    svg.addEventListener("click", function (e) { var i = nearest(e); if (i >= 0) select(i); });
    fig.querySelectorAll("[data-step]").forEach(function (b) {
      b.addEventListener("click", function () {
        var r = rankOf[sel] + (+b.getAttribute("data-step"));
        r = Math.max(0, Math.min(n - 1, r));
        svg.classList.add("focus");
        select(order[r]);
      });
    });
    slider.addEventListener("input", setThreshold);
    svg.classList.add("ready");
    select(order[0]);
    setThreshold();
  }

  ready(function () {
    initTheme(); initCopy(); initTabs(); initSidebar(); initToc(); initSearch(); initExplorer();
  });
})();
