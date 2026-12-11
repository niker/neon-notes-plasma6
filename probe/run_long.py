import os
import sys

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("LC_ALL", "C.UTF-8")

from PyQt6.QtCore import QUrl, QTimer, qVersion
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQml import QQmlApplicationEngine

app = QGuiApplication(sys.argv)
print("Qt version:", qVersion(), flush=True)
print("import paths:", flush=True)
for p in QQmlApplicationEngine().importPathList():
    print("   ", p, flush=True)

engine = QQmlApplicationEngine()
engine.load(os.path.abspath(sys.argv[1]))
if not engine.rootObjects():
    print("FATAL: no root object (import error)", flush=True)
    sys.exit(1)

QTimer.singleShot(20000, app.quit)
sys.exit(app.exec())
