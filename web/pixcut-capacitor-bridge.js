(function () {
  const cap = window.Capacitor;
  window.PixaCutNative = {
    isCapacitor: () => !!(cap && cap.isNativePlatform && cap.isNativePlatform()),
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
