// Shows a banner with an update button when a new version of the app has been installed.
(function () {
  'use strict';

  if (!('serviceWorker' in navigator)) return;

  var CHECK_INTERVAL_MS = 15 * 60 * 1000;
  var MESSAGE = 'Доступна нова версія застосунку';
  var BUTTON = 'Оновити';
  var PALETTE = {
    light: { bar: '#3a2a22', text: '#fcf8f2', button: '#fcf8f2', buttonText: '#3a2a22' },
    dark: { bar: '#f2c79b', text: '#1b1613', button: '#1b1613', buttonText: '#f2c79b' },
  };

  var hadController = !!navigator.serviceWorker.controller;
  var shown = false;

  function palette() {
    var dark = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches;
    return dark ? PALETTE.dark : PALETTE.light;
  }

  function show() {
    if (shown) return;
    shown = true;
    var p = palette();
    var bar = document.createElement('div');
    bar.setAttribute('role', 'status');
    bar.style.cssText =
      'position:fixed;left:12px;right:12px;z-index:2147483647;display:flex;align-items:center;' +
      'gap:12px;padding:10px 12px 10px 18px;border-radius:28px;font:600 14px/1.3 sans-serif;' +
      'box-shadow:0 6px 24px rgba(0,0,0,.25);max-width:416px;margin:0 auto;' +
      'top:calc(env(safe-area-inset-top, 0px) + 12px);background:' + p.bar + ';color:' + p.text;
    var text = document.createElement('span');
    text.style.flex = '1';
    text.textContent = MESSAGE;
    var button = document.createElement('button');
    button.type = 'button';
    button.textContent = BUTTON;
    button.style.cssText =
      'border:0;border-radius:20px;padding:0 18px;height:40px;font:700 14px sans-serif;cursor:pointer;' +
      'background:' + p.button + ';color:' + p.buttonText;
    button.addEventListener('click', function () {
      window.location.reload();
    });
    bar.appendChild(text);
    bar.appendChild(button);
    document.body.appendChild(bar);
  }

  // The Flutter worker activates at once, so a controller change means a newer version is ready.
  navigator.serviceWorker.addEventListener('controllerchange', function () {
    if (hadController) show();
  });

  function watch(registration) {
    function onInstalled(worker) {
      worker.addEventListener('statechange', function () {
        if (worker.state === 'installed' && navigator.serviceWorker.controller) show();
      });
    }
    if (registration.waiting && navigator.serviceWorker.controller) show();
    registration.addEventListener('updatefound', function () {
      if (registration.installing) onInstalled(registration.installing);
    });
    function check() {
      registration.update().catch(function () {});
    }
    setInterval(check, CHECK_INTERVAL_MS);
    document.addEventListener('visibilitychange', function () {
      if (document.visibilityState === 'visible') check();
    });
  }

  navigator.serviceWorker.ready.then(watch);
})();
