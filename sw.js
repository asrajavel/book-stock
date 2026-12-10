// Network first, so a new release shows at once; the cache only opens the app without network.
// no-cache: ask the server every time (cheap, it answers "unchanged"), else Pages' 10-minute browser cache serves old files.
// Images are the exception (as in Book Distribution): saved copy first, so re-renders show them at once without a blink.
// Bump VERSION on each release to drop the old cache (and so a replaced image shows).
const VERSION = "v31";
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", e => e.waitUntil(
  caches.keys().then(ks => Promise.all(ks.filter(k => k !== VERSION).map(k => caches.delete(k)))).then(() => self.clients.claim())));
self.addEventListener("fetch", e => {
  const url = new URL(e.request.url);
  if (e.request.method !== "GET" || url.hostname.endsWith("supabase.co")) return; // data: always live
  if (url.hostname.endsWith("googleusercontent.com")) return; // profile photo: the browser's own cache keeps it (Google sets how long)
  const net = () => fetch(e.request, { cache: "no-cache" }).then(r => {
    if (r.ok) { const c = r.clone(); caches.open(VERSION).then(k => k.put(e.request, c)); }
    return r;
  });
  if (/\/(covers|pics)\/|\/temple\.png$/.test(url.pathname)) return e.respondWith(caches.match(e.request).then(r => r || net()));
  e.respondWith(net().catch(() => caches.match(e.request).then(r => r || Response.error())));
});
