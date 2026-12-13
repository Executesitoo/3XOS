# FASE 4 — Instalador gráfico con la marca de 3XOS

> Estado: **configuración escrita y validada estáticamente. No ejecutada**:
> aquí no hay Arch, ni una ISO, ni Calamares. Lo que sí está verificado está
> en la tabla del final.

## Lo primero que hay que saber

**Calamares no está en los repositorios oficiales de Arch.** Comprobado en la
búsqueda de paquetes: sólo existe en AUR.

| Paquete AUR | Versión | Notas |
|---|---|---|
| `calamares` | 3.4.2-2 | compilación Qt6 con `kpmcore`, la que usa 3XOS |
| `calamares-git` | 3.4.2.r4 | desarrollo, no usar |

Dependencias del paquete de AUR, que la ISO ya necesita llevar:
`kcoreaddons kpmcore libpwquality qt6-declarative qt6-svg yaml-cpp`, más
`polkit`, `sudo`, `grub` y `efibootmgr` para los módulos de instalación.

Por eso la ISO **compila Calamares la primera vez** (unos minutos) y lo cachea
en `.cache/calamares`. Las siguientes construcciones lo reutilizan.

## Qué se ha añadido

```
instalador/
├── settings.conf              orden de las páginas y de los trabajos
├── modules/
│   ├── partition.conf         particionado (EFI 512 MiB, sin swap por defecto)
│   ├── unpackfs.conf          copia el squashfs del live
│   ├── bootloader.conf        GRUB en EFI y BIOS + quiet splash
│   ├── displaymanager.conf    SDDM
│   ├── users.conf             usuario en wheel/video/audio/network/storage
│   ├── machineid.conf         /etc/machine-id nuevo por instalación
│   ├── initcpiocfg.conf       hook de Plymouth
│   ├── services-systemd.conf  NetworkManager, bluetooth, sddm, timesyncd
│   ├── finished.conf          reiniciar al terminar
│   ├── 3xos.conf              ← lo que convierte el sistema copiado en 3XOS
│   └── 3xos-post.conf         ← tema, color, iconos y atajo al usuario nuevo
├── branding/3xos/
│   ├── branding.desc          nombre, paleta, ventana, slideshow
│   ├── show.qml               4 diapositivas mientras se instala
│   ├── logo.png  icono.png  fondo.png  bienvenida.png
│   └── README-imagenes.md
├── generar-branding.py        genera esas 4 imágenes (Pillow)
└── README.md                  qué hace cada paso y qué puede fallar

scripts/instalar-instalador.sh  compila de AUR y lo mete en el live
```

## La marca

Todo generado desde cero: el logo del proyecto (`recursos/logo-3xos.png`) y el
fondo de escritorio de 3XOS. **No hay ninguna imagen, icono ni fuente de
Apple.**

Paleta usada en `branding.desc`: azul `#3162E5`, menta `#3DD6B1`, ámbar
`#FEBE3D`, texto `#EDF1F2`, fondo `#0E1626`.

`generar-branding.py` hace algo que hay que explicar porque no es evidente:

1. el logo viene con un borde de ~12 px del claro de la paleta (`#EDF1F2`), se
   recorta;
2. **el fondo se quita DESPUÉS de escalar**. Al reducir el logo 232→512, los
   píxeles del borde se mezclan con el fondo y vuelven a quedar claros;
   limpiarlos antes de escalar no sirve de nada;
3. el umbral va en 234, no en 250: cae el fondo `#EDF1F2` (237,241,242),
   que al escalar mezcla hasta 236… y también el marco blanco de dentro del
   dibujo. Ese marco es lo único que se pierde, y hacía falta: con el marco,
   el logo se veía con un recuadro claro sobre el fondo oscuro del
   instalador;
4. el resultado se comprueba de verdad: se pega sobre `#0E1626` y se mira.

Diapasitivas (`show.qml`, API 2 de Calamares): qué se está instalando, el
cristal y su deslizador, Meta+Espacio, y el modo ligero sin aceleración 3D.

## La secuencia

```
show:    welcome · locale · keyboard · partition · users · summary
exec:    partition · mount · unpackfs
         shellprocess@3xos        ← limpia el sistema copiado
         machineid · locale · keyboard · localecfg · fstab
         initcpiocfg · initcpio · users · displaymanager · networkcfg
         hwclock · services-systemd · bootloader
         shellprocess@3xos-post   ← tema y atajos del usuario
         umount
show:    finished
```

Diferencias con el `settings.conf` de ejemplo de Calamares, y por qué:

- **sin `dracut*`, `zfs` ni `luks*`**: la ISO no los trae;
- **`initcpiocfg` sólo asegura el hook de Plymouth**; el hook bueno ya viene en
  `/etc/mkinitcpio.conf.d/3xos-plymouth.conf` del sistema copiado;
- **`shellprocess@3xos` va justo después de `unpackfs`** y **`@3xos-post`
  después de `bootloader`**, para que el sistema arranque ya con el tema;
- **`unpackfs` excluye** `home/liveuser`, su `sudoers.d`, la caché y la base de
  datos de pacman.

### `shellprocess@3xos` (dentro del sistema instalado)

- `userdel -r liveuser` (con `|| true`: si el home ya no está, no para);
- borra las marcas del live `.config/3xos-escritorio-listo` y
  `.config/3xos-primera-vez`, para que el asistente de 3XOS sí corra en el
  primer arranque del sistema instalado;
- asegura la línea `%wheel` de sudoers;
- mete el hook de Plymouth si faltara;
- `/etc/hostname` = `3xos` y la línea de `/etc/hosts`.

### `shellprocess@3xos-post`

Copia `/usr/share/3xos/3xos-primer-arranque.desktop` al autostart del usuario
y le escribe, con `kwriteconfig6` como ese usuario: tema global
`org.3xos.liquidglass`, esquema de color `3XOS`, iconos `3xos` y
`_launch=Meta+Space` para el buscador. Cada orden acaba en `|| true`: si el
tema no estuviera, la instalación **no** se rompe.

## Otro error de fases anteriores, encontrado y corregido

`instalar-tema.sh` copiaba `tema/liquid-glass/colors/*.colors` dentro del
directorio del tema de Plasma, donde Plasma **no** los busca. Los esquemas se
leen de `/usr/share/color-schemes/`. Consecuencia: `plasma-apply-colorscheme
3XOS` (el botón de modo claro/oscuro del Centro de control) habría fallado, y
`3xos-post.conf` también. Ya se instalan como `/usr/share/color-schemes/3XOS.colors`
y `3XOSDark.colors`.

También se corregía que `build-iso.sh` instalaba el asistente como
`/usr/local/bin/3xos-primer-arranque` mientras el resto del sistema lo busca en
`/usr/share/3xos/`; ahora es el mismo sitio, y hay un `.desktop` de sistema
para que el instalador lo copie al usuario.

## Cómo se construye y se prueba

```bash
# en Arch, con base-devel y git
sudo pacman -S --needed archiso base-devel git python-pillow
sudo ./build-iso.sh

# sin instalador (ISO más rápida, para probar el escritorio):
sudo 3XOS_SIN_INSTALADOR=1 ./build-iso.sh

# sólo el instalador, sobre un airootfs ya montado:
./scripts/instalar-instalador.sh --destino /ruta/airootfs

# si Calamares ya está instalado y no se quiere compilar:
./scripts/instalar-instalador.sh --destino /ruta/airootfs --sin-compilar
```

En el live: doble clic en **Instalar 3XOS** del escritorio, o en una terminal
`pkexec calamares -d` (la `-d` deja el registro en `/tmp/calamares.log`).

## Verificación

| Comprobación | Resultado |
|---|---|
| Claves de `partition/bootloader/displaymanager/users/machineid/initcpiocfg/services-systemd/shellprocess/unpackfs/finished` contra Calamares 3.4.2 | verificadas en el código de origen (codeberg, rama `calamares`) |
| `branding.desc`: claves y `slideshowAPI: 2` | verificadas contra `src/branding/default/branding.desc` |
| `show.qml` frente a la API 2 (`Presentation`, `Slide`, `Timer`, `activatedInCalamares`) | verificado contra `src/branding/default/show.qml` |
| Los 13 .conf y `settings.conf` son YAML válido | **sí** (PyYAML 6.0.4) |
| Como `branding.desc` no empieza por `---`, que sea un mapa YAML | **sí** (dict, no string) |
| Todos los módulos de la secuencia existen en Calamares 3.4 | sí, por nombre |
| Las 2 instancias `shellprocess@…` apuntan a sus .conf | sí |
| `bash -n` de `build-iso.sh`, `instalar-instalador.sh`, `instalar-tema.sh` | **sí**, sin errores |
| `python` de `generar-branding.py` (AST) | sí, sin errores |
| Las 4 imágenes de marca | generadas y **miradas**: el logo sale limpio sobre fondo oscuro |
| **Instalar de verdad desde una ISO** | **NO PROBADO** |

### Lo que más puede fallar, en orden

1. **La ruta del squashfs** en `unpackfs.conf`
   (`/run/archiso/bootmnt/arch/x86_64/airootfs.sfs`). Con `install_dir="arch"` y
   arranque normal es esa; en un arranque por red, un USB con otro perfil o una
   ISO montada fuera de `/run/archiso`, no. Se comprueba con un `ls` en el live.
2. **Compilar Calamares**: depende de AUR y de Qt6; si `makepkg` falla, el
   mensaje del script dice qué clonar a mano.
3. **`userdel -r liveuser`**: si el usuario ya no existe, `|| true`; si el
   módulo devolviera error, la instalación se detiene en ese paso.
4. **`initcpiocfg` + `prepend: [plymouth]`**: si no encuentra el hook, avisa y
   sigue; el arranque no se rompe, el logo no sale.
5. **`sudo -u ${USER}` en `3xos-post`**: si Calamares sustituye `${USER}` por
   algo vacío (no debería, es el usuario creado en la página anterior), esas
   órdenes fallan pero acaban en `|| true`.

## Pendiente de ti

1. **EXPLOR**: sin su código o su paquete no puedo ponerlo de navegador por
   defecto ni cerrar su icono. Cuando lo tengas, entra en `instalar-tema.sh`
   (iconos) y en el `PKGS` de `build-iso.sh`.
2. **Arranque**: ¿la ISO tiene que arrancar sólo en UEFI, o también en BIOS?
   Ahora hace las dos (`bios.syslinux` + `uefi.systemd-boot`) y el instalador
   pone GRUB en el modo en que haya arrancado el live.
3. **Probarlo de verdad**: el paso que no puedo dar yo. Con
   `sudo ./build-iso.sh`, arrancar en VirtualBox y hacer una instalación real;
   si algo falla, `/tmp/calamares.log` dentro del live dice exactamente dónde.
