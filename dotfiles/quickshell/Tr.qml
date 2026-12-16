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
        "Bloquear": "Lock",
        "%1: pulsa otra vez": "%1: click again",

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
        "Pasado ese tiempo sale el salvapantallas; 5 minutos después se bloquea (pide tu contraseña) y a los 10 se apaga la pantalla. Al suspender o cerrar la tapa se bloquea siempre, también con «Nunca».": "After that time the screensaver starts; 5 minutes later the screen locks (asks for your password) and at 10 it turns off. It always locks on suspend or lid close, even with “Never”.",
        "Nunca": "Never",

        // Ajustes: Apariencia
        "Fondo de pantalla": "Wallpaper",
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
        "No se aplicó (niri no acepta el cambio): %1": "Not applied (niri rejected the change): %1",

        // Programas, almacenamiento y desplegables de CPU/RAM/disco
        "%1 de %2": "%1 of %2",
        "%1 libres de %2": "%1 free of %2",
        "%1 núcleos": "%1 cores",
        "%1 programas": "%1 programs",
        "Abrir": "Open",
        "Actividad de %1": "%1 activity",
        "Almacenamiento": "Storage",
        "Aparece en varias listas de la configuración: quítalo a mano": "It's in several lists of the configuration: remove it by hand",
        "Aplicar cambios": "Apply changes",
        "Arranque": "Boot",
        "Arranque (/boot)": "Boot (/boot)",
        "Azul: lectura · Blanco: escritura": "Blue: read · White: write",
        "Buscar programa…": "Search programs…",
        "Caché (se libera sola si hace falta)": "Cache (freed automatically when needed)",
        "Calculando tamaños… la primera vez tarda unos segundos.": "Calculating sizes… the first time takes a few seconds.",
        "Calculando…": "Calculating…",
        "Comparte casi todo con otros programas: quitarlo libera poco.": "It shares almost everything with other programs: removing it frees little.",
        "Deshacer el último": "Undo the last one",
        "Disco del sistema": "System disk",
        "En tu configuración: %1, línea %2": "In your configuration: %1, line %2",
        "En uso por los programas": "Used by programs",
        "Encendido desde hace %1": "Up for %1",
        "Es parte del escritorio Mono Nix (niri, barra, ajustes…)": "Part of the Mono Nix desktop (niri, bar, settings…)",
        "Instalado con Flatpak": "Installed with Flatpak",
        "Instalado con nix profile": "Installed with nix profile",
        "Intercambio (swap)": "Swap",
        "Liberar espacio": "Free up space",
        "Limpiar": "Clean up",
        "Limpiar borra las versiones de hace más de 7 días (pide la contraseña). La actual y las recientes se quedan.": "Clean up deletes versions older than 7 days (asks for your password). The current and recent ones stay.",
        "Lo que más memoria usa": "Using the most memory",
        "Lo que más procesador usa": "Using the most CPU",
        "Midiendo carpetas…": "Measuring folders…",
        "Midiendo…": "Measuring…",
        "Monitor del sistema (btop)": "System monitor (btop)",
        "Nix guarda %1 en total; el sistema actual usa %2. Hay %3 versiones para volver atrás en el arranque.": "Nix stores %1 in total; the current system uses %2. There are %3 versions to roll back to at boot.",
        "Ocupa %1": "Takes %1",
        "Papelera": "Trash",
        "Paquete: %1 · Ocupa %2 · Al quitarlo liberarías unos %3": "Package: %1 · Takes %2 · Removing it would free about %3",
        "Para quitar: %1": "To remove: %1",
        "Por nombre": "By name",
        "Por tamaño": "By size",
        "Programas": "Programs",
        "Pulsa una carpeta para ver qué hay dentro; un archivo, para verlo en Dolphin (allí puedes borrarlo).": "Click a folder to see what's inside; a file, to show it in Dolphin (you can delete it there).",
        "Quitar": "Remove",
        "Qué ocupa espacio en tu carpeta": "What's taking space in your folder",
        "Se abrirá una terminal que te pedirá la contraseña. Tarda un poco.": "A terminal will open and ask for your password. It takes a while.",
        "Sistema y archivos": "System and files",
        "Todo": "All",
        "Todo lo instalado en este equipo y cuánto espacio liberarías al quitarlo. Lo que está en tu configuración se quita del archivo .nix y se aplica al pulsar «Aplicar cambios».": "Everything installed on this computer and how much space removing it would free. Programs from your configuration are removed from the .nix file and applied when you press “Apply changes”.",
        "Vaciar": "Empty",
        "Vacía": "Empty",
        "Versiones antiguas del sistema": "Old system versions",
        "Viene con el sistema (NixOS o KDE Plasma)": "Comes with the system (NixOS or KDE Plasma)",
        "carga %1": "load %1",
        "se quitará": "to remove",
        "¿Qué ocupa espacio?": "What takes space?",
        "¿Seguro? Pulsa otra vez": "Sure? Click again",

        // Notificaciones, barra y reloj, luz nocturna, lanzador
        "Actualizar descarga las versiones nuevas de todo y las aplica (pide la contraseña; puede tardar).": "Update downloads new versions of everything and applies them (asks for your password; it can take a while).",
        "Actualizar el sistema": "Update the system",
        "Atajos de teclado": "Keyboard shortcuts",
        "Barra": "Bar",
        "Barra y reloj": "Bar & clock",
        "Buenas noches": "Good evening",
        "Buenas tardes": "Good afternoon",
        "Buenos días": "Good morning",
        "Cada uno abre un desplegable con gráficas y lo que más gasta": "Each one opens a menu with graphs and what uses the most",
        "Calculadora": "Calculator",
        "Calidez": "Warmth",
        "Cerrar todas": "Dismiss all",
        "Copiado": "Copied",
        "Copiar esta información": "Copy this information",
        "De 20:00 a 7:00": "From 20:00 to 7:00",
        "Desactivada": "Off",
        "Falta wlsunset: reconstruye el sistema (sudo nixos-rebuild switch) para usar la luz nocturna.": "wlsunset is missing: rebuild the system (sudo nixos-rebuild switch) to use the night light.",
        "Formato de 24 horas": "24-hour format",
        "Herramientas": "Tools",
        "Intro para copiar el resultado": "Enter to copy the result",
        "Luz nocturna": "Night light",
        "Mostrar CPU, RAM y disco": "Show CPU, RAM and disk",
        "Distribución": "Layout",
        "Barra arriba, dock abajo": "Bar on top, dock at the bottom",
        "Barra arriba, dock a la izquierda": "Bar on top, dock on the left",
        "Barra arriba, dock a la derecha": "Bar on top, dock on the right",
        "Barra abajo, dock a la izquierda": "Bar at the bottom, dock on the left",
        "Barra abajo, dock arriba": "Bar at the bottom, dock on top",
        "Todo junto abajo (escritorio estándar)": "All in one at the bottom (standard desktop)",
        "Todo junto arriba": "All in one on top",
        "Ocultar el dock automáticamente": "Hide the dock automatically",
        "Se esconde cuando hay ventanas y aparece al llevar el ratón a su borde. Desactivado, se queda siempre a la vista y las ventanas le dejan sitio.": "It hides when there are windows and shows up when you move the mouse to its edge. When off, it stays visible and windows leave room for it.",
        "Mostrar la fecha": "Show the date",
        "Mostrar la última otra vez": "Show the last one again",
        "Mostrar los segundos": "Show seconds",
        "No aparecen avisos (los urgentes sí). Se guardan en el historial.": "No pop-ups (urgent ones still show). They are kept in the history.",
        "No hay notificaciones recientes.": "No recent notifications.",
        "No molestar": "Do not disturb",
        "Notificaciones": "Notifications",
        "Quita luz azul de la pantalla para cansar menos la vista por la noche.": "Removes blue light from the screen so your eyes get less tired at night.",
        "Recientes": "Recent",
        "Reloj": "Clock",
        "Siempre": "Always",

        // Fondos de pantalla (botón junto al reloj)
        "Todos": "All",
        "Fotos": "Photos",
        "Animados": "Animated",
        "Para los fondos animados falta mpvpaper: reconstruye el sistema.": "Animated wallpapers need mpvpaper: rebuild the system.",
        "Pon vídeos (MP4, WebM…) o GIF en %1. Van sin sonido y en bucle; gastan algo de procesador y batería.": "Put videos (MP4, WebM…) or GIFs in %1. They play muted and looped; they use some CPU and battery.",
        "Pon imágenes en %1.": "Put images in %1.",
        "Abrir carpeta": "Open folder",
        "Copiar": "Copy",
        "También con el teclado · Intro = resultado · Esc = salir": "Keyboard works too · Enter = result · Esc = exit",
        "Para añadir más fondos, copia imágenes en %1 y vídeos o GIF (fondos animados) en %2. También puedes cambiarlo con el botón junto al reloj.": "To add more wallpapers, copy images to %1 and videos or GIFs (animated wallpapers) to %2. You can also change it with the button next to the clock."
    })
}
