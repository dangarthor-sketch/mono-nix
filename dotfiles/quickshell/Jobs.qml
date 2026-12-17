pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tareas de mantenimiento sin terminal: aplicar cambios, actualizar el sistema
// y liberar espacio (scripts/mono-apps.sh con MONO_GUI=1). La contraseña la pide
// la ventana de polkit (run0); el progreso se ve en Ajustes y en la barra, y al acabar
// llega un aviso.
Singleton {
    id: root

    readonly property string script: Quickshell.shellDir + "/scripts/mono-apps.sh"
    property string kind: ""          // "apply", "update" o "gc"
    property string title: ""
    property bool running: proc.running
    property string status: ""        // "", "running", "ok" o "fail"
    property var lines: []
    readonly property string last: lines.length ? lines[lines.length - 1] : ""
    signal finished(string kind, bool ok)

    function titleFor(k) {
        return k === "update" ? Tr.t("Actualizar el sistema")
             : k === "gc" ? Tr.t("Liberar espacio") : Tr.t("Aplicar cambios");
    }

    function start(k) {
        if (proc.running) return;
        kind = k;
        title = titleFor(k);
        lines = [];
        status = "running";
        proc.command = ["env", "MONO_GUI=1", "sh", script, k];
        proc.running = true;
    }
    function stop() { if (proc.running) proc.signal(15); }
    function clear() { if (!proc.running) { status = ""; lines = []; } }

    Process {
        id: proc
        stdout: SplitParser {
            onRead: data => {
                const l = data.replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "").replace(/\r/g, "").replace(/\s+$/, "");
                if (l === "") return;
                const a = root.lines.concat([l]);
                root.lines = a.length > 300 ? a.slice(a.length - 300) : a;
            }
        }
        onExited: (code, st) => {
            const ok = code === 0;
            root.status = ok ? "ok" : "fail";
            root.finished(root.kind, ok);
            Quickshell.execDetached(["notify-send", "-a", "Mono Nix", "-i", ok ? "emblem-ok-symbolic" : "dialog-error",
                root.title, ok ? Tr.t("Terminado correctamente.") : Tr.t("Algo falló. Mira los detalles en Ajustes.")]);
        }
    }
}
