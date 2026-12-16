pragma Singleton
import QtQuick
import Quickshell

// Paleta Mono Nix (negro/blanco + azul Nix)
Singleton {
    readonly property color bg: "#0a0a0a"
    readonly property color bgBar: "#d90a0a0a"
    // Fondo del dock flotante (translúcido)
    readonly property color dockBg: "#990a0a0a"
    readonly property color surface: "#1e1e1e"
    readonly property color line: "#14ffffff"
    readonly property color fg: "#ebebeb"
    readonly property color dim: "#8c8c8c"
    readonly property color faint: "#4a4a4a"
    readonly property color nix: "#7ebae4"
    readonly property color nixDark: "#5277c3"
    readonly property color red: "#ff3b30"
    readonly property color green: "#9bd16a"

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 10
    // Barra de arriba: fina, cuadrada y pegada a los bordes
    readonly property int barHeight: 26
    readonly property int barMargin: 0
    readonly property int barSide: 0
    readonly property int dockSize: 56
    readonly property int dockMargin: 8
}
