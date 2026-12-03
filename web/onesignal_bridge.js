(() => {
  let appId;
  let oneSignalPromise;

  window.OneSignalDeferred = window.OneSignalDeferred || [];

  function initialize(id) {
    if (oneSignalPromise) {
      if (id !== appId) {
        return Promise.reject(new Error('OneSignal was initialized with a different App ID.'));
      }
      return oneSignalPromise;
    }

    appId = id;
    oneSignalPromise = new Promise((resolve, reject) => {
      let settled = false;
      const timer = setTimeout(() => {
        if (settled) return;
        settled = true;
        oneSignalPromise = undefined;
        reject(new Error('OneSignal SDK load timed out (blocked or offline).'));
      }, 8000);
      window.OneSignalDeferred.push(async (OneSignal) => {
        if (settled) return;
        clearTimeout(timer);
        try {
          await OneSignal.init({
            appId,
            safari_web_id: 'web.onesignal.auto.380fb02b-8aa0-443a-a38d-87b1b457c3de',
            serviceWorkerPath: '/push/onesignal/OneSignalSDKWorker.js',
            serviceWorkerParam: { scope: '/push/onesignal/' },
          });
          OneSignal.Notifications.addEventListener('click', (event) => {
            const data = event.notification?.additionalData || {};
            const postId = data.post_id || data.postId;
            if (postId) {
              window.location.assign(`/post/${encodeURIComponent(postId)}`);
            }
          });
          settled = true;
          resolve(OneSignal);
        } catch (error) {
          settled = true;
          oneSignalPromise = undefined;
          reject(error);
        }
      });
    });
    return oneSignalPromise;
  }

  function getOneSignal() {
    if (!oneSignalPromise) {
      return Promise.reject(new Error('OneSignal has not been initialized.'));
    }
    return oneSignalPromise;
  }

  window.mafqudOneSignalInitialize = initialize;
  window.mafqudOneSignalLogin = async (externalId) => {
    const OneSignal = await getOneSignal();
    await OneSignal.login(externalId);
  };
  window.mafqudOneSignalLogout = async () => {
    const OneSignal = await getOneSignal();
    await OneSignal.logout();
  };
  window.mafqudOneSignalSyncPreference = async (enabled) => {
    const OneSignal = await getOneSignal();

    if (!enabled) {
      await OneSignal.User.PushSubscription.optOut();
      return;
    }

    if (typeof Notification !== 'undefined' && Notification.permission === 'granted') {
      await OneSignal.User.PushSubscription.optIn();
    }
  };
  window.mafqudOneSignalSetEnabled = async (enabled) => {
    const OneSignal = await getOneSignal();

    if (!enabled) {
      await OneSignal.User.PushSubscription.optOut();
      return false;
    }

    if (typeof Notification === 'undefined') return false;
    if (Notification.permission === 'default') {
      await OneSignal.Notifications.requestPermission();
    }
    if (Notification.permission !== 'granted') return false;

    await OneSignal.User.PushSubscription.optIn();
    return OneSignal.User.PushSubscription.optedIn === true;
  };
})();
