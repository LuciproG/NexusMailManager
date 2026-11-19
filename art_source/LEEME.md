# Arte pixel art con Krita

Esta carpeta guarda los dibujos originales (`.kra`). El juego no los lee directamente: un conversor los pasa a PNG en `art/`. Si falta una pieza, el juego sigue usando su aspecto actual, así que se pueden entregar de a poco.

## Lista de piezas
La lista completa, con nombre, tamaño, tanda y qué dibujar, está en `art/pieces.json`. Cada pixel del dibujo se ve como un cuadro de 4×4 en pantalla (`"pixel_scale": 4`).

Tanda 1, de prueba:

| Archivo | Lienzo | Qué es |
| --- | --- | --- |
| `icon_email.kra` | 32×20 | Icono de la bandeja y sello de los correos: un sobre. Se ve a 32 px de ancho en la barra lateral y a 64 px junto al remitente. |
| `panel_paper.kra` | 24×24 | Papel donde se lee el correo. Marco de 6 px; el centro se estira. |
| `button_allow.kra` | 32×16 | Botón PERMITIR, sin texto. Bordes de 4 px; el centro se estira. |

## Cómo dibujar en Krita
1. Abre la plantilla de `plantillas/` (por ejemplo `plantillas/panel_paper.png`) o crea un lienzo con el tamaño exacto de la tabla.
2. Activa la cuadrícula de 1 px (Ver → Mostrar cuadrícula) y usa un pincel de 1 px sin suavizado (los pinceles «Pixel Art» de Krita sirven).
3. En paneles y botones, la zona magenta de la plantilla es la que no se estira: esquinas y bordes. Dibuja el marco ahí y deja el centro liso o con un patrón que se pueda repetir.
4. Dibuja en una capa nueva y **borra la capa de la plantilla** antes de guardar. Las guías son semitransparentes y el conversor avisa si quedan.
5. Deja transparente lo que no sea dibujo (oculta la capa de fondo). Usa una paleta corta, de 16 a 24 colores, la misma en todas las piezas.
6. No cambies el tamaño del lienzo: para ver más grande, usa el zoom.
7. Guarda como `.kra` en esta carpeta, con el nombre exacto de la tabla (por ejemplo `art_source/panel_paper.kra`). Puedes usar todas las capas que quieras.

## Convertir y ver en el juego
Desde la carpeta del proyecto:

```bash
godot --headless --path . --script res://tools/import_art.gd
```

```bash
godot --headless --path . --import
```

El primero revisa cada `.kra` (nombre, tamaño, transparencia, bordes suavizados) y escribe `art/<nombre>.png`. El segundo hace que Godot reconozca los PNG nuevos. Abrir el proyecto en el editor de Godot también los importa.

Para crear las plantillas de otra tanda:

```bash
godot --headless --path . --script res://tools/import_art.gd -- --plantillas --tanda=2
```

## Botones con estados
`button_allow` basta para que funcione: con el mouse encima se aclara y al pulsarlo se oscurece. Si quieres dibujar esos estados, añade `button_allow_hover.kra` y `button_allow_pressed.kra`.

## Fuente pixel art
Opcional. Pon una fuente `.ttf` u `.otf` con licencia libre como `art/font.ttf` y el juego la usará en todos los textos, sin suavizado.
