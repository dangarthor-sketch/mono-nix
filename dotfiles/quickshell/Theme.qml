pragma Singleton
import QtQuick
import Quickshell

// Paleta Mono Nix (negro/blanco + color de acento, azul Nix por defecto).
// El acento, el tamaño del texto y el del dock se eligen en Ajustes → Apariencia.
Singleton {
    readonly property color bg: "#0a0a0a"
    readonly property color bgBar: "#d90a0a0a"
    // Fondo del dock flotante (casi opaco: no lleva desenfoque, ver Dock.qml)
    readonly property color dockBg: "#e6101010"
    readonly property color surface: "#1e1e1e"
    readonly property color line: "#14ffffff"
    readonly property color fg: "#ebebeb"
    readonly property color dim: "#8c8c8c"
    readonly property color faint: "#4a4a4a"

    // Colores de acento: [claro, oscuro]
    readonly property var accents: ({
        nix:    { name: "Azul Nix", light: "#7ebae4", dark: "#5277c3" },
        teal:   { name: "Turquesa", light: "#6fd6c8", dark: "#2f9c8f" },
        green:  { name: "Verde",    light: "#9bd16a", dark: "#5f9a34" },
        yellow: { name: "Amarillo", light: "#f2d16b", dark: "#b8932a" },
        orange: { name: "Naranja",  light: "#f5a35c", dark: "#c46a24" },
        red:    { name: "Rojo",     light: "#f07178", dark: "#b83a42" },
        pink:   { name: "Rosa",     light: "#f29ac4", dark: "#bf5a8c" },
        purple: { name: "Morado",   light: "#b79cf2", dark: "#7a5cc4" },
        mono:   { name: "Blanco",   light: "#ebebeb", dark: "#8c8c8c" }
    })
    readonly property var accent: accents[Settings.s.accent] || accents.nix
    readonly property color nix: accent.light
    readonly property color nixDark: accent.dark
    // Acento translúcido: resaltado, su borde y brillo
    readonly property color accentSoft: Qt.rgba(nix.r, nix.g, nix.b, 0.10)
    readonly property color accentLine: Qt.rgba(nix.r, nix.g, nix.b, 0.33)
    readonly property color accentGlow: Qt.rgba(nix.r, nix.g, nix.b, 0.60)
    readonly property color red: "#ff3b30"
    readonly property color green: "#9bd16a"

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: Math.round(10 * Math.max(0.8, Math.min(1.5, Settings.s.textScale || 1)))
    // Barra de arriba: fina, cuadrada y pegada a los bordes (crece con el texto)
    readonly property int barHeight: Math.max(26, fontSize * 2 + 6)
    readonly property int barMargin: 0
    readonly property int barSide: 0
    readonly property int dockSize: Math.max(40, Math.min(80, Settings.s.dockSize || 56))
    readonly property int dockMargin: 8
}
