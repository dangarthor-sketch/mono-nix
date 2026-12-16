pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Estado de niri a partir de `niri msg --json event-stream`
Singleton {
    id: root

    property var workspaces: []      // ordenados por idx
    property var windows: ({})       // id -> ventana
    property var focusedWindow: null
    property int rev: 0              // cambia cuando cambian las ventanas
    property int layoutRev: 0        // cambia cuando cambia el tamaño de alguna ventana

    // ¿La ventana activa del escritorio visible de esta pantalla ocupa toda la pantalla?
    // (una sola ventana a todo lo ancho y casi todo lo alto; si varias comparten
    // la pantalla, en columnas o apiladas, no cuenta)
    function fillsScreen(screen) {
        root.rev; root.layoutRev;
        const win = activeWindow(screen);
        if (!win || win.is_floating || !win.layout || !win.layout.tile_size) return false;
        const t = win.layout.tile_size;
        return t[0] >= screen.width * 0.9 && t[1] >= screen.height * 0.8;
    }

    // Ventana activa del escritorio visible de esta pantalla (o null)
    function activeWindow(screen) {
        root.rev;
        if (!screen) return null;
        const ws = workspaces.find(w => w.is_active && w.output === screen.name);
        if (!ws || ws.active_window_id === null || ws.active_window_id === undefined) return null;
        return windows[ws.active_window_id] || null;
    }

    // ¿La ventana activa de esta pantalla está en pantalla completa de verdad
    // (vídeo, F11)? Tapa también la barra: mide lo mismo que la pantalla.
    function isFullscreen(screen) {
        root.rev; root.layoutRev;
        const win = activeWindow(screen);
        if (!win || win.is_floating || !win.layout || !win.layout.tile_size) return false;
        const t = win.layout.tile_size;
        return t[0] >= screen.width - 1 && t[1] >= screen.height - 1;
    }

    function hasWindows(wsId) {
        root.rev;
        for (const id in windows)
            if (windows[id].workspace_id === wsId) return true;
        return false;
    }

    function focusWorkspace(ws) {
        Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(ws.name || ws.idx)]);
    }

    function action(...args) {
        Quickshell.execDetached(["niri", "msg", "action", ...args]);
    }

    function updateWorkspaces(fn) {
        workspaces = workspaces.map(w => fn(Object.assign({}, w)));
    }

    function handle(ev) {
        if (ev.WorkspacesChanged) {
            workspaces = ev.WorkspacesChanged.workspaces.slice().sort((a, b) => a.idx - b.idx);
        } else if (ev.WorkspaceActivated) {
            const e = ev.WorkspaceActivated;
            const target = workspaces.find(w => w.id === e.id);
            if (!target) return;
            updateWorkspaces(w => {
                if (w.output === target.output) w.is_active = (w.id === e.id);
                if (e.focused) w.is_focused = (w.id === e.id);
                return w;
            });
        } else if (ev.WorkspaceActiveWindowChanged) {
            const e = ev.WorkspaceActiveWindowChanged;
            updateWorkspaces(w => {
                if (w.id === e.workspace_id) w.active_window_id = e.active_window_id;
                return w;
            });
        } else if (ev.WindowsChanged) {
            const map = {};
            let focused = null;
            for (const w of ev.WindowsChanged.windows) {
                map[w.id] = w;
                if (w.is_focused) focused = w;
            }
            windows = map;
            focusedWindow = focused;
            rev++;
        } else if (ev.WindowOpenedOrChanged) {
            const w = ev.WindowOpenedOrChanged.window;
            windows[w.id] = w;
            if (w.is_focused) focusedWindow = w;
            else if (focusedWindow && focusedWindow.id === w.id) focusedWindow = null;
            rev++;
        } else if (ev.WindowClosed) {
            const id = ev.WindowClosed.id;
            delete windows[id];
            if (focusedWindow && focusedWindow.id === id) focusedWindow = null;
            rev++;
        } else if (ev.WindowLayoutsChanged) {
            for (const ch of ev.WindowLayoutsChanged.changes) {
                const w = windows[ch[0]];
                if (w) w.layout = ch[1];
            }
            layoutRev++;
        } else if (ev.WindowFocusChanged) {
            const id = ev.WindowFocusChanged.id;
            focusedWindow = (id !== null && id !== undefined) ? (windows[id] || null) : null;
        }
    }

    Process {
        id: stream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try { root.handle(JSON.parse(line)); } catch (e) {}
            }
        }
        onExited: restart.start()
    }

    // Si niri se reinicia (o aún no está listo), reconectar
    Timer {
        id: restart
        interval: 2000
        onTriggered: stream.running = true
    }
}
