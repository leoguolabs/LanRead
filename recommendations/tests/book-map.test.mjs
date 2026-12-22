import assert from "node:assert/strict";
import test from "node:test";
import {
  MIN_ZOOM,
  MAX_ZOOM,
  clampZoom,
  panBounds,
  clampPan,
  computeZoomAt,
  computePinch,
  mountMap,
  findStars,
} from "../../server/app/static/discover/book-map.js";

test("zoom math preserves focal point and respects zoom limits", () => {
  const width = 1000, height = 600;
  const cx = 750, cy = 180;
  // A world star at (left, top) that currently projects to (cx, cy) at zoom=1, pan=0.
  const starLeft = cx, starTop = cy;
  const zoomed = computeZoomAt({
    zoom: 1, panX: 0, panY: 0, nextZoom: 2.5, cx, cy, width, height,
  });
  assert.equal(zoomed.zoom, 2.5);
  const pxAfter = width / 2 + (starLeft - width / 2) * zoomed.zoom + zoomed.panX;
  const pyAfter = height / 2 + (starTop - height / 2) * zoomed.zoom + zoomed.panY;
  assert.ok(Math.abs(pxAfter - cx) < 1e-6);
  assert.ok(Math.abs(pyAfter - cy) < 1e-6);

  assert.equal(clampZoom(0.1), MIN_ZOOM);
  assert.equal(clampZoom(20), MAX_ZOOM);
});

test("panning is allowed at default 1x zoom and zoomed-out views within safe bounds", () => {
  const bounds1 = panBounds(800, 600, 1);
  assert.ok(bounds1.maxX > 200);
  assert.ok(bounds1.maxY > 150);

  const panned = clampPan(120, -90, 800, 600, 1);
  assert.deepEqual(panned, { panX: 120, panY: -90 });

  const clamped = clampPan(9999, -9999, 800, 600, 1);
  assert.equal(clamped.panX, bounds1.maxX);
  assert.equal(clamped.panY, -bounds1.maxY);

  const boundsOut = panBounds(800, 600, MIN_ZOOM);
  assert.ok(boundsOut.maxX > 0 && boundsOut.maxY > 0);
});

test("pinch computation scales and translates midpoint accurately", () => {
  const width = 400, height = 600;
  const result = computePinch({
    startZoom: 1,
    startPanX: 0,
    startPanY: 0,
    startDist: 100,
    startMidX: 250,
    startMidY: 300,
    dist: 200,
    midX: 280,
    midY: 320,
    width,
    height,
  });
  assert.equal(result.zoom, 2);
  // World point under startMid=(250,300) at zoom=1 is (250,300); after pinch it should land at (280,320).
  const px = width / 2 + (250 - width / 2) * result.zoom + result.panX;
  const py = height / 2 + (300 - height / 2) * result.zoom + result.panY;
  assert.ok(Math.abs(px - 280) < 1e-6);
  assert.ok(Math.abs(py - 320) < 1e-6);
});

function createClassList() {
  const set = new Set();
  return {
    add: (...names) => names.forEach((n) => set.add(n)),
    remove: (...names) => names.forEach((n) => set.delete(n)),
    toggle: (name, force) => {
      const next = force === undefined ? !set.has(name) : Boolean(force);
      if (next) set.add(name);
      else set.delete(name);
      return next;
    },
    contains: (name) => set.has(name),
  };
}

function createMockElement(tag = "div", attrs = {}) {
  const listeners = new Map();
  const children = [];
  const attributes = new Map(Object.entries(attrs));
  const styleProps = new Map();
  const el = {
    tagName: tag.toUpperCase(),
    classList: createClassList(),
    dataset: {},
    style: {
      setProperty: (k, v) => styleProps.set(k, v),
      getPropertyValue: (k) => styleProps.get(k) || "",
    },
    children,
    hidden: false,
    disabled: false,
    title: "",
    textContent: "",
    clientWidth: 800,
    clientHeight: 500,
    offsetWidth: 100,
    offsetHeight: 40,
    parentElement: null,
    addEventListener(type, fn, opts) {
      const key = typeof opts === "boolean" ? `${type}:${opts}` : `${type}:${Boolean(opts?.capture)}`;
      if (!listeners.has(key)) listeners.set(key, new Set());
      listeners.get(key).add(fn);
    },
    removeEventListener(type, fn, opts) {
      const key = typeof opts === "boolean" ? `${type}:${opts}` : `${type}:${Boolean(opts?.capture)}`;
      listeners.get(key)?.delete(fn);
    },
    dispatch(type, event = {}, capture = false) {
      const full = {
        type,
        target: el,
        defaultPrevented: false,
        preventDefault() { this.defaultPrevented = true; },
        stopPropagation() { this.stopped = true; },
        ...event,
      };
      const set = listeners.get(`${type}:${capture}`);
      if (set) for (const fn of [...set]) fn(full);
      return full;
    },
    setAttribute(k, v) { attributes.set(k, String(v)); },
    getAttribute(k) { return attributes.get(k) ?? null; },
    replaceChildren(...nodes) {
      children.length = 0;
      for (const n of nodes) {
        n.parentElement = el;
        children.push(n);
      }
    },
    contains(node) {
      let cur = node;
      while (cur) {
        if (cur === el) return true;
        cur = cur.parentElement;
      }
      return false;
    },
    closest(selector) {
      const parts = selector.split(",").map((s) => s.trim());
      let cur = el;
      while (cur) {
        for (const sel of parts) {
          if (sel === "button" && cur.tagName === "BUTTON") return cur;
          if (sel === "[data-index]" && cur.dataset?.index !== undefined) return cur;
          if (sel.startsWith(".") && cur.classList.contains(sel.slice(1).split(" ")[0])) return cur;
          if (sel === ".map-labels a" && cur.tagName === "A" && cur.parentElement?.classList?.contains("map-labels")) return cur;
        }
        cur = cur.parentElement;
      }
      return null;
    },
    getBoundingClientRect() {
      return { left: 0, top: 0, width: el.clientWidth, height: el.clientHeight };
    },
    setPointerCapture() {},
    releasePointerCapture() {},
    focus() {},
    listenerCount(type) {
      return (listeners.get(`${type}:false`)?.size || 0) + (listeners.get(`${type}:true`)?.size || 0);
    },
  };
  return el;
}

function createMockCanvas() {
  const canvas = createMockElement("canvas");
  const noop = () => {};
  const ctx = {
    clearRect: noop, drawImage: noop, save: noop, restore: noop, translate: noop,
    scale: noop, setTransform: noop, beginPath: noop, arc: noop, moveTo: noop,
    lineTo: noop, stroke: noop, fill: noop, fillRect: noop, setLineDash: noop,
    createRadialGradient: () => ({ addColorStop: noop }),
    measureText: (text) => ({ width: text.length * 8 }),
  };
  canvas.getContext = () => ctx;
  return canvas;
}

function setupMapHarness({ fullscreen = false, focusIndex = null, layered = false } = {}) {
  const prev = {
    document: globalThis.document,
    window: globalThis.window,
    getComputedStyle: globalThis.getComputedStyle,
    ResizeObserver: globalThis.ResizeObserver,
    requestAnimationFrame: globalThis.requestAnimationFrame,
    cancelAnimationFrame: globalThis.cancelAnimationFrame,
  };

  let fullscreenElement = null;
  let requestFullscreenCalls = 0;
  let exitFullscreenCalls = 0;

  const docEl = createMockElement("html");
  docEl.requestFullscreen = () => {
    requestFullscreenCalls += 1;
    fullscreenElement = docEl;
    mockDocument.dispatch("fullscreenchange");
    return Promise.resolve();
  };

  const mockDocument = createMockElement("document");
  Object.defineProperty(mockDocument, "fullscreenElement", {
    get: () => fullscreenElement,
  });
  mockDocument.documentElement = docEl;
  mockDocument.exitFullscreen = () => {
    exitFullscreenCalls += 1;
    fullscreenElement = null;
    mockDocument.dispatch("fullscreenchange");
    return Promise.resolve();
  };
  mockDocument.createElement = (tag) => (tag === "canvas" ? createMockCanvas() : createMockElement(tag));
  mockDocument.querySelector = () => null;

  const page = createMockElement("section");
  const sky = createMockElement("div");
  sky.classList.add("map-sky");
  sky.parentElement = page;
  const canvas = createMockCanvas();
  canvas.parentElement = sky;
  const labels = createMockElement("div");
  labels.classList.add("map-labels");
  labels.parentElement = sky;
  const tooltip = createMockElement("div");
  tooltip.classList.add("map-tooltip");
  tooltip.parentElement = sky;
  const strong = createMockElement("strong");
  const span = createMockElement("span");
  tooltip.querySelector = (s) => (s === "strong" ? strong : span);

  const zoomBox = createMockElement("div");
  zoomBox.classList.add("map-zoom");
  zoomBox.parentElement = sky;
  const zoomInBtn = createMockElement("button");
  zoomInBtn.dataset.zoom = "mapZoomIn";
  zoomInBtn.parentElement = zoomBox;
  const zoomOutBtn = createMockElement("button");
  zoomOutBtn.dataset.zoom = "mapZoomOut";
  zoomOutBtn.parentElement = zoomBox;
  const resetBtn = createMockElement("button");
  resetBtn.dataset.zoom = "mapReset";
  resetBtn.parentElement = zoomBox;

  const fullscreenBtn = createMockElement("button");
  fullscreenBtn.classList.add("map-fullscreen");
  fullscreenBtn.parentElement = sky;

  sky.querySelector = (sel) => ({
    canvas,
    ".map-labels": labels,
    ".map-tooltip": tooltip,
    ".map-zoom": zoomBox,
    '[data-zoom="mapZoomIn"]': zoomInBtn,
    '[data-zoom="mapZoomOut"]': zoomOutBtn,
    '[data-zoom="mapReset"]': resetBtn,
    "[data-map-fullscreen]": fullscreenBtn,
  })[sel] || null;

  page.querySelector = (sel) => (sel === ".map-sky" ? sky : null);

  let resizeCallback;
  globalThis.document = mockDocument;
  globalThis.window = { devicePixelRatio: 1 };
  globalThis.getComputedStyle = () => ({
    font: "500 14px sans-serif",
    getPropertyValue: () => "#85aaff",
  });
  globalThis.ResizeObserver = class {
    constructor(cb) { resizeCallback = cb; }
    observe() { resizeCallback(); }
    disconnect() {}
  };
  globalThis.requestAnimationFrame = (cb) => { cb(); return 1; };
  globalThis.cancelAnimationFrame = () => {};

  const stars = [
    { book: { id: "A", recommendations: 300, authors: ["Author A"] }, x: 0, y: 0, group: "tech", label: "Book A", href: "?view=map&focus=A", neighbors: [] },
    { book: { id: "B", recommendations: 100, authors: ["Author B"] }, x: 100, y: 100, group: "science", label: "Book B", href: "?view=map&focus=B", neighbors: [] },
  ];
  if (layered) {
    Object.assign(stars[0], { x: 510, y: 485, minZoom: 1 });
    Object.assign(stars[1], { x: 540, y: 520, minZoom: 8 });
  }
  stars[0].neighbors.push(stars[1]);
  stars[1].neighbors.push(stars[0]);

  const navigated = [];
  const fullscreenChanges = [];
  const dispose = mountMap(page, {
    stars,
    edges: [[stars[0], stars[1]]],
    searchStars: stars,
    focus: stars[focusIndex] ?? null,
    group: "",
    normalized: (s) => s.toLowerCase(),
    go: (href) => navigated.push(href),
    searchLink: (q) => "?q=" + q,
    fullscreen,
    onFullscreenChange: (v) => fullscreenChanges.push(v),
    fullscreenLabels: { enter: "Full screen", exit: "Exit full screen" },
  });

  const cleanup = () => {
    dispose();
    Object.assign(globalThis, prev);
  };

  return {
    page, sky, canvas, labels, zoomBox, zoomInBtn, zoomOutBtn, resetBtn, fullscreenBtn,
    docEl, mockDocument, stars, navigated, fullscreenChanges,
    getRequestFullscreenCalls: () => requestFullscreenCalls,
    getExitFullscreenCalls: () => exitFullscreenCalls,
    cleanup,
  };
}

test("mountMap supports dragging at 1x zoom, wheel zoom, pinch zoom, and reset", () => {
  const h = setupMapHarness();
  try {
    const initialPx = h.stars[0].px;
    const initialPy = h.stars[0].py;
    assert.equal(h.resetBtn.disabled, true);
    assert.equal(h.zoomOutBtn.disabled, false);

    // Drag at 1x zoom moves stars immediately.
    h.sky.dispatch("pointerdown", { pointerId: 1, pointerType: "mouse", button: 0, clientX: 200, clientY: 200, target: h.canvas });
    h.sky.dispatch("pointermove", { pointerId: 1, pointerType: "mouse", clientX: 280, clientY: 250, target: h.canvas });
    assert.equal(h.sky.classList.contains("dragging"), true);
    assert.ok(Math.abs(h.stars[0].px - (initialPx + 80)) < 1e-6);
    assert.ok(Math.abs(h.stars[0].py - (initialPy + 50)) < 1e-6);
    assert.equal(h.resetBtn.disabled, false);
    h.sky.dispatch("pointerup", { pointerId: 1, pointerType: "mouse", clientX: 280, clientY: 250, target: h.canvas });
    assert.equal(h.sky.classList.contains("dragging"), false);
    assert.equal(h.navigated.length, 0);

    // Clicking reset returns stars to initial position.
    h.zoomBox.dispatch("click", { target: h.resetBtn });
    assert.ok(Math.abs(h.stars[0].px - initialPx) < 1e-6);
    assert.ok(Math.abs(h.stars[0].py - initialPy) < 1e-6);
    assert.equal(h.resetBtn.disabled, true);

    // Wheel zoom zooms in and prevents default page scroll.
    const wheelEvent = h.sky.dispatch("wheel", { deltaY: -100, deltaMode: 0, clientX: 400, clientY: 250 });
    assert.equal(wheelEvent.defaultPrevented, true);
    assert.equal(h.sky.classList.contains("zoomed"), true);
    assert.equal(h.resetBtn.disabled, false);

    // Reset and test two-finger touch pinch-to-zoom.
    h.zoomBox.dispatch("click", { target: h.resetBtn });
    h.sky.dispatch("pointerdown", { pointerId: 10, pointerType: "touch", clientX: 350, clientY: 250, target: h.canvas });
    h.sky.dispatch("pointerdown", { pointerId: 11, pointerType: "touch", clientX: 450, clientY: 250, target: h.canvas });
    h.sky.dispatch("pointermove", { pointerId: 11, pointerType: "touch", clientX: 550, clientY: 250, target: h.canvas });
    assert.equal(h.sky.classList.contains("zoomed"), true);
    h.sky.dispatch("pointerup", { pointerId: 10, pointerType: "touch", clientX: 350, clientY: 250, target: h.canvas });
    h.sky.dispatch("pointerup", { pointerId: 11, pointerType: "touch", clientX: 550, clientY: 250, target: h.canvas });

    // Reset, then test tapping directly on a visible star navigates.
    h.zoomBox.dispatch("click", { target: h.resetBtn });
    const star = h.stars[0];
    h.sky.dispatch("pointerdown", { pointerId: 2, pointerType: "mouse", button: 0, clientX: star.px, clientY: star.py, target: h.canvas });
    h.sky.dispatch("pointerup", { pointerId: 2, pointerType: "mouse", clientX: star.px, clientY: star.py, target: h.canvas });
    assert.deepEqual(h.navigated, [star.href]);

    // Dragging starting on a book label pans the map and suppresses accidental click.
    const label = h.labels.children[0];
    assert.ok(label);
    const beforeLabelDragPx = h.stars[0].px;
    h.sky.dispatch("pointerdown", { pointerId: 3, pointerType: "mouse", button: 0, clientX: 100, clientY: 100, target: label });
    h.sky.dispatch("pointermove", { pointerId: 3, pointerType: "mouse", clientX: 150, clientY: 120, target: label });
    assert.ok(Math.abs(h.stars[0].px - (beforeLabelDragPx + 50)) < 1e-6);
    h.sky.dispatch("pointerup", { pointerId: 3, pointerType: "mouse", clientX: 150, clientY: 120, target: label });
    const syntheticClick = h.sky.dispatch("click", { target: label }, true);
    assert.equal(syntheticClick.defaultPrevented, true);
    assert.equal(syntheticClick.stopped, true);
  } finally {
    h.cleanup();
  }
});

test("mountMap supports fullscreen toggle, Escape/F shortcuts, and cleans up listeners", async () => {
  const h = setupMapHarness();
  try {
    assert.equal(h.page.classList.contains("is-fullscreen"), false);
    assert.equal(h.fullscreenBtn.getAttribute("aria-pressed"), "false");

    // Click fullscreen button enters fullscreen.
    h.fullscreenBtn.dispatch("click");
    await Promise.resolve();
    assert.equal(h.page.classList.contains("is-fullscreen"), true);
    assert.equal(h.docEl.classList.contains("map-fullscreen-open"), true);
    assert.equal(h.fullscreenBtn.getAttribute("aria-pressed"), "true");
    assert.equal(h.fullscreenBtn.getAttribute("aria-label"), "Exit full screen");
    assert.equal(h.getRequestFullscreenCalls(), 1);
    assert.deepEqual(h.fullscreenChanges, [true]);

    // Press Escape exits fullscreen.
    const esc = h.mockDocument.dispatch("keydown", { key: "Escape" });
    assert.equal(esc.defaultPrevented, true);
    assert.equal(h.page.classList.contains("is-fullscreen"), false);
    assert.equal(h.docEl.classList.contains("map-fullscreen-open"), false);
    assert.equal(h.getExitFullscreenCalls(), 1);
    assert.deepEqual(h.fullscreenChanges, [true, false]);

    // Press F toggles fullscreen back on.
    const fKey = h.mockDocument.dispatch("keydown", { key: "f" });
    assert.equal(fKey.defaultPrevented, true);
    assert.equal(h.page.classList.contains("is-fullscreen"), true);
    assert.deepEqual(h.fullscreenChanges, [true, false, true]);
  } finally {
    h.cleanup();
  }
  // Global listeners removed after dispose.
  assert.equal(h.mockDocument.listenerCount("keydown"), 0);
  assert.equal(h.mockDocument.listenerCount("fullscreenchange"), 0);
});

test("deep stars stay hidden until zoomed in and can be located directly", () => {
  const overview = setupMapHarness({ layered: true });
  try {
    assert.equal(overview.stars[1].px, undefined);
    for (let i = 0; i < 6; i++) overview.zoomBox.dispatch("click", { target: overview.zoomInBtn });
    assert.ok(overview.stars[1].px > 400);
    overview.zoomBox.dispatch("click", { target: overview.resetBtn });
    assert.ok(!overview.labels.children.some((label) => label.textContent === "Book B"));
  } finally {
    overview.cleanup();
  }
  const focused = setupMapHarness({ layered: true, focusIndex: 1 });
  try {
    const [a, b] = focused.stars;
    assert.ok(Math.abs(b.px - 400) < 1e-6);
    assert.ok(Math.abs(b.py - 250) < 1e-6);
    assert.ok(Math.abs(a.px - (400 - 0.03 * 800 * 8)) < 1e-6);
    focused.zoomBox.dispatch("click", { target: focused.zoomOutBtn });
    assert.ok(Math.abs(b.px - 400) < 1e-6);
    assert.ok(Math.abs(b.py - 250) < 1e-6);
  } finally {
    focused.cleanup();
  }
});

test("finder ranks exact titles across all levels and accepts multi-word queries", () => {
  const stars = [
    { book: { title: "The Bible Code", search: "the bible code" } },
    { book: { title: "Bible", zh: "圣经", search: "bible 圣经 shengjing" }, minZoom: 8 },
  ];
  const normalize = (text) => (text || "").toLowerCase();
  assert.equal(findStars(stars, "bible", normalize)[0], stars[1]);
  assert.deepEqual(findStars(stars, "shengjing bible", normalize), [stars[1]]);
});
