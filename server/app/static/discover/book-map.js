export const MIN_ZOOM = 0.6;
export const MAX_ZOOM = 16;

const ATLAS_TICKS = Array.from({ length: 360 }, (_, degree) => {
  const rad = degree * Math.PI / 180;
  return [Math.cos(rad), Math.sin(rad), degree % 10 ? 3 : 9];
});

export function clampZoom(value) {
  return Math.max(MIN_ZOOM, Math.min(MAX_ZOOM, value));
}

export function panBounds(width, height, zoom) {
  return {
    maxX: width * Math.max(0, zoom - 1) / 2 + width * 0.35,
    maxY: height * Math.max(0, zoom - 1) / 2 + height * 0.35,
  };
}

export function clampPan(panX, panY, width, height, zoom) {
  const { maxX, maxY } = panBounds(width, height, zoom);
  return {
    panX: Math.max(-maxX, Math.min(panX, maxX)),
    panY: Math.max(-maxY, Math.min(panY, maxY)),
  };
}

export function computeZoomAt({ zoom, panX, panY, nextZoom, cx, cy, width, height }) {
  const targetZoom = clampZoom(nextZoom);
  const factor = targetZoom / zoom;
  const nextPanX = (cx - width / 2) * (1 - factor) + panX * factor;
  const nextPanY = (cy - height / 2) * (1 - factor) + panY * factor;
  const clamped = clampPan(nextPanX, nextPanY, width, height, targetZoom);
  return { zoom: targetZoom, panX: clamped.panX, panY: clamped.panY };
}

export function computePinch({
  startZoom, startPanX, startPanY, startDist, startMidX, startMidY,
  dist, midX, midY, width, height,
}) {
  const scale = dist / Math.max(10, startDist);
  const targetZoom = clampZoom(startZoom * scale);
  const factor = targetZoom / startZoom;
  const nextPanX = midX - width / 2 - (startMidX - width / 2 - startPanX) * factor;
  const nextPanY = midY - height / 2 - (startMidY - height / 2 - startPanY) * factor;
  const clamped = clampPan(nextPanX, nextPanY, width, height, targetZoom);
  return { zoom: targetZoom, panX: clamped.panX, panY: clamped.panY };
}

// Use the catalog's search index so aliases, pinyin and author searches also work here.
function setupFinder(page, { searchStars, normalized, searchLink, go }) {
  const finder = page.querySelector(".map-finder");
  if (!finder) return;
  const input = finder.querySelector("input");
  const popup = finder.querySelector(".map-matches");
  const list = finder.querySelector("[role=listbox]");
  let matches = [], selected = -1;

  function select(index) {
    list.children[selected]?.setAttribute("aria-selected", "false");
    selected = index;
    const option = list.children[index];
    if (option) {
      option.setAttribute("aria-selected", "true");
      input.setAttribute("aria-activedescendant", option.id);
      if (option.offsetTop < list.scrollTop) list.scrollTop = option.offsetTop;
      if (option.offsetTop + option.offsetHeight > list.scrollTop + list.clientHeight)
        list.scrollTop = option.offsetTop + option.offsetHeight - list.clientHeight;
    } else input.removeAttribute("aria-activedescendant");
  }
  function close() {
    popup.hidden = true;
    input.setAttribute("aria-expanded", "false");
    select(-1);
  }
  function appendResults() {
    const start = list.children.length;
    for (const star of matches.slice(start, start + 32)) {
      const option = document.createElement("a");
      option.href = star.href;
      option.setAttribute("role", "option");
      option.tabIndex = -1;
      option.id = "map-option-" + list.children.length;
      const dot = document.createElement("i");
      dot.className = "map-dot";
      dot.dataset.group = star.group;
      const label = document.createElement("span");
      label.textContent = star.label;
      const author = document.createElement("small");
      author.textContent = star.book.authors.join(" · ");
      option.append(dot, label, author);
      list.append(option);
    }
  }
  list.addEventListener("scroll", () => {
    if (list.scrollTop + list.clientHeight >= list.scrollHeight - 80) appendResults();
  });
  function show() {
    const query = normalized(input.value);
    matches = query ? findStars(searchStars, query, normalized) : searchStars;
    list.replaceChildren();
    appendResults();
    list.scrollTop = 0;
    popup.querySelector("p").hidden = !!matches.length;
    finder.querySelector(".map-global").href = searchLink(input.value.trim());
    popup.hidden = false;
    input.setAttribute("aria-expanded", "true");
    select(query && matches.length ? 0 : -1);
  }
  input.addEventListener("focus", show);
  input.addEventListener("click", () => { if (popup.hidden) show(); });
  input.addEventListener("input", show);
  input.addEventListener("keydown", (event) => {
    if (event.isComposing) return;
    if (event.key === "Escape") {
      event.preventDefault();
      close();
      input.blur();
    } else if (event.key === "Enter") {
      event.preventDefault();
      go(matches[selected]?.href || searchLink(input.value.trim()));
    } else if (["ArrowDown", "ArrowUp"].includes(event.key)) {
      event.preventDefault();
      if (popup.hidden) show();
      if (matches.length) {
        const next = event.key === "ArrowDown" ? selected + 1 : selected - 1;
        if (next >= list.children.length) appendResults();
        select(Math.max(0, Math.min(next, matches.length - 1)));
      }
    }
  });
  finder.addEventListener("focusout", (event) => {
    if (!finder.contains(event.relatedTarget)) close();
  });
}

export function findStars(stars, query, normalized) {
  const words = query.split(/\s+/);
  const exact = [], partial = [];
  for (const star of stars) {
    const { book } = star;
    if (!words.every((word) => book.search.includes(word))) continue;
    if (normalized(book.title) === query || normalized(book.zh) === query || normalized(book.zhHant) === query) exact.push(star);
    else partial.push(star);
  }
  return exact.concat(partial);
}

// The full map uses the same stable coordinates as the app. Fit a filtered
// sector to the viewport without changing the order of its stars.
function layoutMap(stars, group) {
  let minX = 0, maxX = 1000, minY = 0, maxY = 1000;
  if (group) {
    minX = minY = 1000;
    maxX = maxY = 0;
    for (const { x, y } of stars) {
      minX = Math.min(minX, x);
      minY = Math.min(minY, y);
      maxX = Math.max(maxX, x);
      maxY = Math.max(maxY, y);
    }
  }
  for (const star of stars) {
    star.left = group ? 0.05 + 0.9 * (star.x - minX) / (maxX - minX || 1) : star.x / 1000;
    star.top = group ? 0.05 + 0.9 * (star.y - minY) / (maxY - minY || 1) : star.y / 1000;
  }
}

function layoutFocus(star) {
  star.left = star.top = 0.5;
  const neighbors = [...star.neighbors].sort((a, b) =>
    Math.atan2(a.y - star.y, a.x - star.x) - Math.atan2(b.y - star.y, b.x - star.x));
  neighbors.forEach((other, i) => {
    // Preserve the order around the book while staggering adjacent titles.
    const angle = (i + 0.35) * Math.PI * 2 / neighbors.length;
    const radius = neighbors.length > 6 ? 0.77 + 0.22 * Math.sin(i * 2.4) : 0.73;
    other.left = star.left + Math.cos(angle) * radius * 0.45;
    other.top = star.top + Math.sin(angle) * radius * 0.4;
  });
}

function paintStar(ctx, star, bright) {
  const { px, py, radius, color } = star;
  const glow = ctx.createRadialGradient(px, py, 0, px, py, radius * 6);
  glow.addColorStop(0, color);
  glow.addColorStop(0.18, color + "50");
  glow.addColorStop(0.43, color + "17");
  glow.addColorStop(1, color + "00");
  ctx.fillStyle = glow;
  ctx.fillRect(px - radius * 6, py - radius * 6, radius * 12, radius * 12);
  if (bright) {
    ctx.fillStyle = color + "a0";
    ctx.beginPath();
    for (let i = 0; i < 8; i++) {
      const length = radius * (i % 2 ? 0.3 : 4.5);
      ctx.lineTo(px + Math.cos(i * Math.PI / 4) * length, py + Math.sin(i * Math.PI / 4) * length);
    }
    ctx.fill();
  }
  ctx.beginPath();
  ctx.arc(px, py, radius, 0, Math.PI * 2);
  ctx.fillStyle = color;
  ctx.fill();
  ctx.beginPath();
  ctx.arc(px, py, radius * (bright ? 0.79 : 0.36), 0, Math.PI * 2);
  ctx.fillStyle = bright ? "#fffdf3" : "#ffffff88";
  ctx.fill();
}

function paintDust(ctx, width, height) {
  // Fine dust stays behind the actual book network.
  let seed = 17;
  function random() {
    seed = seed * 16807 % 2147483647;
    return seed / 2147483647;
  }
  for (let i = 0; i < width * height / 255; i++) {
    const size = random() * 1.25 + 0.25;
    ctx.fillStyle = `rgba(197,218,247,${0.08 + random() * 0.38})`;
    ctx.fillRect(random() * width, random() * height, size, size);
  }
}

function paintAtlas(ctx, width, height, zoom, panX, panY) {
  ctx.save();
  ctx.translate(width / 2 + panX, height / 2 + panY);
  const unit = Math.min(width, height) / 4 * zoom;
  ctx.strokeStyle = "#a7c7f42b";
  ctx.lineWidth = 0.7;
  for (const mult of [1, 2, 3, 4]) {
    ctx.beginPath();
    ctx.setLineDash(mult === 2 ? [] : [2, 6]);
    ctx.arc(0, 0, unit * mult, 0, Math.PI * 2);
    ctx.stroke();
  }
  ctx.setLineDash([]);
  ctx.beginPath();
  const ring = unit * 2;
  for (const [cos, sin, tick] of ATLAS_TICKS) {
    ctx.moveTo(cos * ring, sin * ring);
    ctx.lineTo(cos * (ring + tick), sin * (ring + tick));
  }
  ctx.stroke();
  ctx.restore();
}

function placeLabels(layer, measure, visible, { focus, width, height, group, detail, font }) {
  const compact = width < 540;
  const maxLabels = Math.max(5, Math.round(width * height / (compact ? 26500 : 40000)));
  const occupied = [];
  const limit = compact ? 112 : 210;
  if (font) measure.font = font;
  for (const star of visible) {
    if (occupied.length >= maxLabels) break;
    const { px, py, radius } = star;
    if (star !== focus && occupied.some((box) =>
      Math.abs(px - box.star.px) < width / 7 && Math.abs(py - box.star.py) < height / 5.8)) continue;
    const text = star.label.split("——")[0];
    const measured = Math.ceil(measure.measureText(text).width) + 8;
    if (measured > limit && star !== focus && occupied.length) continue;
    const w = Math.min(limit, measured);
    const offset = radius + (star === focus ? 16 : 7);
    const positions = [
      [px - w / 2, py + offset], [px - w / 2, py - offset - 22],
      [px + offset, py - 11], [px - offset - w, py - 11],
    ];
    if (focus) positions.push([px + offset, py + offset], [px - w - offset, py - offset - 22]);
    const spot = positions.find(([x, y]) =>
      x >= 5 && x + w < width - 5 && y >= 6 && y + 22 < height - 48 &&
      !((focus || group) && x < 150 && y < 56) &&
      !(x + w > width - 64 && y < 60) &&
      !(x + w > width - 150 && y + 22 > height - 64) &&
      !occupied.some((b) => x < b.right + 12 && x + w > b.x - 12 && Math.abs(y - b.y) < 30) &&
      (star === focus || !visible.some((other) => other !== star && other.radius > 3.0 &&
        other.px > x - 5 && other.px < x + w + 5 && other.py > y - 4 && other.py < y + 26)));
    if (!spot) continue;
    const [x, y] = spot;
    const label = document.createElement("a");
    label.href = star === focus ? detail : star.href;
    label.textContent = text;
    label.setAttribute("aria-label", star.label);
    label.style.left = x + "px";
    label.style.top = y + "px";
    label.style.width = w + "px";
    label.style.setProperty("--star", star.color);
    label.dataset.index = star.index;
    if (star === focus) label.className = "map-center";
    occupied.push({ star, x, y, right: x + w, label });
  }
  layer.replaceChildren(...occupied.map((box) => box.label));
}

export function mountMap(page, options) {
  const {
    stars, edges, focus, group, local, go,
    fullscreen: initialFullscreen = false,
    onFullscreenChange,
    fullscreenLabels = { enter: "Full screen", exit: "Exit full screen" },
  } = options;
  setupFinder(page, options);
  const sky = page.querySelector(".map-sky");
  const canvas = sky.querySelector("canvas");
  const ctx = canvas.getContext("2d");
  const labels = sky.querySelector(".map-labels");
  const tooltip = sky.querySelector(".map-tooltip");
  const zoomInButton = sky.querySelector('[data-zoom="mapZoomIn"]');
  const zoomOutButton = sky.querySelector('[data-zoom="mapZoomOut"]');
  const resetButton = sky.querySelector('[data-zoom="mapReset"]');
  const fullscreenButton = sky.querySelector("[data-map-fullscreen]");
  const finderInput = page.querySelector("#map-focus");
  const style = getComputedStyle(page);
  const background = document.createElement("canvas");
  let width = 0, height = 0, hover, drag, pinch, frame, resizeFrame, suppressTimer;
  let labelFont = "";
  let visible = [], visibleEdges = [];
  let zoom = 1, panX = 0, panY = 0;
  let suppressClick = false;
  let isFullscreen = Boolean(initialFullscreen);
  let nativeFullscreen = document.fullscreenElement === document.documentElement;
  const pointers = new Map();

  if (local && focus) layoutFocus(focus);
  else layoutMap(stars, group);
  const connected = new Set(focus?.neighbors);
  const colors = new Map();
  stars.forEach((star, index) => {
    star.index = index;
    if (!colors.has(star.group)) colors.set(star.group, style.getPropertyValue("--map-" + star.group).trim());
    star.color = colors.get(star.group);
  });

  function syncControls() {
    const transformed = Math.abs(zoom - 1) > 0.001 || Math.abs(panX) > 0.5 || Math.abs(panY) > 0.5;
    sky.classList.toggle("zoomed", zoom > 1.001);
    if (zoomInButton) zoomInButton.disabled = zoom >= MAX_ZOOM - 0.001;
    if (zoomOutButton) zoomOutButton.disabled = zoom <= MIN_ZOOM + 0.001;
    if (resetButton) resetButton.disabled = !transformed;
  }

  function syncFullscreenUI() {
    page.classList.toggle("is-fullscreen", isFullscreen);
    document.documentElement.classList.toggle("map-fullscreen-open", isFullscreen);
    if (fullscreenButton) {
      const text = isFullscreen ? fullscreenLabels.exit : fullscreenLabels.enter;
      fullscreenButton.setAttribute("aria-pressed", String(isFullscreen));
      fullscreenButton.setAttribute("aria-label", text);
      fullscreenButton.title = text;
    }
  }

  function setFullscreen(next, { skipNative = false } = {}) {
    const target = Boolean(next);
    if (isFullscreen === target) {
      syncFullscreenUI();
      return;
    }
    isFullscreen = target;
    preview(null);
    onFullscreenChange?.(isFullscreen);
    syncFullscreenUI();
    if (!skipNative) {
      if (isFullscreen) {
        if (document.fullscreenElement !== document.documentElement) {
          const request = document.documentElement.requestFullscreen?.();
          if (request && typeof request.then === "function") {
            request
              .then(() => { nativeFullscreen = document.fullscreenElement === document.documentElement; })
              .catch(() => { nativeFullscreen = false; });
          }
        }
      } else if (document.fullscreenElement === document.documentElement) {
        nativeFullscreen = false;
        document.exitFullscreen?.().catch(() => {});
      }
    }
    cancelAnimationFrame(resizeFrame);
    resizeFrame = requestAnimationFrame(resize);
  }

  function paint() {
    ctx.clearRect(0, 0, width, height);
    ctx.drawImage(background, 0, 0, width, height);
    paintAtlas(ctx, width, height, zoom, panX, panY);
    for (const [a, b] of visibleEdges) {
      const highlighted = hover === a || hover === b;
      const direct = focus && (a === focus || b === focus);
      ctx.globalAlpha = direct ? 0.85 : focus ? 0.09 : 0.25;
      ctx.strokeStyle = a.group === b.group ? a.color : "#aecdf2";
      ctx.lineWidth = direct ? 1 : 0.75;
      if (hover) {
        ctx.globalAlpha = highlighted ? 0.9 : 0.08;
        if (highlighted) {
          ctx.strokeStyle = hover.color;
          ctx.lineWidth = 1.4;
        }
      }
      ctx.beginPath();
      ctx.moveTo(a.px, a.py);
      ctx.lineTo(b.px, b.py);
      ctx.stroke();
    }
    for (const star of visible) {
      const highlighted = hover === star || hover?.neighbors.includes(star);
      const dim = hover ? !highlighted : focus && star !== focus && !connected.has(star);
      ctx.globalAlpha = dim ? 0.36 : 1;
      paintStar(ctx, star, star === focus || highlighted || star.book.recommendations >= 235);
    }
    ctx.globalAlpha = 1;
    if (hover || (focus && visible.includes(focus))) {
      const star = hover || focus;
      const ring = star === focus ? star.radius + 10 : star.radius + 6;
      ctx.strokeStyle = star.color;
      ctx.lineWidth = 1.2;
      ctx.beginPath();
      ctx.arc(star.px, star.py, ring, 0, Math.PI * 2);
      ctx.stroke();
      if (star === focus) {
        ctx.strokeStyle = star.color + "66";
        ctx.beginPath();
        ctx.arc(star.px, star.py, ring + 4, 0, Math.PI * 2);
        ctx.stroke();
      }
    }
  }

  function priority(star) {
    if (star === focus) return 2;
    return connected.has(star) ? 1 : 0;
  }

  function draw() {
    if (!width || !height) return;
    const clamped = clampPan(panX, panY, width, height, zoom);
    panX = clamped.panX;
    panY = clamped.panY;
    visible = [];
    const scale = Math.min(1.25, Math.max(0.75, Math.sqrt(width * height) / 600));
    for (const star of stars) {
      if (star !== focus && !connected.has(star) && star.minZoom > Math.max(1, zoom)) continue;
      const x = width * (0.5 + (star.left - 0.5) * zoom) + panX;
      const y = height * (0.5 + (star.top - 0.5) * zoom) + panY;
      if (x < 0 || y < 0 || x > width || y > height) continue;
      star.px = x;
      star.py = y;
      star.radius = star === focus ? 6 : (1.4 + Math.sqrt(star.book.recommendations) * 0.18) * scale;
      visible.push(star);
    }
    if (focus) visible.sort((a, b) => priority(b) - priority(a));
    const onScreen = new Set(visible);
    visibleEdges = edges.filter(([a, b]) => onScreen.has(a) && onScreen.has(b));
    paint();
    placeLabels(labels, ctx, visible, {
      focus, width, height, group, detail: options.detail, font: labelFont,
    });
    syncControls();
  }

  function scheduleDraw() {
    cancelAnimationFrame(frame);
    frame = requestAnimationFrame(draw);
  }

  function resize() {
    const nextWidth = sky.clientWidth;
    const nextHeight = sky.clientHeight;
    if (!nextWidth || !nextHeight || !stars.length) return;
    if (width && height) {
      panX = panX * (nextWidth / width);
      panY = panY * (nextHeight / height);
    } else if (focus && !local) {
      zoom = 8;
      panX = (0.5 - focus.left) * nextWidth * zoom;
      panY = (0.5 - focus.top) * nextHeight * zoom;
    }
    width = nextWidth;
    height = nextHeight;
    labelFont = getComputedStyle(labels).font;
    hover = null;
    sky.classList.remove("previewing");
    tooltip.hidden = true;
    const ratio = Math.min(2, window.devicePixelRatio || 1);
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
    ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
    background.width = canvas.width;
    background.height = canvas.height;
    const skyContext = background.getContext("2d");
    skyContext.scale(ratio, ratio);
    paintDust(skyContext, width, height);
    draw();
  }

  function hit(event) {
    const label = event.target.closest?.("[data-index]");
    if (label) return stars[label.dataset.index];
    if (event.target !== canvas) return;
    const rect = canvas.getBoundingClientRect();
    const x = event.clientX - rect.left, y = event.clientY - rect.top;
    let distance = event.pointerType === "touch" ? 19 : 11;
    let nearest;
    for (const star of visible) {
      const d = Math.hypot(x - star.px, y - star.py);
      if (d < distance) {
        nearest = star;
        distance = d;
      }
    }
    return nearest;
  }

  function preview(star) {
    if (hover === star) return;
    hover = star;
    sky.classList.toggle("previewing", !!star);
    tooltip.hidden = !star;
    for (const label of labels.children) {
      label.classList.toggle("map-neighbor", !!star?.neighbors.includes(stars[label.dataset.index]));
    }
    if (star) {
      tooltip.querySelector("strong").textContent = star.label;
      tooltip.querySelector("span").textContent = star.book.authors.join(" · ");
      tooltip.style.setProperty("--star", star.color);
      const x = Math.min(width - tooltip.offsetWidth - 8, star.px - tooltip.offsetWidth / 2);
      const y = star.py - tooltip.offsetHeight - 18;
      tooltip.style.left = Math.max(8, x) + "px";
      tooltip.style.top = (y < 8 ? star.py + 18 : y) + "px";
    }
    paint();
  }

  function zoomAt(nextZoom, cx = width / 2, cy = height / 2, { immediate = true } = {}) {
    if (!width || !height) return;
    preview(null);
    const next = computeZoomAt({ zoom, panX, panY, nextZoom, cx, cy, width, height });
    zoom = next.zoom;
    panX = next.panX;
    panY = next.panY;
    syncControls();
    if (immediate) draw();
    else scheduleDraw();
  }

  function resetView() {
    preview(null);
    zoom = 1;
    panX = 0;
    panY = 0;
    syncControls();
    draw();
  }

  function isControlTarget(target) {
    return Boolean(target?.closest?.(".map-zoom, .map-back, .map-fullscreen"));
  }

  function beginPinch() {
    const active = [...pointers.values()];
    if (active.length < 2) return;
    const rect = sky.getBoundingClientRect();
    const [a, b] = active;
    pinch = {
      startDist: Math.hypot(b.x - a.x, b.y - a.y),
      startMidX: (a.x + b.x) / 2 - rect.left,
      startMidY: (a.y + b.y) / 2 - rect.top,
      startZoom: zoom,
      startPanX: panX,
      startPanY: panY,
    };
    if (drag?.captured) {
      try { sky.releasePointerCapture(drag.pointerId); } catch {}
    }
    drag = null;
    suppressClick = true;
    sky.classList.add("dragging");
    preview(null);
  }

  function finishPointer(event) {
    if (!pointers.has(event.pointerId) && (!drag || drag.pointerId !== event.pointerId)) return;
    const wasMoved = Boolean(drag?.moved || pinch);
    const wasCanvasClick = Boolean(
      event.type === "pointerup" &&
      drag &&
      drag.pointerId === event.pointerId &&
      !drag.moved &&
      drag.startedOnCanvas &&
      !pinch
    );
    if (drag?.captured && drag.pointerId === event.pointerId) {
      try { sky.releasePointerCapture(event.pointerId); } catch {}
    }
    pointers.delete(event.pointerId);
    if (pointers.size >= 2) {
      beginPinch();
      return;
    }
    if (pointers.size === 1 && pinch) {
      const [[remainingId, remaining]] = pointers;
      pinch = null;
      drag = {
        pointerId: remainingId,
        x: remaining.x,
        y: remaining.y,
        panX,
        panY,
        moved: true,
        startedOnCanvas: false,
        captured: false,
      };
      return;
    }
    drag = null;
    pinch = null;
    sky.classList.remove("dragging");
    if (wasCanvasClick) {
      const star = hit(event);
      if (star) go(star === focus ? options.detail : star.href);
    }
    if (wasMoved) {
      clearTimeout(suppressTimer);
      suppressTimer = setTimeout(() => { suppressClick = false; }, 0);
    }
  }

  sky.querySelector(".map-zoom")?.addEventListener("click", (event) => {
    const action = event.target.closest("button")?.dataset.zoom;
    if (action === "mapZoomIn") zoomAt(zoom * 1.45);
    if (action === "mapZoomOut") zoomAt(zoom / 1.45);
    if (action === "mapReset") resetView();
  });

  fullscreenButton?.addEventListener("click", () => {
    setFullscreen(!isFullscreen);
  });

  finderInput?.addEventListener("focus", () => {
    if (isFullscreen) setFullscreen(false);
  });

  sky.addEventListener("keydown", (event) => {
    if (event.altKey || event.ctrlKey || event.metaKey) return;
    const step = 64;
    switch (event.key) {
      case "ArrowLeft": panX += step; break;
      case "ArrowRight": panX -= step; break;
      case "ArrowUp": panY += step; break;
      case "ArrowDown": panY -= step; break;
      default: return;
    }
    event.preventDefault();
    if (labels.contains(event.target)) resetButton?.focus();
    preview(null);
    draw();
  });

  function onDocumentKeydown(event) {
    if (event.defaultPrevented || event.isComposing || event.altKey || event.ctrlKey || event.metaKey) return;
    if (document.querySelector("dialog[open]")) return;
    if (event.target?.isContentEditable || event.target?.closest?.("input, textarea, select")) return;
    if (event.key === "Escape" && isFullscreen) {
      event.preventDefault();
      setFullscreen(false);
      return;
    }
    if (event.key === "f" || event.key === "F") {
      if (event.repeat) return;
      event.preventDefault();
      setFullscreen(!isFullscreen);
      return;
    }
    if (event.key === "+" || event.key === "=") {
      event.preventDefault();
      zoomAt(zoom * 1.45);
      return;
    }
    if (event.key === "-" || event.key === "_") {
      event.preventDefault();
      zoomAt(zoom / 1.45);
      return;
    }
    if (event.key === "0") {
      event.preventDefault();
      resetView();
    }
  }

  function onDocumentFullscreenChange() {
    if (document.fullscreenElement === document.documentElement) {
      nativeFullscreen = true;
    } else if (nativeFullscreen && isFullscreen) {
      nativeFullscreen = false;
      setFullscreen(false, { skipNative: true });
    }
  }

  sky.addEventListener("pointerdown", (event) => {
    if ((event.pointerType === "mouse" && event.button !== 0) || !stars.length) return;
    if (isControlTarget(event.target)) return;
    pointers.set(event.pointerId, { x: event.clientX, y: event.clientY, pointerType: event.pointerType });
    if (pointers.size === 1) {
      drag = {
        pointerId: event.pointerId,
        x: event.clientX,
        y: event.clientY,
        panX,
        panY,
        moved: false,
        startedOnCanvas: event.target === canvas,
        captured: false,
      };
      pinch = null;
    } else if (pointers.size === 2) {
      beginPinch();
    }
  });

  sky.addEventListener("pointermove", (event) => {
    if (pointers.has(event.pointerId)) {
      pointers.set(event.pointerId, { x: event.clientX, y: event.clientY, pointerType: event.pointerType });
    }
    if (pinch && pointers.size >= 2) {
      const [a, b] = [...pointers.values()];
      const rect = sky.getBoundingClientRect();
      const next = computePinch({
        ...pinch,
        dist: Math.hypot(b.x - a.x, b.y - a.y),
        midX: (a.x + b.x) / 2 - rect.left,
        midY: (a.y + b.y) / 2 - rect.top,
        width,
        height,
      });
      zoom = next.zoom;
      panX = next.panX;
      panY = next.panY;
      syncControls();
      scheduleDraw();
      return;
    }
    if (drag && event.pointerId === drag.pointerId) {
      const dx = event.clientX - drag.x, dy = event.clientY - drag.y;
      const tolerance = event.pointerType === "touch" ? 9 : 4;
      if (!drag.moved && Math.hypot(dx, dy) < tolerance) return;
      if (!drag.moved) {
        drag.moved = true;
        suppressClick = true;
        sky.classList.add("dragging");
        try {
          sky.setPointerCapture(event.pointerId);
          drag.captured = true;
        } catch {}
      }
      const clamped = clampPan(drag.panX + dx, drag.panY + dy, width, height, zoom);
      panX = clamped.panX;
      panY = clamped.panY;
      preview(null);
      syncControls();
      scheduleDraw();
      return;
    }
    if (!pointers.size && event.pointerType !== "touch") preview(hit(event));
  });

  sky.addEventListener("pointerup", finishPointer);
  sky.addEventListener("pointercancel", finishPointer);

  sky.addEventListener("click", (event) => {
    if (!suppressClick) return;
    event.preventDefault();
    event.stopPropagation();
    suppressClick = false;
  }, true);

  sky.addEventListener("dragstart", (event) => {
    event.preventDefault();
  });

  sky.addEventListener("wheel", (event) => {
    if (!width || !height || !stars.length) return;
    event.preventDefault();
    let dy = event.deltaY;
    if (event.deltaMode === 1) dy *= 16;
    else if (event.deltaMode === 2) dy *= height;
    const clampedDelta = Math.max(-120, Math.min(120, dy));
    const sensitivity = event.ctrlKey ? 0.01 : 0.0024;
    const factor = Math.exp(-clampedDelta * sensitivity);
    const rect = sky.getBoundingClientRect();
    zoomAt(zoom * factor, event.clientX - rect.left, event.clientY - rect.top, { immediate: false });
  }, { passive: false });

  sky.addEventListener("dblclick", (event) => {
    if (isControlTarget(event.target) || event.target.closest?.(".map-labels a")) return;
    if (hit(event)) return;
    const rect = sky.getBoundingClientRect();
    if (zoom >= MAX_ZOOM - 0.1) resetView();
    else zoomAt(zoom * 1.8, event.clientX - rect.left, event.clientY - rect.top);
  });

  sky.addEventListener("gesturestart", (event) => {
    event.preventDefault();
  }, { passive: false });

  sky.addEventListener("pointerleave", () => {
    if (!pointers.size) preview(null);
  });
  labels.addEventListener("focusin", (event) => preview(hit(event)));
  labels.addEventListener("focusout", () => preview(null));

  document.addEventListener("keydown", onDocumentKeydown);
  document.addEventListener("fullscreenchange", onDocumentFullscreenChange);

  syncFullscreenUI();
  syncControls();

  const observer = new ResizeObserver(resize);
  observer.observe(sky);
  return () => {
    observer.disconnect();
    cancelAnimationFrame(frame);
    cancelAnimationFrame(resizeFrame);
    clearTimeout(suppressTimer);
    document.removeEventListener("keydown", onDocumentKeydown);
    document.removeEventListener("fullscreenchange", onDocumentFullscreenChange);
  };
}
