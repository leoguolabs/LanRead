const LanReadLanguage = (() => {
  const languages = ["en", "zh", "ja", "ko", "hi"];

  function preferred(page) {
    const query = new URLSearchParams(location.search).get("lang");
    if (languages.includes(query)) return query;

    try {
      const keys = ["lr-lang", "lanread-lang"];
      if (page) keys.push("lanread-" + page + "-lang");
      for (const key of keys) {
        const saved = localStorage.getItem(key);
        if (languages.includes(saved)) return saved;
      }
    } catch {
      // The page still works when browser storage is disabled.
    }
    const browserLanguage = navigator.language.slice(0, 2);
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
