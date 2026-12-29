// A visited guide remains readable offline. Revalidate the publication index whenever online.
const root = new URL("./", self.location.href);
const cachePrefix = "lanread-discovery-" + root.pathname + "-";
const cacheName = cachePrefix + "v36";
const languages = ["zh-Hans", "zh-Hant", "en", "ja", "ko", "hi"];
const url = (file) => new URL(file, root).href;
self.addEventListener("install", (event) => {
  event.waitUntil(
    caches
      .open(cacheName)
      .then((cache) =>
        cache.addAll(
          [
            "./",
            "./shelf.css?v=22",
            "./shelf.js?v=33",
            "./book-map.js?v=4",
            "./site-footer.css?v=3",
            "./site-footer.html",
            "./site-theme.js?v=1",
            "./collections.js?v=9",
            "./i18n.js?v=2",
            ...languages.map((language) => "./locales/" + language + ".json"),
            "./icon.png",
            "./data/catalog.json",
            "./data/featured.json",
            "./data/rankings.json",
            "./data/guides.json",
            "./locales/policies/free-guides.json",
          ].map(url),
        ),
      )
      .then(() => self.skipWaiting()),
  );
});
self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    for (const key of await caches.keys()) {
      if (!key.startsWith(cachePrefix) || key === cacheName) continue;
      const saved = await caches.open(key);
      for (const request of await saved.keys()) {
        if (!request.url.startsWith(url("./data/")) && !request.url.startsWith(url("./covers/"))) continue;
        if (await cache.match(request)) continue;
        const response = await saved.match(request);
        if (response) await cache.put(request, response);
      }
      await caches.delete(key);
    }
    await self.clients.claim();
  })());
});
self.addEventListener("fetch", (event) => {
  const req = event.request,
    u = new URL(req.url);
  if (
    req.method !== "GET" ||
    u.origin !== root.origin ||
    !u.pathname.startsWith(root.pathname)
  )
    return;
  event.respondWith(
    (async () => {
      const cache = await caches.open(cacheName);
      try {
        const response = await fetch(req);
        if (response.ok && (req.mode !== "navigate" || !u.search)) {
          event.waitUntil(cache.put(req, response.clone()).catch(() => {}));
        }
        return response;
      } catch (error) {
        const saved =
          (await cache.match(req)) ||
          (req.mode === "navigate" && (await cache.match(url("./"))));
        if (saved) return saved;
        throw error;
      }
    })(),
  );
});
