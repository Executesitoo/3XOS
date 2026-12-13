# Imágenes de la marca del instalador

Las genera `scripts/instalar-instalador.sh` (con Pillow) a partir de:

- `recursos/logo-3xos.png` → `logo.png` (512×512) e `icono.png` (256×256)
- `fondos/fondo-3xos.png` → `fondo.png` (1920×1080, recortado)
- `bienvenida.png`: logo sobre el fondo, 640×360

No hay ninguna imagen de Apple: el logo y el fondo son los generados para 3XOS
(ver `fondos/generar-fondos.py` y la paleta azul #3162E5, menta #3DD6B1,
ámbar #FEBE3D).

Si falta alguna imagen, Calamares no arranca la marca: el script falla con un
mensaje claro antes de construir la ISO.
