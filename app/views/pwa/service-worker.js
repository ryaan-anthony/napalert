// NapAlert Service Worker
// Handles Web Push delivery and notification click-through.

self.addEventListener("install", (event) => {
  self.skipWaiting()
})

self.addEventListener("activate", (event) => {
  event.waitUntil(self.clients.claim())
})

self.addEventListener("push", (event) => {
  let data = {}
  try { data = event.data?.json() || {} } catch { /* shown with the defaults */ }

  // The same tag replaces an earlier notification instead of adding to a pile.
  event.waitUntil(self.registration.showNotification(data.title || "NapAlert", {
    body: data.body || "", tag: data.tag, renotify: Boolean(data.tag), icon: "/icon.png", badge: "/icon.png", data: { path: data.path || "/" }
  }))
})

self.addEventListener("notificationclick", (event) => {
  event.notification.close()

  const path = event.notification.data?.path || "/"

  // Reuse an open NapAlert window, sending it to the page; open one
  // only when the app isn't running. iOS Home Screen apps don't always deliver
  // notificationclick (WebKit bugs 268797, 263687), so there the tap may just
  // bring the app forward.
  event.waitUntil((async () => {
    const clientList = await clients.matchAll({ type: "window", includeUncontrolled: true })
    const target     = new URL(path, self.location.origin).href

    for (const client of clientList) {
      if (!("focus" in client)) continue
      if (client.url === target) return client.focus()
      if ("navigate" in client) {
        try {
          // Focus first: permission to focus a window can lapse after an await.
          await client.focus()
          return await client.navigate(target)
        } catch {
          // Not navigable (e.g. not controlled yet) — fall through to openWindow.
        }
      }
    }
    if (clients.openWindow) return clients.openWindow(target)
  })())
})
