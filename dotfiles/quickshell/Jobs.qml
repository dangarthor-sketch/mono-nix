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
        buf = [];
        deleted = 0;
        shownDeleted = 0;
        status = "running";
        proc.command = ["env", "MONO_GUI=1", "sh", script, k];
        proc.running = true;
    }
    function stop() { if (proc.running) proc.signal(15); }
    function clear() { if (!proc.running) { status = ""; lines = []; } }

    // La salida se guarda aquí sin tocar la interfaz y se pasa a `lines` unas
    // pocas veces por segundo: limpiar escribe miles de líneas («deleting …»)
    // y actualizar la tarjeta con cada una dejaba Quickshell bloqueado (sin
    // dock ni tecla Super).
    property var buf: []
    property int deleted: 0
    property int shownDeleted: 0
    function flush() {
        if (buf.length === 0 && deleted === shownDeleted) return;
        let a = lines;
        // Contador de borrados: una sola línea que se va actualizando
        if (deleted !== shownDeleted) {
            const msg = "\u200b" + Tr.t("Borrando del disco… %1 elementos").arg(deleted);
            a = (shownDeleted > 0 && a.length && a[a.length - 1].indexOf("\u200b") === 0) ? a.slice(0, -1) : a.slice();
            a.push(msg);
            shownDeleted = deleted;
        }
        a = a.concat(buf);
        buf = [];
        lines = a.length > 200 ? a.slice(a.length - 200) : a;
    }
    Timer { interval: 300; repeat: true; running: proc.running; onTriggered: root.flush() }

    Process {
        id: proc
        stdout: SplitParser {
            onRead: data => {
                const l = data.replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "").replace(/\r/g, "").replace(/\s+$/, "");
                if (l === "") return;
                // «deleting '/nix/store/…'»: solo se cuentan (ver flush)
                if (l.indexOf("deleting '/nix/store/") === 0) { root.deleted++; return; }
                root.buf.push(l);
            }
        }
        onExited: (code, st) => {
            root.flush();
            const ok = code === 0;
            root.status = ok ? "ok" : "fail";
            root.finished(root.kind, ok);
            Quickshell.execDetached(["notify-send", "-a", "Mono Nix", "-i", ok ? "emblem-ok-symbolic" : "dialog-error",
                root.title, ok ? Tr.t("Terminado correctamente.") : Tr.t("Algo falló. Mira los detalles en Ajustes.")]);
        }
    }
}
