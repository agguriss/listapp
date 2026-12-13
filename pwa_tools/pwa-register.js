(() => {
  if (!('serviceWorker' in navigator) || !window.isSecureContext) return;
  // Registration is present only in release builds produced by build_pwa.ps1.
  navigator.serviceWorker.register('./sw.js', { updateViaCache: 'none' })
    .then(() => navigator.serviceWorker.ready)
    .then(() => console.info('Phil\'s Lists: offline app shell ready.'))
    .catch(error => console.warn('Phil\'s Lists: offline setup failed.', error));
})();
