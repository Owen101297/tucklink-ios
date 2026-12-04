(() => {
  const version = document.querySelector('meta[name="tucklink-version"]').content;
  const status = document.getElementById('pwaUpdateStatus');
  const settings = document.getElementById('settingsButton');
  const updateDot = document.getElementById('settingsUpdateDot');
  const checkButton = document.getElementById('pwaCheck');
  const applyButton = document.getElementById('pwaApply');
  document.getElementById('pwaVersion').textContent = version.slice(0, 8);

  if (!('serviceWorker' in navigator) || !window.isSecureContext) {
    status.textContent = 'Actualizaciones no disponibles en este contexto.';
    return;
  }

  const workers = navigator.serviceWorker;
  let registration;
  let candidate = null;
  let reloadAvailable = false;
  let checking = false;
  let applying = false;
  let failure = '';
  let activationTimer;

  function render() {
    const available = Boolean(candidate || reloadAvailable);
    updateDot.hidden = !available;
    settings.setAttribute('aria-label', available ? 'Configuración, actualización disponible' : 'Configuración');
    checkButton.disabled = checking || applying || !navigator.onLine;
    applyButton.disabled = applying;
    applyButton.hidden = !available;

    if (applying) status.textContent = 'Aplicando actualización…';
    else if (failure) status.textContent = failure;
    else if (available) status.textContent = 'Actualización disponible';
    else if (!navigator.onLine) status.textContent = 'Sin conexión';
    else if (registration?.installing) status.textContent = 'Preparando la aplicación…';
    else if (checking) status.textContent = 'Buscando actualizaciones…';
    else status.textContent = 'Al día';
  }

  function readRevision(worker) {
    return new Promise((resolve) => {
      const channel = new MessageChannel();
      const finish = (revision) => {
        clearTimeout(timeout);
        channel.port1.close();
        resolve(revision);
      };
      const timeout = setTimeout(() => finish(null), 2000);
      channel.port1.onmessage = (event) => finish(event.data);
      try {
        worker.postMessage({ type: 'GET_REVISION' }, [channel.port2]);
      } catch {
        finish(null);
      }
    });
  }

  async function readWaitingWorker() {
    const waiting = registration.waiting;
    if (!waiting) {
      candidate = null;
    } else {
      const revision = await readRevision(waiting);
      if (registration.waiting !== waiting) return;
      if (revision === version) {
        // En la primera migración, la página nueva puede llegar antes que su worker.
        candidate = null;
        waiting.postMessage({ type: 'ACTIVATE_UPDATE' });
      } else {
        candidate = waiting;
        failure = '';
      }
    }
    render();
  }

  function watchInstaller() {
    const installing = registration.installing;
    if (!installing) return;
    installing.addEventListener('statechange', () => {
      if (installing.state === 'installed') readWaitingWorker();
      if (installing.state === 'redundant' && !registration.waiting) {
        failure = 'No se pudo descargar la actualización. Vuelve a intentarlo.';
      }
      render();
    });
    render();
  }

  async function checkForUpdates() {
    if (!registration || checking || applying) return;
    failure = '';
    if (!navigator.onLine) {
      render();
      return;
    }
    checking = true;
    render();
    try {
      await registration.update();
      await readWaitingWorker();
    } catch {
      if (navigator.onLine) failure = 'Error al comprobar. Vuelve a intentarlo.';
    } finally {
      checking = false;
      render();
    }
  }

  applyButton.addEventListener('click', () => {
    if (reloadAvailable) {
      location.reload();
      return;
    }
    if (!candidate || candidate !== registration.waiting || applying) return;
    applying = true;
    failure = '';
    render();
    const failActivation = () => {
      applying = false;
      failure = 'No se pudo aplicar la actualización. Vuelve a intentarlo.';
      render();
    };
    try {
      candidate.postMessage({ type: 'ACTIVATE_UPDATE' });
      activationTimer = setTimeout(failActivation, 10000);
    } catch {
      failActivation();
    }
  });

  workers.addEventListener('controllerchange', async () => {
    const controller = workers.controller;
    if (!controller) return;
    candidate = null;
    if (applying) {
      clearTimeout(activationTimer);
      location.reload();
      return;
    }
    const revision = await readRevision(controller);
    if (workers.controller !== controller) return;
    reloadAvailable = Boolean(revision && revision !== version);
    render();
  });

  workers.register('./sw.js', { updateViaCache: 'none' }).then(async (result) => {
    registration = result;
    checkButton.hidden = false;
    registration.addEventListener('updatefound', watchInstaller);
    watchInstaller();
    await readWaitingWorker();
    checkButton.addEventListener('click', checkForUpdates);
    document.addEventListener('tucklink:settings-open', checkForUpdates);
    document.addEventListener('visibilitychange', () => {
      if (document.visibilityState === 'visible') checkForUpdates();
    });
    window.addEventListener('online', checkForUpdates);
    window.addEventListener('offline', render);
    checkForUpdates();
  }).catch(() => {
    status.textContent = navigator.onLine ? 'No se pudo iniciar el servicio de actualizaciones.' : 'Sin conexión';
  });
})();
