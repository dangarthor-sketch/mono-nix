pragma Singleton
import QtQuick
import Quickshell

// Paleta Mono Nix (negro/blanco + azul Nix)
Singleton {
    readonly property color bg: "#0a0a0a"
    readonly property color bgBar: "#d90a0a0a"
    readonly property color surface: "#1e1e1e"
    readonly property color line: "#14ffffff"
    // Cristal (barra y dock cuando el fondo es claro): transparente y con desenfoque detrás
    readonly property color bgGlass: "#590a0a0a"
    readonly property color surfaceGlass: "#1affffff"
    readonly property color lineGlass: "#38ffffff"
    readonly property color fg: "#ebebeb"
    readonly property color dim: "#8c8c8c"
    readonly property color faint: "#4a4a4a"
    readonly property color nix: "#7ebae4"
    readonly property color nixDark: "#5277c3"
    readonly property color red: "#ff3b30"
    readonly property color green: "#9bd16a"

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 10
    readonly property int barHeight: 32
    // Barra flotante: separación del borde superior y de los lados
    readonly property int barMargin: 6
    readonly property int barSide: 10
    readonly property int dockSize: 56
    readonly property int dockMargin: 8
}
