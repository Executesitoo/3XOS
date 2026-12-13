# 3XOS · lista de comprobación en VirtualBox

Para probar una ISO de 3XOS de verdad: qué mirar, en qué orden y qué significa
si algo sale mal. Cada punto lleva **qué esperar** y **qué hacer si falla**.

Nada de esto está probado todavía por mí: aquí no hay Arch ni VirtualBox con
una ISO dentro. Es la lista que yo seguiría, paso a paso.

---

## 0. Antes de arrancar

```bash
# en Arch, con archiso y base-devel
sudo pacman -S --needed archiso base-devel git python-pillow

# 1) comprobar que todos los paquetes del perfil existen (5 segundos)
sudo ./build-iso.sh --comprobar-paquetes

# 2) construir la ISO (10-25 min)
sudo ./build-iso.sh

# 3) crear la VM y encenderla del tirón
./scripts/probar-en-virtualbox.sh --arrancar
```

Si `--comprobar-paquetes` dice que falta alguno, quita ese nombre de la lista
de `build-iso.sh` o cámbialo por el actual antes de construir: si no, la ISO
falla al final y se pierden 20 minutos.

El script imprime el comando para arrancar. La VM se llama `3xos-prueba`:
2 CPU, 4 GB de RAM, disco de 24 GB, 3D activado, la ISO en el DVD y arranque
desde DVD.

| Quiero probar | Comando |
|---|---|
| Todo, con cristal | `./scripts/probar-en-virtualbox.sh` |
| Modo ligero (sin 3D) | `./scripts/probar-en-virtualbox.sh --sin-3d` |
| Arranque UEFI | `./scripts/probar-en-virtualbox.sh --uefi` |
| Empezar de cero | `./scripts/probar-en-virtualbox.sh --reiniciar` |
| Sólo comprobar entorno e ISO | `./scripts/probar-en-virtualbox.sh --solo-ver` |
| Crear y **encender** la VM | `./scripts/probar-en-virtualbox.sh --arrancar` |

**Antes de dar nada por bueno**: mira que la ISO tenga fecha de hoy
(`ls -lh iso/`) y pesa **más de 1,5 GB**. Una ISO de hace tres días no prueba
lo que acabas de cambiar, y una de 400 MB es una construcción a medias.

---

## 1. Arranque (30 s)

- [ ] La VM arranca **sin** el menú negro de "FATAL: No bootable medium".
  → Si sale eso: la ISO no está montada o el arranque no es desde DVD
  (`./scripts/probar-en-virtualbox.sh` otra vez lo reintenta).
- [ ] Sale el **menú de arranque de archiso** (systemd-boot o syslinux).
  → En BIOS es el menú azul de syslinux; en UEFI, el de systemd-boot.
- [ ] Aparece el **logo de 3XOS de Plymouth** en vez de la letra suelta.
  → Si ves la letra suelta: el hook de Plymouth no entró en el initramfs.
  Dentro del live, `lsinitcpio /boot/initramfs-linux.img | grep plymouth`
  (o `mkinitcpio -P` a mano) lo confirma.
  → Las letras de arranque dicen `quiet udev.log_level=3`; se pueden quitar
  desde el menú con `e` para ver qué pasa si no arranca.

## 2. Inicio de sesión (30 s)

- [ ] Sale el **tema de SDDM de 3XOS** (fondo propio, campos de cristal), no
  el gris de fábrica.
  → Si sale el de fábrica: `cat /etc/sddm.conf.d/10-3xos.conf` debe decir
  `Current=3xos`, y `ls /usr/share/sddm/themes/3xos` debe existir.
- [ ] No hace falta escribir contraseña: el usuario `liveuser` entra solo.
  → Si pide contraseña: falta `20-live-autologin.conf`, o el usuario live no
  se creó (`id liveuser`).

## 3. Escritorio (1 min)

- [ ] Aparece el **splash de 3XOS** y luego el escritorio.
- [ ] **Barra arriba**: menú del logo a la izquierda, reloj y estado a la
  derecha, altura fina (32 px).
- [ ] **Dock centrado abajo**, flotando, con los iconos squircle.
- [ ] La barra y el dock **enseñan el fondo a través con refracción** (el borde
  dobla el fondo, no sólo lo desenfoca).
  → Si se ve translúcido pero no se dobla el fondo, está el desenfoque nativo
  de KWin y no el cristal de 3XOS: mira en
  `~/.config/kwinrc` que el efecto `glassEnabled` esté a `true` y
  `blurEnabled` a `false`.
  → Si no hay transparencia ninguna: modo ligero (ver sección 7).
- [ ] El **dock crece al pasar el ratón** por los iconos.
  → Si no crece, el plasmoid `org.3xos.dock` no está: `kpackagetool6 -l -t
  Plasma/Applet | grep 3xos`. El layout cae al dock normal de Plasma, que se
  ve parecido pero no amplía.
- [ ] **Aplicaciones abiertas**: un punto bajo el icono en el dock.
- [ ] **Papelera** en el dock.

## 4. Centro de control y cristal (2 min)

- [ ] Clic en el área de estado (derecha de la barra) → sale el **Centro de
  control de 3XOS** con tarjetas, no el de Plasma.
- [ ] **Wi-Fi**: el interruptor cambia y el estado se refleja
  (`nmcli radio wifi` en terminal debe decir lo mismo).
- [ ] **Bluetooth**: idem con `bluetoothctl show | grep Powered`. Si la VM no
  tiene adaptador Bluetooth, el interruptor puede quedar en gris: es normal.
- [ ] **Modo claro / oscuro**: el escritorio cambia entero y al instante.
  → Si no cambia: `plasma-apply-colorscheme 3XOS` en terminal dice por qué.
  Este era un fallo de fases anteriores (los esquemas de color estaban donde
  Plasma no los busca) y se corrigió en la fase 4.
- [ ] **Deslizador de cristal**: en 0 la barra es casi espejo; en 100 es más
  transparente y con menos refracción. Se nota al mover la ventana detrás.
  → Si el deslizador no hace nada, `cristal.sh estado` en terminal debe decir
  el valor; si dice "sin glass.so", se está usando el desenfoque de reserva.

## 5. Ventanas (1 min)

- [ ] Abre **Dolphin**: tres botones de color a la **izquierda** (los
  "semáforos"), esquinas redondeadas iguales en todas las ventanas, barra de
  herramientas unificada.
- [ ] La barra de la ventana **se adhiere al borde** (la lista lateral no tiene
  borde doble).
- [ ] Arrastrar una ventana sobre la barra superior no la deforma ni deja
  restos.
- [ ] Meta + arrastrar mueve la ventana (atajo de KWin, viene de fábrica).

## 6. Buscador, overview y apps

- [ ] **Meta + Espacio** abre el buscador con el fondo difuminado.
  → Si no abre: `kglobalshortcutsrc` debe tener
  `[3xos-buscador.desktop] _launch=Meta+Space`. En la VM, `Meta` puede estar
  capturada por el anfitrión: en VirtualBox, la tecla anfitriona por defecto es
  **Ctrl derecho**; pulsa Ctrl derecho y luego Espacio.
- [ ] Escribir "dolphin" encuentra Dolphin, "fondo" encuentra el fondo de
  pantalla, "cristal" encuentra los ajustes.
- [ ] **Overview** (Meta, o el gestor de ventanas del menú del logo): ventanas
  en miniatura con el fondo difuminado.
- [ ] Tienen **icono squircle propio**: Dolphin, Konsole, Kate, Ajustes
  (systemsettings), Descubrir, la papelera, la carpeta de inicio, imágenes,
  calendario, correo y música.
  → Ojo con un hueco conocido: los **12** iconos de
  `iconos/generar-iconos.py` cubren apps y carpetas, pero **Ark (archivos
  comprimidos), Gwenview y Spectacle no están**: salen con el de Breeze. No es
  un fallo de la ISO, pero si en el escritorio cantan más de lo que pensabas,
  se añaden al generador y es media hora.
- [ ] **Descubrir** (Discover) abre y no se queda en blanco.

## 7. Modo ligero (sin 3D)

```bash
./scripts/probar-en-virtualbox.sh --sin-3d
```

- [ ] El escritorio arranca **sin transparencias** y **sin animaciones**, pero
  completo: barra, dock, menús, apps.
- [ ] No hay tirones ni pantalla en negro.
- [ ] Aviso esperado: en el live, si ya habías arrancado con 3D, borra
  `~/.config/3xos-escritorio-listo` y reinicia para ver el modo ligero de
  verdad.

Si el escritorio no arranca sin 3D (pantalla negra, vuelve a SDDM), mira
`journalctl -b -1 -e` dentro del live: el compositor de KWin decide en el
arranque. Es el punto más delicado de esta prueba.

## 8. Instalador (10-15 min) — lo de la fase 4

- [ ] En el escritorio hay un icono **Instalar 3XOS**.
  → Si no está: en la ISO se construyó con `3XOS_SIN_INSTALADOR=1`, o
  `instalar-instalador.sh` falló. En el live:
  `ls /usr/bin/calamares` y `/usr/share/calamares/settings.conf`.
- [ ] Doble clic → pide contraseña (es de administración; en el live usa
  `sudo` sin contraseña o la que tenga `liveuser`).
- [ ] **Bienvenida**: logo de 3XOS sobre el fondo azul, sin recuadro claro
  alrededor del logo, barra lateral oscura con la paleta de la marca.
- [ ] **Idioma**, **teclado**: salen los valores del sistema; cambiarlos no
  rompe nada.
- [ ] **Particionado**: el disco de 24 GB aparece como `/dev/sda`. Elige
  **"Borrar el disco"** para la prueba más simple. En EFI debe crear sola la
  partición de arranque.
  → Si no ve ningún disco: el controlador SATA del script y el kernel no se
  entienden; prueba a recrear la VM con `--reiniciar`.
- [ ] **Usuario**: nombre, contraseña. Se crea el usuario en `wheel`.
- [ ] **Resumen** y **Instalar**: la barra de progreso avanza y las
  diapositivas cambian solas (cristal, Meta+Espacio, modo ligero).
  → Aquí se ve si la ruta del squashfs de `unpackfs.conf` es la correcta. Si
  falla justo al empezar a copiar, es eso: en el live,
  `ls /run/archiso/bootmnt/arch/x86_64/airootfs.sfs`.
- [ ] Si algo falla, **no cierres la ventana**: usa el menú del instalador para
  "Ver registro" o abre `/tmp/calamares.log` en una terminal. El último bloque
  `[3xos]` (los pasos propios) o el módulo que falló dice exactamente qué pasó.
- [ ] **Terminar** → apagar y **retirar el DVD**: en VirtualBox,
  *Dispositivos → Unidades ópticas → quitar el disco*, o
  `VBoxManage storageattach 3xos-prueba --storagectl SATA --port 1 --device 0 --type dvddrive --medium none`.

## 9. Primer arranque del sistema instalado

Aquí es donde se ve si la fase 4 hizo su trabajo:

- [ ] Arranca con **Plymouth** (logo de 3XOS) y entra en **SDDM de 3XOS**.
- [ ] Entra tu usuario con la contraseña que pusiste.
- [ ] El escritorio **ya sale con la barra, el dock y el tema de 3XOS**, sin
  hacer nada: el asistente de primer arranque debería haber corrido solo.
  → Si sale el escritorio de Plasma de fábrica: el autostart no se copió.
  Mira `~/.config/autostart/` y `/usr/share/3xos/3xos-primer-arranque`.
- [ ] **Meta + Espacio** funciona con tu usuario nuevo.
- [ ] El esquema de color y el tema de iconos son los de 3XOS
  (`plasma-apply-colorscheme --list` los muestra).
- [ ] **Red**: `nmcli device status` muestra `connected`.
- [ ] La **hora** es la correcta (`timedatectl`).
- [ ] `/etc/machine-id` **no** es el del live: `cat /etc/machine-id` y
  compáralo; tiene que ser distinto por instalación.
- [ ] `id` muestra tu usuario en `wheel video audio network storage`.
- [ ] **Reinicia otra vez**: no debe repetirse el asistente.

---

## Si algo falla, qué me hace falta

Para arreglarlo sin adivinar:

1. En qué punto de esta lista se rompe.
2. La salida de lo que diga la lista en ese punto (el comando entre paréntesis).
3. Si está en el instalador: el final de `/tmp/calamares.log` dentro del live.
4. Si está en el escritorio tras instalar: `journalctl -b -e | tail -100`.

Con eso sé si es configuración (lo cambio en el repo) o algo que depende de la
versión de Plasma o del kernel (y entonces saco la versión de KWin con
`kwin_wayland --version`, que en este proyecto importa mucho: el efecto de
cristal está escrito contra KWin 6.8).
