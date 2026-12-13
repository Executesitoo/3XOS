# Cómo probar 3XOS, desde cero

Guía corta para llegar de "tengo el proyecto" a "veo 3XOS arrancando en mi
máquina". Son **dos caminos**: el corto (ver el escritorio hoy, sin construir
nada) y el largo (la ISO de verdad, con instalador).

Antes de nada, lo que **no** se puede hacer: construir la ISO desde Windows.
`mkarchiso` sólo existe en Arch Linux. Hace falta WSL2 con Arch, una máquina
virtual con Arch, o un Arch instalado. En tu equipo, comprobado ahora mismo:

- no hay VirtualBox instalado,
- WSL está en el sistema pero **no tiene ninguna distribución** (`wsl -l -v`
  falla),
- no hay Docker y no hay ninguna ISO construida.

Así que empieza por el paso 1 si no tienes Arch a mano.

---

## Paso 0 · Ver el escritorio ya, en el navegador (5 minutos)

No prueba Plasma, pero sí la barra, el dock, la ampliación, el Centro de
control, el buscador y el cristal tal y como se han diseñado. Es lo que uso
para enseñarte los cambios sin esperar a una ISO.

```bash
# el proyecto ya trae una maqueta servida; si el servidor no está encendido:
# (en este chat) se levanta solo con la herramienta de servir la carpeta 3xos/maqueta
```

Y se abre en `http://127.0.0.1:57827`.

---

## Paso 1 · Tener Arch Linux para construir la ISO

### Opción A — WSL2 con Arch (lo más rápido en tu Windows)

Hace falta Windows 11 o Windows 10 2004 o posterior, y virtualización activada
en la BIOS (VT-x / SVM).

En PowerShell **como administrador**:

```powershell
wsl --install --no-distribution   # sólo el motor de WSL2, sin Ubuntu
wsl --set-default-version 2
```

Descarga el Arch de la tienda oficial de WSL:

```powershell
Invoke-WebRequest -Uri https://geo.mirror.pkgbuild.com/wsl/archlinux-latest.x64.wsl -OutFile $env:TEMP\arch.wsl
wsl --install --from-file $env:TEMP\arch.wsl
```

Entra y crea tu usuario:

```powershell
wsl -d archlinux
```

```bash
# ya dentro de Arch
useradd -m -G wheel -s /bin/bash tuusuario
passwd tuusuario
echo '%wheel ALL=(ALL:ALL) ALL' >> /etc/sudoers
exit
```

Y a partir de aquí, todas las órdenes van dentro de Arch:

```powershell
wsl -d archlinux
```

> Si `wsl --install --no-distribution` falla, tu Windows es anterior a la
> versión necesaria: usa la opción B.

### Opción B — una máquina virtual con Arch

Instala Arch normal en VirtualBox/VMware (no vale la ISO de 3XOS: hace falta
un Arch completo con `pacman`). Es el camino más largo, pero el más parecido a
un servidor real.

---

## Paso 2 · Preparar el entorno y construir la ISO

Dentro de Arch (WSL o VM), con **disco de sobra**: la construcción pide unos
15 GB libres y tarda 10–25 minutos.

```bash
# 1) herramientas
sudo pacman -Syu --needed base-devel git archiso python-pillow

# 2) el proyecto (el ZIP que te paso en este chat)
mkdir -p ~/3xos && cd ~/3xos
unzip /ruta/al/3XOS-fase4.zip

# 3) construir
sudo ./build-iso.sh
```

Al final imprime la ruta de la ISO: `iso/3xos-AAAA.MM.DD-x86_64.iso`.

- Si `makepkg` falla al compilar Calamares (el instalador), el mensaje te dice
  qué clonar a mano. La ISO sigue saliendo si usas
  `sudo 3XOS_SIN_INSTALADOR=1 ./build-iso.sh` (sin instalador gráfico).
- En WSL, `mkarchiso` necesita `loop` y `squashfs`: Arch de WSL los trae, pero
  si aparece un error de montaje, es que estás en WSL1. Comprueba con
  `wsl -l -v` que tu distro dice **2**.

Comprueba el resultado antes de seguir:

```bash
ls -lh iso/                     # debe pesar más de 1,5 GB
```

---

## Paso 3 · Instalar VirtualBox en Windows

1. Descarga VirtualBox de su web oficial y el **Extension Pack** de la misma
   versión.
2. Instala, y luego el Extension Pack (doble clic).
3. Comprueba que la consola responde, en PowerShell:

```powershell
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" --version
```

> ¿Sin VirtualBox? También sirve `qemu`/virt-manager o Hyper-V, pero el script
> de este proyecto es para VirtualBox. VMware necesita pasos a mano.

---

## Paso 4 · Sacar la ISO de WSL a Windows

Si construiste dentro de WSL, la ISO está en el sistema de archivos de Linux.
Cópiala a Windows así:

```bash
# dentro de WSL
mkdir -p /mnt/c/Users/TuUsuario/3xos-iso
cp iso/*.iso /mnt/c/Users/TuUsuario/3xos-iso/
```

---

## Paso 5 · Crear la máquina y verla arrancar

El script tiene que correr donde esté VirtualBox, que es Windows. Como es
`.sh` y tu Windows no tiene Git Bash instalado, tienes dos maneras:

### Manera 1 — con las órdenes de VirtualBox a mano (no hace falta nada más)

Abre PowerShell y pega esto entero, cambiando la ruta de la ISO:

```powershell
$VB  = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$ISO = "C:\Users\TuUsuario\3xos-iso\3xos-2026.12.13-x86_64.iso"
$VM  = "3xos-prueba"
$DIR = "$env:USERPROFILE\VirtualBox VMs\$VM"

& $VB createvm --name $VM --ostype ArchLinux_64 --register
& $VB modifyvm $VM --memory 4096 --cpus 2 --vram 128 --graphicscontroller vmsvga
& $VB modifyvm $VM --accelerate3d on --nic1 nat --mouse usbtablet
& $VB modifyvm $VM --firmware bios
& $VB storagectl $VM --name SATA --add sata --controller IntelAhci --portcount 2
& $VB createmedium disk --filename "$DIR\disco.vdi" --size 24576 --format VDI
& $VB storageattach $VM --storagectl SATA --port 0 --device 0 --type hdd --medium "$DIR\disco.vdi"
& $VB storageattach $VM --storagectl SATA --port 1 --device 0 --type dvddrive --medium $ISO
& $VB modifyvm $VM --boot1 dvd --boot2 disk

& $VB startvm $VM
```

Para el **modo ligero** (sin 3D), antes de arrancar:

```powershell
& $VB modifyvm $VM --accelerate3d off
```

Para **UEFI** en vez de BIOS:

```powershell
& $VB modifyvm $VM --firmware efi
```

### Manera 2 — con el script del proyecto, instalando Git Bash

Git para Windows trae Git Bash y el `sh` que el script necesita:

1. Instala Git para Windows (página oficial, opciones por defecto).
2. Abre **Git Bash** y ejecuta:

```bash
cd /c/Users/TuUsuario/3xos        # donde descomprimiste el ZIP
./scripts/probar-en-virtualbox.sh --iso "/c/Users/TuUsuario/3xos-iso/3xos-2026.12.13-x86_64.iso"
```

El script hace lo mismo que las órdenes de arriba y te dice si algo falta
(VT-x, espacio, tamaño de la ISO).

---

## Paso 6 · Qué hacer dentro de la VM

Ten abierto **`PRUEBA-EN-VM.md`** y ve marcando. Lo esencial:

1. Logo de 3XOS en el arranque, sesión automática, escritorio con barra y dock.
2. Barra y dock **refractando** el fondo (no sólo difuminado).
3. Centro de control: Wi-Fi, modo claro/oscuro, deslizador de cristal.
4. `Meta + Espacio` → si Meta no responde, pulsa **Ctrl derecho** (tecla
   anfitriona) y luego Espacio.
5. Doble clic en **Instalar 3XOS** → instalar en el disco de 24 GB.
6. Apagar, quitar el DVD y arrancar del disco: tiene que salir ya con 3XOS.

---

## Si algo sale mal

| Síntoma | Qué es |
|---|---|
| `mkarchiso: command not found` | no instalaste `archiso` |
| Error de loop/mount dentro de WSL | estás en WSL1: `wsl --set-version archlinux 2` |
| `FATAL: No bootable medium found` | la ISO no está montada o el arranque no es desde DVD |
| La ISO pesa 300 MB | la construcción se cortó: vuelve a mirar la salida de `build-iso.sh` |
| Pantalla negra sin escritorio | prueba el modo ligero (`--accelerate3d off`) |
| El instalador no abre | comprueba en el live: `ls /usr/bin/calamares` |

Cuando algo falle, pásame: **en qué paso de `PRUEBA-EN-VM.md`** y **la salida
del comando que la lista da para ese paso**. Con eso sé si es configuración del
proyecto (lo arreglo) o algo del entorno.
