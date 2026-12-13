pragma Singleton
import QtQuick
import Quickshell

// Traducciones de la interfaz. Los textos se escriben en español en el código
// y Tr.t("…") devuelve la versión en inglés cuando toca.
//
// Idioma: el elegido en Ajustes → Sistema, o "auto" (español si el idioma del
// sistema empieza por "es", inglés en cualquier otro caso).
// Para añadir un idioma: otro diccionario como `en` y un caso más en `lang`.
Singleton {
    id: root

    readonly property string systemLang: {
        const l = Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || "";
        return l.toLowerCase().startsWith("es") ? "es" : "en";
    }
    readonly property string lang: {
        const p = Settings.s.uiLang;
        return p === "es" || p === "en" ? p : systemLang;
    }

    // Traduce `s` (texto en español). Admite %1, %2… con .arg() después.
    function t(s) {
        if (lang === "es") return s;
        const r = en[s];
        return r !== undefined ? r : s;
    }

    readonly property var en: ({
        // Dock y lanzador
        "Aplicaciones": "Applications",
        "Ajustes": "Settings",
        "Volver": "Back",
        "Buscar…": "Search…",
        "Favoritos": "Favorites",
        "Todas": "All",
        "Gráficos": "Graphics",
        "Oficina": "Office",
        "Desarrollo": "Development",
        "Juegos": "Games",
        "Educación": "Education",
        "Utilidades": "Utilities",
        "Sistema": "System",
        "Otras": "Other",
        "Resultados": "Results",
        "Sin resultados": "No results",
        "Nada por aquí": "Nothing here",
        "Salvapantallas": "Screensaver",
        "Cerrar sesión": "Log out",
        "Suspender": "Suspend",
        "Reiniciar": "Restart",
        "Apagar": "Shut down",

        // Menús de la barra
        "Sonido": "Sound",
        "Salida": "Output",
        "Entrada": "Input",
        "Micrófono": "Microphone",
        "Dispositivo de salida": "Output device",
        "Mezclador avanzado (pavucontrol)": "Advanced mixer (pavucontrol)",
        "Altavoces": "Speakers",
        "Auriculares / micrófono (jack)": "Headphones / mic (jack)",
        "Micrófono interno": "Internal microphone",
        "No hay adaptador wifi": "No Wi-Fi adapter",
        "Wi-Fi desactivado": "Wi-Fi is off",
        "Conectado": "Connected",
        "Contraseña (Intro para conectar)": "Password (Enter to connect)",
        "Más ajustes de red": "More network settings",
        "Bluetooth desactivado": "Bluetooth is off",
        "No hay adaptador bluetooth": "No Bluetooth adapter",
        "Sin dispositivos. Pulsa «Buscar».": "No devices. Press “Scan”.",
        "Nuevo": "New",
        "Buscando…": "Scanning…",
        "Buscar": "Scan",
        "Más ajustes": "More settings",

        // Ajustes: secciones
        "Pantalla": "Display",
        "Apariencia": "Appearance",
        "Ratón y teclado": "Mouse & keyboard",
        "Energía": "Power",

        // Ajustes: Wi-Fi y Bluetooth
        "Elige una red para conectarte": "Pick a network to connect",
        "Desactivado": "Off",
        "Guardada": "Saved",
        "Abierta": "Open",
        "Buscando redes…": "Looking for networks…",
        "Pulsa un dispositivo para conectarlo o emparejarlo": "Click a device to connect or pair it",
        "Emparejado": "Paired",
        "Buscando dispositivos…": "Looking for devices…",

        // Ajustes: Sonido y Pantalla
        "Volumen": "Volume",
        "Silenciado": "Muted",
        "Brillo": "Brightness",
        "%1×%2 a %3 Hz": "%1×%2 at %3 Hz",
        "Tamaño de textos y ventanas": "Text and window size",
        "Apagar la pantalla si no se usa": "Turn the screen off when idle",
        "Nunca": "Never",

        // Ajustes: Apariencia
        "Fondo de pantalla": "Wallpaper",
        "Para añadir más fondos, copia imágenes en ~/Imágenes/Fondos.": "To add more wallpapers, copy images to ~/Imágenes/Fondos.",
        "Ventanas": "Windows",
        "Separación entre ventanas": "Gap between windows",
        "Esquinas redondeadas": "Rounded corners",
        "Transparencia de las ventanas sin foco": "Transparency of unfocused windows",
        "Sombras": "Shadows",
        "Animaciones": "Animations",
        "Desactívalas si el equipo va lento": "Turn them off if the computer feels slow",

        // Ajustes: Ratón y teclado
        "Velocidad del puntero": "Pointer speed",
        "Rápida": "Fast",
        "Lenta": "Slow",
        "Normal": "Normal",
        "Tocar para hacer clic": "Tap to click",
        "Desplazamiento natural": "Natural scrolling",
        "El contenido sigue a los dedos, como en el móvil": "Content follows your fingers, like on a phone",
        "Desactivar mientras escribes": "Disable while typing",
        "Ratón": "Mouse",
        "Teclado": "Keyboard",
        "Distribución": "Layout",
        "Español (catalán)": "Spanish (Catalan)",
        "Español": "Spanish",
        "Inglés (EE. UU.)": "English (US)",
        "Inglés internacional": "English (international)",
        "Francés": "French",
        "Alemán": "German",
        "Portugués": "Portuguese",
        "Bloq Num activado al iniciar": "Num Lock on at startup",

        // Ajustes: Energía
        "Cargando · llena en %1": "Charging · full in %1",
        "Cargando": "Charging",
        "Cargada": "Charged",
        "Quedan %1": "%1 left",
        "Con batería": "On battery",
        "Modo de energía": "Power mode",
        "Ahorro": "Power saver",
        "Equilibrado": "Balanced",
        "Rendimiento": "Performance",
        "Ahorro alarga la batería; Rendimiento da más potencia y gasta más.": "Power saver makes the battery last longer; Performance gives more power and uses more.",

        // Ajustes: Sistema
        "Equipo": "Computer",
        "Escritorio": "Desktop",
        "Procesador": "Processor",
        "Memoria": "Memory",
        "Disco": "Disk",
        "%1 de %2 usados": "%1 of %2 used",
        "Núcleo": "Kernel",
        "Idioma de la interfaz": "Interface language",
        "Automático": "Automatic",
        "Más opciones": "More options",
        "Ajustes avanzados de KDE": "Advanced KDE settings",
        "Restablecer estos ajustes": "Reset these settings",
        "Restablecer vuelve a los valores del repo (fuentes, impresoras y demás siguen en los ajustes de KDE).": "Reset goes back to the repo's defaults (fonts, printers and the rest are in the KDE settings).",
        "No se aplicó (niri no acepta el cambio): %1": "Not applied (niri rejected the change): %1"
    })
}
