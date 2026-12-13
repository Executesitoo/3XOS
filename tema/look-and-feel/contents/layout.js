// SPDX-License-Identifier: GPL-2.0-or-later
// 3XOS · barra superior + dock (layout de Plasma)
//
// Lo ejecuta plasmashell vía:
//   qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "<código>"
// también lo aplica el tema global (contents/layout.js del look-and-feel).
//
// IMPORTANTE (fase 1): este script crea paneles con la API de scripting de
// Plasma 6. Los widgets se añaden con panel.addWidget("id") y se configuran
// con currentConfigGroup + writeConfig. Los ids usados aquí existen en
// plasma-workspace 6.8 / kdeplasma-addons 6.8.

var PANEL_TOP = "3xos-barra"
var PANEL_DOCK = "3xos-dock"

// ---------- utilidades ----------
// Borra sólo los paneles que crea 3XOS (por id), nunca los que el usuario
// haya añadido: aplicar el layout no debe destruir su escritorio.
function quitarPanelesPropios() {
    panels().forEach(function (p) {
        if (p.id === PANEL_TOP || p.id === PANEL_DOCK) p.remove()
    })
}

// API de scripting de Plasma 6 (shell/scripting/panel.h): las propiedades
// disponibles son location, height, floating, lengthMode, alignment, offset,
// hiding, opacity, minimumLength, maximumLength. NO existe panelColor: el
// color y el cristal del panel los pone el tema del panel (tema/liquid-glass,
// widgets/panel-background.svg) y el efecto Glass. `opacity` acepta
// "adaptive", "opaque" o "translucent"; "custom" no es válido y se quedaba en
// adaptive, que es justo lo que queremos (translúcido sobre el fondo, opaco
// con una ventana maximizada).
function configurarPanel(p, cfg) {
    p.location = cfg.location
    p.height = cfg.height
    p.floating = cfg.floating
    p.lengthMode = cfg.lengthMode
    if (cfg.alignment !== undefined) p.alignment = cfg.alignment
    if (cfg.offset !== undefined) p.offset = cfg.offset
    p.hiding = cfg.hiding || "none"
    if (cfg.opacity !== undefined) p.opacity = cfg.opacity
}

// ---------- barra superior ----------
function crearBarra() {
    var bar = new Panel(PANEL_TOP)
    configurarPanel(bar, {
        location: "top",
        height: 32,          // 32 px como la barra de macOS
        floating: false,     // pegada al borde, con el cristal del tema
        lengthMode: "fill",
        hiding: "none",
        opacity: "adaptive"
    })

    // Menú de la marca 3XOS (Kickoff con el logo propio)
    var menu = bar.addWidget("org.kde.plasma.kickoff")
    menu.currentConfigGroup = ["General"]
    menu.writeConfig("icon", "3xos")
    menu.writeConfig("useCustomButtonImage", true)
    menu.writeConfig("customButtonImage", "file:///usr/share/pixmaps/3xos.png")

    // Menús de la aplicación activa
    bar.addWidget("org.kde.plasma.appmenu")

    // Empuje central: deja el appmenu a la izquierda y el resto a la derecha
    bar.addWidget("org.kde.plasma.panelspacer")

    // Iconos de estado + Centro de control + reloj
    bar.addWidget("org.kde.plasma.systemtray")

    // Centro de control de 3XOS (fase 3): slider de cristal y toggles
    var cc = bar.addWidget("org.3xos.controlcenter")
    if (cc) {
        cc.currentConfigGroup = ["General"]
        cc.writeConfig("glassIntensity", 45)
    }

    // Reloj: hora y fecha corta, como la barra de macOS
    var reloj = bar.addWidget("org.kde.plasma.digitalclock")
    if (reloj) {
        reloj.currentConfigGroup = ["Appearance"]
        reloj.writeConfig("showDate", true)
        reloj.writeConfig("dateDisplayFormat", 1)   // fecha al lado de la hora
        reloj.writeConfig("dateFormat", "custom")
        reloj.writeConfig("customDateFormat", "ddd d MMM")
        reloj.writeConfig("use24hFormat", 1)        // según el idioma
        reloj.writeConfig("autoFontAndSize", false)
        reloj.writeConfig("fontSize", 12)
    }

    return bar
}

// ---------- dock ----------
function crearDock() {
    var dock = new Panel(PANEL_DOCK)
    configurarPanel(dock, {
        location: "bottom",
        height: 68,
        floating: true,
        lengthMode: "fit",
        alignment: "center",
        hiding: "windowsGoBelow",
        opacity: "adaptive"
    })
    dock.offset = 12  // separación del borde inferior

    // Dock propio de 3XOS (ampliación al pasar el ratón + puntos). Si el
    // plasmoid no está instalado, addWidget devuelve un objeto nulo y se cae
    // al gestor de tareas de Plasma, que existe siempre: el dock nunca queda
    // vacío.
    var dockPropio = null
    try { dockPropio = dock.addWidget("org.3xos.dock") } catch (e) { dockPropio = null }
    if (dockPropio && dockPropio.id) {
        dockPropio.currentConfigGroup = ["General"]
        dockPropio.writeConfig("iconSize", 48)
        dockPropio.writeConfig("magnification", true)
        dockPropio.writeConfig("magnificationScale", 1.6)
        dockPropio.writeConfig("magnificationRadius", 2)
        return dock
    }

    var tareas = dock.addWidget("org.kde.plasma.icontasks")
    tareas.currentConfigGroup = ["General"]
    tareas.writeConfig("launchers", [
        "applications:org.kde.dolphin.desktop",
        "preferred://browser",
        "applications:org.kde.konsole.desktop",
        "applications:org.kde.kate.desktop",
        "applications:systemsettings.desktop",
        "applications:org.kde.discover.desktop"
    ])
    tareas.writeConfig("showOnlyCurrentScreen", true)
    tareas.writeConfig("showToolTips", true)
    tareas.writeConfig("highlightWindows", true)
    tareas.writeConfig("indicatorsEnabled", true)
    tareas.writeConfig("indicatorStyle", "dots")     // puntos, como macOS
    tareas.writeConfig("maxTextLines", 0)

    // Papelera al final del dock
    dock.addWidget("org.kde.plasma.trash")

    return dock
}

// ---------- fondo de pantalla ----------
function configurarFondo() {
    var ruta = "file:///usr/share/backgrounds/3xos/fondo-3xos.png"
    desktops().forEach(function (d) {
        d.wallpaperPlugin = "org.kde.image"
        d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"]
        d.writeConfig("Image", ruta)
        d.writeConfig("FillMode", 2) // PreserveAspectCrop
    })
}

// ---------- entrada ----------
quitarPanelesPropios()
crearBarra()
crearDock()
configurarFondo()
