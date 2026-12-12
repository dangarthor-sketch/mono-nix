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
