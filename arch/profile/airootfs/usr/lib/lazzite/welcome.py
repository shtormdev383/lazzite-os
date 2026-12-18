#!/usr/bin/python

import shutil
import sys

from PyQt6.QtCore import QProcess, QSettings, Qt
from PyQt6.QtGui import QFont, QIcon
from PyQt6.QtWidgets import (
    QApplication,
    QCheckBox,
    QFrame,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QVBoxLayout,
    QWidget,
    QLabel,
)


class WelcomeWindow(QMainWindow):
    def __init__(self, settings):
        super().__init__()
        self.settings = settings
        self.setWindowTitle("Welcome to LAZZITE")
        self.setWindowIcon(QIcon("/usr/share/icons/hicolor/scalable/apps/lazzite.svg"))
        self.resize(760, 560)
        self.setMinimumSize(640, 480)
        self.setStyleSheet(
            """
            QWidget { background: #080c18; color: #e5e9f0;
                      font-family: "Noto Sans"; font-size: 14px; }
            QLabel#tagline { color: #57dcb7; letter-spacing: 3px; }
            QLabel#muted { color: #a9b5d1; }
            QFrame#card { background: #101a30; border: 1px solid #263653;
                          border-radius: 12px; }
            QPushButton { background: #182644; border: 1px solid #314766;
                          border-radius: 8px; padding: 11px 16px;
                          text-align: left; }
            QPushButton:hover { border-color: #57dcb7; background: #1d304d; }
            QPushButton#primary { background: #57dcb7; border-color: #57dcb7;
                                  color: #080c18; font-weight: bold; }
            """
        )

        central = QWidget()
        layout = QVBoxLayout(central)
        layout.setContentsMargins(40, 32, 40, 28)
        layout.setSpacing(16)

        title = QLabel("LAZZITE")
        title.setFont(QFont("Noto Sans", 30, QFont.Weight.Bold))
        title.setAlignment(Qt.AlignmentFlag.AlignCenter)
        layout.addWidget(title)

        tagline = QLabel("FAST. CLEAN. YOURS.")
        tagline.setObjectName("tagline")
        tagline.setAlignment(Qt.AlignmentFlag.AlignCenter)
        layout.addWidget(tagline)

        edition = QLabel("Arch Edition Beta 0.1")
        edition.setObjectName("muted")
        edition.setAlignment(Qt.AlignmentFlag.AlignCenter)
        layout.addWidget(edition)

        card = QFrame()
        card.setObjectName("card")
        card_layout = QVBoxLayout(card)
        card_layout.setContentsMargins(22, 18, 22, 18)
        card_layout.setSpacing(10)

        actions = (
            ("Install LAZZITE on this computer", "calamares-install-lazzite", "primary"),
            ("Browse the web", "firefox", ""),
            ("Find and install applications", "plasma-discover", ""),
            ("Open system settings", "systemsettings", ""),
        )
        for label, command, object_name in actions:
            button = QPushButton(label)
            if object_name:
                button.setObjectName(object_name)
            button.clicked.connect(lambda _checked=False, cmd=command: self._launch(cmd))
            card_layout.addWidget(button)
        layout.addWidget(card)

        note = QLabel(
            "Beta preview. Test installation only in a virtual machine or a "
            "dedicated disk. Keep Windows 11 separate and intact."
        )
        note.setObjectName("muted")
        note.setWordWrap(True)
        note.setAlignment(Qt.AlignmentFlag.AlignCenter)
        layout.addWidget(note)

        self.show_on_login = QCheckBox("Show this screen when I log in")
        self.show_on_login.setChecked(self.settings.value("showOnLogin", True, bool))
        self.show_on_login.toggled.connect(self._set_show_on_login)
        layout.addWidget(self.show_on_login)
        self.setCentralWidget(central)

    def _set_show_on_login(self, enabled):
        self.settings.setValue("showOnLogin", enabled)
        self.settings.sync()

    def _launch(self, command):
        executable = shutil.which(command)
        if executable:
            QProcess.startDetached(executable, [])
        else:
            QMessageBox.critical(self, "Application unavailable",
                                 f"LAZZITE could not find: {command}")


def main():
    app = QApplication(sys.argv)
    app.setApplicationName("Welcome")
    app.setOrganizationName("LAZZITE OS")
    settings = QSettings("LAZZITE OS", "Welcome")
    window = WelcomeWindow(settings)
    window.show()
    return app.exec()


if __name__ == "__main__":
    sys.exit(main())
