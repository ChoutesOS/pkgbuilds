# Test client for the ChoutesOS motion: a window opens, a menu pops up and closes, a tooltip-like
# popup shows, a dialog opens and closes, the window minimises, then closes. Each step prints a
# mark with the time so the frames can be matched.
import sys, time
from PySide6.QtCore import QTimer, QPoint, Qt
from PySide6.QtWidgets import QApplication, QMainWindow, QLabel, QMenu, QMessageBox

app = QApplication(sys.argv)
t0 = time.monotonic()
def mark(name):
    print(f"MARK {time.monotonic() - t0:6.2f} {name}", flush=True)

win = QMainWindow()
win.setWindowTitle("ChoutesOS motion test")
label = QLabel("ChoutesOS motion")
label.setAlignment(Qt.AlignCenter)
label.setStyleSheet("font-size: 40px; color: white; background: #3b2a6e;")
win.setCentralWidget(label)
win.resize(640, 420)

menu = QMenu(win)
for text in ("Open", "Save", "Share", "Settings", "Quit"):
    menu.addAction(text)

dialog = QMessageBox(QMessageBox.Question, "Save changes?", "Save the changes before closing?",
                     QMessageBox.Save | QMessageBox.Discard, win)
dialog.setWindowModality(Qt.WindowModal)

steps = [
    (500,  "window-open",  lambda: win.show()),
    (3500, "menu-open",    lambda: menu.popup(win.mapToGlobal(QPoint(120, 120)))),
    (6000, "menu-close",   lambda: menu.hide()),
    (8500, "dialog-open",  lambda: dialog.show()),
    (11500, "dialog-close", lambda: dialog.hide()),
    (14000, "minimize",    lambda: win.showMinimized()),
    (17000, "restore",     lambda: (win.showNormal(), win.activateWindow())),
    (20000, "window-close", lambda: win.close()),
    (23500, "quit",        lambda: app.quit()),
]
for ms, name, fn in steps:
    QTimer.singleShot(ms, lambda name=name, fn=fn: (mark(name), fn()))
sys.exit(app.exec())
