// Web push for Dwaartak (Section 5 step 3). The app registers this worker
// with the public Firebase config in the URL (?apiKey=…&projectId=…), so
// one file serves every environment. Shows pushes while the app is closed;
// a tap opens (or focuses) the app. Firebase JS version matches the one
// the Flutter plugin loads (firebase_core_web).
importScripts('https://www.gstatic.com/firebasejs/13.3.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/13.3.0/firebase-messaging-compat.js');

const q = new URL(self.location.href).searchParams;
if (q.get('apiKey') && q.get('projectId')) {
  firebase.initializeApp({
    apiKey: q.get('apiKey'),
    projectId: q.get('projectId'),
    messagingSenderId: q.get('messagingSenderId'),
    appId: q.get('appId'),
  });
  firebase.messaging();
}

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const scope = self.registration.scope;
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((list) => {
      for (const c of list) {
        if (c.url.startsWith(scope) && 'focus' in c) return c.focus();
      }
      return clients.openWindow(scope);
    }),
  );
});
