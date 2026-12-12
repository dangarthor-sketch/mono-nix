// Mono Nix · Quickshell
import QtQuick
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Component {
            Bar {}
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Dock {}
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            QuickPanel {}
        }
    }

    Launcher {}
}
