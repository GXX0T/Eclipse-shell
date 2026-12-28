#!/usr/bin/env python3
import os
import signal
import subprocess
import sys

from PyQt6.QtCore import Qt, QUrl
from PyQt6.QtGui import QColor
from PyQt6.QtWebEngineCore import QWebEnginePage, QWebEngineProfile, QWebEngineSettings
from PyQt6.QtWebEngineQuick import QtWebEngineQuick
from PyQt6.QtWebEngineWidgets import QWebEngineView
from PyQt6.QtWidgets import QApplication


class ExternalLinkPage(QWebEnginePage):
    def acceptNavigationRequest(self, url, nav_type, is_main_frame):
        target = url.toString()
        if nav_type == QWebEnginePage.NavigationType.NavigationTypeLinkClicked:
            is_google = any(
                h in target for h in ("://google.com", "lens.google", "consent.google", "accounts.google")
            )
            if not is_google and target.startswith("http"):
                subprocess.Popen(["xdg-open", target], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                return False
        return super().acceptNavigationRequest(url, nav_type, is_main_frame)


def main():
    os.environ.setdefault("QT_QPA_PLATFORM", "wayland")
    QtWebEngineQuick.initialize()
    app = QApplication(sys.argv)

    url = sys.argv[1] if len(sys.argv) > 1 else "https://google.com"
    x = int(float(sys.argv[2])) if len(sys.argv) > 2 else 300
    y = int(float(sys.argv[3])) if len(sys.argv) > 3 else 400
    w = max(320, int(float(sys.argv[4]))) if len(sys.argv) > 4 else 800
    h = max(120, int(float(sys.argv[5]))) if len(sys.argv) > 5 else 500

    profile = QWebEngineProfile("quickshell-lens-wv", app)
    profile.setPersistentCookiesPolicy(QWebEngineProfile.PersistentCookiesPolicy.AllowPersistentCookies)

    view = QWebEngineView()
    view.setWindowTitle("quickshell-lens-webview")
    view.setWindowFlags(
        Qt.WindowType.FramelessWindowHint
        | Qt.WindowType.WindowStaysOnTopHint
        | Qt.WindowType.Tool
    )

    page = ExternalLinkPage(profile, view)
    page.setBackgroundColor(QColor("#131314"))
    settings = page.settings()
    settings.setAttribute(QWebEngineSettings.WebAttribute.ForceDarkMode, True)
    settings.setAttribute(QWebEngineSettings.WebAttribute.JavascriptEnabled, True)
    settings.setAttribute(QWebEngineSettings.WebAttribute.LocalStorageEnabled, True)

    def on_load_finished(ok):
        if ok:
            page.runJavaScript(
                "(function(){"
                "  var s = document.createElement('style');"
                "  s.textContent = 'header, #searchform, .sfbg, [role=banner] { display: none !important; } body { background: #131314 !important; }';"
                "  document.head && document.head.appendChild(s);"
                "})();"
            )

    page.loadFinished.connect(on_load_finished)
    view.setPage(page)
    view.setGeometry(x, y, w, h)
    view.show()
    page.load(QUrl(url))

    signal.signal(signal.SIGTERM, lambda *_: app.quit())
    signal.signal(signal.SIGINT, lambda *_: app.quit())
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
