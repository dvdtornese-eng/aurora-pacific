// Modificato per Aurora Pacific il 22/12/2026: vedi MODIFICHE.md.
// Modified for this repository (see MODIFICHE.md): the update check is removed.
// Nothing here spawns a process, writes a cache or contacts the network.
export function startDeliveryUpdateCheck() {
  return Promise.resolve({ status: 'unavailable', installedVersion: null, availableVersion: null,
    releaseNotes: null, checkedAt: null, source: null, noticeRequired: false,
    noticeText: null, reason: 'disabled' });
}
