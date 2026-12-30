// Dynamic auto-sizing width for the T3 Code sidebar.
// Measures every visible thread card across all 3 rows (including hover actions
// like Snooze/Settle) and expands or shrinks --sidebar-width so zero text is
// clipped, while respecting manual drag resizing (double-click rail or reload
// to re-enable auto-fit).
(() => {
  const W = window, D = document, MO = MutationObserver;
  if (W.__t3SidebarAutoFit) return;

  const MIN_W = 220, MAX_W = 420, MAX_VW = 0.35, SAFETY = 6, DEBOUNCE = 80, HYST = 2;
  const VAR = "--sidebar-width";
  const RAIL = '[data-slot="sidebar-rail"]';
  const WRAP = '[data-slot="sidebar-wrapper"]';
  const CARDS = '[data-testid^="sidebar-row-"],[data-testid="sidebar-draft-row"]';
  const ATOMIC = new Set(["SVG", "svg", "IMG", "CANVAS", "INPUT"]);

  let manual = false, applied = null, busy = false, timer = null, raf = null, dragX = null;
  let sbEl = null, wrapEl = null, sbObs = null, wrapObs = null, rzObs = null, offScroll = null;

  const range = D.createRange();
  const gcs = getComputedStyle;
  const q = (r, s) => r.querySelector(s);
  const rect = (e) => e.getBoundingClientRect();
  const on = (t, ev, fn, opt) => t.addEventListener(ev, fn, opt);
  const px = (v) => parseFloat(v) || 0;
  const padX = (cs) => px(cs.paddingLeft) + px(cs.paddingRight);
  const boxX = (cs) => padX(cs) + px(cs.borderLeftWidth) + px(cs.borderRightWidth);
  const skipPos = (cs) =>
    cs.display === "none" || cs.position === "absolute" || cs.position === "fixed";

  function textW(node) {
    if (!node.nodeValue || !node.nodeValue.trim()) return 0;
    range.selectNodeContents(node);
    const rs = range.getClientRects();
    if (rs.length <= 1) return rect(range).width;
    let m = 0;
    for (let i = 0; i < rs.length; i++) if (rs[i].width > m) m = rs[i].width;
    return m;
  }

  function intrinsic(el) {
    if (!el || el.nodeType !== 1 || el.classList.contains("sr-only")) return 0;
    const cs = gcs(el);
    if (cs.display === "none") return 0;
    if (ATOMIC.has(el.tagName)) return rect(el).width;

    const extra = boxX(cs);
    // Top-row right slot layers resting status/time and hover actions (Snooze/Settle).
    // Take the max of its children so neither resting nor hovered state ever clips.
    if (typeof el.className === "string" && el.className.includes("sidebar-status-slot")) {
      let m = 0;
      for (const c of el.children) {
        if (!c.hasAttribute("data-jump-hint")) m = Math.max(m, intrinsic(c));
      }
      return m + extra;
    }

    const flex = cs.display === "flex" || cs.display === "inline-flex";
    const col = flex && cs.flexDirection.startsWith("column");
    const gap = flex && !col ? px(cs.columnGap) : 0;
    let sum = 0, max = 0, count = 0;

    for (const n of el.childNodes) {
      let w = 0;
      if (n.nodeType === 3) {
        w = textW(n);
        if (w <= 0) continue;
      } else if (n.nodeType === 1) {
        if (n.classList.contains("sr-only") || skipPos(gcs(n))) continue;
        w = intrinsic(n);
      } else continue;
      if (col) max = Math.max(max, w);
      else { sum += w; count++; }
    }

    let total = (col ? max : sum + (count > 1 ? gap * (count - 1) : 0)) + extra;
    if ((cs.overflowX === "hidden" || cs.overflowX === "clip") && el.scrollWidth > el.clientWidth + 1) {
      total = Math.max(total, el.scrollWidth);
    }
    return total;
  }

  const findSidebar = () =>
    q(D, '[data-slot="sidebar"][data-app-sidebar]') || q(D, '[data-slot="sidebar"][data-side="left"]');

  function measureCard(card, boxW, vp) {
    const r = rect(card);
    if (r.height <= 0 || r.width <= 0 || r.bottom <= vp.top || r.top >= vp.bottom) return 0;

    if (card.dataset.testid === "sidebar-row-card" && card.firstElementChild) {
      const inner = card.firstElementChild;
      const cw = inner.clientWidth - padX(gcs(inner));
      if (cw <= 0) return 0;
      let maxRow = 0;
      for (const row of inner.children) maxRow = Math.max(maxRow, intrinsic(row));
      return maxRow > 0 ? boxW - cw + maxRow : 0;
    }

    const pad = padX(gcs(card));
    const cw = card.clientWidth - pad;
    if (cw <= 0) return 0;
    const rowW = Math.max(0, intrinsic(card) - pad);
    return rowW > 0 ? boxW - cw + rowW : 0;
  }

  function setWidth(wrap, w) {
    const cur = parseFloat(wrap.style.getPropertyValue(VAR));
    if (applied !== null && Math.abs(w - applied) < HYST && cur === applied) return;
    busy = true;
    try {
      wrap.style.setProperty(VAR, w + "px");
      applied = w;
    } finally {
      busy = false;
    }
  }

  function run(force) {
    if (manual) return;
    const sb = findSidebar();
    if (!sb) return;
    if (sb !== sbEl) bind(sb);

    const wrap = sb.closest(WRAP);
    const box = q(sb, '[data-slot="sidebar-container"]');
    if (!wrap || !box || sb.dataset.state === "collapsed" || wrap.dataset.sidebarDragState) return;

    const boxW = rect(box).width;
    if (boxW <= 0) return;

    const vp = rect(q(sb, '[data-sidebar="content"]') || box);
    let widest = 0, visible = 0;
    for (const card of sb.querySelectorAll(CARDS)) {
      const w = measureCard(card, boxW, vp);
      if (w > 0) {
        visible++;
        if (w > widest) widest = w;
      }
    }
    if (!visible) return;

    const maxW = Math.max(MIN_W, Math.min(MAX_W, Math.floor(W.innerWidth * MAX_VW)));
    const target = Math.max(MIN_W, Math.min(maxW, Math.ceil(widest + SAFETY)));
    if (force) applied = null;
    setWidth(wrap, target);
  }

  function schedule(now) {
    if (manual) return;
    if (timer !== null) { clearTimeout(timer); timer = null; }
    const go = () => {
      timer = null;
      if (raf !== null) cancelAnimationFrame(raf);
      raf = requestAnimationFrame(() => { raf = null; run(false); });
    };
    if (now) go();
    else timer = setTimeout(go, DEBOUNCE);
  }

  function unbind() {
    sbObs?.disconnect();
    wrapObs?.disconnect();
    rzObs?.disconnect();
    offScroll?.();
    sbObs = wrapObs = rzObs = offScroll = sbEl = wrapEl = null;
  }

  function bind(sb) {
    unbind();
    sbEl = sb;
    wrapEl = sb.closest(WRAP);

    sbObs = new MO(() => schedule(false));
    sbObs.observe(sb, {
      childList: true, subtree: true, characterData: true,
      attributes: true, attributeFilter: ["data-state", "class"],
    });

    if (wrapEl) {
      wrapObs = new MO(() => {
        if (busy || manual || wrapEl.dataset.sidebarDragState) return;
        const cur = parseFloat(wrapEl.style.getPropertyValue(VAR));
        if (applied !== null && cur !== applied) setWidth(wrapEl, applied);
        else schedule(false);
      });
      wrapObs.observe(wrapEl, {
        attributes: true,
        attributeFilter: ["style", "data-sidebar-state", "data-sidebar-drag-state"],
      });
    }

    if (typeof ResizeObserver === "function") {
      rzObs = new ResizeObserver(() => schedule(false));
      const sc = q(sb, '[data-sidebar="content"]');
      if (sc) rzObs.observe(sc);
    }

    const onScroll = () => schedule(false);
    on(sb, "scroll", onScroll, { capture: true, passive: true });
    offScroll = () => sb.removeEventListener("scroll", onScroll, { capture: true });
  }

  on(D, "pointerdown", (e) => {
    if (e.target instanceof Element && e.target.closest(RAIL)) dragX = e.clientX;
  }, true);
  on(D, "pointermove", (e) => {
    if (dragX !== null && Math.abs(e.clientX - dragX) >= 3) manual = true;
  }, true);
  const endDrag = () => { dragX = null; };
  on(D, "pointerup", endDrag, true);
  on(D, "pointercancel", endDrag, true);
  on(D, "dblclick", (e) => {
    if (e.target instanceof Element && e.target.closest(RAIL)) {
      manual = false;
      applied = null;
      setTimeout(() => run(true), 0);
    }
  }, true);
  on(W, "resize", () => schedule(false), { passive: true });

  function start() {
    new MO(() => {
      if (sbEl && sbEl.isConnected) return;
      const sb = findSidebar();
      if (sb && sb !== sbEl) { bind(sb); schedule(true); }
      else if (!sb && sbEl) unbind();
    }).observe(D.documentElement, { childList: true, subtree: true });

    const sb = findSidebar();
    if (sb) { bind(sb); schedule(true); }
    D.fonts?.ready?.then(() => schedule(false));
  }

  W.__t3SidebarAutoFit = {
    run: () => run(true),
    reset: () => { manual = false; applied = null; run(true); },
    status: () => ({ manual, applied }),
  };

  if (D.readyState === "loading") on(D, "DOMContentLoaded", start, { once: true });
  else start();
})();
