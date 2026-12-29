import {
  collectionView,
  isRanking,
  hash,
  normalized,
  rate,
  searchable,
  selectBooks,
} from "./collections.js?v=9";
import {
  DEFAULT_LANGUAGE,
  LANGUAGES,
  chooseGuideLanguage,
  interfaceLanguage,
  message,
  resourceName,
} from "./i18n.js?v=2";

// Keep the server's page-specific metadata through initial localization and back navigation.
const initialSearch = location.search;
const serverTitle = document.querySelector('meta[property="og:title"]')?.content;
const serverDescription = document.querySelector('meta[property="og:description"]')?.content;
const serverLanguage = document.documentElement.lang;
const main = document.querySelector("main");
const catalog = { books: [], byID: new Map(), guides: {}, meta: {}, co: {} };
const files = new Map();
let navigation = 0,
  full = false,
  initialized = false;
const pageSize = 24;
let locale = DEFAULT_LANGUAGE, translations = null;
const msg = (key, values) => message(translations || {}, key, values);
const fmt = (n) => n.toLocaleString(locale);
const esc = (v) =>
  String(v ?? "").replace(
    /[&<>"']/g,
    (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[
        c
      ],
  );
const t = (key, values) => esc(msg(key, values));
const title = (b) => (locale === "zh-Hant" && b.zhHant) || (locale === DEFAULT_LANGUAGE && b.zh) || b.title;
const activePeriod = () => query().get("view") === "annual" ? "annual" : "quarterly";
const recommendationCounts = (b) => b.periodCount
  ? msg(activePeriod() + "Count", { count: fmt(b.periodCount) })
  : msg("recommendationCounts", { recommended: fmt(b.recommendations), readers: fmt(b.readers) });
const query = () => new URLSearchParams(location.search);
const link = (values) =>
  "?" +
  new URLSearchParams(
    Object.entries({ ui: locale, ...values }).filter(([, v]) => v !== "" && v != null),
  ).toString();
const currentLink = (changes) =>
  link({ ...Object.fromEntries(query()), page: "", ...changes });
const mapLink = (id) => link({ view: "map", focus: id });
const workLink = (id, other = {}) => link({ book: id, view: activePeriod() === "annual" ? "annual" : undefined, ...other });
const enabled = (a, b) => (String(a) === String(b) ? " selected" : "");
const viewName = (view) => msg("view." + view);
const topicName = (slug) =>
  translations?.["topic." + slug] ?? catalog.meta.topics.find((topic) => topic.slug === slug)?.en ?? slug;
const button = (label, data, pressed) =>
  `<button type="button" data-action="${esc(data)}"${pressed == null ? "" : ' aria-pressed="' + pressed + '"'}>${esc(label)}</button>`;
function readLocal(key, fallback) {
  try {
    return JSON.parse(localStorage.getItem("lanread." + key)) ?? fallback;
  } catch {
    return fallback;
  }
}
const textAttributes = ["aria-label", "content", "title"];
const footerSlot = document.querySelector("#site-footer-slot");
const footerReady = footerSlot && fetch("./site-footer.html")
  .then((response) => response.ok ? response.text() : "")
  .then((markup) => { if (markup) footerSlot.outerHTML = markup; })
  .catch(() => {});

function updateShell() {
  document.documentElement.lang = locale;
  for (const el of document.querySelectorAll("[data-copy]")) {
    el.textContent = msg(el.dataset.copy);
  }
  for (const attribute of textAttributes) {
    const key = "data-copy-" + attribute;
    for (const el of document.querySelectorAll("[" + key + "]")) {
      el.setAttribute(attribute, msg(el.getAttribute(key)));
    }
  }
  document.querySelector(".brand").href = link({});
  for (const a of document.querySelectorAll("a[data-view]")) {
    a.href = link({ view: a.dataset.view });
  }
  const base = document.body.dataset.officialBase;
  for (const a of document.querySelectorAll("a[data-lanread-path]")) {
    a.href = base + msg("officialPrefix") + a.dataset.lanreadPath;
  }
  const footer = document.querySelector(".site-footer");
  if (footer) {
    footer.querySelector("[data-booklists-link]").href = base + "/discover/?ui=" + locale;
    footer.querySelector("[data-site-year]").textContent = new Date().getFullYear();
  }
  const feed = "./" + resourceName("feed.xml", locale);
  document.querySelector("#feed-link").href = feed;
  document.querySelector('link[type="application/rss+xml"]').href = feed;
  document.querySelector('link[rel="manifest"]').href = "./" + resourceName("manifest.webmanifest", locale);
}

const languagePicker = document.createElement("select");
languagePicker.className = "mobile-language";
languagePicker.dataset.copyAriaLabel = "siteLanguage";
document.querySelector("#site-language").after(languagePicker);
for (const [code, name] of Object.entries(LANGUAGES)) {
  const option = new Option(name, code);
  option.lang = code;
  languagePicker.add(option);
}
languagePicker.addEventListener("change", () => {
  document.querySelector(`[data-site-language][hreflang="${languagePicker.value}"]`).click();
});

function updateLanguageLinks() {
  languagePicker.value = locale;
  for (const a of document.querySelectorAll("[data-site-language]")) {
    const params = query();
    params.set("ui", a.hreflang);
    a.href = "?" + params + location.hash;
    if (a.hreflang === locale) a.setAttribute("aria-current", "true");
    else a.removeAttribute("aria-current");
  }
}

async function setLanguage(requested, ticket) {
  const preferred = interfaceLanguage(requested, readLocal("language", ""), navigator.language);
  if (locale === preferred && translations) return;
  let language = preferred;
  const load = (code) => json("./locales/" + code + ".json");
  const messages = await load(preferred).catch(() => {
    language = DEFAULT_LANGUAGE;
    return load(language);
  });
  if (ticket !== navigation) return;
  translations = messages;
  locale = language;
  updateShell();
}

const profile = { marks: readLocal("marks", {}), seen: readLocal("seen", []) };
function saveProfile(key) {
  try {
    localStorage.setItem("lanread." + key, JSON.stringify(profile[key]));
  } catch {
    notify(msg("saveBlocked"));
  }
}
function notify(msg) {
  const notice = document.querySelector("#notice");
  notice.textContent = msg;
  clearTimeout(notify.timer);
  notify.timer = setTimeout(() => {
    notice.textContent = "";
  }, 2800);
}
function json(path) {
  if (!files.has(path))
    files.set(
      path,
      fetch(path, { cache: "no-cache" })
        .then((r) => {
          if (!r.ok) throw Error(String(r.status));
          return r.json();
        })
        .catch((error) => {
          files.delete(path);
          throw error;
        }),
    );
  return files.get(path);
}
function index(books) {
  catalog.books = books.map((b) => ({ ...b, search: searchable(b) }));
  catalog.byID = new Map(catalog.books.map((b) => [b.id, b]));
}
async function fullIndex() {
  if (!full) {
    const all = await json("./data/books.json");
    index(all);
    full = true;
  }
}
async function ensureWorks(ids) {
  const missing = ids.filter(
    (id) => /^OL[0-9]+W$/.test(id) && !catalog.byID.has(id),
  );
  const slices = new Set(
    full ? [] : missing.map((id) => String(Number(id.slice(2, -1)) % 100).padStart(2, "0")),
  );
  await Promise.all(
    [...slices].map(async (suffix) => {
      const records = await json("./data/records/" + suffix + ".json");
      for (const book of records) {
        catalog.byID.set(book.id, { ...book, search: searchable(book) });
      }
    }),
  );
  if (catalog.meta.archivedWorks && missing.some((id) => !catalog.byID.has(id))) {
    const archived = await json("./data/archived-books.json");
    for (const id of missing) {
      if (archived[id]) catalog.byID.set(id, { ...archived[id], search: searchable(archived[id]) });
    }
  }
}
function bookCover(b, detail = false) {
  const cached = catalog.covers?.[b.id];
  const [width, height] = Array.isArray(cached) ? cached : [];
  const ratio = detail && width && height ? ` style="--cover-ratio: ${width} / ${height}"` : "";
  const sources = cached ? [`./covers/${b.id}.webp`] : [];
  if (b.coverArtwork?.image?.startsWith("https://")) sources.push(b.coverArtwork.image);
  const cover = b.openLibraryCover || b.cover;
  if (Number.isInteger(cover) && cover > 0) {
    const original = `https://covers.hackerbooks.org/p/${cover}.webp`;
    const mirror = `https://hackerbooks.qiaomu.ai/covers/${cover}.webp`;
    const openLibrary = `https://covers.openlibrary.org/b/id/${cover}-M.jpg?default=false`;
    sources.push(...(b.openLibraryCover ? [openLibrary] : [original, mirror, openLibrary]));
  }
  const [src, ...alternates] = sources;
  const fallback = alternates.length ? ` data-alternate-covers="${esc(alternates.join(" "))}"` : "";
  const img = src ? `<img src="${esc(src)}"${fallback} alt="" ${detail ? 'fetchpriority="high"' : 'loading="lazy"'} decoding="async">` : "";
  const accessible = detail ? `role="img" aria-label="${t("bookCover", {title: title(b)})}"` : 'aria-hidden="true"';
  return `<div ${accessible} class="card-art tone${hash(b.id) % 5}"${ratio}>
    <span class="type-cover"><strong>${esc(title(b))}</strong><small>${esc(b.authors[0])}</small></span>${img}</div>`;
}
function coverCredit(b, className) {
  const artwork = b.coverArtwork;
  if (!artwork?.page?.startsWith("https://") || !artwork.credit) return "";
  return `<a class="${className}" href="${esc(artwork.page)}" target="_blank" rel="noopener noreferrer">${esc(artwork.credit)}</a>`;
}
function saveButton(b) {
  const saved = !!profile.marks[b.id];
  return `<button class="card-mark" type="button" data-save="${b.id}" aria-pressed="${saved}"
    aria-label="${t(saved ? "removeFromShelf" : "addToShelf", { title: title(b) })}">${saved ? "✓" : "+"}</button>`;
}
function card(b) {
  return `<article class="card"><a class="card-main" href="${workLink(b.id)}">
    ${bookCover(b)}
    <div class="card-info"><h3>${esc(title(b))}</h3><p class="author">${esc(b.authors.join(" · "))}</p>
    <div class="card-stats"><p class="metrics">${esc(recommendationCounts(b))}</p>${catalog.guides[b.id] ? `<span class="ready">${t("guideAvailable")} ↗</span>` : ""}</div></div></a>
    ${b.coverArtwork?.credit === "Google Books" ? coverCredit(b, "card-cover-credit") : ""}
    ${saveButton(b)}</article>`;
}
const cardGrid = (books) =>
  `<div class="cards">${books.map(card).join("")}</div>`;
function searchBox(p) {
  return `<form class="search" role="search" data-search><input name="q" type="search" aria-label="${t("keyboardSearch")}" placeholder="${t("searchHint")}" value="${esc(p.get("q"))}"><button>${t("search")}</button></form>`;
}
function rail(view, p) {
  const item = (v, active = view === v) =>
    `<a href="${link({ view: v })}" ${active ? 'aria-current="page"' : ""}>${esc(viewName(v))}</a>`;
  return `<aside class="rail"><details ${innerWidth > 650 || view === "map" ? "open" : ""}><summary>${t("navLists")}</summary>
    ${["quarterly", "annual", "ready", "best", "recommended", "top", "rising", "lindy", "debated", "underrated", "explore"].map((v) => item(v)).join("")}
    <h3>${t("navMore")}</h3>${["trends", "map", "shelf", "personal"].map((v) => item(v)).join("")}</details>
    <details ${innerWidth > 650 || view === "topic" ? "open" : ""}><summary>${t("view.topic")}</summary>${catalog.meta.topics.map((topic) =>
      `<a href="${link({ topic: topic.slug })}" ${p.get("topic") === topic.slug ? 'aria-current="page"' : ""}>${esc(topicName(topic.slug))} <small>${fmt(topic.n)}</small></a>`).join("")}</details></aside>`;
}
function rankingUpdated() {
  const updated = new Date(catalog.rankings[activePeriod()].asOf * 1000);
  const date = updated.toLocaleString(locale, { dateStyle: "medium", timeStyle: "short" });
  return `<time class="ranking-updated" datetime="${updated.toISOString()}">${t("rankingUpdated", { date })}</time>`;
}

function hero() {
  const b = catalog.rankings[activePeriod()].books[0];
  if (!b) return "";
  const guide = catalog.guides[b.id];
  const metadata = [...b.authors, b.year].filter(Boolean).join(" · ");
  return `<section class="hero"><div class="hero-copy"><p class="eyebrow">${t(activePeriod() + "Leader")}${rankingUpdated()}</p><h1>${esc(title(b))}${title(b) !== b.title ? `<em>${esc(b.title)}</em>` : ""}</h1>
    <p>${esc(metadata)}<br>${esc(recommendationCounts(b))}</p>
    <a class="primary" href="${workLink(b.id, guide ? { read: "overview" } : {})}"${guide ? ' data-cta="guide_start"' : ""}>${t(guide ? "readQuickGuide" : "details")} →</a></div>
    <div class="hero-art"><a class="jacket" href="${workLink(b.id)}">${bookCover(b, true)}</a>
    ${coverCredit(b, "hero-credit")}</div></section>`;
}
function selectField(key, label, items, p) {
  return `<label>${esc(label)}<select name="${key}">${items.map(([v, l]) => `<option value="${esc(v)}"${enabled(p.get(key) || "", v)}>${esc(l)}</option>`).join("")}</select></label>`;
}
function filters(view, p) {
  const options = (numbers, suffix = "") => [[ "", msg("any") ], ...numbers.map((n) => [n, fmt(n) + suffix])];
  const decade = [
    ["", msg("all")],
    ["pre", msg("before1950")],
    ...[1950, 1960, 1970, 1980, 1990, 2000, 2010, 2020].map((n) => [n, msg("decade", { year: n })]),
  ];
  const since = [[ "", msg("any") ], ...[2015, 2020, 2025].map((n) => [n, msg("since", { year: n })])];
  const topics = [["", msg("all")], ...catalog.meta.topics.map((topic) => [topic.slug, topicName(topic.slug)])];
  const sorts = [["", msg("default")], ["best", msg("score")], ["recommended", msg("recommended")],
    ["rate", msg("recommendRate")], ["newest", msg("newest")], ["oldest", msg("oldest")]];
  return `<form data-filters><div class="filters">${selectField("decade", msg("pubDecade"), decade, p)}${selectField("since", msg("firstMentioned"), since, p)}
    ${view === "debated" ? selectField("sort", msg("sort"), [["", msg("criticRate")], ["decline", msg("decliningRate")]], p) : ""}
    ${view === "shelf" ? selectField("status", msg("status"), [["", msg("all")], ["want", msg("want")], ["read", msg("read")]], p) : ""}</div>
    <details class="adv" ${view === "explore" ? "open" : ""}><summary>${t("combineFilters")}</summary><div class="filters">
    ${selectField("topic", msg("topic"), topics, p)}
    ${[["from", "firstPublishedFrom"], ["until", "firstPublishedUntil"]].map(([field, label]) => `<label>${t(label)}<input type="number" name="${field}" value="${esc(p.get(field))}"></label>`).join("")}
    ${selectField("min", msg("recommended") + " ≥", options(isRanking(view) ? [2, 3, 5, 10, 20] : [5, 20, 50, 100, 300]), p)}${selectField("rate", msg("recommendRate") + " ≥", options([50, 65, 80], "%"), p)}
    ${selectField("critic", msg("criticRate") + " ≤", options([3, 8, 15], "%"), p)}${selectField("score", msg("score") + " ≥", options([50, 70, 80, 90]), p)}
    ${(view === "debated" || isRanking(view)) ? "" : selectField("sort", msg("sort"), sorts, p)}
    <label><input type="checkbox" name="recent" value="1" ${p.has("recent") ? "checked" : ""}>${t("recent")}</label>
    <label><input type="checkbox" name="hide" value="1" ${p.has("hide") ? "checked" : ""}>${t("hideSaved")}</label>
    <a href="${link({ view: view === "topic" ? "explore" : view, q: p.get("q") })}">${t("reset")}</a></div></details></form>`;
}
function suggestions(p) {
  const q = normalized(p.get("q"));
  if (!q || q.length < 2) return "";
  const parts = [...q]
    .map((c, i) => q.slice(i, i + 2))
    .filter((s) => s.length === 2);
  const nearest = catalog.books
    .map((b) => [b, parts.filter((s) => b.search.includes(s)).length])
    .filter(([, n]) => n)
    .sort((a, b) => b[1] - a[1])
    .slice(0, 3);
  return nearest.length
    ? `<p>${t("maybe")}</p><div class="tags">${nearest.map(([b]) => `<a href="${workLink(b.id)}">${esc(title(b))}</a>`).join("")}</div>`
    : "";
}
function readingPath(slug) {
  const path = catalog.paths?.[slug];
  if (!path) return "";
  const levels = [["start", "pathStart"], ["next", "pathNext"], ["deep", "pathDeep"]];
  return `<details class="panel"><summary>${t("readingPath")}</summary>${levels.map(([key, label]) =>
    `<h3>${t(label)}</h3><ol>${chooseBooks(path[key] || []).map((b) =>
      `<li><a href="${workLink(b.id)}">${esc(title(b))}</a></li>`).join("")}</ol>`).join("")}</details>`;
}

function collectionName(view, p) {
  if (view === "topic") return topicName(p.get("topic")) || viewName(view);
  if (view === "author") return p.get("author") || viewName(view);
  return viewName(view);
}

function collection(view, p) {
  let pool = catalog.books;
  if (isRanking(view)) pool = catalog.rankings[activePeriod()].books;
  if (view === "ready") pool = chooseBooks(Object.keys(catalog.guides));
  if (view === "shelf") pool = chooseBooks(Object.keys(profile.marks));
  if (view === "shared") pool = chooseBooks([...new Set((p.get("ids") || "").split(","))]);
  const rows = selectBooks(
    { ...catalog, books: pool },
    view,
    p,
    profile,
  );
  const last = Math.max(1, Math.ceil(rows.length / pageSize));
  const page = Math.max(1, Math.min(last, parseInt(p.get("page")) || 1));
  const desc = translations["desc." + view];
  const empty = t(view === "personal" ? "personalEmpty" : view === "shelf" ? "shelfEmpty" : "empty");
  const extras =
    view === "shelf" && Object.keys(profile.marks).length
      ? button(msg("shareShelf"), "share-shelf") + button(msg("copyShelf"), "copy-shelf")
      : view === "personal" && profile.seen.length
        ? button(msg("clearSeen"), "clear-seen")
        : "";
  return `<div class="section-head"><div><h2>${esc(collectionName(view, p))}</h2>${isRanking(view) ? rankingUpdated() : ""}<p>${desc ? esc(desc) + " · " : ""}${t("bookCount", { count: fmt(rows.length) })}</p></div></div>
    ${view === "topic" ? readingPath(p.get("topic")) : ""}${filters(view, p)}${extras ? '<div class="actions">' + extras + "</div>" : ""}${rows.length ? cardGrid(rows.slice((page - 1) * pageSize, page * pageSize)) : `<p class="empty">${empty}</p>${view === "search" ? suggestions(p) : ""}`}
    ${last > 1 ? `<nav class="pager" aria-label="${t("pagination")}">${page > 1 ? `<a class="button" href="${currentLink({ page: page - 1 })}">${t("prevPage")}</a>` : ""}<span>${fmt(page)} / ${fmt(last)}</span>${page < last ? `<a class="button" href="${currentLink({ page: page + 1 })}">${t("nextPage")}</a>` : ""}</nav>` : ""}`;
}

function chooseVersion(b, p) {
  const versions = catalog.guides[b.id] || {};
  const lang = chooseGuideLanguage(versions, p.get("lang"), locale);
  return lang ? { lang, digest: versions[lang], versions } : null;
}
function localizedLanguageName(code) {
  return new Intl.DisplayNames([locale], { type: "language" }).of(code) || code;
}
function guideLinks(b, version, p) {
  const links = Object.keys(version.versions).map((language) =>
    `<a lang="${esc(language)}" href="${workLink(b.id, { lang: language, read: p.get("read") })}" ${language === version.lang ? 'aria-current="true" class="tag-active"' : ""}>${esc(LANGUAGES[language] || localizedLanguageName(language))}</a>`).join("");
  return `<div class="guide-languages"><small>${t("guideLanguage")}</small><div class="tags" role="group" aria-label="${t("guideLanguage")}">${links}</div>${guideLanguageNote(version)}</div>`;
}
function guideLanguageNote(version) {
  return version.lang !== locale && !version.versions[locale]
    ? `<small>${t("guideFallback", { language: localizedLanguageName(version.lang) })}</small>` : "";
}
function freeGuideNotice(work, language) {
  const policy = catalog.freeGuides;
  const source = policy?.works[work];
  if (!source) return "";
  const notice = policy.messages[language] || policy.messages.en;
  const share = source.license.includes("-SA ") ? `<p>${esc(notice.shareAlike)}</p>` : "";
  return `<div class="guide-rights" lang="${esc(language)}" data-free-guide data-nosnippet>
    <strong>${esc(notice.access)}</strong>
    <p>${esc(notice.changes)} ${esc(source.credit)}</p>
    <a href="${esc(source.sourceURL)}">${esc(source.title)}</a>
    ${share}<p><a rel="license" href="${esc(source.licenseURL)}">${esc(source.license)}</a></p>
  </div>`;
}

function overviewText(guide) {
  const source = catalog.freeGuides?.works[guide.workID];
  const end = guide.summary.lastIndexOf("\n\n");
  if (source && end >= 0 && guide.summary.slice(end).includes(source.sourceURL)) {
    return guide.summary.slice(0, end);
  }
  return guide.summary;
}

function guideRights(b, language, read, chapterTitle) {
  const email = "support@isla-reader.top";
  const page = new URL(link({ book: b.id, lang: language, read }), location.href);
  const subject = `${msg("guideRightsReport")} · ${title(b)}`.replace(/[\r\n]/g, " ");
  const body = [title(b), b.authors.join(", "), chapterTitle, page.href].filter(Boolean).join("\r\n");
  const mail = `mailto:${email}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(body)}`;
  return `${freeGuideNotice(b.id, language)}<div class="guide-rights" data-nosnippet>
    <p>${t("guideRightsNotice")} ${t("guideRightsRequest")}</p>
    <a href="${esc(mail)}">${t("guideRightsReport")} · ${email}</a>
  </div>`;
}
function readerSettingsDialog() {
  return `<dialog class="reader-settings" aria-labelledby="reader-settings-title">
    <form method="dialog">
      <header><h2 id="reader-settings-title">${t("readingLayout")}</h2><button class="reader-close" aria-label="${t("close")}">×</button></header>
      <label for="reader-font">${t("readerFont")}</label>
      <select id="reader-font" name="font"><option value="serif">${t("readerSerif")}</option><option value="sans">${t("readerSans")}</option></select>
      <div class="reader-value"><label for="reader-size">${t("readerSize")}</label><span data-value="size"></span></div>
      <input id="reader-size" name="size" type="range" min="14" max="32" step="1">
      <div class="reader-value"><label for="reader-leading">${t("readerLeading")}</label><span data-value="leading"></span></div>
      <input id="reader-leading" name="leading" type="range" min="1.4" max="2.2" step="0.05">
      <fieldset><legend>${t("readerWidth")}</legend><div class="reader-width-choices">
        <label><input type="radio" name="width" value="narrow"><span>${t("readerNarrow")}</span></label>
        <label><input type="radio" name="width" value="standard"><span>${t("readerStandard")}</span></label>
        <label><input type="radio" name="width" value="wide"><span>${t("readerWide")}</span></label>
      </div></fieldset>
      <button type="button" class="reader-reset">${t("reset")}</button>
    </form></dialog>`;
}
const appLink = (b, lang, read = "") =>
  `lanread://recommendation/${encodeURIComponent(b.id)}?lang=${encodeURIComponent(lang)}${read ? "&amp;read=" + encodeURIComponent(read) : ""}`;
function remember(b) {
  profile.seen = [...new Set([...profile.seen.filter((id) => id !== b.id), b.id])].slice(-300);
  saveProfile("seen");
}
const heading = (text, next) =>
  `<p class="crumb"><a href="${link({ view: activePeriod() })}">${t("navDiscover")}</a> / ${next || esc(text)}</p>`;
function readerKeywords(chapter, lang) {
  const { keywords, keywordExplanations } = chapter;
  if (!keywords.length) return "";
  const heading = `<h2>${t("readerKeywords")}</h2>`;
  if (!keywordExplanations) {
    return `<section>${heading}<p lang="${lang}">${keywords.map(esc).join(" · ")}</p></section>`;
  }
  const entries = keywords.map((term) => {
    const explanation = keywordExplanations[term];
    const meaning = typeof explanation === "string" ? `<dd>${esc(explanation)}</dd>` : "";
    return `<dt>${esc(term)}</dt>${meaning}`;
  });
  return `<section>${heading}<dl lang="${lang}">${entries.join("")}</dl></section>`;
}
function guideReader(b, guide, selection, p, saved = false) {
  const idx = Number(p.get("read")) - 1;
  const chapter = Number.isInteger(idx) ? guide.chapters[idx] : null;
  const href = (i) => workLink(b.id, { lang: selection.lang, read: i });
  const lang = esc(selection.lang);
  const paragraphs = (s) => esc(s).split(/\n+/).map((v) => `<p>${v}</p>`).join("");
  const bullets = (values) => `<ul lang="${lang}">${values.map((v) => `<li>${esc(v)}</li>`).join("")}</ul>`;
  const pageTitle = chapter ? chapter.chapterTitle : guide.title;
  const sections = chapter
    ? `<p class="reader-duration">${t("minutes", { count: fmt(chapter.estimatedMinutes) })}</p>
       <section><h2>${t("chapterOverview")}</h2><div lang="${lang}">${paragraphs(chapter.aiNarrative)}</div></section>
       ${chapter.structure.length ? `<section><h2>${t("chapterStructure")}</h2><dl lang="${lang}">${chapter.structure.map((point) => `<dt>${esc(point.label)}</dt><dd>${esc(point.insight)}</dd>`).join("")}</dl></section>` : ""}
       ${chapter.keySentences.length ? `<section><h2>${t("keyPoints")}</h2>${bullets(chapter.keySentences)}</section>` : ""}
       ${readerKeywords(chapter, lang)}
       ${chapter.inspectionQuestions.length ? `<section><h2>${t("questions")}</h2>${bullets(chapter.inspectionQuestions)}</section>` : ""}`
    : `<div class="reader-summary" lang="${lang}">${paragraphs(overviewText(guide))}</div>
       ${guide.keyPoints.length ? `<section><h2>${t("keyPoints")}</h2>${bullets(guide.keyPoints)}</section>` : ""}`;
  const tocItem = (target, name, current, language) =>
    `<li><a href="${href(target)}"${current ? ' aria-current="page"' : ""}><span lang="${language}">${esc(name)}</span></a></li>`;
  const contents = `<div class="reader-book">${bookCover(b)}<div><strong lang="${lang}">${esc(guide.title)}</strong><small>${esc(b.authors.join(" · "))}</small>
    <a class="reader-app" data-cta="app_open_attempt" href="${appLink(b, selection.lang, chapter ? idx + 1 : "overview")}">${t("readInApp")} ↗</a></div></div>
    <nav class="reader-contents" aria-label="${t("contents")}"><h2>${t("contents")}</h2><ol class="reader-toc" tabindex="0">
    ${tocItem("overview", msg("quickGuide"), !chapter, locale)}
    ${guide.chapters.map((c, i) => tocItem(i + 1, c.chapterTitle, chapter && i === idx, lang)).join("")}</ol></nav>`;
  const languages = Object.keys(selection.versions).map((language) =>
    `<option value="${esc(language)}" lang="${esc(language)}"${enabled(language, selection.lang)}>${esc(LANGUAGES[language] || localizedLanguageName(language))}</option>`).join("");
  const previous = chapter ? href(idx === 0 ? "overview" : idx) : "";
  const next = !chapter || idx + 1 < guide.chapters.length ? href(chapter ? idx + 2 : 1) : "";
  const progress = chapter ? t("readerChapter", { current: fmt(idx + 1), total: fmt(guide.chapters.length) }) : t("quickGuide");
  return `<div class="reading" data-previous="${esc(previous)}" data-next="${esc(next)}">
    <aside class="reader-sidebar"><div class="reader-library">${contents}</div></aside>
    <div class="reader-options">
      <label class="reader-language"><span>${t("guideLanguage")}</span><select name="guide-language">${languages}</select></label>
      <button class="reader-typeset" type="button" aria-haspopup="dialog" aria-keyshortcuts="A"><b aria-hidden="true">Aa</b><span>${t("readingLayout")}</span></button>
      ${guideLanguageNote(selection)}
    </div>
    <div class="reader-desk">
      <div class="reader-running"><button type="button" class="reader-menu" aria-haspopup="dialog" aria-keyshortcuts="T"><span aria-hidden="true">☰</span> ${t("contents")}</button>
        <span class="reader-running-title" lang="${lang}">${esc(guide.title)}</span><span class="reader-chapter">${progress}</span></div>
      <div class="reader-sheet"><article class="reader-pages" aria-label="${esc(pageTitle)}" tabindex="-1">
        ${saved ? `<p role="status">${t("savedEdition")}</p>` : ""}<h1 lang="${lang}">${esc(pageTitle)}</h1>${sections}
        ${guideRights(b, selection.lang, chapter ? idx + 1 : "overview", chapter?.chapterTitle)}
      </article></div>
      <nav class="reader-pager" aria-label="${t("pagination")}" style="--chapter-progress: ${chapter ? (idx + 1) / guide.chapters.length * 100 : 0}%">
        <button type="button" data-turn="-1" aria-keyshortcuts="ArrowLeft PageUp Shift+Space"><span aria-hidden="true">←</span> ${t("prevPage")}</button>
        <div class="reader-page-info"><span class="reader-position" role="status" aria-atomic="true"></span>
          <button class="reader-key-hint" type="button" aria-haspopup="dialog" aria-controls="shortcuts" aria-label="${t("shortcuts")}">
            <kbd>←</kbd><kbd>→</kbd> ${t("readerKeyTurn")} <span aria-hidden="true">·</span> <kbd>?</kbd> ${t("readerKeyHelp")}
          </button></div>
        <button type="button" data-turn="1" aria-keyshortcuts="ArrowRight PageDown Space">${t("nextPage")} <span aria-hidden="true">→</span></button>
      </nav>
    </div>
    <dialog class="reader-drawer" aria-label="${t("contents")}"><form method="dialog"><button aria-label="${t("close")}">×</button></form></dialog>
    ${readerSettingsDialog()}
  </div>`;
}

// Keep the first visible character on screen when the user changes the text layout.
function firstReaderCharacter(pages) {
  const left = pages.getBoundingClientRect().left;
  const nodes = document.createTreeWalker(pages, NodeFilter.SHOW_TEXT);
  const range = document.createRange();
  while (nodes.nextNode()) {
    const node = nodes.currentNode;
    if (!node.textContent.trim()) continue;
    range.selectNodeContents(node);
    if (!Array.from(range.getClientRects()).some(rect => rect.width && rect.right > left && rect.left < left + pages.clientWidth)) continue;
    let start = 0, end = node.length - 1;
    while (start < end) {
      const middle = Math.floor((start + end) / 2);
      range.setStart(node, middle);
      range.setEnd(node, middle + 1);
      if (range.getBoundingClientRect().right <= left) start = middle + 1;
      else end = middle;
    }
    range.setStart(node, start);
    range.setEnd(node, start + 1);
    return range;
  }
  return null;
}

// Each CSS column occupies the reading area between the running header and the pager.
function mountReader(root) {
  const pages = root.querySelector(".reader-pages");
  const position = root.querySelector(".reader-position");
  const previous = root.querySelector('[data-turn="-1"]');
  const next = root.querySelector('[data-turn="1"]');
  const ticket = navigation;
  let page = history.state?.readerPage ?? 0;
  let count, stride, layoutAnchor;
  const settings = root.querySelector(".reader-settings");
  const form = settings.querySelector("form");
  const defaults = { font: "serif", size: 18, leading: 1.85, width: "standard" };
  function setForm(saved) {
    const fields = form.elements;
    fields.font.value = saved?.font === "sans" ? "sans" : defaults.font;
    fields.size.value = Number.isFinite(saved?.size) ? saved.size : defaults.size;
    fields.leading.value = Number.isFinite(saved?.leading) ? saved.leading : defaults.leading;
    fields.width.value = ["narrow", "wide"].includes(saved?.width) ? saved.width : defaults.width;
  }
  function applyLayout() {
    const fields = form.elements;
    const layout = { font: fields.font.value, size: fields.size.valueAsNumber,
      leading: fields.leading.valueAsNumber, width: fields.width.value };
    root.dataset.readerFont = layout.font;
    root.dataset.readerWidth = layout.width;
    root.style.setProperty("--reader-size", layout.size + "px");
    root.style.setProperty("--reader-leading", layout.leading);
    form.querySelector('[data-value="size"]').textContent = fmt(layout.size) + " px";
    form.querySelector('[data-value="leading"]').textContent = fmt(layout.leading) + "×";
    measure();
    return layout;
  }
  function saveLayout() {
    const layout = applyLayout();
    try { localStorage.setItem("lanread.reader-layout", JSON.stringify(layout)); } catch {}
  }

  function show(target) {
    page = Math.max(0, Math.min(target === "last" ? count - 1 : target, count - 1));
    pages.scrollLeft = page * stride;
    position.textContent = msg("readerPage", { current: fmt(page + 1), total: fmt(count) });
    previous.disabled = !root.dataset.previous && page === 0;
    next.disabled = !root.dataset.next && page === count - 1;
    if (history.state?.readerPage !== page) history.replaceState({ ...history.state, readerPage: page }, "");
  }
  function measure() {
    if (ticket !== navigation || !pages.clientWidth) return;
    const gap = parseFloat(getComputedStyle(pages).columnGap);
    stride = pages.getBoundingClientRect().width + gap;
    count = Math.max(1, Math.round((pages.scrollWidth + gap) / stride));
    const anchorX = layoutAnchor && layoutAnchor.getBoundingClientRect().left - pages.getBoundingClientRect().left + pages.scrollLeft;
    show(layoutAnchor ? Math.floor((anchorX + 0.5) / stride) : page);
  }
  function turn(direction) {
    if (ticket !== navigation) return;
    const target = page + direction;
    if (target >= 0 && target < count) {
      show(target);
      return;
    }
    const url = direction < 0 ? root.dataset.previous : root.dataset.next;
    if (url) go(url, { readerPage: direction < 0 ? "last" : 0 });
  }
  setForm(readLocal("reader-layout", null));
  applyLayout();
  function openSettings() {
    layoutAnchor = page > 0 ? firstReaderCharacter(pages) : null;
    settings.showModal();
  }
  root.querySelector(".reader-typeset").addEventListener("click", openSettings);
  root.querySelector(".reader-key-hint").addEventListener("click", openShortcutHelp);
  settings.addEventListener("close", () => { layoutAnchor = null; });
  form.addEventListener("input", saveLayout);
  form.querySelector(".reader-reset").addEventListener("click", () => {
    setForm(defaults);
    saveLayout();
  });
  root.querySelector('[name="guide-language"]').addEventListener("change", (event) => {
    go(currentLink({ lang: event.target.value }));
  });
  const resize = new ResizeObserver(measure);
  resize.observe(pages);
  document.fonts.addEventListener("loadingdone", measure);
  for (const button of [previous, next]) {
    button.addEventListener("click", () => turn(Number(button.dataset.turn)));
  }
  const drawer = root.querySelector(".reader-drawer");
  const library = root.querySelector(".reader-library");
  const sidebar = root.querySelector(".reader-sidebar");
  const currentChapter = library.querySelector('[aria-current="page"]');
  currentChapter?.scrollIntoView({ block: "nearest" });
  const menu = root.querySelector(".reader-menu");
  function focusContents() {
    if (menu.getClientRects().length) {
      drawer.append(library);
      drawer.showModal();
    }
    currentChapter?.focus();
  }
  menu.addEventListener("click", focusContents);
  drawer.addEventListener("close", () => sidebar.append(library));
  let touchStart;
  pages.addEventListener("touchstart", (e) => {
    touchStart = e.touches.length === 1 ? e.touches[0] : null;
  }, { passive: true });
  pages.addEventListener("touchend", (e) => {
    if (!touchStart || !window.getSelection().isCollapsed) return;
    const dx = e.changedTouches[0].clientX - touchStart.clientX;
    const dy = e.changedTouches[0].clientY - touchStart.clientY;
    touchStart = null;
    if (Math.abs(dx) > 50 && Math.abs(dx) > 1.5 * Math.abs(dy)) turn(dx < 0 ? 1 : -1);
  }, { passive: true });
  function handleKey(event) {
    if (ticket !== navigation || (event.shiftKey && event.key !== " ")) return false;
    const target = event.target;
    const insideReader = root.contains(target) || target === document.body || target === main;
    if (!insideReader && !["ArrowLeft", "ArrowRight", "PageUp", "PageDown"].includes(event.key)) return false;
    const inContents = target.closest(".reader-toc");
    switch (event.key) {
      case "ArrowLeft": case "ArrowRight":
        turn(event.key === "ArrowLeft" ? -1 : 1);
        break;
      case "PageUp": case "PageDown":
        if (inContents) return false;
        turn(event.key === "PageUp" ? -1 : 1);
        break;
      case " ":
        if (target.closest("button, a, summary, [role=button]") || inContents) return false;
        turn(event.shiftKey ? -1 : 1);
        break;
      case "Home": case "End":
        if (inContents) return false;
        show(event.key === "Home" ? 0 : "last");
        break;
      case "[": case "]": {
        const url = event.key === "[" ? root.dataset.previous : root.dataset.next;
        if (url && !event.repeat) go(url, { readerPage: 0 });
        break;
      }
      case "t": case "T":
        if (!event.repeat) focusContents();
        break;
      case "a": case "A":
        if (!event.repeat) openSettings();
        break;
      case "Escape":
        if (!inContents) return false;
        pages.focus({ preventScroll: true });
        break;
      default:
        return false;
    }
    return true;
  }
  return {
    handleKey,
    dispose() {
      resize.disconnect();
      document.fonts.removeEventListener("loadingdone", measure);
    },
  };
}
let activeReader;
function bookFacts(b, bibliography = {}) {
  const row = (label, value) => value ? `<dt>${t(label)}</dt><dd>${value}</dd>` : "";
  const authors = b.authors.map((author) => `<a href="${link({ author })}">${esc(author)}</a>`).join(" · ");
  const topics = b.topics.map((topic) => `<a href="${link({ topic })}">${esc(topicName(topic))}</a>`).join(" · ");
  const work = `<a href="https://openlibrary.org/works/${b.id}">Open Library ↗</a>`;
  const edition = [esc(bibliography.publisher), esc(bibliography.editionYear),
    bibliography.pages ? t("pageCount", { count: fmt(bibliography.pages) }) : ""].filter(Boolean).join(" · ");
  const isbn = bibliography.isbn;
  const isbnLink = isbn ? `<a href="${esc(bibliography.source || "https://openlibrary.org/isbn/" + isbn)}">${esc(isbn)} ↗</a>` : "";
  return row("bookAuthor", authors) + row("firstEdition", esc(b.year)) + row("topic", topics) +
    row("catalogEdition", edition) + row("editionISBN", isbnLink) + row("bookRecord", work);
}

function bookSynopsis(b, bibliography, note) {
  if (note) {
    return `<section class="synopsis"><h2>${esc(note.heading)}</h2>
      <p>${esc(note.summary)}</p><p>${esc(note.note)}</p>
      <a class="source-note" href="${esc(note.url)}">${esc(note.source)} ↗</a></section>`;
  }
  const chinese = locale === "zh-Hant" ? bibliography.summaryHant : locale === DEFAULT_LANGUAGE && bibliography.summaryZh;
  const summary = chinese || bibliography.summary || bibliography.summaryZh;
  if (!summary) return "";
  const limit = chinese || !bibliography.summary ? 220 : 520;
  const next = summary.slice(limit, limit + 160);
  const sentence = next.search(/[。！？\n]|[.!?](?:\s|$)/);
  const boundary = sentence >= 0 ? sentence : next.search(/\s/);
  const cut = limit + Math.max(0, boundary + 1);
  const long = summary.length > cut + 90;
  const more = long ? `<details><summary><span>${t("showMore")}</span><span>${t("showLess")}</span></summary><p>${esc(summary.slice(cut).trim())}</p></details>` : "";
  return `<section class="synopsis"><h2>${t("bookIntro")}</h2>
    <p>${esc(long ? summary.slice(0, cut).trim() : summary)}</p>${more}
    <a class="source-note" href="https://hackerbooks.qiaomu.ai/book/${b.id}">Hacker Books ↗</a></section>`;
}

function readingControls(b) {
  const mark = profile.marks[b.id] || {};
  const statusButton = (value, symbol) => {
    const active = mark.status === value;
    return `<button type="button" data-action="${value}" aria-pressed="${active}"><span aria-hidden="true">${active ? "✓" : symbol}</span>${t(value)}</button>`;
  };
  const stars = [1, 2, 3, 4, 5].map((n) =>
    `<label><input type="radio" name="book-rating" value="${n}" aria-label="${t("stars", {count: fmt(n)})}"${Number(mark.rating) === n ? " checked" : ""}><span aria-hidden="true"></span></label>`
  ).join("");
  return `<div class="shelf-status" role="group" aria-label="${t("navShelf")}">${statusButton("want", "+")}${statusButton("read", "○")}</div>
    ${mark.status === "read" ? `<fieldset class="book-rating"><legend>${t("myRating")}</legend><div class="stars">${stars}</div>
    <button class="rating-clear" type="button" data-action="clear-rating"${mark.rating ? "" : " hidden"}>${t("clearRating")}</button></fieldset>` : ""}`;
}

async function bookDetail(b, p, note, rankingRows) {
  const version = chooseVersion(b, p);
  if (version && p.has("read")) {
    const key = "saved-guide." + b.id + "." + version.lang;
    const previous = readLocal(key, "");
    try {
      const guide = await publishedGuide(b.id, version.lang, version.digest);
      try { localStorage.setItem("lanread." + key, JSON.stringify(version.digest)); } catch {}
      return guideReader(b, guide, version, p);
    } catch (error) {
      if (!/^[0-9a-f]{64}$/.test(previous) || previous === version.digest) throw error;
      const saved = await publishedGuide(b.id, version.lang, previous);
      return guideReader(b, saved, version, p, true);
    }
  }
  const related = (catalog.co[b.id] || []).map((id) => catalog.byID.get(id)).filter(Boolean);
  const siblings = related.length ? related :
    catalog.books.filter((x) => x.id !== b.id && x.topics.some((topic) => b.topics.includes(topic)));
  const read = version
    ? `<a class="primary" data-cta="guide_start" href="${workLink(b.id, { read: "overview", lang: version.lang })}">${t("readQuickGuide")} →</a>
       <a class="button" data-cta="guide_start" href="${workLink(b.id, { read: 1, lang: version.lang })}">${t("chapterOverview")}</a>
       <a data-cta="app_open_attempt" href="${appLink(b, version.lang, 1)}">${t("readInApp")} ↗</a>`
    : "";
  const stat = (n, label) => `<div><b>${n == null ? "—" : fmt(n)}</b><span>${t(label)}</span></div>`;
  const rankingReaders = new Set(rankingRows.map(([, author]) => author));
  const stats = { first: b.first, last: b.last, readers: fmt(b.readers), rate: fmt(Math.round(rate(b) * 100)), critics: fmt(b.critics) };
  const shard = await json("./data/context/" + partition(b.id) + ".json").catch(() => null);
  const bibliography = shard?.[b.id]?.bibliography || {};
  const subtitle = (locale === "zh-Hant" && b.subtitleHant) || (locale === DEFAULT_LANGUAGE && b.subtitle) || bibliography.subtitle;
  return `<article class="detail">${heading(msg("details"))}
    <header class="book-head"><div class="book-jacket">${bookCover(b, true)}${coverCredit(b, "book-cover-credit")}</div>
    <div class="book-identity"><div class="book-titles"><h1>${esc(title(b))}</h1>
      ${title(b) !== b.title ? `<p class="catalog-title">${esc(b.title)}</p>` : ""}
      <p class="book-subtitle">${esc(subtitle)}</p></div>
      <dl class="book-facts" id="work-facts">${bookFacts(b, bibliography)}</dl>
      <a class="primary book-map-link" href="${mapLink(b.id)}">
        <span aria-hidden="true">✦</span>${t("view.map")}<span aria-hidden="true">→</span>
      </a>
    </div>
    </header>
    <div class="shelf-strip"><div class="shelf-controls">${readingControls(b)}</div>
    <div class="share-tools">
      ${button(msg("copyLink"), "share-book")}${button(msg("saveCard"), "share-card")}</div></div>
    ${bookSynopsis(b, bibliography, note)}
    ${version ? `<section class="panel"><h2>${t("guidesHeading")}</h2><div class="actions">${read}</div>
      ${guideLinks(b, version, p)}${guideRights(b, version.lang)}</section>` : `<p class="guide-note">${t("guidePending")}</p>`}
    ${rankingRows.length ? `<section class="panel ranking-comments"><h2>${t(activePeriod() + "Count", { count: fmt(rankingReaders.size) })}</h2>
      ${rankingUpdated()}${rankingRows.map(commentQuote).join("")}</section>` : ""}
    <section class="community-counts"><h2>${t("hnShelf")}</h2>${b.snapshotDate ? `<p class="caption">${t("feedDescription", { date: b.snapshotDate })}</p>` : ""}<div class="number-row">${stat(b.recommendations, "explicitlyRecommended")}${stat(b.readers, "readers")}${stat(b.mentions, "mentions")}${stat(b.score, "score")}</div></section>
    <div id="work-history"></div>
    <section class="panel"><h2>${t("discussion")}</h2><p>${t("discussionStats", stats)}</p><div id="work-citations"></div><div id="discussion"><p class="caption">${t("discussionLoading")}</p></div></section>
    <section id="related"><div class="section-head"><h2>${t(related.length ? "sameDiscussion" : "sameTopic")}</h2></div>${cardGrid(siblings.slice(0, 6))}</section><div id="related-works"></div></article>`;
}

async function publishedGuide(work, language, digest) {
  const key = "guide:" + digest;
  if (!files.has(key)) {
    const load = async () => {
      const response = await fetch("./data/guides/" + digest + ".json");
      if (!response.ok) throw Error(String(response.status));
      const bytes = await response.arrayBuffer();
      if (globalThis.crypto?.subtle) {
        const sum = new Uint8Array(await crypto.subtle.digest("SHA-256", bytes));
        const hex = Array.from(sum, (n) => n.toString(16).padStart(2, "0")).join("");
        if (hex !== digest) throw Error("Guide checksum mismatch");
      }
      return JSON.parse(new TextDecoder().decode(bytes));
    };
    files.set(key, load().catch((error) => { files.delete(key); throw error; }));
  }
  const guide = await files.get(key);
  if (guide.version !== 1 || guide.workID !== work || guide.language !== language || !guide.chapters?.length)
    throw Error("Guide mismatch");
  return guide;
}

const partition = (id) => String(Number(id.slice(2, -1)) % 100).padStart(2, "0");

function historyPanel(record) {
  if (!record.years.length) return "";
  const first = record.years[0][0], last = record.years.at(-1)[0];
  const observations = new Map(record.years.map((row) => [row[0], row]));
  const years = Array.from({length: last - first + 1}, (_, i) => observations.get(first + i) || [first + i, 0, 0, 0, 0]);
  const peak = years.reduce((best, row) => row[1] > best[1] ? row : best);
  const active = years.filter((row) => row[2] > 0).length;
  const caption = [
    active ? t("historyActive", { count: fmt(active) }) : "",
    peak[1] ? t("historyPeak", { year: peak[0], count: fmt(peak[1]) }) : "",
   ].filter(Boolean).join(" ");
  const bars = years.map(([year, mentioned]) =>
    `<i style="height:${Math.max(2, 100 * mentioned / Math.max(peak[1], 1))}%"><span>${t("yearMentions", { year, count: fmt(mentioned) })}</span></i>`
  ).join("");
  const rows = years.map(([year, ...counts]) =>
    `<tr><th scope="row">${year}</th>${counts.map((n) => `<td>${fmt(n)}</td>`).join("")}</tr>`
  ).join("");
  const labels = ["readerReception", "recommended", "yearsRecommended", "recentShare"];
  const quality = record.score?.length === 4
    ? `<details><summary>${t("scoreFactors")}</summary><p class="caption">${t("scoreExplanation")}</p><div class="bars">${record.score.map((value, i) =>
        `<div class="bar"><span>${t(labels[i])}</span><i style="width:${value}%"></i><b>${value}%</b></div>`
      ).join("")}</div></details>` : "";
  return `<section class="panel"><h2>${t("bookHistory")}</h2><p>${caption}</p>
    <div class="year-bars" aria-hidden="true">${bars}</div><div class="year-axis"><span>${first}</span><span>${last === first ? "" : last}</span></div>
    <details><summary>${t("showYearlyReaders")}</summary><div class="table-scroll"><table><thead><tr><th>${t("year")}</th><th>${t("mentions")}</th><th>${t("recommended")}</th><th>${t("neutralReaders")}</th><th>${t("criticalReaders")}</th></tr></thead><tbody>${rows}</tbody></table></div></details>${quality}</section>`;
}

function citationGroups(citations) {
  const groups = [["r", "recommendPosts"], ["c", "criticPosts"], ["n", "neutralPosts"]];
  return groups.map(([stance, label]) => {
    const refs = citations.filter((row) => row[3] === stance);
    if (!refs.length) return "";
    return `<details><summary>${t(label)}</summary><ul>${refs.map(([id, user, date]) =>
      `<li><a href="https://news.ycombinator.com/item?id=${Number(id)}" target="_blank" rel="noopener">${esc(user)} · ${esc(date)} ↗</a></li>`
    ).join("")}</ul></details>`;
  }).join("");
}

async function bookContext(id, ticket, rankingIDs) {
  try {
    const shard = await json("./data/context/" + partition(id) + ".json");
    const record = shard[id];
    if (!record || ticket !== navigation) return;
    main.querySelector("#work-history").innerHTML = historyPanel(record);
    const citations = record.citations.filter(([id]) => !rankingIDs.has(Number(id)));
    main.querySelector("#work-citations").innerHTML = citationGroups(citations);
    if (!record.related.length) return;
    await ensureWorks(record.related);
    if (ticket !== navigation) return;
    const works = chooseBooks(record.related);
    if (works.length) main.querySelector("#related-works").innerHTML =
      `<section><div class="section-head"><h2>${t("relatedBooks")}</h2></div>` + cardGrid(works) + "</section>";
  } catch {
    // A saved guide and the book's core statistics also work offline.
  }
}

async function refreshRelated(id, ticket) {
  try {
    catalog.co = await json("./data/co-index.json");
    const ids = (catalog.co[id] || []).slice(0, 6);
    if (!ids.length || ticket !== navigation) return;
    await ensureWorks(ids);
    if (ticket !== navigation) return;
    const host = main.querySelector("#related");
    if (host)
      host.innerHTML =
        `<div class="section-head"><h2>${t("sameDiscussion")}</h2></div>` +
        cardGrid(chooseBooks(ids));
  } catch {
    // The topic-based list remains available when the co-mention index is offline.
  }
}
function commentQuote([id, author, date, excerpt]) {
  return `<div class="quote"><small>${esc(author)} · ${esc(date)}</small>
    ${excerpt ? `<p lang="en">${esc(excerpt)}</p>` : ""}
    <a href="https://news.ycombinator.com/item?id=${Number(id)}" target="_blank" rel="noopener">${t("originalDiscussion")} ↗</a></div>`;
}

async function discussions(b, ticket, rankingIDs) {
  const host = document.querySelector("#discussion");
  if (!host) return;
  const suffix = partition(b.id);
  try {
    const shard = await json("./data/discussions/" + suffix + ".json");
    if (ticket !== navigation) return;
    const rows = (shard[b.id] || []).filter(([id]) => !rankingIDs.has(Number(id)));
    host.innerHTML = rows.length || rankingIDs.size
      ? rows.map(commentQuote).join("")
      : `<p class="caption">${t("noExcerpts")}</p>`;
  } catch {
    if (ticket === navigation)
      host.innerHTML = `<p class="caption">${t("discussionError")}</p>`;
  }
}
function chooseBooks(ids) {
  return ids.map((id) => catalog.byID.get(id)).filter(Boolean);
}
async function trendView(p) {
  const [d, heat] = await Promise.all([
    json("./data/trends.json"),
    json("./data/topic-years.json"),
  ]);
  const year = d.years.includes(Number(p.get("year")))
    ? Number(p.get("year"))
    : d.years.at(-1);
  const choices = chooseBooks(Object.keys(d.books));
  const requested = (
    p.get("compare") || Object.keys(d.books).slice(0, 2).join(",")
  )
    .split(",")
    .filter((id) => d.books[id])
    .slice(0, 4);
  const compare = chooseBooks([...new Set(requested)]);
  const colors = getComputedStyle(document.documentElement)
    .getPropertyValue("--chart-colors").trim().split(/\s+/);
  const max = Math.max(1, ...compare.flatMap((b) => d.books[b.id].p));
  const width = 700,
    height = 190,
    x = (i) => 40 + (i * (width - 60)) / (d.years.length - 1),
    y = (v) => height - 25 - ((height - 50) * v) / max;
  const lines = compare
    .map(
      (b, i) =>
        `<polyline fill="none" stroke="${colors[i]}" stroke-width="3" points="${d.books[b.id].p.map((v, j) => x(j) + "," + y(v)).join(" ")}"><title>${esc(title(b))}</title></polyline>`,
    )
    .join("");
  const chart = `<svg class="chart" viewBox="0 0 ${width} ${height}" role="img" aria-label="${t("trendChartLabel")}"><text x="4" y="24" font-size="12">${max.toFixed(1)}‰</text><text x="8" y="${height - 24}" font-size="12">0</text>${lines}
     <text x="38" y="${height - 4}" font-size="12">${d.years[0]}</text><text x="${width - 50}" y="${height - 4}" font-size="12">${d.years.at(-1)}</text></svg>`;
  const options = choices
    .sort((a, b) => title(a).localeCompare(title(b), locale))
    .map((b) => `<option value="${b.id}">${esc(title(b))}</option>`)
    .join("");
  const ranks = d.top10[year] || [],
    biggest = Math.max(1, ...ranks.map((r) => r[1]));
  const topic = p.get("trendTopic") || catalog.meta.topics[0].slug;
  const heatValues = heat.topics[topic] || {};
  const topicValues = heat.years.map((v) => Number(heatValues[v] || 0));
  const heatMax = Math.max(1, ...Object.values(heat.topics).flatMap((values) => Object.values(values)));
  const heatRows = catalog.meta.topics.map(({ slug }) => {
    const name = topicName(slug);
    const values = heat.topics[slug] || {};
    const cells = heat.years.map((year) => {
      const value = Number(values[year] || 0);
      const shade = Math.round(65 * Math.sqrt(value / heatMax));
      return `<td style="--shade:${shade}%" title="${esc(name)} · ${year} · ${fmt(value)}‰">${value}</td>`;
    }).join("");
    return `<tr><th scope="row"><a href="${currentLink({ trendTopic: slug })}">${esc(name)}</a></th>${cells}</tr>`;
  }).join("");
  const evergreen = chooseBooks(d.evergreens.slice(0, 6).map((r) => r.id));
  const wave = chooseBooks(
    d.waves
      .filter((w) => w.rising)
      .slice(0, 6)
      .map((w) => w.id),
  );
  return `<div class="section-head"><div><h2>${t("view.trends")}</h2><p>${t("trendIntro", { first: d.years[0], last: d.years.at(-1) })}</p></div></div>
    <section class="panel"><h2>${t("trendTop")}</h2><div class="toolbar"><label>${t("selectYear")} <select id="trend-year">${[
      ...d.years,
    ]
      .reverse()
      .map((v) => `<option${enabled(year, v)}>${v}</option>`)
      .join("")}</select></label></div>
    <div class="bars">${ranks.map(([id, n]) => `<a class="bar" href="${workLink(id)}"><span>${esc(title(catalog.byID.get(id)))}</span><i style="width:${(100 * n) / biggest}%"></i><b>${fmt(n)}</b></a>`).join("")}</div><small>${t("yearlyCountNote")}</small></section>
    <section class="panel"><h2>${t("compareTrends")}</h2><div class="toolbar"><label>${t("addBook")} <select id="trend-add"><option value="">${t("chooseBook")}</option>${options}</select></label></div>
    <div class="tags">${compare
      .map(
        (b, i) =>
          `<a data-compare-id="${b.id}" style="border-color:${colors[i]}" href="${currentLink(
            {
              compare:
                compare
                  .filter((v) => v.id !== b.id)
                  .map((v) => v.id)
                  .join(",") || "none",
            },
          )}" aria-label="${t("removeBook", { title: title(b) })}">${esc(title(b))} ×</a>`,
      )
      .join("")}</div>${chart}
    <details><summary>${t("viewYearlyValues")}</summary><div class="table-scroll"><table><caption>${t("perThousand")}</caption><thead><tr><th>${t("year")}</th>${compare.map((b) => `<th>${esc(title(b))}</th>`).join("")}</tr></thead><tbody>${d.years.map((yr, i) => `<tr><td>${yr}</td>${compare.map((b) => `<td>${d.books[b.id].p[i]}</td>`).join("")}</tr>`).join("")}</tbody></table></div></details></section>
    <section class="panel"><h2>${t("topicPopularity")}</h2><details class="heatmap"><summary>${t("compareTopics")}</summary><div class="table-scroll" tabindex="0"><table><caption>${t("topicPerThousand")}</caption><thead><tr><th>${t("topic")}</th>${heat.years.map((yr) => `<th scope="col">${yr}</th>`).join("")}</tr></thead><tbody>${heatRows}</tbody></table></div></details><div class="toolbar"><select id="trend-topic" aria-label="${t("topic")}">${catalog.meta.topics.map(({ slug }) => `<option value="${esc(slug)}"${enabled(slug, topic)}>${esc(topicName(slug))}</option>`).join("")}</select></div><div class="bars">${heat.years.map((yr, i) => `<div class="bar"><span>${yr}</span><i style="width:${(100 * topicValues[i]) / Math.max(1, ...topicValues)}%"></i><span>${topicValues[i]}‰</span></div>`).join("")}</div></section>
    <section><h2>${t("evergreenChart")}</h2>${cardGrid(evergreen)}</section><section class="panel"><h2>${t("recentRise")}</h2>${cardGrid(wave)}</section>`;
}
const mapGroups = {
  fiction: ["fiction", "science-fiction", "fantasy", "comics", "mystery", "poetry"],
  humanities: ["history", "biography", "philosophy", "politics-society", "religion", "arts", "language", "writing"],
  mind: ["psychology", "productivity", "health", "family", "lifestyle", "sports"],
  business: ["business", "economics", "startups", "investing"],
  science: ["math", "physics", "biology", "data-statistics", "space", "climate-energy", "popular-science"],
  tech: ["programming", "systems", "hardware", "ai-ml", "computer-science", "security", "web",
    "lisp-functional", "software-engineering", "tech-history", "video-games"],
};

function mapPanel(star) {
  const { book, neighbors } = star;
  return `<aside class="map-panel" aria-labelledby="map-book">
    <div class="map-feature">
      <a class="map-jacket" href="${workLink(book.id)}" aria-label="${esc(star.label)}">${bookCover(book)}</a>
      <div><h2 id="map-book"><a href="${workLink(book.id)}">${esc(star.label)}</a></h2>
        <p>${esc(book.authors.join(" · "))}</p><p>${t("hnRecommendations", { count: fmt(book.recommendations) })}</p>
        <a class="map-detail" href="${workLink(book.id)}">${t("details")} →</a>
      </div>${saveButton(book)}
    </div>
    <h3>${t("mapConnected")} <span>${fmt(neighbors.length)}</span></h3>
    <div class="map-list">${neighbors.map((other) => `<div class="map-row">
      <a href="${workLink(other.book.id)}" aria-label="${t("details")} · ${esc(other.label)}">${bookCover(other.book)}</a>
      <a class="map-follow" href="${other.href}"><strong>${esc(other.label)}</strong>
        <small>${esc(other.book.authors.join(" · "))}</small></a>
      ${saveButton(other.book)}
    </div>`).join("") || `<p>${t("mapEmpty")}</p>`}</div>
  </aside>`;
}

async function mapView(p) {
  const [data, { mountMap }] = await Promise.all([json("./data/map.json"), import("./book-map.js?v=4")]);
  const groups = Object.keys(mapGroups);
  function mapStar([id, x, y, minZoom]) {
    const book = catalog.byID.get(id);
    if (!book) return null;
    const group = groups.find((key) => mapGroups[key].includes(book.topics[0])) || "humanities";
    return {
      book, x, y, group, minZoom: data.version === 2 ? minZoom : 1,
      label: title(book), get href() { return mapLink(id); }, neighbors: [],
    };
  }
  const nodes = data.nodes.map(mapStar);
  const byRecommendations = (a, b) => b.book.recommendations - a.book.recommendations;
  const stars = nodes.filter(Boolean).sort(byRecommendations);
  const edges = [];
  for (const [a, b] of data.edges) {
    const left = nodes[a], right = nodes[b];
    if (!left || !right) continue;
    left.neighbors.push(right);
    right.neighbors.push(left);
    edges.push([left, right]);
  }
  const focusID = p.get("focus");
  let focus = stars.find((star) => star.book.id === focusID);
  // Archived titles can still be opened from old detail links.
  const local = !focus && !!focusID;
  if (!focus && focusID) {
    await ensureWorks([focusID]);
    focus = mapStar([focusID, 0, 0]);
    if (focus) {
      const related = await json("./data/co-index.json");
      for (const id of related[focusID] || []) {
        const neighbor = mapStar([id, 0, 0]);
        if (!neighbor || id === focusID) continue;
        focus.neighbors.push(neighbor);
        neighbor.neighbors.push(focus);
        edges.push([focus, neighbor]);
      }
    }
  }
  const group = !focus && groups.includes(p.get("group")) ? p.get("group") : "";
  let shown = stars;
  if (focus) {
    focus.neighbors.sort(byRecommendations);
    if (local) shown = [focus, ...focus.neighbors];
  } else if (group) {
    shown = stars.filter((star) => star.group === group);
  }
  const lines = shown === stars ? edges : edges.filter(([a, b]) =>
    local ? a === focus : a.group === group && b.group === group);
  const all = link({ view: "map" });
  const legend = ["", ...groups].map((key) => {
    const active = !focus && key === group;
    const href = active ? all : link({ view: "map", group: key });
    return `<a href="${href}" ${active ? 'aria-current="true"' : ""}>
      ${key ? `<i class="map-dot" data-group="${key}"></i>${t("map." + key)}` : t("all")}</a>`;
  }).join("");
  const zoomControl = (action, content) => `<button type="button" data-zoom="${action}"
    title="${t(action)}" aria-label="${t(action)}">${content}</button>`;
  const fullscreenText = mapFullscreen ? t("mapExitFullscreen") : t("mapFullscreen");
  const html = `<section class="map-page${mapFullscreen ? " is-fullscreen" : ""}" aria-labelledby="map-title">
    <div class="map-head">
      <div class="map-title">
        <h1 id="map-title">${t("view.map")}</h1>
        <span role="status">${t("mapStats", { books: fmt(shown.length), links: fmt(lines.length) })}</span>
        <p>${t("mapIntro")}</p>
      </div>
      <div class="map-actions">
        <div class="map-finder" role="search">
          <input type="search" id="map-focus" role="combobox" aria-autocomplete="list" aria-expanded="false"
            aria-controls="map-results" autocomplete="off" aria-label="${t("mapFind")}" placeholder="${t("mapPrompt")}">
          <kbd aria-hidden="true">/</kbd>
          <div class="map-matches" hidden>
            <div id="map-results" role="listbox" aria-label="${t("mapFind")}"></div>
            <p role="status" hidden>${t("mapNoResults")}</p>
            <a class="map-global" href="${link({ view: "search" })}">${t("mapGlobal")} →</a>
          </div>
        </div>
        <button class="map-menu" type="button" popovertarget="map-nav" aria-label="${t("navLists")}"><span>${t("navLists")}</span></button>
        <div id="map-nav" popover>${rail("map", p)}</div>
      </div>
    </div>
    <div class="map-frame">
      <div class="map-body">
        <div class="map-sky" role="group" aria-label="${t("mapLabel")}">
          <canvas aria-hidden="true"></canvas>
          <div class="map-labels"></div>
          <div class="map-tooltip" aria-hidden="true" hidden><strong></strong><span></span></div>
          ${focus || group ? `<a class="map-back" href="${all}">← ${t("mapBack")}</a>` : ""}
          <button type="button" class="map-fullscreen" data-map-fullscreen aria-pressed="${mapFullscreen ? "true" : "false"}"
            title="${fullscreenText}" aria-label="${fullscreenText}">
            <svg class="icon-enter" viewBox="0 0 18 18" width="17" height="17" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <path d="M6.5 2.5H2.5v4M11.5 2.5h4v4M15.5 11.5v4h-4M2.5 11.5v4h4"/>
            </svg>
            <svg class="icon-exit" viewBox="0 0 18 18" width="17" height="17" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <path d="M2.5 6.5h4v-4M15.5 6.5h-4v-4M11.5 15.5v-4h4M6.5 15.5v-4h-4"/>
            </svg>
          </button>
          <div class="map-scale"><i></i>${t("mapScale")}</div>
          <div class="map-zoom">
            ${zoomControl("mapZoomIn", "+")}${zoomControl("mapZoomOut", "−")}${zoomControl("mapReset", '<i></i>')}
          </div>
        </div>
        ${focus ? mapPanel(focus) : ""}
      </div>
      <nav class="map-legend" aria-label="${t("topic")}">${legend}</nav>
    </div>
  </section>`;
  return {
    html,
    mount: () => mountMap(main.querySelector(".map-page"), {
      stars: shown,
      edges: lines,
      searchStars: stars,
      local,
      focus,
      group,
      normalized,
      go,
      detail: focus && workLink(focus.book.id),
      searchLink: (q) => link({ view: "search", q }),
      fullscreen: mapFullscreen,
      onFullscreenChange: (next) => { mapFullscreen = next; },
      fullscreenLabels: { enter: msg("mapFullscreen"), exit: msg("mapExitFullscreen") },
    }),
  };
}

function about() {
  const source = catalog.discussionSource;
  const coverage = source?.months?.length ? [
    t("aboutCoverage", {
      first: source.months[0], last: source.months.at(-1), months: fmt(source.months.length), books: fmt(source.worksWithExamples),
    }),
    source.liveFiles && t("aboutUpdates", { count: fmt(source.liveFiles) }),
  ].filter(Boolean).join(" ") : "";
  const archive = "https://huggingface.co/datasets/open-index/hacker-news" +
    (source?.revision ? "/tree/" + encodeURIComponent(source.revision) : "");
  return `<h1>${t("view.about")}</h1><section class="panel"><h2>${t("aboutCatalog")}</h2>
  <p>${t("aboutSources", { date: catalog.meta.date, books: fmt(catalog.meta.count), mentions: fmt(catalog.meta.mentions) })}</p>
  <p>${t("aboutCounts")}</p><p>${t("aboutExcerpts")} ${coverage}</p>
  <div class="actions"><a href="${esc(archive)}">${t("dataset")} ↗</a><a href="https://hackerbooks.org/about">${t("hackerBooksSource")} ↗</a><a href="https://hackerbooks.qiaomu.ai/about">${t("cnSource")} ↗</a></div></section>
  <section class="panel"><h2>${t("aboutGuidesHeading")}</h2><p>${t("aboutGuides")}</p></section>`;
}
async function loadRankings(ticket, force = false) {
  if (!force && catalog.rankings && Date.now() - catalog.rankings.quarterly.asOf * 1000 < 3600000) return;
  files.delete("./data/rankings.json");
  const rankings = await json("./data/rankings.json").catch((error) => {
    if (catalog.rankings) return catalog.rankings;
    throw error;
  });
  if (ticket !== navigation || rankings === catalog.rankings) return;
  for (const snapshot of Object.values(rankings)) {
    snapshot.books = snapshot.books.map(({ periodCount, ...book }) => {
      const indexed = { ...book, search: searchable(book) };
      if (!catalog.byID.has(book.id)) catalog.byID.set(book.id, indexed);
      return { ...indexed, periodCount };
    });
  }
  catalog.rankings = rankings;
}

let disposeMap;
let mapFullscreen = false;
function leaveMapFullscreen() {
  if (!mapFullscreen) return;
  mapFullscreen = false;
  document.documentElement.classList.remove("map-fullscreen-open");
  if (document.fullscreenElement === document.documentElement) {
    document.exitFullscreen?.().catch(() => {});
  }
}
async function render({ scroll = false } = {}) {
  const ticket = ++navigation,
    p = query(),
    id = p.get("book");
  const view = collectionView(p);
  try {
    await footerReady;
    await setLanguage(p.get("ui"), ticket);
    if (ticket !== navigation) return;
    updateLanguageLinks();
    if (!initialized) {
      const [meta, featured, guides, covers] = await Promise.all([
        json("./data/catalog.json"),
        json("./data/featured.json"),
        json("./data/guides.json"),
        json("./data/covers.json").catch(() => ({})),
      ]);
      Object.assign(catalog, {
        meta,
        guides,
        covers: Array.isArray(covers) ? Object.fromEntries(covers.map((id) => [id, true])) : covers,
      });
      if (!full) index(featured);
      initialized = true;
    }
    let notes;
    if (id) {
      const loadNotes = !catalog.guides[id] && !p.has("read");
      const noteRequest = loadNotes ? json("./reading-notes.json").catch(() => null) : null;
      const rankingRequest = catalog.guides[id] && p.has("read") ? null : loadRankings(ticket).catch(() => null);
      // Keep reading available even if only the downloaded, attributed text survives offline.
      const policy = catalog.guides[id] && !catalog.freeGuides
        ? json("./locales/policies/free-guides.json").then((value) => { catalog.freeGuides = value; }).catch(() => {})
        : null;
      [, notes] = await Promise.all([ensureWorks([id]), noteRequest, rankingRequest, policy]);
    } else if (view === "ready") await ensureWorks(Object.keys(catalog.guides));
    else if (view === "shelf") await ensureWorks(Object.keys(profile.marks));
    else if (view === "shared") await ensureWorks((p.get("ids") || "").split(","));
    else if (isRanking(view)) await loadRankings(ticket, true);
    else if (view !== "about") await fullIndex();
    if (ticket !== navigation) return;
    if (view === "about") catalog.discussionSource = await json("./data/discussions/source.json").catch(() => null);
    if (view === "personal") catalog.co = await json("./data/co-index.json");
    if (view === "topic") catalog.paths = await json("./data/paths.json");
    const rankingRows = catalog.rankings?.[activePeriod()]?.commentsByBook[id] || [];
    let body, pageTitle, note, map;
    if (id) {
      const b = catalog.byID.get(id);
      pageTitle = b ? title(b) : msg("notFound");
      if (b) {
        remember(b);
        note = notes?.[id]?.[locale];
        body = await bookDetail(b, p, note, rankingRows);
      } else
        body = `<h1>${t("notFound")}</h1><p><a href="${link({ view: activePeriod() })}">${t("backToBooks")}</a></p>`;
    } else if (view === "map") {
      pageTitle = viewName(view);
      map = await mapView(p);
      body = map.html;
    } else {
      pageTitle = collectionName(view, p);
      const panel =
        view === "trends"
          ? await trendView(p)
          : view === "about"
            ? about()
            : collection(view, p);
      body =
        (isRanking(view) ? `<p class="home-source"><strong>${t("homeSource")}</strong> <a href="${link({ view: "about" })}">${t("view.about")}</a></p>` + hero() : "") +
        `<div class="desk">${rail(view, p)}<div class="content">${searchBox(p)}${panel}</div></div>`;
    }
    if (ticket !== navigation) return;
    activeReader?.dispose();
    disposeMap?.();
    if (!map) leaveMapFullscreen();
    main.innerHTML = body;
    disposeMap = map?.mount();
    const reader = main.querySelector(".reading");
    activeReader = reader ? mountReader(reader) : null;
    if (reader) {
      document.querySelector(".reader-return").href = workLink(id);
      reader.querySelector(".reader-pages").focus({ preventScroll: true });
    }
    const chapterTitle = main.querySelector(".reading h1")?.textContent;
    const originalPage = location.search === initialSearch && locale === serverLanguage;
    const clientTitle = note?.title || [chapterTitle || pageTitle, msg("siteName")].join(" · ");
    document.title = originalPage && serverTitle ? serverTitle : clientTitle;
    const description = document.querySelector('meta[name="description"]');
    if (description) {
      description.content = originalPage && serverDescription ? serverDescription : note?.summary || msg("siteDescription");
    }
    for (const a of document.querySelectorAll(".mast nav a[data-view]")) {
      const navView = new URL(a.href).searchParams.get("view");
      if ((navView === view || (navView === "quarterly" && view === "annual")) && !id) a.setAttribute("aria-current", "page");
      else a.removeAttribute("aria-current");
    }
    if (id && main.querySelector(".shelf-controls")) {
      const rankingIDs = new Set(rankingRows.map(([id]) => Number(id)));
      bookContext(id, ticket, rankingIDs);
      discussions(catalog.byID.get(id), ticket, rankingIDs);
      refreshRelated(id, ticket);
    }
  } catch (error) {
    if (ticket !== navigation) return;
    if (!translations) return;
    activeReader?.dispose();
    activeReader = null;
    disposeMap?.();
    disposeMap = null;
    leaveMapFullscreen();
    main.innerHTML = `<section class="panel"><h1>${t("loadError")}</h1><p>${t("checkConnection")}</p>${button(msg("retry"), "retry")}</section>`;
  }
  // Keep the current page in place until its replacement is on screen.
  if (scroll) window.scrollTo(0, 0);
}
function go(href, state = null) {
  history.pushState(state, "", href);
  render({ scroll: true });
}
function mark(id, status) {
  if (!catalog.byID.has(id)) return;
  if (profile.marks[id]?.status === status || status === "remove")
    delete profile.marks[id];
  else profile.marks[id] = { status, rating: 0 };
  saveProfile("marks");
  const controls = main.querySelector(".shelf-controls");
  const mapButton = main.querySelector(`.map-panel [data-save="${id}"]`);
  if (mapButton) {
    mapButton.outerHTML = saveButton(catalog.byID.get(id));
    main.querySelector(`.map-panel [data-save="${id}"]`).focus({ preventScroll: true });
  } else if (controls && query().get("book") === id) {
    controls.innerHTML = readingControls(catalog.byID.get(id));
    controls.querySelector(`[data-action="${status}"]`)?.focus({ preventScroll: true });
  } else {
    render();
  }
}
async function copy(s) {
  try {
    await navigator.clipboard.writeText(s);
    notify(msg("copied"));
  } catch {
    const d = document.createElement("dialog");
    d.innerHTML = `<form method="dialog"><label>${t("copyManually")}<textarea readonly></textarea></label><button>${t("close")}</button></form>`;
    d.querySelector("textarea").value = s;
    document.body.append(d);
    d.addEventListener("close", () => d.remove());
    d.showModal();
    d.querySelector("textarea").select();
  }
}
function shareCard(b) {
  const canvas = document.createElement("canvas");
  canvas.width = 920;
  canvas.height = 640;
  const c = canvas.getContext("2d");
  c.fillStyle = "#f4f1e6";
  c.fillRect(0, 0, 920, 640);
  c.fillStyle = "#151e2f";
  c.fillRect(50, 50, 820, 8);
  c.font = "30px serif";
  c.fillText(msg("siteName"), 52, 112, 800);
  c.font = "bold 52px serif";
  const words = [...title(b)];
  let line = "",
    y = 220;
  for (const ch of words) {
    if (c.measureText(line + ch).width > 800) {
      c.fillText(line, 52, y);
      line = "";
      y += 65;
      if (y > 405) break;
    }
    line += ch;
  }
  c.fillText(line, 52, y);
  c.font = "25px sans-serif";
  c.fillText(b.authors.join(" · "), 52, 480, 800);
  c.fillStyle = "#784b1e";
  c.fillText(recommendationCounts(b), 52, 560, 800);
  canvas.toBlob((blob) => {
    if (!blob) return;
    const a = document.createElement("a"),
      url = URL.createObjectURL(blob);
    a.href = url;
    a.download = b.id + "-LanRead.png";
    a.click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  });
}
// Read the source page before the router changes location. Never send search or shelf parameters.
function recordBookAction(event) {
  const link = event.target.closest("a[data-cta]");
  const target = link?.dataset.cta;
  if (!["guide_start", "app_open_attempt", "appstore"].includes(target)) return;
  if (location.pathname !== "/discover/") return;

  const destination = new URL(link.href);
  const work = target === "guide_start" ? destination.searchParams.get("book") : query().get("book");
  const knownWork = catalog.byID?.has(work) && /^OL[0-9]+W$/.test(work);
  const path = knownWork ? "/discover/book/" + work : "/discover/";
  const source = document.referrer ? new URL(document.referrer) : null;
  const fromGoogle = source && /^(www\.)?google\.(com|[a-z]{2}|co\.[a-z]{2}|com\.[a-z]{2})$/.test(source.hostname);
  const channel = fromGoogle ? "google" : source ? "other" : "direct";
  if (typeof window.a7s === "function") {
    const props = {
      lang: locale,
      section: "discover",
      channel,
    };
    if (knownWork) props.work = work;
    try {
      if (target === "appstore") {
        window.a7s("appstore_click", {
          ...props,
          label: (link.dataset.ctaLabel || "discover_appstore").slice(0, 128),
        });
      } else {
        window.a7s(target, props);
      }
    } catch {}
  }
  fetch("/v1/seo/event", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    credentials: "omit",
    referrerPolicy: "no-referrer",
    keepalive: true,
    body: JSON.stringify({
      event_type: "cta_click",
      cta_target: target,
      cta_label: location.hostname + ":" + channel,
      path,
      lang: locale,
      referrer: fromGoogle ? "https://" + source.hostname : "",
    }),
  }).catch(() => {});
}

document.addEventListener("click", recordBookAction);
document.addEventListener("click", (event) => {
  const action = event.target.closest("[data-action]")?.dataset.action,
    id = query().get("book");
  const save = event.target.closest("[data-save]");
  if (save) {
    mark(
      save.dataset.save,
      profile.marks[save.dataset.save] ? "remove" : "want",
    );
    return;
  }
  if (action === "retry") {
    render();
    return;
  }
  if (action === "want" || action === "read") {
    mark(id, action);
    return;
  }
  if (action === "clear-rating" && profile.marks[id]?.status === "read") {
    profile.marks[id].rating = 0;
    saveProfile("marks");
    const controls = main.querySelector(".shelf-controls");
    controls.innerHTML = readingControls(catalog.byID.get(id));
    controls.querySelector("input").focus({ preventScroll: true });
    return;
  }
  if (action === "share-book") {
    copy(location.href);
    return;
  }
  if (action === "share-card") {
    shareCard(catalog.byID.get(id));
    return;
  }
  if (action === "clear-seen") {
    profile.seen = [];
    saveProfile("seen");
    render();
    return;
  }
  if (action === "share-shelf" || action === "copy-shelf") {
    const books = selectBooks({ ...catalog, books: chooseBooks(Object.keys(profile.marks)) }, "shelf", query(), profile);
    if (action === "share-shelf")
      copy(
        new URL(
          link({ view: "shared", ids: books.map((b) => b.id).join(",") }),
          location.href,
        ).href,
      );
    else
      copy(
        books.map((b) => title(b) + " — " + b.authors.join(", ")).join("\n"),
      );
    return;
  }
  const a = event.target.closest("a[href]");
  if (
    !a ||
    event.ctrlKey ||
    event.metaKey ||
    event.shiftKey ||
    event.altKey ||
    event.button !== 0 ||
    a.target === "_blank"
  )
    return;
  const href = a.getAttribute("href");
  if (href.startsWith("?") || href === "./") {
    event.preventDefault();
    if (a.hasAttribute("data-site-language")) {
      try {
        localStorage.setItem("lanread.language", JSON.stringify(a.hreflang));
      } catch {}
    }
    go(href);
  }
});
document.addEventListener("submit", (e) => {
  if (e.target.matches("[data-search]")) {
    e.preventDefault();
    go(link({ view: "search", q: e.target.elements.q.value.trim() }));
  }
  if (e.target.matches("[data-filters]")) {
    e.preventDefault();
  }
});
document.addEventListener("change", (e) => {
  const el = e.target,
    p = query(),
    id = p.get("book");
  if (el.closest("[data-filters]")) {
    go(
      currentLink({
        [el.name]: el.type === "checkbox" ? (el.checked ? "1" : "") : el.value,
      }),
    );
    return;
  }
  if (el.name === "book-rating" && profile.marks[id]?.status === "read") {
    profile.marks[id].rating = Number(el.value);
    main.querySelector(".rating-clear").hidden = false;
    saveProfile("marks");
    return;
  }
  if (el.id === "trend-year") go(currentLink({ year: el.value }));
  if (el.id === "trend-topic") go(currentLink({ trendTopic: el.value }));
  if (el.id === "trend-add" && el.value) {
    const current = Array.from(
      document.querySelectorAll("[data-compare-id]"),
      (entry) => entry.dataset.compareId,
    );
    if (current.includes(el.value)) return;
    if (current.length >= 4) {
      notify(msg("compareLimit"));
      el.value = "";
      return;
    }
    go(currentLink({ compare: [...current, el.value].join(",") }));
  }
});
function openShortcutHelp() {
  const dialog = document.querySelector("#shortcuts");
  const row = (label, keys) => `<div><dt>${label}</dt><dd>${keys.map(key => `<kbd>${esc(key)}</kbd>`).join("")}</dd></div>`;
  const space = msg("readerSpace");
  const rows = activeReader ? [
    row(t("nextPage"), ["→", "Page Down", space]),
    row(t("prevPage"), ["←", "Page Up", "Shift + " + space]),
    row(t("readerChapterEnds"), ["Home", "End"]),
    row(t("prevChapter") + " / " + t("nextChapter"), ["[", "]"]),
    row(t("contents"), ["T"]),
    row(t("readingLayout"), ["A"]),
  ] : disposeMap ? [
    row(t("mapZoomIn") + " / " + t("mapZoomOut"), ["+", "−"]),
    row(t("mapReset"), ["0"]),
    row(t("mapFullscreen"), ["F"]),
  ] : [];
  rows.push(row(t("keyboardSearch"), ["/"]), row(t("shortcuts"), ["?"]),
    row(t(activeReader ? "readerEscape" : "keyboardEsc"), ["Esc"]));
  dialog.querySelector("dl").innerHTML = rows.join("");
  dialog.showModal();
}
document.querySelector("#keys").addEventListener("click", openShortcutHelp);
document.addEventListener("keydown", (e) => {
  if (e.defaultPrevented || e.isComposing || e.metaKey || e.ctrlKey || e.altKey || document.querySelector("dialog[open]")) return;
  if (e.key === "Escape" && e.target.matches('input[type="search"]')) {
    e.target.blur();
    return;
  }
  if (e.target.isContentEditable || e.target.closest("input, textarea, select")) return;
  if (e.key === "?") {
    e.preventDefault();
    if (!e.repeat) openShortcutHelp();
    return;
  }
  if (e.key === "/" && !e.shiftKey) {
    e.preventDefault();
    if (e.repeat) return;
    const input = main.querySelector("[type=search]");
    if (input) input.focus();
    else {
      history.pushState(null, "", link({ view: "search" }));
      render().then(() => main.querySelector("[type=search]")?.focus());
    }
    return;
  }
  if (activeReader?.handleKey(e)) e.preventDefault();
});
function nextCover(image) {
  const [next, ...remaining] = (image.dataset.alternateCovers || "").split(" ");
  if (next) {
    image.dataset.alternateCovers = remaining.join(" ");
    image.src = next;
  } else {
    image.remove();
  }
}

for (const eventName of ["load", "error"]) {
  document.addEventListener(eventName, (event) => {
    const image = event.target;
    if (!(image instanceof HTMLImageElement) || !image.closest(".card-art")) return;
    if (eventName === "load" && image.naturalWidth > 1 && image.naturalHeight > 1) {
      if (image.closest(".jacket")) {
        image.parentElement.style.setProperty("--cover-ratio", image.naturalWidth / image.naturalHeight);
      }
      image.classList.add("loaded");
    } else {
      nextCover(image);
    }
  }, true);
}
// Server-rendered detail pages can finish loading their image before this module runs.
for (const image of main.querySelectorAll(".card-art img")) {
  if (!image.complete) continue;
  if (image.naturalWidth > 1 && image.naturalHeight > 1) image.classList.add("loaded");
  else nextCover(image);
}

let lastGuideCheck = 0;
document.addEventListener("visibilitychange", async () => {
  if (document.hidden || !initialized || Date.now() - lastGuideCheck < 15000)
    return;
  lastGuideCheck = Date.now();
  try {
    files.delete("./data/guides.json");
    const latest = await json("./data/guides.json");
    const rankingDue = isRanking(collectionView(query())) && !query().has("book") &&
      Date.now() - (catalog.rankings?.[activePeriod()]?.asOf || 0) * 1000 >= 3600000;
    if (rankingDue || JSON.stringify(latest) !== JSON.stringify(catalog.guides)) {
      catalog.guides = latest;
      render();
    }
  } catch {
    // The last publication index is still usable offline.
  }
});
const narrowScreen = matchMedia("(max-width: 650px)");
narrowScreen.addEventListener("change", () => {
  for (const group of main.querySelectorAll(".rail details")) {
    const active = group.querySelector('[aria-current="page"]');
    group.open = !narrowScreen.matches || !!active?.matches('#map-nav a, [href*="topic="]');
  }
});
window.addEventListener("popstate", () => render());
window.addEventListener("pageshow", (e) => {
  if (e.persisted) {
    files.delete("./data/guides.json");
    initialized = false;
    render();
  }
});
if ("serviceWorker" in navigator)
  window.addEventListener("load", () =>
    navigator.serviceWorker.register("./sw.js").catch(() => {}),
  );
render();
