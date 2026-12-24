// Shows the reminders someone turned on in Account (PushSubscription#message_for)
self.addEventListener("push", (event) => {
  const { title, body, tag, icon, path } = event.data.json()

  event.waitUntil(self.registration.showNotification(title, { body, tag, icon, data: { path } }))
})

self.addEventListener("notificationclick", (event) => {
  event.notification.close()
  event.waitUntil(open(event.notification.data.path))
})

async function open(path) {
  const windows = await clients.matchAll({ type: "window" })
  const showing = windows.find((client) => new URL(client.url).pathname === path)

  return showing ? showing.focus() : clients.openWindow(path)
}
