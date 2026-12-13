pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Uso de CPU, RAM (/proc) y disco (df /) cada 2 s
Singleton {
    id: root

    property real cpu: 0         // %
    property real memUsed: 0     // GiB
    property real memTotal: 0    // GiB
    property real disk: 0        // % usado de /

    property real lastIdle: 0
    property real lastTotal: 0

    function parse(text) {
        const lines = text.trim().split("\n");
        const f = lines[0].trim().split(/\s+/).slice(1).map(Number);
        const idle = f[3] + (f[4] || 0);
        const total = f.reduce((a, b) => a + b, 0);
        if (lastTotal > 0 && total > lastTotal)
            cpu = 100 * (1 - (idle - lastIdle) / (total - lastTotal));
        lastIdle = idle;
        lastTotal = total;

        let memT = 0, memA = 0;
        for (const l of lines) {
            const d = l.match(/\s(\d+)%\s+\/$/);
            if (d) disk = Number(d[1]);
            const m = l.match(/^(\w+):\s+(\d+)/);
            if (!m) continue;
            if (m[1] === "MemTotal") memT = Number(m[2]);
            if (m[1] === "MemAvailable") memA = Number(m[2]);
        }
        memTotal = memT / 1048576;
        memUsed = (memT - memA) / 1048576;
    }

    Process {
        id: proc
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; df -P / | tail -n1"]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: root.parse(collector.text)
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
