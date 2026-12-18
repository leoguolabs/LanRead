// Use the catalog's search index so aliases, pinyin and author searches also work here.
function setupFinder(page, { searchStars, normalized, searchLink, go }) {
  const finder = page.querySelector(".map-finder");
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
  function show() {
    const query = normalized(input.value);
    const words = query.split(/\s+/);
    matches = searchStars.filter(({ book }) => words.every((word) => book.search.includes(word)));
    if (query) {
      const exact = ({ book, label }) => normalized(label) === query || normalized(book.title) === query;
      matches.sort((a, b) => Number(exact(b)) - Number(exact(a)));
    }
    list.replaceChildren(...matches.map((star, i) => {
      const option = document.createElement("a");
      option.href = star.href;
      option.setAttribute("role", "option");
      option.tabIndex = -1;
      option.id = "map-option-" + i;
      const dot = document.createElement("i");
      dot.className = "map-dot";
      dot.dataset.group = star.group;
      const label = document.createElement("span");
      label.textContent = star.label;
      const author = document.createElement("small");
      author.textContent = star.book.authors.join(" · ");
      option.append(dot, label, author);
      return option;
    }));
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
        select(Math.max(0, Math.min(next, matches.length - 1)));
      }
    }
  });
  finder.addEventListener("focusout", (event) => {
    if (!finder.contains(event.relatedTarget)) close();
  });
}

// Blend the original coordinates with their percentile to spread dense clusters
// without letting a few outliers squeeze most of the books into one corner.
function layoutMap(stars, width, height) {
  for (const axis of ["x", "y"]) {
    const sorted = [...stars].sort((a, b) => a[axis] - b[axis]);
    const min = sorted[0][axis], range = sorted.at(-1)[axis] - min || 1;
    sorted.forEach((star, i) => {
      const ratio = (star[axis] - min) / range;
      const position = 0.37 * ratio + 0.63 * i / Math.max(1, stars.length - 1);
      if (axis === "x") star.left = 25 + position * (width - 50);
      else star.top = 30 + position * (height - 94);
    });
  }

  // Separate adjacent stars just enough to keep both selectable.
  const gap = Math.min(18, Math.sqrt(width * height / stars.length) * 0.59);
  const sorted = [...stars];
  for (let pass = 0; pass < 8; pass++) {
    sorted.sort((a, b) => a.left - b.left);
    for (let i = 0; i < sorted.length; i++) {
      const a = sorted[i];
      for (let j = i + 1; j < sorted.length; j++) {
        const b = sorted[j];
        const dx = b.left - a.left, dy = b.top - a.top;
        if (dx > gap) break;
        if (Math.abs(dy) > gap) continue;
        const distance = Math.hypot(dx, dy);
        if (!distance || distance >= gap) continue;
        const shift = (gap - distance) / (2 * distance);
        a.left -= dx * shift;
        a.top -= dy * shift;
        b.left += dx * shift;
        b.top += dy * shift;
      }
    }
  }
}

function layoutFocus(star, width, height) {
  star.left = width / 2;
  star.top = height / 2;
  const neighbors = [...star.neighbors].sort((a, b) =>
    Math.atan2(a.y - star.y, a.x - star.x) - Math.atan2(b.y - star.y, b.x - star.x));
  neighbors.forEach((other, i) => {
    // Preserve the order around the book while staggering adjacent titles.
    const angle = (i + 0.35) * Math.PI * 2 / neighbors.length;
    const radius = neighbors.length > 6 ? 0.77 + 0.22 * Math.sin(i * 2.4) : 0.73;
    other.left = star.left + Math.cos(angle) * radius * (star.left - 35);
    other.top = star.top + Math.sin(angle) * radius * (star.top - 55);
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

function paintSky(ctx, width, height) {
  // Fine atlas markings and dust stay behind the actual book network.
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
  ctx.save();
  ctx.translate(width / 2, height / 2);
  const unit = Math.min(width, height) / 4;
  ctx.strokeStyle = "#a7c7f42b";
  ctx.lineWidth = 0.7;
  for (const radius of [unit, 2 * unit, 3 * unit, 4 * unit]) {
    ctx.beginPath();
    ctx.setLineDash(radius === unit * 2 ? [] : [2, 6]);
    ctx.arc(0, 0, radius, 0, Math.PI * 2);
    ctx.stroke();
  }
  ctx.setLineDash([]);
  ctx.beginPath();
  for (let degree = 0; degree < 360; degree++) {
    ctx.rotate(Math.PI / 180);
    ctx.moveTo(unit * 2, 0);
    ctx.lineTo(unit * 2 + (degree % 10 ? 3 : 9), 0);
  }
  ctx.stroke();
  ctx.restore();
}

function placeLabels(layer, measure, visible, { focus, width, height, group, detail }) {
  const compact = width < 540;
  const maxLabels = Math.max(5, Math.round(width * height / (compact ? 26500 : 40000)));
  const occupied = [];
  const limit = compact ? 112 : 210;
  measure.font = getComputedStyle(layer).font;
  for (const star of visible) {
    if (occupied.length >= maxLabels && !focus) break;
    const { px, py, radius } = star;
    if (!focus && occupied.some((box) =>
      Math.abs(px - box.star.px) < width / 7 && Math.abs(py - box.star.py) < height / 5.8)) continue;
    const text = star.label.split("——")[0];
    const measured = Math.ceil(measure.measureText(text).width) + 8;
    if (measured > limit && !focus) continue;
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
      !occupied.some((b) => x < b.right + 12 && x + w > b.x - 12 && Math.abs(y - b.y) < 30) &&
      !visible.some((other) => other !== star && (focus || other.radius > 3.0) &&
        other.px > x - 5 && other.px < x + w + 5 && other.py > y - 4 && other.py < y + 26));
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
  const { stars, edges, focus, group, go } = options;
  setupFinder(page, options);
  const sky = page.querySelector(".map-sky");
  const canvas = sky.querySelector("canvas");
  const ctx = canvas.getContext("2d");
  const labels = sky.querySelector(".map-labels");
  const tooltip = sky.querySelector(".map-tooltip");
  const style = getComputedStyle(page);
  const background = document.createElement("canvas");
  let width, height, hover, drag, frame;
  let visible = [];
  let zoom = 1, panX = 0, panY = 0;
  stars.forEach((star, index) => {
    star.index = index;
    star.color = style.getPropertyValue("--map-" + star.group).trim();
  });

  function paint() {
    ctx.clearRect(0, 0, width, height);
    ctx.drawImage(background, 0, 0, width, height);
    for (const [a, b] of edges) {
      const highlighted = hover === a || hover === b;
      const direct = focus && (a === focus || b === focus);
      ctx.globalAlpha = direct ? 0.53 : 0.25;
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
    for (const star of stars) {
      if (star.px < -40 || star.px > width + 40 || star.py < -40 || star.py > height + 40) continue;
      const highlighted = hover === star || hover?.neighbors.includes(star);
      ctx.globalAlpha = hover && !highlighted ? 0.36 : 1;
      paintStar(ctx, star, star === focus || highlighted || star.book.recommendations >= 235);
    }
    ctx.globalAlpha = 1;
    if (hover || focus) {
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

  function draw() {
    const maxX = width * (zoom - 1) / 2, maxY = height * (zoom - 1) / 2;
    panX = Math.max(-maxX, Math.min(panX, maxX));
    panY = Math.max(-maxY, Math.min(panY, maxY));
    const density = Math.sqrt(width * height / stars.length);
    const scale = Math.min(1.2, density / 24) * Math.pow(zoom, 0.3);
    for (const star of stars) {
      star.px = star.left * zoom - maxX + panX;
      star.py = star.top * zoom - maxY + panY;
      star.radius = (0.88 + Math.pow(star.book.recommendations, 0.74) * 0.048) * scale;
    }
    visible = stars.filter(({ px, py }) => px >= 0 && py >= 0 && px <= width && py <= height);
    paint();
    placeLabels(labels, ctx, visible, { focus, width, height, group, detail: options.detail });
  }

  function resize() {
    width = sky.clientWidth;
    height = sky.clientHeight;
    if (!width || !height || !stars.length) return;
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
    paintSky(skyContext, width, height);
    if (focus) layoutFocus(focus, width, height);
    else layoutMap(stars, width, height);
    draw();
  }

  function hit(event) {
    const label = event.target.closest("[data-index]");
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

  function setZoom(next) {
    preview(null);
    const factor = next / zoom;
    panX *= factor;
    panY *= factor;
    zoom = next;
    sky.classList.toggle("zoomed", zoom > 1);
    sky.querySelector('[data-zoom="mapZoomIn"]').disabled = zoom >= 4;
    sky.querySelector('[data-zoom="mapZoomOut"]').disabled = zoom <= 1;
    draw();
  }

  sky.querySelector(".map-zoom").addEventListener("click", (event) => {
    const action = event.target.closest("button")?.dataset.zoom;
    if (action === "mapZoomIn") setZoom(Math.min(4, zoom * 1.5));
    if (action === "mapZoomOut") setZoom(Math.max(1, zoom / 1.5));
    if (action === "mapReset") setZoom(1);
  });
  sky.querySelector('[data-zoom="mapZoomOut"]').disabled = true;
  sky.addEventListener("keydown", (event) => {
    if (zoom <= 1 || event.altKey || event.ctrlKey || event.metaKey) return;
    const step = 64;
    switch (event.key) {
      case "ArrowLeft": panX += step; break;
      case "ArrowRight": panX -= step; break;
      case "ArrowUp": panY += step; break;
      case "ArrowDown": panY -= step; break;
      default: return;
    }
    event.preventDefault();
    if (labels.contains(event.target)) sky.querySelector('[data-zoom="mapReset"]').focus();
    preview(null);
    draw();
  });
  canvas.addEventListener("pointerdown", (event) => {
    if (event.button || !event.isPrimary || !visible.length) return;
    drag = { x: event.clientX, y: event.clientY, panX, panY, moved: false };
    canvas.setPointerCapture(event.pointerId);
  });
  sky.addEventListener("pointermove", (event) => {
    if (!event.isPrimary) return;
    if (drag) {
      const dx = event.clientX - drag.x, dy = event.clientY - drag.y;
      const tolerance = event.pointerType === "touch" ? 9 : 4;
      if (!drag.moved && Math.hypot(dx, dy) < tolerance) return;
      drag.moved = true;
      if (zoom === 1) return;
      panX = drag.panX + dx;
      panY = drag.panY + dy;
      preview(null);
      cancelAnimationFrame(frame);
      frame = requestAnimationFrame(draw);
    } else if (event.pointerType !== "touch") preview(hit(event));
  });
  canvas.addEventListener("pointerup", (event) => {
    if (!event.isPrimary) return;
    if (drag && !drag.moved) {
      const star = hit(event);
      if (star) go(star === focus ? options.detail : star.href);
    }
    drag = null;
  });
  canvas.addEventListener("pointercancel", () => { drag = null; });
  sky.addEventListener("pointerleave", () => preview(null));
  labels.addEventListener("focusin", (event) => preview(hit(event)));
  labels.addEventListener("focusout", () => preview(null));
  const observer = new ResizeObserver(resize);
  observer.observe(sky);
  return () => {
    observer.disconnect();
    cancelAnimationFrame(frame);
  };
}
