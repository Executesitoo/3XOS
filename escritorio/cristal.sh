#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
#
# 3XOS · fase 2 — perfil de cristal "Liquid Glass" para el KWin en marcha.
#
#   ./cristal.sh aplicar [0-100]   aplica la intensidad (por defecto 45)
#   ./cristal.sh estado            muestra qué efecto está activo y sus valores
#   ./cristal.sh desactivar        vuelve al blur nativo de KWin
#
# Las 32 claves del efecto están tomadas de su blur.kcfg (v1.6.4), grupo
# [Effect-blurplus] en ~/.config/kwinrc; comprobadas una a una contra ese
# archivo. La única clave propia de 3XOS es X3osIntensity (se guarda en el
# mismo grupo para tener todo el cristal junto). D-Bus:
#   org.kde.KWin /Effects -> org.kde.kwin.Effects.loadEffect / reconfigureEffect
#
# Sin el paquete kwin-effects-glass-3xos el script avisa y deja el blur
# nativo funcionando: el sistema nunca se queda sin cristal.
set -uo pipefail

EFECTO="glass"
PLUGIN="/usr/lib/qt6/plugins/kwin/effects/plugins/glass.so"
IFACE="org.kde.kwin.Effects"

aviso() { printf '\033[1;34m[3XOS:cristal]\033[0m %s\n' "$*"; }
error() { printf '\033[1;31m[3XOS:cristal:ERROR]\033[0m %s\n' "$*" >&2; }

cfg()          { kwriteconfig6 --file kwinrc "$@"; }
dbus_effects() { local m="$1"; shift; qdbus6 org.kde.KWin /Effects "$IFACE.$m" "$@" >/dev/null 2>&1; }
kwin_reload()  { qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1; }
hay_glass()    { [[ -e "$PLUGIN" ]]; }

# Intensidad 0-100 -> parámetros (misma tabla que el Centro de control y la
# maqueta HTML). t=0 cristal muy claro; t=1 casi opaco.
perfil() {
    local v="${1:-45}" t
    (( v < 0 )) && v=0
    (( v > 100 )) && v=100
    t=$(awk -v v="$v" 'BEGIN{printf "%.3f", v/100}')

    REFRACTION=$(awk -v t="$t" 'BEGIN{printf "%.2f", 0.85 - 0.55*t}')
    EDGE_SIZE=$(awk  -v t="$t" 'BEGIN{printf "%.0f", 26 - 10*t}')
    RIMWIDTH=$(awk   -v t="$t" 'BEGIN{printf "%d",   24 - 14*t}')
    RIMSPEC=$(awk    -v t="$t" 'BEGIN{printf "%d",   14 - 6*t}')
    BLUR=$(awk       -v t="$t" 'BEGIN{printf "%d",   8 + 8*t}')
    DOCKBLUR=$(awk   -v t="$t" 'BEGIN{printf "%d",   10 + 8*t}')
    SAT=$(awk        -v t="$t" 'BEGIN{printf "%.2f", 1.55 - 0.35*t}')
    TINT_A=$(awk     -v t="$t" 'BEGIN{printf "%d",   int(6 + 40*t)}')
    a=$(awk          -v t="$t" 'BEGIN{printf "%.2f", 0.30 + 0.62*t}')
    b=$(awk          -v t="$t" 'BEGIN{printf "%.2f", 0.24 + 0.66*t}')

    CORNER=14
    DOCKCORNER=24
    MENUCORNER=14
    INTENSIDAD=$v
    # Relleno de los paneles de Plasma (barra + dock), formato del tema:
    #   arriba,abajo->color_inferior,color_superior   (RGBA 0-255 / alfa 0-1)
    PANEL_COLOR="16,22,38,${b}->10,14,26,${a}"
}

aplicar() {
    perfil "${1:-45}"

    if ! hay_glass; then
        aviso "El efecto Glass no está instalado (falta $PLUGIN)."
        aviso "Compílalo con:  cd pkgs/kwin-effects-glass && makepkg -si"
        aviso "Mientras tanto se usa el blur nativo de KWin."
        cfg --group Plugins --key blurEnabled true
        dbus_effects reconfigureEffect blur
        return 1
    fi

    # Blur y Glass compiten por el mismo backdrop: sólo uno activo.
    cfg --group Plugins --key blurEnabled false
    cfg --group Plugins --key glassEnabled true

    # --- desenfoque ---
    cfg --group Effect-blurplus --key BlurStrength "$BLUR"
    cfg --group Effect-blurplus --key DockBlurStrength "$DOCKBLUR"
    cfg --group Effect-blurplus --key DecorationBlurStrength "$BLUR"
    cfg --group Effect-blurplus --key NoiseStrength 0
    cfg --group Effect-blurplus --key BlurSaturationCompensation true

    # --- refracción (el borde que curva el fondo) ---
    cfg --group Effect-blurplus --key RefractionStrength "$REFRACTION"
    cfg --group Effect-blurplus --key RefractionEdgeSize "$EDGE_SIZE"
    cfg --group Effect-blurplus --key RefractionNormalPow 2.0
    cfg --group Effect-blurplus --key RefractionOffsetStrength 8
    cfg --group Effect-blurplus --key RefractionBevelIntensity 10

    # --- rim light (brillo del borde, como el cristal de Apple) ---
    cfg --group Effect-blurplus --key RimGlow true
    cfg --group Effect-blurplus --key RimWidth "$RIMWIDTH"
    cfg --group Effect-blurplus --key RimSpecular true
    cfg --group Effect-blurplus --key RimSpecularScale "$RIMSPEC"
    cfg --group Effect-blurplus --key RimSpecularTopRight true
    cfg --group Effect-blurplus --key RimSpecularBottomLeft true
    cfg --group Effect-blurplus --key RimSpecularTopLeft false
    cfg --group Effect-blurplus --key RimSpecularBottomRight false
    cfg --group Effect-blurplus --key EdgeLighting true
    cfg --group Effect-blurplus --key EdgeLightingDock true
    cfg --group Effect-blurplus --key EdgeLightingTooltip true

    # --- color detrás del cristal ---
    cfg --group Effect-blurplus --key Saturation "$SAT"
    cfg --group Effect-blurplus --key Brightness 1.02
    cfg --group Effect-blurplus --key Contrast 1.02
    local alfa
    alfa=$(printf '%02x' "$TINT_A")
    cfg --group Effect-blurplus --key TintColor "#${alfa}0a0e1a"

    # --- esquinas y superficies ---
    cfg --group Effect-blurplus --key TopCornerRadius "$CORNER"
    cfg --group Effect-blurplus --key BottomCornerRadius "$CORNER"
    cfg --group Effect-blurplus --key MenuCornerRadius "$MENUCORNER"
    cfg --group Effect-blurplus --key DockCornerRadius "$DOCKCORNER"
    cfg --group Effect-blurplus --key BlurDocks true
    cfg --group Effect-blurplus --key BlurMenus true

    # --- valores de 3XOS que leen el Centro de control y el layout ---
    cfg --group General --key X3osPanelColor "$PANEL_COLOR"
    # X3osIntensity es una clave propia (no del efecto): vive en
    # [Effect-blurplus] para que todo el cristal esté en un solo grupo.
    cfg --group Effect-blurplus --key X3osIntensity "$INTENSIDAD"

    dbus_effects loadEffect "$EFECTO"
    dbus_effects reconfigureEffect "$EFECTO"
    kwin_reload

    aviso "Cristal ${INTENSIDAD}% · refracción ${REFRACTION} · borde ${EDGE_SIZE}px · rim ${RIMWIDTH}px · blur ${BLUR}px · tinte #${alfa}0a0e1a"
    aviso "Tinte de referencia de los paneles: ${PANEL_COLOR} (lo lee el Centro de control)"
}

desactivar() {
    cfg --group Plugins --key glassEnabled false
    cfg --group Plugins --key blurEnabled true
    dbus_effects reconfigureEffect blur
    kwin_reload
    aviso "Glass desactivado; cristal con el blur nativo."
}

estado() {
    if hay_glass; then echo "plugin Glass:   instalado"; else echo "plugin Glass:   NO instalado"; fi
    for k in BlurStrength DockBlurStrength RefractionStrength RefractionEdgeSize \
             RimGlow RimWidth RimSpecular Saturation TintColor \
             TopCornerRadius DockCornerRadius X3osIntensity; do
        printf '  %-22s %s\n' "$k" "$(kreadconfig6 --file kwinrc --group Effect-blurplus --key "$k")"
    done
    printf '  %-22s %s\n' "Plugins/blurEnabled"  "$(kreadconfig6 --file kwinrc --group Plugins --key blurEnabled)"
    printf '  %-22s %s\n' "Plugins/glassEnabled" "$(kreadconfig6 --file kwinrc --group Plugins --key glassEnabled)"
    printf '  %-22s %s\n' "General/X3osPanelColor" "$(kreadconfig6 --file kwinrc --group General --key X3osPanelColor)"
}

case "${1:-aplicar}" in
    aplicar)    aplicar "${2:-45}" ;;
    estado)     estado ;;
    desactivar) desactivar ;;
    *) echo "Uso: $0 {aplicar [0-100]|estado|desactivar}" >&2; exit 2 ;;
esac
