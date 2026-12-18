pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Programas compartidos entre usuarios (scripts/mono-share.sh).
// Al arrancar publica lo que este usuario ha instalado solo para él (si
// Ajustes → Usuarios lo permite) y lee lo que publican los demás, que sale en
// el lanzador («De otros usuarios»). Abrir uno pide la contraseña del dueño y
// se ejecuta con su cuenta.
Singleton {
    id: root

    readonly property string script: Quickshell.shellDir + "/scripts/mono-share.sh"
    // [{ shared: true, owner, ownerName, id, name, icon, genericName }]
    property var apps: []
    property bool busy: runProc.running
    property string error: ""
    signal launched()

    function publish() {
        pubProc.command = ["sh", script, "publish", Settings.s.shareApps ? "on" : "off"];
        pubProc.running = true;
    }
    function refresh() { if (!listProc.running) listProc.running = true; }

    function run(app, password) {
        if (runProc.running) return;
        error = "";
        runProc.command = ["sh", script, "run", app.owner, app.id];
        runProc.pw = password;
        runProc.running = true;
    }

    Component.onCompleted: { publish(); refresh(); }
    // Cada 10 min, por si alguien instala algo con la sesión abierta
    Timer { interval: 600000; repeat: true; running: true; onTriggered: { root.publish(); root.refresh(); } }

    Process { id: pubProc }
    Process {
        id: listProc
        command: ["sh", root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: root.apps = text.split("\n").filter(l => l.indexOf("\t") > 0).map(l => {
                const f = l.split("\t");
                return { shared: true, owner: f[0], ownerName: f[1], id: f[2], name: f[3], icon: f[4] || "",
                         genericName: Tr.t("De %1 · pide su contraseña").arg(f[1].split(" ")[0]) };
            })
            // Lo que ya tengo yo (mismo .desktop) no hace falta pedirlo prestado
            .filter(a => { DesktopEntries.applications.values; return !DesktopEntries.byId(a.id); })
            .sort((a, b) => a.name.localeCompare(b.name))
        }
    }
    Process {
        id: runProc
        property string pw: ""
        stdinEnabled: true
        onStarted: { write(pw + "\n"); pw = ""; }
        stdout: SplitParser {
            onRead: data => {
                if (data === "OK") root.launched();
                else if (data.indexOf("ERROR") === 0) root.error = data.replace(/^ERROR\s*/, "");
            }
        }
    }
}
