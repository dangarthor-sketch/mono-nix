"use strict";

var fx = {
    openMs: 300,
    closeMs: 320,

    loadConfig: function () {
        fx.openMs = animationTime(300);
        fx.closeMs = animationTime(320);
    },

    eligible: function (w) {
        if (w.deleted && w.skipsCloseAnimation) return false;
        if (w.popupWindow || w.outline || w.desktopWindow || w.dock) return false;
        if (w.windowClass === "spectacle spectacle") return false;
        if (w.windowClass === "ksmserver ksmserver" || w.windowClass === "ksplashqml ksplashqml") return false;
        return w.normalWindow || w.dialog;
    },

    forceRoles: function (w) {
        w.setData(Effect.WindowForceBlurRole, true);
        w.setData(Effect.WindowForceBackgroundContrastRole, true);
    },

    clearRoles: function (w) {
        w.setData(Effect.WindowForceBlurRole, null);
        w.setData(Effect.WindowForceBackgroundContrastRole, null);
    },

    onAdded: function (w) {
        if (effects.hasActiveFullScreenEffect) return;
        if (!fx.eligible(w) || !w.visible) return;
        if (effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
        fx.forceRoles(w);
        w.mnIn = animate({
            window: w,
            duration: fx.openMs,
            animations: [
                { type: Effect.Scale, from: 0.86, curve: QEasingCurve.OutBack },
                { type: Effect.Translation, from: { value1: 0, value2: 36 }, curve: QEasingCurve.OutCubic },
                { type: Effect.Opacity, from: 0.0, curve: QEasingCurve.OutQuad }
            ]
        });
    },

    onClosed: function (w) {
        if (effects.hasActiveFullScreenEffect) return;
        if (!fx.eligible(w) || !w.visible) return;
        if (effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
        if (w.mnIn) { cancel(w.mnIn); delete w.mnIn; }
        fx.forceRoles(w);
        w.mnOut = animate({
            window: w,
            duration: fx.closeMs,
            animations: [
                { type: Effect.Scale, to: 0.72, curve: QEasingCurve.InBack },
                { type: Effect.Translation, to: { value1: 0, value2: 70 }, curve: QEasingCurve.InCubic },
                { type: Effect.Opacity, to: 0.0, curve: QEasingCurve.InQuad }
            ]
        });
    },

    onDataChanged: function (w, role) {
        if (role === Effect.WindowAddedGrabRole && w.mnIn && effect.isGrabbed(w, role)) {
            cancel(w.mnIn); delete w.mnIn; fx.clearRoles(w);
        } else if (role === Effect.WindowClosedGrabRole && w.mnOut && effect.isGrabbed(w, role)) {
            cancel(w.mnOut); delete w.mnOut; fx.clearRoles(w);
        }
    },

    init: function () {
        fx.loadConfig();
        effect.configChanged.connect(fx.loadConfig);
        effect.animationEnded.connect(fx.clearRoles);
        effects.windowAdded.connect(fx.onAdded);
        effects.windowClosed.connect(fx.onClosed);
        effects.windowDataChanged.connect(fx.onDataChanged);
    }
};

fx.init();
