# Nexus Mail Manager

Juego de inspección sobre ciberseguridad para Uninorte Gamers Fest, con presentación el 26 de noviembre de 2026. Inspirado únicamente en la mecánica de Papers, Please; arte, nombre e interfaz originales. Todo es una simulación ficticia: empresas, personas, dominios y datos son inventados.

## Estado
El motor y los Días 1 a 4 son jugables en el cliente de correo de NEXUS Administrative Group. [FABLE_PROMPT.md](FABLE_PROMPT.md) conserva el encargo inicial. La revisión del 12 de noviembre cambió la empresa, la interfaz y el cierre de los turnos. El encargo del 14 de noviembre añade variantes de correos y aplica las políticas acumuladas a cada correo; sustituye esos apartados del encargo inicial sin modificar FABLE_PROMPT.md. Los Días 5 a 7 ya tienen validador, tipo de solicitud y textos; falta escribir sus archivos de día (ver [Días 5 a 7](#días-5-a-7)).

## Concepto y ciclo
El jugador es analista en la puerta de entrada digital de la empresa ficticia NEXUS Administrative Group. Inspecciona solicitudes una por una y decide PERMITIR o BLOQUEAR.

1. Cada día comienza con un briefing que presenta las reglas nuevas. Las reglas se acumulan.
2. El reglamento y el directorio de empleados se pueden consultar en cualquier momento.
3. Abre los mensajes, inspecciona la dirección completa o la ficha adjunta y tramita la solicitud en turno. Puedes consultar otros mensajes y volver al pendiente. Cada decisión recibe la misma confirmación. El saldo y las incidencias se registran internamente.
4. Cuando se vacía la cola, José Bell escribe desde `jose.bell@nexus-asg.com`. Sin errores envía un reconocimiento. Con uno o dos pide explicaciones. Al tercer error de cualquier tipo el despido queda decidido y se comunica al cierre. Desde el correo puedes reintentar, volver al menú o continuar al día siguiente si conservas el puesto.

| Día | Regla nueva | Solicitudes |
| --- | --- | --- |
| 1 | El dominio del remitente debe ser exactamente el de la empresa | Correos |
| 2 | La clave debe coincidir con la ficha del remitente en el directorio; se mantiene el dominio | Correos con clave |
| 3 | Se suman ubicación y hora de la sesión de envío al dominio y la clave | Correos con clave, ubicación y hora |
| 4 | Cada adjunto debe tener una extensión aprobada; se conservan las reglas anteriores | Correos con y sin archivos |

## Cómo ejecutarlo
Requiere Godot 4.7.2 (versión estándar, no .NET).

1. Abre Godot, pulsa **Importar** y elige el archivo `project.godot` de este repositorio.
2. Espera a que termine la primera importación y pulsa **F5** (Ejecutar proyecto).

En la PC de presentación, abre `play.cmd` para jugar o `editor.cmd` para editar. Ambos están en la carpeta local `2026-11-12/ten/outputs` y usan este repositorio.

El juego se maneja solo con el mouse. Desde el menú se puede empezar en el Día 1 o saltar a cualquier día.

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

Prueba de interfaz, que recorre el juego completo pulsando los botones reales (los cuatro días con decisiones perfectas, un turno con tres errores, un reintento y una advertencia al completar la cola):

```bash
godot --headless --path . -- --smoke-test
```

Ambas terminan con código 0 si todo pasa y 1 si algo falla. Sin `--headless`, la prueba de interfaz acepta `--screenshots=<carpeta>` para guardar las pantallas en una carpeta existente y `--capture-size=1280x720` o `--capture-size=1920x1080` para fijar y verificar su resolución.

La revisión del Día 4 pasa 3289 comprobaciones automáticas y el recorrido completo de los cuatro días sin ventana y con renderizado a 1280×720 y 1920×1080. Las capturas en `docs/screenshots/` corresponden a la interfaz anterior.

Las pruebas de datos revisan también el contenido: que cada clave de texto exista en la traducción, que cada solicitud tenga los campos de su tipo y que la decisión calculada por los validadores coincida con el campo `expected`. Conviene ejecutarlas después de añadir contenido.

## Estructura de carpetas

```
project.godot            Configuración del proyecto (1920x1080, escalado, autoloads)
scenes/main.tscn         Escena principal
art/                     Todo el arte: iconos SVG y palette.json (colores)
data/                    Contenido del juego en JSON
  game_config.json       Recompensas, penalizaciones, umbral de despido y variantes de cartas
  company.json           Nombre, dominio oficial y política de contraseñas
  employees.json         Directorio de empleados
  rules.json             Reglas: validador, tipos de solicitud, gravedad y textos
  request_types.json     Tipos de solicitud: icono y campos que se muestran
  references.json        Listas de consulta (software aprobado, emisores de confianza)
  days.json              Orden de los días
  days/day_01.json ...   Un archivo por día: briefing, regla nueva y solicitudes
i18n/translations.csv    Único archivo con todo el texto visible (columna "es")
scripts/core/            Carga de datos, traducción, arte, sesión del turno, utilidades
scripts/rules/           Un validador por regla y su interfaz común (rule_validator.gd)
scripts/ui/              Menú, briefing y cliente de correo con cierre de turno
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

Desde el Día 2, cada correo necesita `employee_id` y `mail_key`; el código identifica una ficha y la dirección completa debe corresponder a ella. Desde el Día 3 también necesita `location` y `time`. No basta con cumplir la regla nueva: todas las vigentes deben pasar. Los campos opcionales del tipo `email` permiten que el Día 1 y las cartas de Bell no muestren datos que no necesitan; los validadores rechazan los campos ausentes cuando la regla ya está activa.

### Adjuntos del Día 4
La regla `file_extension` acepta únicamente `.pdf`, `.docx`, `.xlsx`, `.pptx`, `.png`, `.jpg` y `.txt`, sin distinguir mayúsculas. Cualquier otra extensión se rechaza, incluidas `.exe`, `.cmd`, `.py`, `.bat`, `.scr`, `.js` y `.vbs`. Se comprueba la última extensión: `informe.pdf.exe` se bloquea. Un archivo sin extensión también se rechaza.

Los archivos se describen en `documents`, con un identificador único y un campo `file_name`. La ficha del remitente es independiente de estos archivos. Omite `documents` o usa `[]` en correos sin archivos; las demás reglas siguen vigentes. Todos los adjuntos deben cumplir la política. Son nombres ficticios, sin archivos ejecutables reales.

```json
"documents": [{"id": "attachment", "title": "DOC_MAIL_FILE", "fields": [
  {"key": "file_name", "label": "FIELD_FILE_NAME", "value": "informe.pdf"}
]}]
```

El Día 4 mezcla correos legítimos e intrusivos con y sin archivos, archivos con doble extensión y varios adjuntos. La política sustituye la comprobación de hashes prevista para este día en el encargo inicial; el validador de hashes queda disponible como recurso opcional.

### Añadir un empleado
1. Abre `data/employees.json` y copia un empleado dentro de `"employees"`:

```json
{
  "id": "BL-1011", "name": "Paola Cantillo", "role": "ROLE_ANALYST", "department": "DEPT_IT",
  "email": "paola.cantillo@nexus-asg.com", "phone": "Ext. 111", "mail_key": "NX-4821",
  "locations": ["Barranquilla"], "shift_start": "08:00", "shift_end": "17:00"
}
```

2. El `"id"` debe ser único y el correo debe usar el dominio oficial. Las horas van en formato `HH:MM` de 24 horas; un turno nocturno se escribe tal cual (`"22:00"` a `"06:00"`).
3. Si usas un cargo o un área nuevos, añade su fila al CSV (`ROLE_ANALYST,"Analista de seguridad"`).

### Añadir un día
1. Crea `data/days/day_05.json` copiando un día existente:

```json
{
  "id": 5,
  "title": "DAY_5_TITLE",
  "briefing": "DAY_5_BRIEFING",
  "new_rules": ["certificate"],
  "requests": []
}
```

2. En `"new_rules"` pon el `id` de la regla que empieza ese día (los ids están en `data/rules.json`). Las reglas de los días anteriores siguen vigentes solas.
3. Llena `"requests"` mezclando solicitudes legítimas y amenazas, y asegúrate de que cada correo tenga los datos de todas las reglas vigentes.
4. Añade el archivo al final de la lista en `data/days.json`.
5. Añade `DAY_5_TITLE`, `DAY_5_BRIEFING` y los textos de las solicitudes al CSV.
6. Ejecuta las pruebas. El día aparece solo en el menú.

Opcionales del día: `"shuffle": true` baraja la cola y `"date": "AAAA-MM-DD"` cambia la fecha de «hoy» que usan los certificados.

### Días 5 a 7
Ya existen el validador, el tipo de solicitud, los textos de la regla y las pruebas de cada uno. Falta crear los archivos de día.

| Día | Regla (`new_rules`) | Tipo de solicitud | Datos de consulta |
| --- | --- | --- | --- |
| 5 | `certificate` | `website` | `trusted_issuers` en `references.json` y la fecha del día |
| 6 | `two_factor` | `two_factor` | Documento `device_panel` adjunto a la solicitud |
| 7 | `callback` | `call` | Verificación `callback` en la solicitud |

Ejemplo de solicitud 2FA con el panel del dispositivo:

```json
{
  "id": "d6_r01", "type": "two_factor", "expected": "block",
  "fields": { "employee_name": "Sara Benítez", "employee_id": "BL-1005", "twofa_code": "482913" },
  "documents": [
    { "id": "device_panel", "title": "DOC_DEVICE_PANEL",
      "fields": [ { "key": "code", "label": "FIELD_DEVICE_CODE", "value": "482931" } ] }
  ]
}
```

Ejemplo de llamada con verificación (el botón revela el texto de `"result"`; `"confirms"` indica si la persona real confirma la solicitud):

```json
{
  "id": "d7_r01", "type": "call", "expected": "block",
  "fields": { "caller_name": "Valentina Rojas", "caller_number": "Número oculto", "call_request": "D7_R01_REQUEST" },
  "verifications": [
    { "id": "callback", "label": "VERIFY_CALLBACK", "result": "D7_R01_CALLBACK", "confirms": false }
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

## Tecnología y convenciones
- Godot 4.7.2, renderizador de compatibilidad.
- Texto del juego, datos JSON, comentarios, README y mensajes de commit en español.
- Variables, funciones, clases y archivos con nombres en inglés.
- Resolución de referencia 1920x1080 con escalado `canvas_items`; solo mouse.

## Decisiones tomadas
- **Interfaz construida por código.** Las pantallas se arman en GDScript en lugar de escenas `.tscn` hechas a mano, para poder generarlas y probarlas sin el editor. Solo existe `scenes/main.tscn`.
- **La decisión correcta se calcula, no se escribe.** El juego aplica los validadores de las reglas vigentes a cada solicitud. `expected` solo sirve para que las pruebas detecten errores de contenido.
- **Traducción cargada en tiempo de ejecución.** `translations.csv` se lee directamente y se registra en `TranslationServer`, sin el importador de Godot, para que siga siendo un único archivo editable. Si una clave no existe se muestra el texto tal cual, así que un JSON también admite texto literal.
- **Dominio oficial.** Los validadores comparan la dirección con `nexus-asg.com`. Las falsificaciones incluyen sustituciones (`nexus-a5g.com`), sufijos y dominios distintos. El cliente trata todas las direcciones como texto.
- **Gravedad por regla.** Dejar pasar un correo con dominio, identidad, clave o sesión incorrectos es brecha grave. Se ajusta con `"severity"` en `rules.json` o en una solicitud.
- **Economía.** +20 créditos por acierto, -15 por bloqueo erróneo, -25 por el primer incidente del día, -50 por el segundo, y así sucesivamente. Todo está en `game_config.json`.
- **El turno termina** únicamente al vaciar la cola. Dos variantes por categoría en `game_config.json` enlazan asunto y cuerpo en el CSV. El cliente elige una al cierre y la mantiene al releer el correo.
- **Claves ficticias de verificación.** Se muestran en el directorio desde el Día 2 y se comparan de forma exacta. No son contraseñas de acceso. El validador de contraseñas y su medidor se conservan como recursos opcionales, fuera de los Días 1 a 4.
- **Selección de día en el menú** para poder mostrar cualquier día en la feria. El saldo se acumula solo al avanzar de un día al siguiente.
- **Validadores y tipos de solicitud de los Días 5 a 7 incluidos**, con pruebas, para que esos días sean solo datos.
- **Sin dependencias externas.** Las pruebas usan un ejecutor propio en `tests/`.

## Problemas conocidos
- **No se ha probado una exportación.** Al exportar hay que incluir los archivos de datos con el filtro `*.json` en «Recursos» del ajuste de exportación; de lo contrario el juego exportado no encuentra `data/` ni `art/palette.json`.
- **Sin guardado de progreso.** Al volver al menú el saldo se reinicia.
- **Sin sonido, animaciones ni tutorial interactivo.**
- **Los Días 5 a 7 no tienen contenido** y sus solicitudes no se han visto en pantalla, solo sus validadores están probados.
- La revisión gráfica cubrió 1280×720 y 1920×1080 en formato 16:9.
- **El equilibrio de lectura y dificultad no se ha probado con jugadores.**
- **Los hashes de `references.json` son cadenas ficticias de 32 caracteres**, no SHA-256 reales.

## Equipo y coordinación
LuciproG utiliza Codex y Krex69 utiliza Claude Code. Consultar [COORDINATION.md](COORDINATION.md), AGENTS.md y CLAUDE.md antes de trabajar.
