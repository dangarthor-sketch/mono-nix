pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Uso de CPU, RAM y disco cada 2 s (/proc y df), con historial para las
// gráficas de los desplegables de la barra. La lista de procesos y de
// discos solo se pide mientras hay un desplegable abierto (`detail`).
Singleton {
    id: root

    property real cpu: 0         // %
    property real memUsed: 0     // GiB
    property real memTotal: 0    // GiB
    property real memCache: 0    // GiB (caché y búferes: se libera si hace falta)
    property real swapUsed: 0    // GiB
    property real swapTotal: 0   // GiB
    property real disk: 0        // % usado de /
    property var cores: []       // % por núcleo
    property real temp: -1       // °C del procesador (-1 = sin sensor)
    property real freq: 0        // MHz (media de los núcleos)
    property var load: [0, 0, 0] // carga media 1/5/15 min
    property real readRate: 0    // bytes/s del disco de /
    property real writeRate: 0
    property string uptime: ""

    // Historial (últimos 60 valores = 2 min)
    readonly property int histLen: 60
    property var cpuHist: []
    property var memHist: []
    property var readHist: []
    property var writeHist: []

    // Detalle (solo con el desplegable de CPU, RAM o disco abierto)
    readonly property bool detail: ["cpu", "ram", "disk"].indexOf(Ui.popup) >= 0
    property var topCpu: []      // [{ name, cpu }] (% del total, sumando procesos del mismo programa)
    property var topMem: []      // [{ name, mem }] (GiB, sumando procesos del mismo programa)
    property var disks: []       // [{ mount, dev, used, size, pct }]

    property var lastCpu: []     // [[idle, total], ...] por línea "cpu"
    property real lastRead: -1
    property real lastWrite: -1
    property real lastTime: 0

    // 1536 → "1,5 KB" (bytes; con decimal solo si es pequeño)
    function fmt(b) {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1024 && i < u.length - 1) { b /= 1024; i++; }
        return (b < 10 && i > 0 ? b.toFixed(1) : Math.round(b)) + " " + u[i];
    }

    function push(arr, v) {
        const a = arr.slice(-(histLen - 1));
        a.push(v);
        return a;
    }

    function parse(text) {
        const lines = text.trim().split("\n");
        const now = Date.now();
        const cpuNow = [];
        const coreList = [];
        let memT = 0, memA = 0, memC = 0, swT = 0, swF = 0, rd = -1, wr = -1, temps = [], mhz = [];
        for (const l of lines) {
            if (l.startsWith("cpu")) {
                const f = l.trim().split(/\s+/);
                const v = f.slice(1).map(Number);
                const idle = v[3] + (v[4] || 0);
                const total = v.reduce((a, b) => a + b, 0);
                const i = cpuNow.length;
                cpuNow.push([idle, total]);
                const p = lastCpu[i];
                const pct = p && total > p[1] ? 100 * (1 - (idle - p[0]) / (total - p[1])) : 0;
                if (f[0] === "cpu") cpu = pct; else coreList.push(pct);
                continue;
            }
            let m = l.match(/^(\w+):\s+(\d+)/);
            if (m) {
                const n = Number(m[2]);
                if (m[1] === "MemTotal") memT = n;
                else if (m[1] === "MemAvailable") memA = n;
                else if (m[1] === "Cached" || m[1] === "Buffers" || m[1] === "SReclaimable") memC += n;
                else if (m[1] === "SwapTotal") swT = n;
                else if (m[1] === "SwapFree") swF = n;
                continue;
            }
            m = l.match(/\s(\d+)%\s+\/$/);
            if (m) { disk = Number(m[1]); continue; }
            m = l.match(/^io (\d+) (\d+)/);
            if (m) { rd = Number(m[1]) * 512; wr = Number(m[2]) * 512; continue; }
            m = l.match(/^temp (\S+) (\d+)/);
            if (m) { temps.push({ type: m[1], v: Number(m[2]) / 1000 }); continue; }
            m = l.match(/^mhz ([\d.]+)/);
            if (m) { mhz.push(Number(m[1])); continue; }
            m = l.match(/^load ([\d.]+) ([\d.]+) ([\d.]+)/);
            if (m) { load = [Number(m[1]), Number(m[2]), Number(m[3])]; continue; }
            m = l.match(/^up ([\d.]+)/);
            if (m) {
                const s = Number(m[1]), d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), mi = Math.floor(s % 3600 / 60);
                uptime = (d > 0 ? d + " d " : "") + (d > 0 || h > 0 ? h + " h " : "") + mi + " min";
            }
        }
        lastCpu = cpuNow;
        cores = coreList;

        memTotal = memT / 1048576;
        memUsed = (memT - memA) / 1048576;
        memCache = memC / 1048576;
        swapTotal = swT / 1048576;
        swapUsed = (swT - swF) / 1048576;

        // Temperatura: la del paquete del procesador si existe; si no, la más alta
        const pkg = temps.find(t => /x86_pkg_temp|k10temp|coretemp|cpu/i.test(t.type));
        temp = pkg ? pkg.v : temps.length ? Math.max(...temps.map(t => t.v)) : -1;
        freq = mhz.length ? mhz.reduce((a, b) => a + b, 0) / mhz.length : 0;

        const dt = lastTime > 0 ? (now - lastTime) / 1000 : 0;
        if (rd >= 0 && lastRead >= 0 && dt > 0) {
            readRate = Math.max(0, (rd - lastRead) / dt);
            writeRate = Math.max(0, (wr - lastWrite) / dt);
        }
        lastRead = rd; lastWrite = wr; lastTime = now;

        cpuHist = push(cpuHist, cpu);
        memHist = push(memHist, memTotal > 0 ? 100 * memUsed / memTotal : 0);
        readHist = push(readHist, readRate);
        writeHist = push(writeHist, writeRate);
    }

    // Disco de / (sin número de partición) para leer su actividad en /proc/diskstats
    property string rootDisk: ""
    Process {
        running: true
        command: ["sh", "-c", "d=$(findmnt -no SOURCE / | sed 's|/dev/||;s|\\[.*||'); p=$(lsblk -no PKNAME \"/dev/$d\" 2>/dev/null | head -1); echo \"${p:-$d}\""]
        stdout: StdioCollector { onStreamFinished: root.rootDisk = text.trim() }
    }

    Process {
        id: proc
        command: ["sh", "-c", `
            grep '^cpu' /proc/stat
            grep -E '^(MemTotal|MemAvailable|Cached|Buffers|SReclaimable|SwapTotal|SwapFree):' /proc/meminfo
            df -P / | tail -n1
            [ -n "$1" ] && awk -v D="$1" '$3 == D { print "io", $6, $10 }' /proc/diskstats
            for z in /sys/class/thermal/thermal_zone*; do [ -r "$z/temp" ] && echo "temp $(cat "$z/type") $(cat "$z/temp")"; done 2>/dev/null
            for h in /sys/class/hwmon/hwmon*; do
                case "$(cat "$h/name" 2>/dev/null)" in k10temp|coretemp|zenpower) echo "temp $(cat "$h/name") $(cat "$h/temp1_input")" ;; esac
            done 2>/dev/null
            awk '/^cpu MHz/ { print "mhz", $4 }' /proc/cpuinfo
            echo "load $(cut -d' ' -f1-3 /proc/loadavg)"
            echo "up $(cut -d' ' -f1 /proc/uptime)"`, "sh", root.rootDisk]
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

    // ── Detalle: procesos que más gastan y discos montados ──
    // ".brave-wrapped" → "brave" (los envoltorios de Nix)
    function cleanName(n) { return n.replace(/^\./, "").replace(/-wrap\w*$/, "") || n; }

    function parseDetail(text) {
        const cpuBy = {}, memBy = {}, d = [];
        let section = "";
        for (const l of text.split("\n")) {
            if (l === "#cpu" || l === "#mem" || l === "#df") { section = l; continue; }
            const f = l.trim().split(/\s+/);
            if (section === "#cpu" && f.length >= 2) {
                // %CPU nombre (100 % = un núcleo entero)
                const n = cleanName(f.slice(1).join(" "));
                const e = cpuBy[n] || (cpuBy[n] = { name: n, cpu: 0 });
                e.cpu += Number(f[0]);
            } else if (section === "#mem" && f.length >= 2) {
                const n = cleanName(f.slice(1).join(" "));
                const e = memBy[n] || (memBy[n] = { name: n, mem: 0, count: 0 });
                e.mem += Number(f[0]) / 1048576; e.count++;
            } else if (section === "#df" && f.length >= 6) {
                d.push({ dev: f[0], size: Number(f[1]) * 1024, used: Number(f[2]) * 1024,
                         pct: Number(f[4].replace("%", "")), mount: f.slice(5).join(" ") });
            }
        }
        const ncores = Math.max(1, cores.length);
        topCpu = Object.values(cpuBy).map(e => ({ name: e.name, cpu: e.cpu / ncores }))
                    .sort((a, b) => b.cpu - a.cpu).slice(0, 6);
        topMem = Object.values(memBy).sort((a, b) => b.mem - a.mem).slice(0, 6);
        disks = d;
    }

    Process {
        id: detailProc
        // top da el % de CPU de ahora (ps daría la media desde que arrancó el proceso)
        command: ["sh", "-c", `
            echo '#cpu'
            LC_ALL=C top -b -c -n 2 -d 1 -w 512 | awk '/^ *PID/ { n++; next }
                n == 2 && $9 + 0 > 0.1 { c = $12; sub(/.*\\//, "", c); if (c != "top") print $9, c }'
            echo '#mem'
            ps -eo rss=,args= --sort=-rss | head -60 | awk '{ c = $2; if (c !~ /^\\[/) sub(/.*\\//, "", c); print $1, c }'
            echo '#df'
            df -P -x tmpfs -x devtmpfs -x efivarfs -x overlay -x squashfs -x ramfs 2>/dev/null | tail -n +2 \\
                | awk '$1 ~ /^\\/dev\\// && !seen[$1]++'`]
        stdout: StdioCollector { onStreamFinished: root.parseDetail(text) }
    }

    Timer {
        interval: 3000
        running: root.detail
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!detailProc.running) detailProc.running = true
    }
}
