import os, sys
os.environ.setdefault("QT_QPA_PLATFORM","offscreen"); os.environ.setdefault("LC_ALL","C.UTF-8")
from PyQt6.QtCore import QUrl
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQml import QQmlApplicationEngine, QQmlComponent
app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine()
comp = QQmlComponent(eng)
comp.setData(b"""
import QtQuick
import org.kde.plasma.plasmoid
PlasmoidItem { id: probe }
""", QUrl("file:///home/niker/projects/system/plasma-neon-notes/probe/_props.qml"))
obj = comp.create()
mo = obj.metaObject()
def s(x): return x.toString() if isinstance(x, bytes) else str(x)
all_props = []
m = mo
while m is not None:
    for n in range(0, m.propertyCount()):
        all_props.append(s(m.property(n).name()))
    m = m.superClass()
print("ALL PROPS:", " ".join(sorted(set(all_props))))
att = obj.property("Plasmoid") if "Plasmoid" in [s(obj.property(i).name() if False else "") for i in []] else None
