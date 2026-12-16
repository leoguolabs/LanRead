(() => {
  function sendEvent(target, label) {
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
