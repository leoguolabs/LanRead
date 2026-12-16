(() => {
  const key = "lanread.theme";
  const root = document.documentElement;

  function apply(theme) {
    const light = theme === "light";
    root.dataset.theme = light ? "light" : "dark";
    for (const control of document.querySelectorAll("[data-site-theme]")) {
      control.setAttribute("aria-pressed", String(light));
    }
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.content = light ? "#f7f1e6" : "#0a0f18";
  }

  function restore() {
    try {
      apply(localStorage.getItem(key) ?? root.dataset.theme);
    } catch {
      apply(root.dataset.theme);
    }
  }

  restore();
  document.addEventListener("DOMContentLoaded", restore);
  window.addEventListener("pageshow", restore);
  window.addEventListener("storage", (event) => {
    if (event.key === key) apply(event.newValue);
  });
  document.addEventListener("click", (event) => {
    if (!event.target.closest("[data-site-theme]")) return;
    apply(root.dataset.theme === "light" ? "dark" : "light");
    try {
      localStorage.setItem(key, root.dataset.theme);
    } catch {}
  });
})();
