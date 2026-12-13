# 3XOS · versiones

La ISO de 3XOS no cabe en el repositorio (git no está hecho para archivos de
2 GB), así que se publica como **release** de GitHub. Aquí van las instrucciones
para hacerlo y el registro de versiones.

## Cómo publicar una ISO

La ISO se construye en Arch Linux (o en un contenedor archlinux) con
`sudo ./build-iso.sh`. Cuando la tengas:

```bash
# 1) subir el código (sin la ISO)
git add -A && git commit -m "3XOS 1.0" && git push

# 2) publicar la ISO como release
gh release create v1.0 iso/3xos-*.iso \
   --title "3XOS 1.0 «Liquid Glass»" \
   --notes "Primera ISO de 3XOS: Arch Linux + Plasma 6 con cristal, iconos Aero, tema, dock y buscador propios."
```

Sin `gh` instalado, desde la web: **Releases → Draft a new release → adjuntar la
ISO**. El límite por archivo es de 2 GB; una ISO de Plasma con Calamares ronda
1,6–2,2 GB, así que si se pasa hay que partirla en trozos:

```bash
split -b 1900m 3xos.iso 3xos.iso.part-
# y al descargarla:  cat 3xos.iso.part-* > 3xos.iso
```

## Estado real (importante)

La ISO **no se ha construido todavía**. El proyecto se ha desarrollado en Windows,
sin Arch Linux, sin VirtualBox y sin un PC de pruebas, así que:

- Los scripts (`build-iso.sh`, `cristal.sh`, `instalar-*.sh`, PKGBUILDs) están
  revisados en sintaxis, pero **nunca se han ejecutado**.
- El efecto de cristal, el tema, los plasmoids y el instalador **no se han probado**
  en un Plasma real.
- Lo que **sí** funciona y se ha probado: la maqueta del escritorio
  (`maqueta/index.html`), con ventanas, Explor, Kate, Archivos, Konsole, Tienda,
  Ajustes, Imágenes, Música, Correo, Calendario, Capturas y el lanzador de apps.

Cuando la ISO exista, se publicará aquí como release `v1.0` con su suma SHA-256.

## Registro

| Versión | Estado | Qué trae |
|---|---|---|
| 1.0 «Liquid Glass» | en desarrollo | Efecto de cristal con refracción, tema, iconos Aero, dock flotante, buscador Meta+Espacio, instalador Calamares |

## Nota

La ISO **todavía no se ha construido ni probado**: el proyecto se ha
desarrollado en Windows, sin Arch ni VirtualBox. Los scripts están comprobados
en sintaxis, pero el primer arranque real está por hacer.
