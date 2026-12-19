// Barra que se aparta: si en el escritorio actual hay una ventana visible que
// ocupa todo el alto de la pantalla (maximizada, en mosaico a media pantalla,
// a pantalla completa o estirada a mano), la barra de abajo pasa a ocultarse
// sola (aparece al llevar el ratón al borde); si no, se queda fija.
// Cambia el modo con el scripting de plasmashell (evaluateScript por D-Bus).
//
// Se compara con MaximizeArea, que ya descuenta la barra cuando está fija: una
// ventana maximizada mide eso de alto, al ocultarse la barra crece hasta el
// borde y sigue contando, así que no hay vaivén.

const TOLERANCE = 4;   // píxeles de margen (bordes, redondeos)
let hidden = null;     // último estado aplicado

function onCurrentDesktop(w) {
    return w.onAllDesktops || w.desktops.indexOf(workspace.currentDesktop) !== -1;
}

function onCurrentActivity(w) {
    return w.activities.length === 0 || w.activities.indexOf(workspace.currentActivity) !== -1;
}

function spansFullHeight(w) {
    if (!w.normalWindow || w.minimized || w.hidden) return false;
    if (!onCurrentDesktop(w) || !onCurrentActivity(w)) return false;
    if (w.fullScreen) return true;
    const area = workspace.clientArea(KWin.MaximizeArea, w);
    return w.frameGeometry.height >= area.height - TOLERANCE;
}

function apply(hide) {
    if (hide === hidden) return;
    hidden = hide;
    const mode = hide ? "autohide" : "none";
    callDBus("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript",
        "panels().forEach(function (p) { if (p.location === 'bottom') p.hiding = '" + mode + "'; });");
}

function update() {
    apply(workspace.windowList().some(spansFullHeight));
}

function watch(w) {
    w.frameGeometryChanged.connect(update);
    w.minimizedChanged.connect(update);
    w.fullScreenChanged.connect(update);
    w.desktopsChanged.connect(update);
    w.activitiesChanged.connect(update);
    if (w.hiddenChanged) w.hiddenChanged.connect(update);
}

workspace.windowList().forEach(watch);
workspace.windowAdded.connect(function (w) { watch(w); update(); });
workspace.windowRemoved.connect(update);
workspace.currentDesktopChanged.connect(update);
workspace.currentActivityChanged.connect(update);
workspace.screensChanged.connect(update);
update();
