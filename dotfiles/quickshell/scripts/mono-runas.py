"""Abre un programa con la cuenta de otro usuario dentro de tu sesión.

    python3 mono-runas.py DUEÑO "ORDEN"      (la contraseña del dueño, por stdin)

Lo usa mono-share.sh run (programas compartidos del lanzador). Pasos:
  1. Da permiso al dueño (setfacl) sobre tu pantalla (socket de Wayland) y tu
     sonido (PipeWire/Pulse), que viven en /run/user/<tú>.
  2. Ejecuta `su -l DUEÑO` en un pseudo-terminal y escribe la contraseña
     cuando la pide (su no la acepta por una tubería).
  3. Si es correcta, su imprime MONO_AUTH_OK y lanza la orden con un bus de
     D-Bus propio. Este script responde "OK" y se queda en segundo plano hasta
     que el programa se cierra; entonces retira los permisos del paso 1 (si no
     queda otro programa de ese dueño abierto).
Salida: "OK" o "ERROR <motivo>".
"""
import os
import pty
import pwd
import select
import shlex
import subprocess
import sys
import time

owner, cmd = sys.argv[1], sys.argv[2]
password = sys.stdin.readline().rstrip("\n")

try:
    pwd.getpwnam(owner)
except KeyError:
    print("ERROR no existe el usuario " + owner, flush=True)
    sys.exit(1)

rt = os.environ.get("XDG_RUNTIME_DIR") or "/run/user/%d" % os.getuid()
wl = os.environ.get("WAYLAND_DISPLAY", "wayland-0")
wl_path = wl if wl.startswith("/") else os.path.join(rt, wl)
grants = [
    ("x", rt),
    ("rw", wl_path),
    ("rw", os.path.join(rt, "pipewire-0")),
    ("x", os.path.join(rt, "pulse")),
    ("rw", os.path.join(rt, "pulse", "native")),
]
lockdir = os.path.join(rt, "mono-runas")


def setfacl(args):
    subprocess.run(["setfacl"] + args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def grant():
    for perm, path in grants:
        if os.path.exists(path):
            setfacl(["-m", "u:%s:%s" % (owner, perm), path])


def others_running():
    try:
        names = os.listdir(lockdir)
    except OSError:
        return False
    for n in names:
        o, _, pid = n.rpartition(".")
        if o == owner and pid.isdigit() and int(pid) != os.getpid() and os.path.exists("/proc/" + pid):
            return True
    return False


def revoke():
    if others_running():
        return
    for _, path in grants:
        if os.path.exists(path):
            setfacl(["-x", "u:" + owner, path])


env = {
    "WAYLAND_DISPLAY": wl_path,
    "XDG_SESSION_TYPE": "wayland",
    "PIPEWIRE_REMOTE": os.path.join(rt, "pipewire-0"),
    "PULSE_SERVER": "unix:" + os.path.join(rt, "pulse", "native"),
}
for k in ("DISPLAY", "XDG_CURRENT_DESKTOP", "XDG_SESSION_DESKTOP", "LANG", "LC_ALL",
          "QT_QPA_PLATFORM", "NIXOS_OZONE_WL", "ELECTRON_OZONE_PLATFORM_HINT"):
    if os.environ.get(k):
        env[k] = os.environ[k]
exports = " ".join("export %s=%s;" % (k, shlex.quote(v)) for k, v in env.items())

# Lo que ejecuta su como el dueño (shell de login: su PATH con sus programas).
# Si el dueño no tiene sesión abierta no existe /run/user/<dueño>: carpeta temporal.
inner = (
    "echo MONO_AUTH_OK; "
    'rt="/run/user/$(id -u)"; { [ -d "$rt" ] && [ -O "$rt" ]; } || rt=$(mktemp -d); '
    'export XDG_RUNTIME_DIR="$rt"; ' + exports + " "
    "cd; exec dbus-run-session -- sh -c " + shlex.quote(cmd) + " </dev/null >/dev/null 2>&1"
)
su = "/run/wrappers/bin/su" if os.path.exists("/run/wrappers/bin/su") else "su"

grant()
pid, fd = pty.fork()
if pid == 0:
    os.environ["LC_ALL"] = "C"   # mensajes de su en inglés, más fáciles de reconocer
    os.execv(su, [su, "-l", owner, "-s", "/bin/sh", "-c", inner])

out = b""
sent = False
ok = False
deadline = time.time() + 20
while time.time() < deadline:
    r, _, _ = select.select([fd], [], [], 0.5)
    if not r:
        continue
    try:
        data = os.read(fd, 1024)
    except OSError:
        break
    if not data:
        break
    out += data
    if not sent and b":" in out:          # "Password:"
        time.sleep(0.1)
        os.write(fd, password.encode() + b"\n")
        sent = True
        out = b""
    elif sent and b"MONO_AUTH_OK" in out:
        ok = True
        break

if not ok:
    try:
        os.kill(pid, 9)
    except OSError:
        pass
    try:
        os.waitpid(pid, 0)
    except OSError:
        pass
    revoke()
    msg = out.decode(errors="replace")
    print("ERROR " + ("contraseña incorrecta" if "fail" in msg.lower() or sent else "no se pudo abrir"), flush=True)
    sys.exit(1)

# Bien: avisar y seguir en segundo plano hasta que se cierre el programa
print("OK", flush=True)
if os.fork() > 0:
    os._exit(0)
os.setsid()
devnull = os.open(os.devnull, os.O_RDWR)
for n in (0, 1, 2):
    os.dup2(devnull, n)
os.makedirs(lockdir, exist_ok=True)
lock = os.path.join(lockdir, "%s.%d" % (owner, os.getpid()))
open(lock, "w").close()
try:
    while os.path.exists("/proc/%d" % pid):
        r, _, _ = select.select([fd], [], [], 5)
        if r:
            try:
                if not os.read(fd, 4096):
                    break
            except OSError:
                break
    while os.path.exists("/proc/%d" % pid) and open("/proc/%d/stat" % pid).read().split()[2] != "Z":
        time.sleep(5)
finally:
    try:
        os.unlink(lock)
    except OSError:
        pass
    revoke()
