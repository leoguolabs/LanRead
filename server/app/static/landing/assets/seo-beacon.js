(() => {
  function inferSection(pathname) {
    if (pathname.includes("/tools")) return "tools";
    if (pathname.includes("/features/")) return "features";
    if (pathname.includes("/compare/")) return "compare";
    if (pathname.startsWith("/discover")) return "discover";
    if (pathname === "/" || /^\/(zh|ja|ko|hi)\/?$/.test(pathname)) return "home";
    return "docs";
  }

  function sendA7sEvent(target, label) {
    if (typeof window.a7s !== "function" || !target) return;
    const lang = (document.documentElement.lang || "en").slice(0, 16);
    const section = inferSection(location.pathname);
    const safeLabel = (label || "").slice(0, 128);
    try {
      if (target === "appstore") {
        window.a7s("appstore_click", {
          label: safeLabel,
          lang,
          section,
        });
      } else {
        window.a7s("cta_click", {
          target: String(target).slice(0, 64),
          label: safeLabel,
          lang,
          section,
        });
      }
    } catch {}
  }

  function sendEvent(target, label) {
    sendA7sEvent(target, label);
    const payload = JSON.stringify({
      event_type: "cta_click",
      path: location.pathname,
      lang: document.documentElement.lang || "en",
      cta_target: target,
      cta_label: label || "",
      referrer: document.referrer || "",
    });
    if (navigator.sendBeacon) {
      const blob = new Blob([payload], { type: "application/json" });
      navigator.sendBeacon("/v1/seo/event", blob);
    } else {
      fetch("/v1/seo/event", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: payload,
        keepalive: true,
      }).catch(() => {});
    }
  }

  document.addEventListener("click", (event) => {
    const el = event.target && event.target.closest ? event.target.closest("[data-cta]") : null;
    if (!el) return;
    sendEvent(el.getAttribute("data-cta"), el.getAttribute("data-cta-label") || el.textContent.trim().slice(0, 64));
  });
})();
