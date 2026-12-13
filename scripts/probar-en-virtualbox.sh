#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
#
# 3XOS · arranca la ISO en VirtualBox para probarla
#
# Uso:
#   ./scripts/probar-en-virtualbox.sh                    # busca la ISO en ./iso
#   ./scripts/probar-en-virtualbox.sh --iso ruta.iso     # una ISO concreta
#   ./scripts/probar-en-virtualbox.sh --sin-3d           # máquina sin aceleración
#   ./scripts/probar-en-virtualbox.sh --memoria 6144 --cpus 4
#   ./scripts/probar-en-virtualbox.sh --reiniciar        # borra la VM y la recrea
#   ./scripts/probar-en-virtualbox.sh --uefi             # arranque EFI (por defecto BIOS)
#   ./scripts/probar-en-virtualbox.sh --solo-ver         # sólo comprueba, no crea nada
#   ./scripts/probar-en-virtualbox.sh --arrancar         # crea la VM y la enciende
#
# Se puede correr en Windows (Git Bash / MSYS), en Linux o en macOS, con
# VBoxManage en el PATH. En Windows suele estar en
# "C:/Program Files/Oracle/VirtualBox/VBoxManage.exe"; el script lo busca.
#
# Crea (si no existe) una VM llamada 3xos-prueba con:
#   · 2 CPUs, 4 GB de RAM, disco de 24 GB (para probar el instalador),
#   · EFI o BIOS según --uefi,
#   · 3D activado salvo --sin-3d (así se prueba el cristal y el modo ligero),
#   · la ISO montada en el DVD y como primer dispositivo de arranque.
# Sin --arrancar no enciende la VM: imprime el comando para que la abras tú y
# veas el arranque desde el primer segundo.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

VM="3xos-prueba"
ISO=""
MEMORIA=4096
CPUS=2
DISCO_MB=24576
CON_3D=1
UEFI=0
REINICIAR=0
SOLO_VER=0
ARRANCAR=0

msg()  { printf '\033[1;36m[3xos-vbox]\033[0m %s\n' "$*"; }
aviso(){ printf '\033[1;33m[3xos-vbox]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[3xos-vbox]\033[0m %s\n' "$*" >&2; }

while [ $# -gt 0 ]; do
    case "$1" in
        --iso)        ISO="$2"; shift 2 ;;
        --vm)         VM="$2"; shift 2 ;;
        --memoria)    MEMORIA="$2"; shift 2 ;;
        --cpus)       CPUS="$2"; shift 2 ;;
        --disco)      DISCO_MB="$2"; shift 2 ;;
        --sin-3d)     CON_3D=0; shift ;;
        --uefi)       UEFI=1; shift ;;
        --reiniciar)  REINICIAR=1; shift ;;
        --solo-ver)   SOLO_VER=1; shift ;;
        --arrancar)   ARRANCAR=1; shift ;;
        -h|--help)    sed -n '2,26p' "$0"; exit 0 ;;
        *) err "Opción desconocida: $1"; exit 1 ;;
    esac
done

# ------------------------------------------------------------- VBoxManage ---
VB=""
if command -v VBoxManage >/dev/null 2>&1; then
    VB="VBoxManage"
else
    for c in "/c/Program Files/Oracle/VirtualBox/VBoxManage.exe" \
             "C:/Program Files/Oracle/VirtualBox/VBoxManage.exe" \
             "/Applications/VirtualBox.app/Contents/MacOS/VBoxManage" \
             "/usr/lib/virtualbox/VBoxManage"; do
        if [ -x "$c" ]; then VB="$c"; break; fi
    done
fi
[ -n "$VB" ] || {
    err "No encuentro VBoxManage."
    err "Instala VirtualBox, o añade su carpeta al PATH. En Windows suele estar en:"
    err "    C:/Program Files/Oracle/VirtualBox/VBoxManage.exe"
    exit 1
}
msg "VBoxManage: $VB"

# ------------------------------------------------------------------- ISO ----
if [ -z "$ISO" ]; then
    # la más reciente de ./iso
    ISO=$(ls -1t "$ROOT"/iso/*.iso 2>/dev/null | head -1 || true)
fi
[ -n "$ISO" ] || {
    err "No hay ninguna ISO en $ROOT/iso."
    err "Constrúyela antes con:  sudo ./build-iso.sh"
    err "o pásame una con:       --iso /ruta/a/3xos.iso"
    exit 1
}
[ -f "$ISO" ] || { err "No existe la ISO: $ISO"; exit 1; }
ISO_ABS="$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")"
msg "ISO: $ISO_ABS ($(du -h "$ISO_ABS" | cut -f1))"

# Que el archivo sea de verdad una ISO: si es un .part o una descarga a medias
# VirtualBox arranca a negro y se pierde media hora.
case "$(basename "$ISO_ABS")" in
    *.iso) ;;
    *) aviso "El archivo no acaba en .iso: ¿es la ISO de verdad?" ;;
esac
TAM_MB=$(( $(wc -c < "$ISO_ABS") / 1048576 ))
if [ "$TAM_MB" -lt 300 ]; then
    aviso "La ISO ocupa ${TAM_MB} MB: una ISO de Plasma con Calamares no baja de ~1,5 GB."
    aviso "Puede que la construcción se cortara a medias."
fi

# ---------------------------------------------------------- comprobaciones ---
msg "Comprobando el entorno"
FALLOS=0
cpu_vt() {
    # En Windows no hay /proc/cpuinfo; se deja a VirtualBox avisar.
    [ -r /proc/cpuinfo ] || return 0
    grep -qiE '(vmx|svm)' /proc/cpuinfo && return 0
    return 1
}
if ! cpu_vt; then
    aviso "La CPU parece no exponer VT-x/AMD-V: la VM irá muy lenta o no arrancará."
    FALLOS=$((FALLOS+1))
fi

if [ "$UEFI" = 1 ]; then
    if [ -n "${VBOX_MSI_INSTALL_PATH:-}" ] || [ -d "/c/Program Files/Oracle/VirtualBox" ]; then
        FW="/c/Program Files/Oracle/VirtualBox/VBoxEFI32.fd"
    else
        FW="/usr/lib/virtualbox/VBoxEFI32.fd"
    fi
    if [ ! -f "$FW" ]; then
        aviso "No encuentro el firmware EFI de VirtualBox; el arranque UEFI puede fallar."
        FALLOS=$((FALLOS+1))
    fi
fi

espacio_libre_mb() {   # espacio libre en la carpeta de la VM, en MB
    if command -v df >/dev/null 2>&1; then
        df -m "$1" 2>/dev/null | awk 'NR==2 {print $4}' || echo 0
    else
        echo 0
    fi
}
CARPETA_VM="${3XOS_VM_DIR:-$HOME/VirtualBox VMs}"
mkdir -p "$CARPETA_VM" 2>/dev/null || true
LIBRE=$(espacio_libre_mb "$CARPETA_VM" || echo 0)
if [ "${LIBRE:-0}" -lt $((DISCO_MB + 4096)) ] 2>/dev/null; then
    aviso "Quedan ${LIBRE} MB libres donde va la VM y hacen falta ~$((DISCO_MB + 4096)) MB."
    FALLOS=$((FALLOS+1))
fi

if [ "$FALLOS" -gt 0 ]; then
    aviso "$FALLOS comprobación(es) con aviso. Se puede seguir, pero mira lo de arriba."
else
    msg "Todo en orden."
fi

if [ "$SOLO_VER" = 1 ]; then
    msg "--solo-ver: no se crea ni se toca la VM."
    exit 0
fi

# ------------------------------------------------------------------- VM -----
existe() { "$VB" list vms 2>/dev/null | grep -q "\"$VM\""; }

if existe; then
    if [ "$REINICIAR" = 1 ]; then
        msg "Apagando y borrando la VM $VM (--reiniciar)"
        "$VB" controlvm "$VM" poweroff >/dev/null 2>&1 || true
        "$VB" unregistervm "$VM" --delete >/dev/null 2>&1 || true
    else
        msg "La VM $VM ya existe: se actualiza la ISO y la configuración"
    fi
fi

if ! existe; then
    msg "Creando la VM $VM (${MEMORIA} MB, ${CPUS} CPUs, ${DISCO_MB} MB de disco)"
    "$VB" createvm --name "$VM" --ostype ArchLinux_64 --register >/dev/null
    # La aceleración 3D se aplica más abajo, siempre: depende de --sin-3d
    "$VB" modifyvm "$VM" \
        --memory "$MEMORIA" --cpus "$CPUS" \
        --vram 128 \
        --graphicscontroller vmsvga >/dev/null
    # Sin audio: la VM es para mirar el escritorio, no para escuchar sonidos
    "$VB" modifyvm "$VM" --audio none >/dev/null 2>&1 || true
    "$VB" modifyvm "$VM" \
        --clipboard-mode bidirectional \
        --draganddrop bidirectional \
        --mouse usbtablet \
        --rtcuseutc on >/dev/null

    if [ "$UEFI" = 1 ]; then
        msg "Firmware: EFI"
        "$VB" modifyvm "$VM" --firmware efi >/dev/null
    else
        msg "Firmware: BIOS (por defecto; el instalador instala GRUB según el modo de arranque)"
        "$VB" modifyvm "$VM" --firmware bios >/dev/null
    fi

    # Controlador SATA, disco, DVD y red
    "$VB" storagectl "$VM" --name SATA --add sata --controller IntelAhci --portcount 2 >/dev/null
    "$VB" createmedium disk --filename "$CARPETA_VM/$VM/disco.vdi" \
        --size "$DISCO_MB" --format VDI >/dev/null
    "$VB" storageattach "$VM" --storagectl SATA --port 0 --device 0 \
        --type hdd --medium "$CARPETA_VM/$VM/disco.vdi" >/dev/null

    "$VB" modifyvm "$VM" --nic1 nat --natpf1 "ssh,tcp,,2222,,22" >/dev/null
fi

# 3D: se puede cambiar sin recrear la VM, así que se aplica siempre
if [ "$CON_3D" = 1 ]; then
    "$VB" modifyvm "$VM" --accelerate3d on --vram 128 >/dev/null
    msg "Aceleración 3D activada — deberías ver el cristal (refracción incluida)"
else
    "$VB" modifyvm "$VM" --accelerate3d off >/dev/null
    msg "Aceleración 3D desactivada — así se prueba el MODO LIGERO de 3XOS"
fi

# DVD con la ISO (se reengancha siempre: es lo que quieres probar)
"$VB" storageattach "$VM" --storagectl SATA --port 1 --device 0 \
    --type dvddrive --medium "$ISO_ABS" >/dev/null
"$VB" modifyvm "$VM" --boot1 dvd --boot2 disk --boot3 none --boot4 none >/dev/null

# El modo ligero de 3XOS se decide en el primer arranque mirando si hay 3D. Si
# ya arrancaste la VM con 3D y ahora la enciendes con --sin-3d, el escritorio
# se quedaría en modo cristal. Se ofrece borrar la marca:
if [ "$CON_3D" = 0 ]; then
    aviso "Para que el modo ligero se aplique de verdad en esta VM, en el live"
    aviso "borra antes de reiniciar:  rm ~/.config/3xos-escritorio-listo"
fi

# La Extension Pack no es obligatoria, pero sin ella no hay USB 3 y algunas
# máquinas se quedan sin ratón integrado.
if "$VB" list extpacks 2>/dev/null | grep -qi "Oracle VM VirtualBox Extension Pack"; then
    msg "Extension Pack detectada."
else
    aviso "Sin Extension Pack: la VM funciona, pero sin USB 3 ni carpetas compartidas."
    aviso "Descárgala en virtualbox.org (misma versión que tu VirtualBox) e instálala."
fi

# Qué hacer si la pantalla sale negra: lo que de verdad falla en VirtualBox
cat <<'AYUDA'

  Si la pantalla se queda negra o el escritorio no aparece:
    1. En la ventana de la VM: Máquina > Reiniciar el invitado.
    2. Si sigue, apaga la VM y relánzala con  --sin-3d  (modo ligero de 3XOS).
    3. Con  --uefi  arranca en EFI; si no arranca, vuelve a BIOS con --reiniciar.

AYUDA

msg "Listo."
echo
echo "  Arranca la VM con:"
echo "      \"$VB\" startvm \"$VM\""
echo "  o ábrela desde la ventana de VirtualBox (lista 3xos-prueba)."
echo
echo "  Si quieres ver el arranque desde el primer segundo, mejor así:"
echo "      \"$VB\" startvm \"$VM\" --type separate"
echo
if [ "$ARRANCAR" = 1 ]; then
    msg "Encendiendo la VM $VM"
    "$VB" startvm "$VM" --type separate
fi

msg "La lista de lo que hay que comprobar está en PRUEBA-EN-VM.md"
