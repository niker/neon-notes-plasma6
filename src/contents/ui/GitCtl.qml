// Git through the "executable" data engine.
//
// There is no process API in QML, so every command goes through Exec: one
// shell invocation per call, stderr merged into stdout, exit code reported.
// Paths are quoted for the shell and turned into repo-relative pathspecs,
// because a pathspec starting with "/" would be read as relative to the
// repository root rather than to the folder we passed with -C.
import QtQuick

QtObject {
    id: git

    required property var store

    // niker has no global git identity, so every command carries its own
    property string authorName: "neon-notes"
    property string authorEmail: "neon-notes@local"

    // one line of what just happened, for the widget status bar
    signal activity(string text)

    function shq(value) {
        return store.shq(value);
    }

    function prefix(dir) {
        return "/usr/bin/git -c user.name=" + shq(git.authorName)
            + " -c user.email=" + shq(git.authorEmail)
            + " -C " + shq(dir) + " ";
    }

    // path relative to the folder the command runs in; git needs this because
    // an absolute pathspec is taken relative to the repository root
    function relTo(dir, path) {
        const d = String(dir).replace(/\/+$/, "");
        const p = String(path);
        if (d.length > 0 && p.indexOf(d + "/") === 0) {
            return p.substring(d.length + 1);
        }
        return p;
    }

    function run(dir, args, callback, quiet) {
        const cmd = prefix(dir) + args + " 2>&1";
        store.dispatch(cmd, function(stdout, stderr, rc) {
            const out = String(stdout).trim();
            const ok = rc === 0;
            if (!quiet) {
                git.activity(ok ? "git " + args.split(" ")[0] : "git failed: " + out);
            }
            if (callback !== undefined) {
                callback(ok, out, rc);
            }
        });
    }

    // ------------------------------------------------------------ inspection
    function isRepo(dir, callback) {
        run(dir, "rev-parse --is-inside-work-tree", function(ok, out) {
            callback(ok, ok ? out : "");
        }, true);
    }

    function tracked(dir, path, callback) {
        run(dir, "ls-files --error-unmatch -- " + shq(git.relTo(dir, path)),
            function(ok) {
                callback(ok);
            }, true);
    }

    // paths that differ from HEAD, relative to dir; "" means clean
    function dirtyFiles(dir, paths, callback) {
        const spec = git.pathspec(dir, paths);
        run(dir, "status --porcelain" + (spec.length > 0 ? " --" + spec : ""),
            function(ok, out) {
                callback(ok, out);
            }, true);
    }

    function hasRemote(dir, callback) {
        run(dir, "remote", function(ok, out) {
            callback(ok && out.length > 0);
        }, true);
    }

    function pathspec(dir, paths) {
        let spec = "";
        const list = Array.isArray(paths) ? paths : [paths];
        for (let i = 0; i < list.length; ++i) {
            if (String(list[i]).length > 0) {
                spec += " " + shq(git.relTo(dir, list[i]));
            }
        }
        return spec;
    }

    // ---------------------------------------------------------------- writing
    function init(dir, callback) {
        run(dir, "init -b main", function(ok, out) {
            git.activity(ok ? "git repo created" : "git init failed");
            if (callback !== undefined) {
                callback(ok, out);
            }
        }, true);
    }

    function add(dir, paths, callback) {
        run(dir, "add --" + git.pathspec(dir, paths), function(ok, out) {
            if (callback !== undefined) {
                callback(ok, out);
            }
        }, true);
    }

    // stage and commit the given files; "nothing to commit" counts as success
    function commit(dir, paths, message, callback) {
        const spec = git.pathspec(dir, paths);
        if (spec.trim().length === 0) {
            run(dir, "commit -m " + shq(message), function(ok, out) {
                finishCommit(ok, out, callback);
            }, true);
            return;
        }
        git.add(dir, paths, function(okAdd, outAdd) {
            if (!okAdd) {
                git.activity("git add failed: " + outAdd);
                if (callback !== undefined) {
                    callback(false, outAdd);
                }
                return;
            }
            run(dir, "commit -m " + shq(message) + " --" + spec, function(ok, out) {
                finishCommit(ok, out, callback);
            }, true);
        });
    }

    function finishCommit(ok, out, callback) {
        const clean = /nothing to commit|no changes added/i.test(out);
        if (ok) {
            git.activity("committed");
        } else if (!clean) {
            git.activity("commit failed: " + out);
        }
        if (callback !== undefined) {
            callback(ok || clean, out);
        }
    }

    function push(dir, callback) {
        hasRemote(dir, function(yes) {
            if (!yes) {
                git.activity("no remote: not pushed");
                if (callback !== undefined) {
                    callback(false, "no remote");
                }
                return;
            }
            run(dir, "push", function(ok, out) {
                git.activity(ok ? "pushed" : "push failed");
                if (callback !== undefined) {
                    callback(ok, out);
                }
            }, true);
        });
    }

    // the whole flow the spec asks for when a file is added to the widget
    function adopt(dir, path, created, callback) {
        isRepo(dir, function(isGit) {
            if (!isGit) {
                git.init(dir, function(okInit) {
                    if (!okInit) {
                        if (callback !== undefined) {
                            callback(false, "git init failed");
                        }
                        return;
                    }
                    git.commit(dir, [path], stamp("add " + path), function(okCommit) {
                        if (callback !== undefined) {
                            callback(okCommit, okCommit ? "repo created" : "commit failed");
                        }
                    });
                });
                return;
            }
            tracked(dir, path, function(isTracked) {
                const message = stamp((isTracked ? "update " : "add ") + git.relTo(dir, path));
                git.commit(dir, [path], message, function(okCommit) {
                    if (callback !== undefined) {
                        callback(okCommit, okCommit ? (isTracked ? "committed" : "added") : "commit failed");
                    }
                });
            });
        });
    }

    function stamp(what) {
        return "neon-notes " + Qt.formatDateTime(new Date(), "yyyy-MM-dd hh:mm:ss")
            + " \u2014 " + what;
    }
}
