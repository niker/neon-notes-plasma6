"""Static-ish QML checker: reports syntax errors (fatal) and unresolved types (info).

Usage: python3 probe/lint.py path/to/file.qml [more.qml ...]
Exit code 1 if any syntax error found.
"""
import os
import re
import sys

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("LC_ALL", "C.UTF-8")

from PyQt6.QtCore import QUrl
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQml import QQmlApplicationEngine, QQmlComponent

app = QGuiApplication(sys.argv)
engine = QQmlApplicationEngine()

SYNTAX_RE = re.compile(
    r"(Expected token|Syntax error|expected an expression|Expected end of|"
    r"Expected newline|Unmatched|expected|Expected)", re.I)


def classify(err):
    # Module/type resolution problems are fine here: plasmoid-only types are absent offscreen.
    if re.search(r"is not installed|not installed|Type .* not found|module .* is not installed|"
                 r"Unknown grouped property|Unqualified access", err):
        return "INFO"
    return "SYNTAX" if SYNTAX_RE.search(err) else "OTHER"


rc = 0
for path in sys.argv[1:]:
    comp = QQmlComponent(engine)
    url = QUrl.fromLocalFile(os.path.abspath(path))
    comp.loadUrl(url)
    if comp.isError():
        errs = [e.toString() for e in comp.errors()]
        buckets = {}
        for e in errs:
            buckets.setdefault(classify(e), []).append(e)
        print(f"== {path}")
        for kind, items in buckets.items():
            if kind == "INFO":
                print(f"   [info] {len(items)} unresolved-type msgs (expected offscreen)")
                for i in items[:6]:
                    print("      -", i.replace("\n", " ")[:180])
            else:
                rc = 1
                print(f"   [{kind}] {len(items)}")
                for i in items[:12]:
                    print("      -", i.replace("\n", " ")[:300])
    else:
        print(f"== {path} OK (compiles)")
    comp.deleteLater()

sys.exit(rc)
