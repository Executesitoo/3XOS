// SPDX-License-Identifier: GPL-2.0-or-later
// 3XOS · Liquid Glass — ajustes globales de cristal
//
// Una sola variable ("Intensidad de cristal", 0-100) que se traduce a los
// valores que consumen el tema, el efecto de KWin y los widgets.
// Pensado para llamarse desde:
//   1) El ajuste rápido del Centro de control (quick_settings/3xos-glass)
//   2) El módulo de Ajustes de 3XOS (kcm/3xos-appearance, fase 3)
//
// Uso desde cualquier JS de Plasma (NO usar .pragma library aquí, porque
// necesitamos Qt.createQmlObject sobre un item raíz de Plasma):
//   var Glass = Qt.createQmlObject('import "/usr/share/3xos/glass" as G; G.Glass {}', root)
//   Glass.setIntensity(35)

var KCFG_GROUP = "General"
var KCFG_KEY = "GlassIntensity"
var DEFAULT_INTENSITY = 45

function clamp(v) { return Math.max(0, Math.min(100, Math.round(v))) }

// Devuelve el objeto de parámetros para un valor 0-100.
//   panelOpacity: opacidad del relleno del panel (0.18 - 0.92)
//   blurRadius:   radio de desenfoque de KWin en px (4 - 34)
//   refraction:   fuerza de refracción del borde (0.0 - 1.0)
//   rimLight:     brillo del borde superior del cristal (0.15 - 0.95)
//   saturation:   saturación del fondo detrás del cristal (1.0 - 1.6)
//   shadow:       opacidad de la sombra de ventana (0.12 - 0.42)
function params(intensity) {
    var t = clamp(intensity) / 100.0
    return {
        "intensity":  clamp(intensity),
        "panelOpacity": 0.18 + 0.74 * t,
        "blurRadius": 4 + 30 * t,
        "refraction": 0.85 - 0.85 * t,
        "rimLight": 0.95 - 0.80 * t,
        "saturation": 1.55 - 0.45 * t,
        "shadow": 0.42 - 0.30 * t
    }
}

// Aplica el valor al efecto de KWin (script 3xos-glass.js) vía D-Bus.
// Efecto: org.kde.kwin.Effects  ->  loadEffect / setEffectProperty
function applyToKWin(intensity) {
    var p = params(intensity)
    var call = function (method, args) {
        var dbus = Qt.createQmlObject(
            'import QtQuick; import org.kde.kwin 3.0; DBusCall { id: d; }', null)
        dbus.service = "org.kde.KWin"
        dbus.path = "/Effects"
        dbus.iface = "org.kde.kwin.Effects"
        dbus.method = method
        dbus.arguments = args
        dbus.call()
    }
    // Los nombres de propiedad son los que declara el efecto de refracción
    // cuando está instalado; si no lo está, KWin simplemente responde con
    // un error que ignoramos (el blur normal sigue funcionando).
    try {
        call("setEffectProperty", ["blur", "blurStrength", p.blurRadius])
        call("setEffectProperty", ["kwin_effects_glass", "refractionStrength", p.refraction])
        call("setEffectProperty", ["kwin_effects_glass", "rimLight", p.rimLight])
        call("setEffectProperty", ["kwin_effects_glass", "saturation", p.saturation])
    } catch (e) {
        // Sin efecto de refracción instalado: nada que hacer.
    }
}
