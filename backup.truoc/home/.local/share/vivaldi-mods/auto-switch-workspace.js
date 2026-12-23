(function () {
  function switchWorkspaceForTab(tabId) {
    chrome.tabs.get(tabId, (tab) => {
      if (chrome.runtime.lastError || !tab || !tab.vivExtData) return;
      try {
        const extData = JSON.parse(tab.vivExtData);
        const targetWsId = extData.workspaceId || null;

        if (window.vivaldi && vivaldi.workspaces && typeof vivaldi.workspaces.switchTo === "function") {
          vivaldi.workspaces.switchTo(targetWsId);
        }
      } catch (err) {
        console.error("[Vivaldi Mod] Error parsing vivExtData:", err);
      }
    });
  }

  function init() {
    if (!window.chrome?.tabs?.onActivated || !window.vivaldi?.workspaces) {
      setTimeout(init, 300);
      return;
    }

    chrome.tabs.onActivated.addListener((activeInfo) => {
      switchWorkspaceForTab(activeInfo.tabId);
    });
  }

  init();
})();
