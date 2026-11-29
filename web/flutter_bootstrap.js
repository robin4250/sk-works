{{flutter_js}}
{{flutter_build_config}}

// Android Chrome can present a blank GPU frame when opening an invitation.
const userAgent = globalThis.navigator?.userAgent ?? '';
const androidChrome = /Android.*Chrome\//.test(userAgent)
  && !/; wv\)|EdgA\/|OPR\/|SamsungBrowser\//.test(userAgent);
const guideInvitation = /^#\/?\?guide_invite=[a-f0-9-]{36}$/.test(window.location?.hash ?? '');
const externalInvitation = guideInvitation || /^#\/?\?(customer|subcontractor|sko|work_pass)_invite=[a-f0-9]{48}$/
  .test(window.location?.hash ?? '');
try {
  // The production root can load this script from a versioned subdirectory.
  const releaseUrl = new URL('.', document.currentScript?.src || document.baseURI);
  Promise.resolve(_flutter.loader.load({
    config: {
      entrypointBaseUrl: releaseUrl.href,
      assetBase: releaseUrl.href,
      canvasKitBaseUrl: new URL('canvaskit/', releaseUrl).href,
      canvasKitForceCpuOnly: androidChrome && externalInvitation,
    },
  })).catch(() => window.skoStartup?.fail());
} catch (_) {
  window.skoStartup?.fail();
}
