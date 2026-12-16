export const views = new Set([
  "weekly", "ready", "best", "recommended", "top", "rising", "lindy",
  "debated", "underrated", "explore", "trends", "map", "shelf", "personal",
  "shared", "search", "author", "topic", "about",
]);

// Sitemap and canonical links omit the redundant view parameter.
export function collectionView(params) {
  const view = params.get("view");
  if (views.has(view)) return view;
  if (params.get("author")) return "author";
  if (params.get("topic")) return "topic";
  return "weekly";
}

export function hash(value) {
  let result = 2166136261;
  for (const char of value)
    result = Math.imul(result ^ char.charCodeAt(0), 16777619);
  return result >>> 0;
}
export function rate(book) {
  return book.readers ? book.recommendations / book.readers : 0;
}
export function normalized(value) {
  return (value || "")
    .normalize("NFKD")
    .replace(/\p{M}/gu, "")
    .toLocaleLowerCase()
    .trim();
}
export function searchable(book) {
  return normalized(
    [
      book.title,
      book.zh,
      book.subtitle,
      ...book.authors,
      ...(book.aliases || []),
    ].join(" "),
  );
}
export function personalScores(books, profile, co) {
  const seeds = new Map(profile.seen.map((id) => [id, 1]));
  for (const [id, mark] of Object.entries(profile.marks)) {
    seeds.set(id, mark.status === "want" ? 3 : 1 + (mark.rating ?? 1));
  }
  const topics = new Map(),
    scores = new Map();
  for (const book of books) {
    const weight = seeds.get(book.id);
    if (!weight) continue;
    for (const topic of book.topics)
      topics.set(topic, (topics.get(topic) || 0) + weight);
    for (const id of co[book.id] || [])
      scores.set(id, (scores.get(id) || 0) + weight * 4);
  }
  const maxTopic = Math.max(1, ...topics.values());
  for (const b of books) {
    const affinity = b.topics.reduce((sum, t) => sum + (topics.get(t) || 0), 0);
    scores.set(b.id, (scores.get(b.id) || 0) + affinity / maxTopic);
  }
  for (const id of seeds.keys()) scores.delete(id);
  return scores;
}
export function selectBooks(state, view, params, profile, date = new Date()) {
  const { books, guides, meta, co } = state;
  const p = (key) => params.get(key) || "";
  const q = normalized(p("q")).split(/\s+/).filter(Boolean);
  const lastYear = meta.lastYear;
  let rows = books.filter((b) => {
    if (q.length && !q.every((word) => b.search.includes(word))) return false;
    if (p("topic") && !b.topics.includes(p("topic"))) return false;
    if (p("author") && !b.authors.includes(p("author"))) return false;
    if (p("decade") === "pre" && (!b.year || b.year >= 1950)) return false;
    if (
      p("decade") &&
      p("decade") !== "pre" &&
      Math.floor((b.year || 0) / 10) * 10 !== Number(p("decade"))
    )
      return false;
    if (p("since") && b.first < Number(p("since"))) return false;
    if (p("from") && (!b.year || b.year < Number(p("from")))) return false;
    if (p("until") && (!b.year || b.year > Number(p("until")))) return false;
    if (
      b.recommendations < Number(p("min")) ||
      rate(b) * 100 < Number(p("rate"))
    )
      return false;
    if (p("critic") && (b.critics * 100) / b.readers > Number(p("critic")))
      return false;
    if (p("score") && (b.score ?? -1) < Number(p("score"))) return false;
    if ((p("recent") && !b.recent) || (p("hide") && profile.marks[b.id]))
      return false;
    return true;
  });
  const sortBy = {
    recommended: (b) => b.recommendations,
    top: (b) => b.readers,
    best: (b) => b.score ?? -1,
    rising: (b) => (b.rise || 0) * Math.log(Math.max(1, b.mentions)),
    debated: (b) => b.critics / (b.readers + 8),
    rate,
    newest: (b) => b.year ?? -10000,
    oldest: (b) => (b.year ? -b.year : -10000),
    underrated: rate,
    decline: (b) => -(b.change || 0),
  };
  let sort = p("sort") || view;
  switch (view) {
    case "weekly": {
      const monday = new Date(date);
      monday.setDate(date.getDate() - (date.getDay() + 6) % 7);
      const week = [monday.getFullYear(), monday.getMonth() + 1, monday.getDate()].join("-");
      const weights = new Map(
        rows.map((b) => [
          b.id,
          -Math.log((hash(week + b.id) + 1) / 4294967297) /
            (1 + Math.log1p(b.recommendations)) ** 2,
        ]),
      );
      rows = rows
        .sort((a, b) => weights.get(a.id) - weights.get(b.id))
        .slice(0, 120);
      if (!p("sort")) return rows;
      break;
    }
    case "ready":
      rows = rows.filter((b) => guides[b.id]);
      break;
    case "best":
      rows = rows.filter((b) => b.score != null);
      break;
    case "rising":
      rows = rows.filter((b) => b.mentions >= 5 && b.rise > 0);
      break;
    case "lindy":
      rows = rows.filter(
        (b) =>
          b.year &&
          b.year <= lastYear - 30 &&
          b.recent &&
          b.recommendations >= 8,
      );
      sort = p("sort") || "best";
      break;
    case "debated":
      rows = rows.filter((b) =>
        p("sort") === "decline"
          ? b.change < 0
          : b.readers >= 30 && b.critics >= 5,
      );
      break;
    case "underrated":
      rows = rows.filter(
        (b) => b.readers >= 10 && b.readers <= 100 && rate(b) >= 0.75,
      );
      break;
    case "shelf":
      rows = rows.filter(
        (b) =>
          profile.marks[b.id] &&
          (!p("status") || profile.marks[b.id].status === p("status")),
      );
      break;
    case "shared": {
      const ids = new Set(p("ids").split(","));
      rows = rows.filter((b) => ids.has(b.id));
      break;
    }
    case "personal": {
      if (!profile.seen.length && !Object.keys(profile.marks).length) return [];
      const scores = personalScores(books, profile, co);
      rows = rows
        .filter((b) => scores.get(b.id) > 0)
        .sort(
          (a, b) =>
            scores.get(b.id) - scores.get(a.id) ||
            b.recommendations - a.recommendations,
        )
        .slice(0, 120);
      if (!p("sort")) return rows;
      break;
    }
  }
  const ranking = sortBy[sort] || sortBy.recommended;
  return rows.sort(
    (a, b) =>
      ranking(b) - ranking(a) ||
      b.recommendations - a.recommendations ||
      a.id.localeCompare(b.id),
  );
}
