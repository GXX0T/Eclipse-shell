// services/BrowserService.qml
pragma Singleton
import QtQuick
import Quickshell
import "."

Singleton {
    id: root

    property string searchEngineUrl: "https://www.google.com/search?q="

    // Opens a URL in a new tab in the active browser and jumps to its workspace
    function openTab(url) {
        const target = (url || "").trim();
        if (!target) return;

        WindowService.refresh();
        const browserClient = WindowService.findBrowserClient();
        const cls = browserClient ? (browserClient.class || "").toLowerCase() : "";

        if (cls.includes("firefox")) {
            Quickshell.execDetached(["firefox", "--new-tab", target]);
        } else if (cls.includes("zen")) {
            Quickshell.execDetached(["zen-browser", "--new-tab", target]);
        } else if (cls.includes("librewolf")) {
            Quickshell.execDetached(["librewolf", "--new-tab", target]);
        } else if (cls.includes("floorp")) {
            Quickshell.execDetached(["floorp", "--new-tab", target]);
        } else if (cls.includes("brave")) {
            Quickshell.execDetached(["brave", target]);
        } else if (cls.includes("chrom")) {
            Quickshell.execDetached(["chromium", target]);
        } else {
            Quickshell.execDetached(["xdg-open", target]);
        }

        if (browserClient) {
            WindowService.focusClient(browserClient, 180);
        }
    }

    // Searches a query string in a new browser tab
    function search(query) {
        const q = (query || "").trim();
        if (!q) return;
        openTab(searchEngineUrl + encodeURIComponent(q));
    }
}
