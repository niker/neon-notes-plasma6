import os, sys
os.environ.setdefault("QT_QPA_PLATFORM","offscreen"); os.environ.setdefault("LC_ALL","C.UTF-8")
from PyQt6.QtCore import QUrl
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQml import QQmlApplicationEngine
app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine()
src = """
import QtQuick
import org.kde.plasma.plasmoid
PlasmoidItem { id: probe }
"""
comp = __import__("PyQt6.QtQml", fromlist=["QQmlComponent"]).QQmlComponent(eng)
comp.setData(src.encode(), QUrl("file:///home/niker/projects/system/plasma-neon-notes/probe/_props.qml"))
print("status:", comp.status(), "errors:", [str(e)[:200] for e in comp.errors()][:5])
obj = comp.create()
if obj is None:
    print("create failed")
else:
    mo = obj.metaObject()
    names = []
    i = mo.propertyOffset() if hasattr(mo, "propertyOffset") else 0
    for n in range(i, mo.propertyCount()):
        names.append(mo.property(n).name())
    print("PROPS(%d):" % len(names), " ".join(sorted(names)))
    ms = []
    j = mo.methodOffset() if hasattr(mo, "methodOffset") else 0
    for n in range(j, mo.methodCount()):
        ms.append(mo.method(n).name())
    print("METHODS(%d):" % len(ms), " ".join(sorted(set(ms))))
