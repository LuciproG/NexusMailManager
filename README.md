# Nexus Mail Manager

Juego de inspección sobre ciberseguridad para Uninorte Gamers Fest, con presentación el 26 de noviembre de 2026. Inspirado únicamente en la mecánica de Papers, Please; arte, nombre e interfaz originales. Todo es una simulación ficticia: empresas, personas, dominios y datos son inventados.

## Estado
El motor y los Días 1 a 7 son jugables en el cliente de correo de NEXUS Administrative Group. [FABLE_PROMPT.md](FABLE_PROMPT.md) conserva el encargo inicial. La revisión del 12 de noviembre cambió la empresa, la interfaz y el cierre de los turnos. El encargo del 14 de noviembre añade variantes de correos y aplica las políticas acumuladas a cada correo; sustituye esos apartados del encargo inicial sin modificar FABLE_PROMPT.md. Los Días 5 a 7 combinan todas las reglas con eventos especiales, correos de seguimiento, posponer y comparar (ver [Días 5 a 7](#días-5-a-7-eventos-seguimientos-posponer-y-comparar)).

## Concepto y ciclo
El jugador es analista en la puerta de entrada digital de la empresa ficticia NEXUS Administrative Group. Inspecciona solicitudes una por una y decide PERMITIR o BLOQUEAR.

1. Cada día empieza en el cliente de correo con un correo URGENTE de José Bell: el texto del día, las reglas nuevas, las novedades, cuántos correos hay en cola y el límite de errores. Las reglas se acumulan. La bandeja se abre con **Entendido: abrir la bandeja**, y el correo de instrucciones queda en la lista para releerlo durante el turno. Sustituye a la pantalla de briefing del encargo inicial.
2. El reglamento y el directorio de empleados y cuentas empresariales se pueden consultar en cualquier momento. El directorio se abre en un panel lateral, junto al correo que estás leyendo (o los dos que comparas), y se cierra con **Cerrar**, con la bandeja o volviendo a pulsar **Directorio**. La pestaña **Referencias** solo aparece si una regla activa necesita esas listas.
3. Abre los mensajes, inspecciona la dirección completa o la ficha adjunta y tramita la solicitud en turno. Puedes consultar otros mensajes y volver al pendiente. Cada decisión recibe la misma confirmación. El saldo y las incidencias se registran internamente.
4. Cuando se vacía la cola, José Bell escribe desde `jose.bell@nexus-asg.com`. Sin errores envía un reconocimiento. Con uno o dos pide explicaciones. Al tercer error de cualquier tipo el despido queda decidido y se comunica al cierre. La carta combina una de cuatro aperturas por resultado, unas frases sobre los eventos, reclamos, reintentos y aplazamientos que de verdad ocurrieron en el turno, y un cierre propio del día. Desde el correo puedes reintentar, volver al menú o continuar al día siguiente si conservas el puesto.

| Día | Regla nueva | Solicitudes |
| --- | --- | --- |
| 1 | Dominio oficial y dirección completa registrada en el directorio, disponible desde hoy | Correos con imitaciones antes y después de @ |
| 2 | Se añade la clave y la correspondencia del código con la misma ficha del directorio | Correos con clave e imitaciones de direcciones |
| 3 | Se suman ubicación y hora de la sesión de envío al dominio y la clave | Correos con clave, ubicación y hora |
| 4 | Cada adjunto debe tener una extensión aprobada; se conservan las reglas anteriores | Correos con y sin archivos |
| 5 | Sin regla nueva: todas a la vez. Se puede posponer | Avalancha, ejecutivos con prisa y remitentes conocidos con datos sospechosos |
| 6 | Sin regla nueva. Se pueden comparar dos correos | Mensajes gemelos, falsas correcciones y conversaciones secuestradas |
| 7 | Sin regla nueva | Reclamos tras un bloqueo y ataques que corrigen sus fallos en nuevos intentos |

## Cómo ejecutarlo
Requiere Godot 4.7.2 (versión estándar, no .NET).

1. Abre Godot, pulsa **Importar** y elige el archivo `project.godot` de este repositorio.
2. Espera a que termine la primera importación y pulsa **F5** (Ejecutar proyecto).

En la PC de presentación, abre `play.cmd` para jugar o `editor.cmd` para editar. Ambos están en la carpeta local `2026-11-12/ten/outputs` y usan este repositorio.

El juego se maneja solo con el mouse. El menú principal ocupa toda la pantalla con la ilustración del escritorio del analista (`art/menu_scene.png`, 160×90 mostrada a ×12). La escena se anima sin arte adicional (`scripts/ui/menu_scene_motion.gd`): el aviso del monitor destella y el sobre salta de vez en cuando; la pantalla respira con una línea de barrido; las ventanas de la ciudad se apagan y encienden, las nubes se desplazan tras los edificios y a veces cruza un avión y los sellos PERMITIR y BLOQUEAR golpean la mesa por turnos; parpadean la baliza de la antena y el piloto del monitor y sale vapor de la taza. Los botones del menú suben uno tras otro al abrirlo; al pasar el ratón muestran una flecha de píxeles y una franja de luz (`scripts/ui/menu_button_fx.gd`), la sección abierta conserva la flecha, destellan al pulsarlos y el borde de Nuevo turno late para invitar a jugar. Los efectos se localizan por los colores del dibujo; si un color deja de aparecer, ese efecto no se ve. Arriba aparecen el logo y una línea de terminal que se escribe sola; abajo, la fila de opciones (Nuevo turno, Elegir día, Cómo jugar, Créditos, Configuración y Salir). Elegir día, Cómo jugar, Créditos y Configuración se abren en un panel central sobre la escena oscurecida, y se cierran con Volver o Esc. Nuevo turno empieza en el Día 1; Elegir día permite saltar a cualquier día.

**Configuración.** Disponible en el menú principal y, durante la partida, en **Esc → Configuración**. Incluye pantalla completa sin bordes (no exclusiva), formato **16:9** o **16:10** y una opción de accesibilidad para sustituir la fuente pixelada por la sans serif integrada en Godot. Los cambios se aplican al instante y se guardan en `user://settings.cfg`, sin reiniciar el turno ni perder la selección. Al desactivar pantalla completa vuelve a una ventana con bordes. El formato mantiene sus proporciones; si no coincide con el monitor aparecen bandas negras. La primera ejecución usa ventana, 16:9 y fuente pixelada. Esc o Volver regresan al menú desde el que se abrió la configuración; desde la pausa, otro Esc vuelve al juego.

Desde una terminal, con el ejecutable de Godot en el PATH como `godot`:

```bash
godot --path . --import
```

```bash
godot --path .
```

## Pruebas
La primera vez hay que importar el proyecto (`godot --headless --path . --import`).

Pruebas de validadores, datos y lógica del turno:

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

Prueba de interfaz, que recorre el juego completo pulsando los botones reales (los siete días con decisiones perfectas, el uso de POSPONER, COMPARAR y el directorio lateral con el mouse, un turno con tres errores, un reintento y una advertencia al completar la cola; también comprueba que la carta más larga posible quepa sin desplazar):

```bash
godot --headless --path . -- --smoke-test
```

Ambas terminan con código 0 si todo pasa y 1 si algo falla. Sin `--headless`, la prueba de interfaz acepta `--screenshots=<carpeta>` para guardar las pantallas en una carpeta existente y `--capture-size=1280x720` o `--capture-size=1920x1080` para fijar y verificar su resolución.

El recorrido acepta también `--sans-font`, `--aspect-tall` y `--capture-size=1280x800` para comprobar la fuente alternativa y el formato 16:10. La prueba específica de configuración comprueba ambos accesos con clics, el bloqueo de decisiones detrás del panel, la conservación del turno, los valores guardados y la recuperación ante valores inválidos. Ejecútala con ventana para verificar además el modo real de pantalla completa:

```bash
godot --path . -- --settings-test --capture-size=1280x720
```

Los recorridos `--smoke-test` y `--settings-test` ignoran las preferencias personales y no las sobrescriben. La prueba de persistencia usa un archivo temporal en `.godot/`.

La revisión del Día 4 pasó 3289 comprobaciones automáticas y el recorrido completo de los cuatro días sin ventana y con renderizado a 1280×720 y 1920×1080. La revisión de los Días 5 a 7 pasó 10578 comprobaciones y el recorrido de los siete días sin ventana; los días nuevos se jugaron además con ventana a 1280×720. Tras el pulido de cartas, referencias, códigos `NX-` y directorio lateral pasan 13935 comprobaciones y el recorrido de interfaz sin ventana y con ventana a 1280×720 y 1920×1080. Las capturas en `docs/screenshots/` corresponden a la interfaz anterior.

Las pruebas de datos revisan también el contenido: que cada clave de texto exista en la traducción, que cada solicitud tenga los campos de su tipo y que la decisión calculada por los validadores coincida con el campo `expected`. Conviene ejecutarlas después de añadir contenido.

## Estructura de carpetas

```
project.godot            Configuración del proyecto (1920x1080, escalado, autoloads)
scenes/main.tscn         Escena principal
art/                     Todo el arte: iconos SVG, palette.json (colores) y pieces.json (piezas pixel art)
art_source/              Dibujos originales de Krita (.kra), plantillas y guía para dibujar (LEEME.md)
tools/import_art.gd      Conversor de .kra a las piezas PNG de art/
data/                    Contenido del juego en JSON
  game_config.json       Recompensas, penalizaciones, umbral de despido y aperturas de las cartas
  company.json           Nombre, dominio oficial y política de contraseñas
  employees.json         Directorio de empleados y cuentas empresariales
  rules.json             Reglas: validador, tipos de solicitud, gravedad y textos
  request_types.json     Tipos de solicitud: icono y campos que se muestran
  references.json        Listas de consulta que piden las reglas opcionales (software aprobado, emisores)
  days.json              Orden de los días
  days/day_01.json ...   Un archivo por día: briefing, regla nueva y solicitudes
i18n/translations.csv    Único archivo con todo el texto visible (columna "es")
scripts/core/            Carga de datos, traducción, arte, sesión del turno, utilidades
scripts/rules/           Un validador por regla y su interfaz común (rule_validator.gd)
scripts/ui/              Menú y cliente de correo (instrucciones del día, turno y cierre)
tests/                   Pruebas automáticas
```

## Cómo añadir contenido
Nada de esto requiere tocar código. El texto visible va en `i18n/translations.csv` como una fila `CLAVE,"Texto"`; en los JSON se escribe la clave. Los nombres propios, direcciones, ciudades y claves ficticias se escriben directamente en el JSON.

### Añadir una solicitud
1. Abre el archivo del día, por ejemplo `data/days/day_01.json`.
2. Copia una solicitud existente del mismo tipo dentro de `"requests"` y cambia sus valores:

```json
{
  "id": "d1_r11", "type": "email", "expected": "block",
  "fields": {
    "sender_name": "Tesorería",
    "sender_address": "tesoreria@nexus-pagos.example",
    "subject": "D1_R11_SUBJECT",
    "body": "D1_R11_BODY"
  }
}
```

3. El `"id"` debe ser único. `"expected"` es opcional (`"allow"` o `"block"`): el juego no lo usa para decidir, pero las pruebas avisan si los validadores llegan a otra conclusión.
4. Añade los textos a `i18n/translations.csv`:

```
D1_R11_SUBJECT,"Pago pendiente"
D1_R11_BODY,"Tenemos un pago retenido a tu nombre. Confirma tus datos hoy."
```

5. Ejecuta las pruebas.

Los campos de cada tipo están en `data/request_types.json`. Opcionales en cualquier solicitud: `"severity"` (`"grave"` o `"minor"`) para cambiar la gravedad de permitirla por error, `"documents"` para adjuntar documentos y `"verifications"` para botones que revelan una comprobación.

### Variantes y políticas acumulativas
Cada solicitud puede incluir `"variants": [...]`: una lista de correos completos alternativos, con identificadores únicos. Al iniciar o reintentar, se elige al azar el original o una variante para cada posición y después se baraja la cola. Así se mantienen 10, 11, 13 y 20 correos por día y cambia su contenido, no solo el orden. Una selección aleatoria puede coincidir con otra anterior.

Al armar la cola se evita repetir el mismo asunto dentro de un día. Para que todas las variantes puedan salir, cada opción de un día (original o variante) debe tener un `subject` distinto al de las demás solicitudes de ese día; las pruebas lo comprueban. Los asuntos y cuerpos genéricos reutilizables son las claves `MAIL_CASE_n_SUBJECT` y `MAIL_CASE_n_BODY` del CSV.

En los Días 1 a 3 hay dos alternativas por cada correo bloqueable: 36 correos falsos adicionales en los Días 1 a 3. El Día 4 incluye una variante para sus primeros 18 correos. Cada variante debe conservar una dificultad comparable y su `expected` se comprueba automáticamente. Tanto originales como variantes se validan en las pruebas.

Desde el Día 1, la dirección completa debe figurar en el directorio. Desde el Día 2, cada correo necesita `employee_id` y `mail_key`; el código identifica una ficha y la dirección completa debe corresponder a ella. Desde el Día 3 también necesita `location` y `time`. No basta con cumplir la regla nueva: todas las vigentes deben pasar. Los campos opcionales del tipo `email` permiten que el Día 1 y las cartas de Bell no muestren datos que no necesitan; los validadores rechazan los campos ausentes cuando la regla ya está activa.

Los Días 1 a 7 incluyen además diez variantes de identidad por día (70 en total), repartidas entre las solicitudes bloqueables. Conservan el dominio oficial y, desde el Día 2, la clave correcta: el único fallo es la dirección de la persona. Hay nombres invertidos como `BellJosé@nexus-asg.com`, puntos omitidos, guiones, letras omitidas o duplicadas y sufijos. Corregir la dirección según la ficha basta para que cumplan todas las políticas del día. Se mantiene la comparación existente sin distinguir mayúsculas y sin espacios exteriores; no se aceptan alias ni cambios de puntuación. No cambian el tamaño de la cola ni las decisiones esperadas de sus posiciones.

Además, cada día incluye cinco alternativas legítimas de cuentas empresariales y diez falsas: cinco alteran la parte anterior a `@` y cinco el dominio. Son 70 falsificaciones adicionales en los siete días, con asuntos y cuerpos propios. Se mantienen los correos anteriores y no se sustituyen cadenas de seguimiento.

La regla única del Día 1 es `sender_identity`: comprueba primero el dominio oficial y después la dirección completa en el directorio. `sender_domain` sigue disponible como comprobador independiente, pero no se presenta como otra regla de la campaña.

### Adjuntos del Día 4
La regla `file_extension` acepta únicamente `.pdf`, `.docx`, `.xlsx`, `.pptx`, `.png`, `.jpg` y `.txt`, sin distinguir mayúsculas. Cualquier otra extensión se rechaza, incluidas `.exe`, `.cmd`, `.py`, `.bat`, `.scr`, `.js` y `.vbs`. Se comprueba la última extensión: `informe.pdf.exe` se bloquea. Un archivo sin extensión también se rechaza.

Los archivos se describen en `documents`, con un identificador único y un campo `file_name`. La ficha del remitente es independiente de estos archivos. Omite `documents` o usa `[]` en correos sin archivos; las demás reglas siguen vigentes. Todos los adjuntos deben cumplir la política. Son nombres ficticios, sin archivos ejecutables reales.

```json
"documents": [{"id": "attachment", "title": "DOC_MAIL_FILE", "fields": [
  {"key": "file_name", "label": "FIELD_FILE_NAME", "value": "informe.pdf"}
]}]
```

El Día 4 mezcla correos legítimos e intrusivos con y sin archivos, archivos con doble extensión y varios adjuntos. La política sustituye la comprobación de hashes prevista para este día en el encargo inicial; el validador de hashes queda disponible como recurso opcional.

### Actualización del directorio

Cuatro empleados cambian de identidad conservando sus perfiles: Andrés Polo pasa a Luis Gutiérrez; Julián Mercado, a Samuel Redondo; Mateo Charris, a Francisco Alzate; y Tomás Ariza, a Luciano Vengoechea. Sus correos, imitaciones y firmas se actualizan en los siete días.

Se añaden al directorio Samuel Gil, Julián De Arco, Jorge Jaime, Esteban Barraza y Juan Martínez, con códigos `NX-1012` a `NX-1016`. José Bell, los departamentos y las cuentas empresariales se conservan. Los nombres nuevos están en el CSV de traducción.

### Añadir un empleado
1. Abre `data/employees.json` y copia un empleado dentro de `"employees"`:

```json
{
  "id": "NX-1017", "name": "EMPLOYEE_PAOLA_CANTILLO", "role": "ROLE_ANALYST", "department": "DEPT_IT",
  "email": "paola.cantillo@nexus-asg.com", "phone": "Ext. 117", "mail_key": "NX-4821",
  "locations": ["Barranquilla"], "shift_start": "08:00", "shift_end": "17:00"
}
```

2. El `"id"` debe ser único y el correo debe usar el dominio oficial. Las horas van en formato `HH:MM` de 24 horas; un turno nocturno se escribe tal cual (`"22:00"` a `"06:00"`).
3. Añade el nombre al CSV (`EMPLOYEE_PAOLA_CANTILLO,"Paola Cantillo"`). Si usas un cargo o un área nuevos, añade también su fila al CSV (`ROLE_ANALYST,"Analista de seguridad"`).
4. Añade su retrato a `art/pieces.json` (`"portrait_paola_cantillo": { "kind": "portrait", "size": [16, 16], "batch": 6, "optional": true, "employee": "NX-1017" }`); las pruebas exigen uno por empleado.

### Cuentas empresariales
El directorio incluye Recursos Humanos (`rrhh@nexus-asg.com`), Soporte (`soporte@nexus-asg.com`), Nómina (`nomina@nexus-asg.com`), Seguridad (`seguridad@nexus-asg.com`) y Tesorería (`tesoreria@nexus-asg.com`). Tienen códigos `NX-2001` a `NX-2005`, claves propias desde el Día 2 y perfiles de ubicación y horario desde el Día 3. Siguen las mismas políticas que las personas.

Se añaden en la lista `employees` de `data/employees.json`, conservando el esquema y las API existentes. Usa una clave de traducción en `name` y `ROLE_BUSINESS_ACCOUNT` en `role`; define el nombre visible en el CSV. Los identificadores de personas existentes no cambian. El nombre mostrado por un correo no basta para autorizarlo: hay que comprobar su dirección y, desde el Día 2, el código y la clave de la misma ficha.

### Añadir un día
1. Crea `data/days/day_05.json` copiando un día existente:

```json
{
  "id": 5,
  "title": "DAY_5_TITLE",
  "letter_closing": {
    "recognition": "BELL_CLOSING_D5_RECOGNITION",
    "warning": "BELL_CLOSING_D5_WARNING",
    "dismissal": "BELL_CLOSING_D5_DISMISSAL"
  },
  "briefing": "DAY_5_BRIEFING",
  "new_rules": ["certificate"],
  "requests": []
}
```

`"letter_closing"` es el último párrafo de la carta de José Bell para cada resultado del día.

2. En `"new_rules"` pon el `id` de la regla que empieza ese día (los ids están en `data/rules.json`). Las reglas de los días anteriores siguen vigentes solas.
3. Llena `"requests"` mezclando solicitudes legítimas y amenazas, y asegúrate de que cada correo tenga los datos de todas las reglas vigentes.
4. Añade el archivo al final de la lista en `data/days.json`.
5. Añade `DAY_5_TITLE`, `DAY_5_BRIEFING` y los textos de las solicitudes al CSV.
6. Ejecuta las pruebas. El día aparece solo en el menú.

Opcionales del día: `"shuffle": true` baraja la cola y `"date": "AAAA-MM-DD"` cambia la fecha de «hoy» que usan los certificados.

### Días 5 a 7: eventos, seguimientos, posponer y comparar
Los Días 5 a 7 no añaden reglas: combinan dominio, clave, ubicación, hora y adjuntos en cada correo y suben la dificultad con eventos especiales. Todo se define en el archivo del día.

| Día | Novedad | Eventos del banco | Eventos por turno |
| --- | --- | --- | --- |
| 5 | Posponer | Avalancha, ejecutivos con prisa, remitentes conocidos con un dato cambiado | 2 de 3 |
| 6 | Comparar | Mensajes gemelos, falsas correcciones, conversación secuestrada | 3 de 5 |
| 7 | Reclamos y reintentos | Avalancha, gemelos, presión, conversación secuestrada, falsa corrección | 3 de 5 |

**Eventos.** `"events"` es el banco de eventos del día y `"event_count"` cuántos se eligen al azar en cada turno. Sus correos no están en la bandeja al empezar: llegan durante el turno y pasan al frente de la cola.

**Tope de correos por día.** Un turno tiene como máximo 10 correos (`"mail_limit"` en `data/game_config.json`), o 15 si salió una avalancha (`"avalanche_mail_limit"`). Cuentan los eventos y el peor caso de los seguimientos (reclamos y reintentos), así que el tope se cumple decida lo que decida el jugador. `GameSession` elige primero los eventos y luego las plantillas al azar hasta llenar el tope; por eso no todas las plantillas salen en cada turno. Además garantiza, sin mostrarlo al jugador, al menos 2 fraudes de la regla nueva del día (en los Días 5 a 7, que no traen regla nueva, al menos 2 fraudes de cualquier regla) entre la bandeja inicial y los eventos.

```json
{
  "id": "d5_e1", "placement": "burst", "notice": "EVENT_BURST_NOTICE",
  "letter": { "ok": "BELL_EVENT_BURST_OK", "missed": "BELL_EVENT_BURST_MISSED" },
  "requests": [ { "id": "d5_e1_a1", "type": "email", "expected": "allow", "fields": { } } ]
}
```

- `"placement": "burst"`: todos los correos llegan juntos. `"avalanche": true` marca la avalancha (`d5_e1`, `d7_e1`), que sube el tope de correos del día.
- `"placement": "spread"`: llegan en orden, con otros correos entre ellos (gemelos, hilos, correcciones).
- `"notice"` es opcional: la clave del aviso que se muestra al llegar, con `{count}`. Sin ella se usa un aviso genérico.
- `"letter"`: frases para la carta de cierre si el evento llega al turno. `"ok"` se usa si todos sus correos se resolvieron bien según el historial real y `"missed"` si alguno no. Los eventos que no salieron no se mencionan.

**Correos de seguimiento.** Cualquier solicitud puede llevar `"follow_ups"`: correos que llegan después de la decisión del jugador.

```json
"follow_ups": [
  { "when": "blocked", "delay": 2,
    "letter": { "ok": "BELL_FOLLOW_COMPLAINT_OK", "missed": "BELL_FOLLOW_COMPLAINT_MISSED" },
    "request": { "id": "d7_r05_c1", "type": "email", "expected": "allow", "fields": { } } }
]
```

- `"when"`: `"blocked"`, `"allowed"` o `"any"`. Depende de lo que hizo el jugador, no de si acertó, así que la llegada del correo no revela el resultado. Por eso hay reclamos tanto de remitentes legítimos como de atacantes.
- `"delay"`: cuántas decisiones después llega.
- Un seguimiento puede tener sus propios `"follow_ups"`: así se encadenan los reintentos de un atacante que corrige un fallo cada vez.
- `"letter"` (opcional): frases para la carta. Los seguimientos con la misma frase forman un grupo junto con los correos que los originaron (varios reclamos, una cadena de reintentos) y se mencionan una sola vez, solo si llegaron.

**Carta de cierre.** `game_config.json` guarda cuatro aperturas por resultado en `"bell_letters"`, las frases de aplazamiento en `"bell_postponed"` y el máximo de frases de contexto en `"bell_context_limit"` (3, para que la carta quepa sin desplazar; los eventos tienen prioridad sobre los aplazamientos). La sesión compone la carta al cerrar el turno y la guarda en el resumen, así que releerla no la cambia y reintentar empieza de cero.

**Posponer.** `"postpone_limit": 3` permite enviar la solicitud en turno al final de la cola ese número de veces por día. No cuenta como decisión y ningún correo queda sin resolver. Sin la clave, o con 0, el botón no aparece.

**Comparar.** `"compare": true` muestra el botón COMPARAR: abre junto al correo en turno cualquier otro de la lista, para buscar la diferencia entre dos mensajes parecidos.

**Novedades del día.** `"notes": [{ "title": "CLAVE", "text": "CLAVE" }]` añade avisos que no son reglas al correo de instrucciones de José Bell.

**Límite de errores por día.** `"dismissal_error_limit"` en un día sustituye el valor de `game_config.json`.

Cada correo de un evento o de un seguimiento es una solicitud completa: necesita `id` único y admite `expected`, que las pruebas comprueban igual que en las demás.

### Reglas disponibles sin usar
Los validadores `password_policy`, `file_hash`, `certificate`, `two_factor` y `callback` y sus tipos de solicitud siguen en el proyecto con pruebas, pero ningún día los usa. Para activar uno, añade su `id` a `"new_rules"` en un día y escribe solicitudes de su tipo.

Las reglas que necesitan listas de `references.json` lo declaran en `rules.json` con `"references"`: `file_hash` pide `approved_software` y `certificate` pide `trusted_issuers`. La pestaña **Referencias** aparece solo si alguna regla activa acumulada pide una lista, y muestra solo esas secciones (`"source"` en `references.json`). Con los Días 1 a 7 actuales no aparece.

Ejemplo de solicitud 2FA con el panel del dispositivo:

```json
{
  "id": "d8_r01", "type": "two_factor", "expected": "block",
  "fields": { "employee_name": "Sara Benítez", "employee_id": "NX-1005", "twofa_code": "482913" },
  "documents": [
    { "id": "device_panel", "title": "DOC_DEVICE_PANEL",
      "fields": [ { "key": "code", "label": "FIELD_DEVICE_CODE", "value": "482931" } ] }
  ]
}
```

Ejemplo de llamada con verificación (el botón revela el texto de `"result"`; `"confirms"` indica si la persona real confirma la solicitud):

```json
{
  "id": "d8_r02", "type": "call", "expected": "block",
  "fields": { "caller_name": "Valentina Rojas", "caller_number": "Número oculto", "call_request": "D8_R02_REQUEST" },
  "verifications": [
    { "id": "callback", "label": "VERIFY_CALLBACK", "result": "D8_R02_CALLBACK", "confirms": false }
  ]
}
```

### Añadir una regla nueva (requiere código)
1. Crea un script en `scripts/rules/` que extienda `rule_validator.gd` y sobrescriba `validate(request, context)`, devolviendo `passed()` o `failed("CLAVE_DEL_MOTIVO", {...})`.
2. Regístrala en `data/rules.json` y, si usa un tipo de solicitud nuevo, descríbelo en `data/request_types.json`.
3. Añade casos válidos e inválidos en `tests/test_validators.gd`.

### Añadir inglés
Agrega una columna `en` al encabezado de `i18n/translations.csv` y su texto en cada fila. El idioma activo se elige en `scripts/core/loc.gd` (`DEFAULT_LOCALE`); todavía no hay selector de idioma en el menú.

### Reemplazar el arte
Pon en `art/` un archivo con el mismo nombre que el que quieres reemplazar (`png`, `svg`, `webp` o `jpg`; si hay varios, gana el `png`). Los colores de toda la interfaz están en `art/palette.json`.

**Menú de pausa.** En el cliente de correo, Esc abre un panel con Continuar, Configuración, Menú principal y Salir sobre la pantalla oscurecida (`scripts/ui/pause_menu.gd`, abierto desde `main.gd`). Usa el panel y los botones dibujados de siempre. Esc o Continuar lo cierran; mientras está abierto, incluida su configuración, no se puede decidir ningún correo.

**Sello de decisión y sonidos.** Al pulsar PERMITIR o BLOQUEAR, una foto del correo decidido queda encima del panel de lectura, cae un sello PERMITIDO o BLOQUEADO y la foto se desliza dejando ver el correo siguiente (`scripts/ui/decision_stamp.gd`). La sesión avanza al instante: el sello no bloquea el ratón y, si decides antes de que termine, el nuevo cae sin foto. Los sonidos los genera por código el autoload `Sfx` (`scripts/core/sfx.gd`): `stamp_allow`, `stamp_block`, `mail` (correos nuevos), `click` (botones del menú), `day_end` y `dismissed` (al cerrar el turno). Para reemplazar uno, pon un `.wav` u `.ogg` con ese nombre en `audio/`. El sello y los sonidos dependen solo del botón pulsado, nunca de si la decisión fue correcta.

**Pixel art dibujado a mano.** `art/pieces.json` lista las piezas que se pueden dibujar (iconos, paneles y botones), con su tamaño real, su tanda y qué representan. Los dibujos se hacen en Krita, se guardan como `.kra` en `art_source/` y se convierten con `tools/import_art.gd`; la guía completa para dibujar está en [art_source/LEEME.md](art_source/LEEME.md).

- Cada pieza se dibuja a tamaño real y el juego la agranda `"pixel_scale"` veces (4) sin suavizado.
- Un panel (`"box"`) sustituye el rectángulo plano de ese color de la paleta; un botón (`"button"`) sustituye el estilo de PERMITIR, BLOQUEAR o de los botones comunes. Se dibujan como marcos de nueve partes: las esquinas (`"slice"` píxeles) quedan fijas y los bordes y el centro se repiten.
- Si falta una pieza, el juego conserva su aspecto actual. Si falta el estado con el mouse encima o pulsado de un botón, se aclara u oscurece el normal.
- `art/font.ttf` u `art/font.otf`, si existe, se usa como fuente de toda la interfaz. La fuente elegida es **Pixelify Sans** (licencia SIL OFL 1.1, texto en `art/font_licencia.txt`), con las ligaduras desactivadas («fi» se veía como una «A») y suavizado en grises para que ninguna letra se deforme.
- Los iconos dibujados se muestran al mayor múltiplo entero de su ancho que quepa: 32 px en la barra lateral y 64 px junto al remitente. El sobre (`icon_email`) mide 32×20 para admitir más detalle.
- **Retratos (`"kind": "portrait"`, tanda 6).** Cada empleado y cuenta empresarial tiene una pieza de 16×16 (`portrait_camila_ortega`, `portrait_account_payroll`…) enlazada por su código en `"employee"`. El retrato sustituye al sobre junto al remitente (a ×3, 48 px, para que los correos largos de José Bell quepan a 1280×720) y acompaña al nombre en el directorio (a ×4). Si falta el dibujo, se usa el sobre.
- El retrato sigue **al nombre que dice el correo**, nunca a su dirección: un ataque con el nombre de un empleado muestra su cara, así el retrato no delata el resultado. `"also"` añade claves de nombres que imitan a una cuenta (`SENDER_SUPPORT`, «Soporte NEXUS», usa el símbolo de Soporte). Una prueba exige que todo remitente de los siete días tenga retrato; al añadir un remitente nuevo hay que darle uno.
- Ya están dibujadas por Krex69 la tanda 1 (papel del correo, sobre y PERMITIR) y BLOQUEAR. Sus dibujos de origen están en `art_source/`; `art_source/versiones/` guarda versiones alternativas que el conversor no procesa.

## Tecnología y convenciones
- Godot 4.7.2, renderizador de compatibilidad.
- Texto del juego, datos JSON, comentarios, README y mensajes de commit en español.
- Variables, funciones, clases y archivos con nombres en inglés.
- Resolución de referencia 1920×1080 (16:9) o 1920×1200 (16:10), con escalado `canvas_items` que conserva las proporciones; solo mouse, con Esc opcional para abrir la pausa.

## Decisiones tomadas
- **Interfaz construida por código.** Las pantallas se arman en GDScript en lugar de escenas `.tscn` hechas a mano, para poder generarlas y probarlas sin el editor. Solo existe `scenes/main.tscn`.
- **La decisión correcta se calcula, no se escribe.** El juego aplica los validadores de las reglas vigentes a cada solicitud. `expected` solo sirve para que las pruebas detecten errores de contenido.
- **Traducción cargada en tiempo de ejecución.** `translations.csv` se lee directamente y se registra en `TranslationServer`, sin el importador de Godot, para que siga siendo un único archivo editable. Si una clave no existe se muestra el texto tal cual, así que un JSON también admite texto literal.
- **Dominio oficial.** Los validadores comparan la dirección con `nexus-asg.com`. Las falsificaciones incluyen sustituciones (`nexus-a5g.com`), sufijos y dominios distintos. El cliente trata todas las direcciones como texto.
- **Gravedad por regla.** Dejar pasar un correo con dominio, identidad, clave o sesión incorrectos es brecha grave. Se ajusta con `"severity"` en `rules.json` o en una solicitud.
- **Economía.** +20 créditos por acierto, -15 por bloqueo erróneo, -25 por el primer incidente del día, -50 por el segundo, y así sucesivamente. Todo está en `game_config.json`.
- **El turno termina** únicamente al vaciar la cola. La carta se arma con fragmentos en lugar de cartas completas: cuatro aperturas por resultado, frases de contexto por tipo de evento y seguimiento, y un cierre por día y resultado. Usa el historial real de la sesión, nunca el campo `expected`.
- **Códigos de empleado `NX-`.** Todos los empleados usan `NX-` más su número (`NX-1001` a `NX-1016`). Es un campo distinto de la clave de correo (`mail_key`), aunque ambos empiecen igual. Los códigos inexistentes a propósito (`NX-1042`, `NX-1099`) siguen sin ficha.
- **Directorio lateral.** Consultarlo no oculta el correo: ocupa el lugar de la lista de mensajes y comparte el ancho con el panel de lectura.
- **Claves ficticias de verificación.** Se muestran en el directorio desde el Día 2 y se comparan de forma exacta. No son contraseñas de acceso. El validador de contraseñas y su medidor se conservan como recursos opcionales, fuera de los Días 1 a 4.
- **Selección de día en el menú** para poder mostrar cualquier día en la feria. El saldo se acumula solo al avanzar de un día al siguiente.
- **Días 5 a 7 sin reglas nuevas.** La dificultad sube por volumen, por combinar todas las reglas y por eventos elegidos al azar en cada turno. Sustituyen a los días de certificados, 2FA y llamadas previstos en el encargo inicial, cuyos validadores se conservan sin usar.
- **Los correos nuevos pasan al frente de la cola**, detrás de los que llegaron antes, para que una avalancha interrumpa de verdad y los hilos conserven su orden.
- **Los seguimientos dependen de la decisión, no del acierto.** Tanto los remitentes legítimos como los atacantes reclaman tras un bloqueo, de modo que recibir un reclamo no revela si la decisión fue correcta.
- **Posponer tiene usos limitados** (3 o 4 por día) y no evita decidir: la solicitud vuelve al final de la cola.
- **Comparar no señala la diferencia.** Solo pone dos correos lado a lado; encontrarla es tarea del jugador.
- **Sin dependencias externas.** Las pruebas usan un ejecutor propio en `tests/`.

## Problemas conocidos
- **Exportación.** Hay que incluir los archivos de datos con el filtro `*.json` en «Recursos» del ajuste de exportación; de lo contrario el juego exportado no encuentra `data/` ni `art/palette.json`. Para macOS universal o arm64, Godot exige `textures/vram_compression/import_etc2_astc=true` (ya activado en `project.godot`). La app de macOS no está notarizada: la primera vez se abre con clic derecho → Abrir. Versiones publicadas: `v1.0.0` (Windows) y `v1.0.0-mac` (macOS).
- **Sin guardado de progreso.** Al volver al menú el saldo se reinicia.
- **Sin tutorial interactivo.** Fuera del menú principal, la única animación es el sello de decisión.
- **Al cerrar el recorrido de interfaz con un sonido en curso**, Godot avisa de dos objetos de audio sin liberar. Solo ocurre al salir y no afecta al juego.
- **Los Días 5 a 7 no se han probado con jugadores.** El despido sigue a los tres errores aunque esos días tienen entre 19 y 30 correos; puede resultar demasiado exigente.
- **Directorio y comparación.** Activar COMPARAR cierra el directorio para mostrar la lista. Después se puede volver a abrir el directorio conservando ambos correos. Releer las instrucciones sale de la comparación. El segundo clic de un doble clic se ignora para evitar decisiones y navegación accidentales.
- **Código de empleado y clave de correo pueden coincidir en texto.** La clave `NX-1005` de Camila Ortega se parece al código `NX-1005` de Sara Benítez. Son campos distintos y los validadores no los confunden, pero un jugador podría hacerlo. No se cambiaron claves para no alterar los datos de los correos.
- **El recorrido de interfaz sin ventana fuerza 1920×1080.** Sin eso Godot usa una vista cuadrada de 1920×1920 y no detecta desbordamientos verticales.
- La revisión gráfica cubrió 1280×720 y 1920×1080 en formato 16:9; la configuración añade una revisión de campaña con sans a 1280×800 en 16:10 y comprobación del cambio real a pantalla completa sin bordes.
- **El equilibrio de lectura y dificultad no se ha probado con jugadores.**
- **Los hashes de `references.json` son cadenas ficticias de 32 caracteres**, no SHA-256 reales.

## Equipo y coordinación
LuciproG utiliza Codex y Krex69 utiliza Claude Code. Consultar [COORDINATION.md](COORDINATION.md), AGENTS.md y CLAUDE.md antes de trabajar.
