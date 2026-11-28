(function () {
  const cap = window.Capacitor;
  window.PixaCutNative = {
    isCapacitor: () => !!(cap && cap.isNativePlatform && cap.isNativePlatform()),
    googleSignIn: async () => {
      if (!cap || !cap.isNativePlatform || !cap.isNativePlatform()) return { ok: false, error: 'not-native' };
      const plugin = cap.Plugins && (cap.Plugins.GoogleAuth || cap.Plugins.GoogleAuthPlugin);
      if (!plugin || typeof plugin.signIn !== 'function') return { ok: false, error: 'plugin-missing' };
      try {
        const clientId = window.PIXACUT_GOOGLE_WEB_CLIENT_ID || '';
        if (typeof plugin.initialize === 'function') {
          if (!clientId) return { ok: false, error: 'oauth-client-id-missing' };
          await plugin.initialize({ clientId: clientId, scopes: ['profile', 'email'], grantOfflineAccess: false });
        }
        const result = await plugin.signIn();
        const auth = (result && (result.authentication || result)) || {};
        const idToken = auth.idToken || result.idToken || result.id_token;
        if (!idToken) return { ok: false, error: 'missing-id-token' };
        return { ok: true, idToken: idToken, accessToken: auth.accessToken || result.accessToken || null, email: result.email || null, name: result.name || null };
      } catch (e) {
        const message = String((e && (e.message || e.code)) || e || 'sign-in-failed');
        if (/cancel|dismiss/i.test(message)) return { ok: false, error: 'cancelled' };
        return { ok: false, error: 'sign-in-failed' };
      }
    },
    googleSignOut: async () => {
      const plugin = cap && cap.Plugins && (cap.Plugins.GoogleAuth || cap.Plugins.GoogleAuthPlugin);
      if (!plugin || typeof plugin.signOut !== 'function') return false;
      try { await plugin.signOut(); return true; } catch (_) { return false; }
    },
    capturePhoto: async () => {
      if (!cap || !cap.Plugins || !cap.Plugins.Camera) return null;
      const photo = await cap.Plugins.Camera.getPhoto({
        quality: 92, allowEditing: false, resultType: 'dataUrl', source: 'CAMERA',
        width: 4096, height: 4096, correctOrientation: true
      });
      return photo && photo.dataUrl ? photo.dataUrl : null;
    },
    shareExport: async (name, mime, base64Data) => {
      if (!cap || !cap.Plugins || !cap.Plugins.Filesystem || !cap.Plugins.Share) return false;
      try {
        const fs = cap.Plugins.Filesystem;
        const result = await fs.writeFile({ path: name, directory: 'CACHE', data: base64Data });
        const uri = result && (result.uri || result.path);
        if (!uri) return false;
        await cap.Plugins.Share.share({ title: 'PixaCut export', text: 'Exported with PixaCut', url: uri, dialogTitle: 'Save or share your export' });
        return true;
      } catch (_) { return false; }
    },
    hapticLight: async () => {
      if (!cap || !cap.Plugins || !cap.Plugins.Haptics) return null;
      return cap.Plugins.Haptics.impact({ style: 'LIGHT' });
    }
  };
})();
