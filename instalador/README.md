# Instalador de 3XOS (Calamares 3.4)

## Cómo se integra

`build-iso.sh` copia este directorio al airootfs del live:

```
/usr/share/calamares/settings.conf      ← sequence y marca
/usr/share/calamares/modules/*.conf     ← configuración de cada módulo
/usr/share/calamares/branding/3xos/     ← logo, fondo y diapositivas
/usr/share/applications/3xos-instalar.desktop
```

## Cómo se lanza

Doble clic en **Instalar 3XOS** del escritorio, o desde el menú del logo, o
`pkexec calamares -d` en una terminal (la `-d` escribe el registro de depuración
en `/tmp/calamares.log`, útil para depurar).

## Qué hace, paso a paso

| Página | Módulo | Notas |
|---|---|---|
| Bienvenida | welcome | Marca de 3XOS, sin enlaces de soporte inventados |
| Idioma | locale | |
| Teclado | keyboard | |
| Particionado | partition | Erase/alongside/manual; el usuario elige disco |
| Usuario | users | Grupo `wheel` con sudo |
| Resumen | summary | |
| Instalación | exec | Ver `settings.conf` |

Durante la ejecución, después de copiar el sistema (`unpackfs`),
`shellprocess@3xos` quita el usuario live, borra su marca de primera
configuración y asegura el hook de Plymouth. Al final,
`shellprocess@3xos-post` pone el tema global, el esquema de color, los iconos y
el atajo Meta+Espacio al usuario creado, y deja el asistente de 3XOS listo para
el primer arranque.

## Qué está verificado y qué no

**Verificado contra Calamares 3.4.2** (rama `calamares` de codeberg): los
nombres de módulo de `sequence`, las claves de `partition.conf`,
`bootloader.conf`, `displaymanager.conf`, `users.conf`, `machineid.conf`,
`initcpiocfg.conf`, `services-systemd.conf`, `shellprocess.conf`,
`unpackfs.conf`, `finished.conf` y `branding.desc`, y la API 2 de `show.qml`.

**No verificado:** ejecutar el instalador. Aquí no hay Arch, ni una ISO, ni
Calamares. Lo que más puede fallar, en orden:

1. **La ruta del squashfs** (`/run/archiso/bootmnt/arch/x86_64/airootfs.sfs`).
   Si la ISO se construye con otro `install_dir` o en otro medio, cambia.
   Se comprueba en un segundo con `ls` dentro del live.
2. **`userdel -r liveuser`** dentro del sistema copiado: si `unpackfs` excluye
   `/home/liveuser`, `userdel` puede quejarse por el home. Va con `|| true`,
   así que no para la instalación, pero conviene mirar el registro.
3. **`initcpiocfg` con `prepend: [plymouth]`**: si el módulo no encuentra el
   hook, avisa y sigue. El arranque no se rompe; el logo no sale.
4. **GRUB en BIOS**: la ISO arranca en BIOS (syslinux) y EFI (systemd-boot),
   pero `installHybridGRUB: false` significa que sólo se instala el que
   corresponde al modo de arranque del live.
5. **Calamares no está en los repos de Arch**: está en AUR (`calamares 3.4.2`).
   `build-iso.sh` lo compila con `USE_CALAMARES=1`.
