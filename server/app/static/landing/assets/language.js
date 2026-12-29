const LanReadLanguage = (() => {
  const languages = ["en", "zh", "zh-hant", "ja", "ko", "hi"];

  function normalize(value) {
    const parts = (value || "").toLowerCase().split(/[-_]/);
    if (parts[0] !== "zh") return parts[0];
    if (parts.includes("hans")) return "zh";
    return parts.some((part) => ["hant", "tw", "hk", "mo"].includes(part)) ? "zh-hant" : "zh";
  }

  function preferred(page) {
    const query = normalize(new URLSearchParams(location.search).get("lang"));
    if (languages.includes(query)) return query;

    try {
      const keys = ["lr-lang", "lanread-lang"];
      if (page) keys.push("lanread-" + page + "-lang");
      for (const key of keys) {
        const saved = normalize(localStorage.getItem(key));
        if (languages.includes(saved)) return saved;
      }
    } catch {
      // The page still works when browser storage is disabled.
    }
    const browserLanguage = normalize(navigator.language);
    return languages.includes(browserLanguage) ? browserLanguage : "en";
  }

  function remember(lang) {
    try {
      localStorage.setItem("lr-lang", lang);
    } catch {
      // Internal links carry the selection as well.
    }
  }

  function updateLinks(lang) {
    for (const link of document.querySelectorAll('a[href^="/"]')) {
      const url = new URL(link.href);
      if (url.origin !== location.origin) continue;
      url.searchParams.set("lang", lang);
      link.href = url.pathname + url.search + url.hash;
    }
  }

  return { preferred, remember, updateLinks };
})();
