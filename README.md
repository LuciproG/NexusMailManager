# MeGustaSabis

Nombre provisional. Juego de inspección sobre ciberseguridad para Uninorte Gamers Fest, con presentación el 26 de noviembre de 2026. Inspirado únicamente en la mecánica de Papers, Please; arte, nombre e interfaz originales. Todo es una simulación ficticia: empresas, personas, dominios y datos son inventados.

## Estado
Base jugable implementada según el encargo de [FABLE_PROMPT.md](FABLE_PROMPT.md): motor completo y Días 1 a 3. Los Días 4 a 7 ya tienen validador, tipo de solicitud y textos; falta escribir sus archivos de día (ver [Días 4 a 7](#días-4-a-7)).

## Concepto y ciclo
El jugador es analista en la puerta de entrada digital de la empresa ficticia BahíaLink. Inspecciona solicitudes una por una y decide PERMITIR o BLOQUEAR.

1. Cada día comienza con un briefing que presenta las reglas nuevas. Las reglas se acumulan.
2. El turno dura unos tres minutos. El reglamento y el directorio de empleados se pueden consultar en cualquier momento.
3. Acertar da créditos. Permitir una amenaza causa un incidente con penalización creciente; tres brechas graves en un día terminan el juego. Bloquear algo legítimo descuenta productividad.
4. El resumen muestra aciertos, errores, dinero, consecuencias y la explicación de cada error.

| Día | Regla nueva | Solicitudes |
| --- | --- | --- |
| 1 | El dominio del remitente debe ser exactamente el de la empresa | Correos |
| 2 | Las contraseñas nuevas deben cumplir la política (con medidor de entropía) | Correos y cambios de contraseña |
| 3 | La ubicación y la hora del inicio de sesión deben coincidir con el perfil del empleado | Correos, contraseñas e inicios de sesión |

## Cómo ejecutarlo
Requiere Godot 4.7.2 (versión estándar, no .NET).

1. Abre Godot, pulsa **Importar** y elige el archivo `project.godot` de este repositorio.
2. Espera a que termine la primera importación y pulsa **F5** (Ejecutar proyecto).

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

Prueba de interfaz, que recorre el juego completo pulsando los botones reales (los tres días con decisiones perfectas, un fin del juego y un turno sin tiempo):

```bash
godot --headless --path . -- --smoke-test
```

Ambas terminan con código 0 si todo pasa y 1 si algo falla. Sin `--headless`, la prueba de interfaz acepta `--screenshots=<carpeta>` para guardar una captura de cada pantalla.

Las pruebas de datos revisan también el contenido: que cada clave de texto exista en la traducción, que cada solicitud tenga los campos de su tipo y que la decisión calculada por los validadores coincida con el campo `expected`. Conviene ejecutarlas después de añadir contenido.

## Estructura de carpetas

```
project.godot            Configuración del proyecto (1920x1080, escalado, autoloads)
scenes/main.tscn         Escena principal
art/                     Todo el arte: iconos SVG y palette.json (colores)
data/                    Contenido del juego en JSON
  game_config.json       Duración del turno, recompensas, penalizaciones, límite de brechas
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
scripts/ui/              Pantallas: menú, briefing, turno, resumen
tests/                   Pruebas automáticas
```

## Cómo añadir contenido
Nada de esto requiere tocar código. El texto visible va en `i18n/translations.csv` como una fila `CLAVE,"Texto"`; en los JSON se escribe la clave. Los nombres propios, direcciones, ciudades y contraseñas se escriben directamente en el JSON.

### Añadir una solicitud
1. Abre el archivo del día, por ejemplo `data/days/day_01.json`.
2. Copia una solicitud existente del mismo tipo dentro de `"requests"` y cambia sus valores:

```json
{
  "id": "d1_r11", "type": "email", "expected": "block",
  "fields": {
    "sender_name": "Tesorería",
    "sender_address": "tesoreria@bahialink-pagos.example",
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

### Añadir un empleado
1. Abre `data/employees.json` y copia un empleado dentro de `"employees"`:

```json
{
  "id": "BL-1011", "name": "Paola Cantillo", "role": "ROLE_ANALYST", "department": "DEPT_IT",
  "email": "paola.cantillo@bahialink.example", "phone": "Ext. 111",
  "locations": ["Barranquilla"], "shift_start": "08:00", "shift_end": "17:00"
}
```

2. El `"id"` debe ser único y el correo debe usar el dominio oficial. Las horas van en formato `HH:MM` de 24 horas; un turno nocturno se escribe tal cual (`"22:00"` a `"06:00"`).
3. Si usas un cargo o un área nuevos, añade su fila al CSV (`ROLE_ANALYST,"Analista de seguridad"`).

### Añadir un día
1. Crea `data/days/day_04.json` copiando un día existente:

```json
{
  "id": 4,
  "title": "DAY_4_TITLE",
  "briefing": "DAY_4_BRIEFING",
  "new_rules": ["file_hash"],
  "shift_seconds": 180,
  "requests": []
}
```

2. En `"new_rules"` pon el `id` de la regla que empieza ese día (los ids están en `data/rules.json`). Las reglas de los días anteriores siguen vigentes solas.
3. Llena `"requests"` mezclando solicitudes legítimas y amenazas, e incluye varias del tipo de la regla nueva.
4. Añade el archivo al final de la lista en `data/days.json`.
5. Añade `DAY_4_TITLE`, `DAY_4_BRIEFING` y los textos de las solicitudes al CSV.
6. Ejecuta las pruebas. El día aparece solo en el menú.

Opcionales del día: `"shuffle": true` baraja la cola y `"date": "AAAA-MM-DD"` cambia la fecha de «hoy» que usan los certificados.

### Días 4 a 7
Ya existen el validador, el tipo de solicitud, los textos de la regla y las pruebas de cada uno. Falta crear los archivos de día.

| Día | Regla (`new_rules`) | Tipo de solicitud | Datos de consulta |
| --- | --- | --- | --- |
| 4 | `file_hash` | `download` | `approved_software` en `references.json` |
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
- **Empresa ficticia BahíaLink con dominio `bahialink.example`.** El TLD `.example` está reservado y nunca apunta a un sitio real.
- **Gravedad por regla.** Dejar pasar un correo falso o un inicio de sesión sospechoso es brecha grave; aprobar una contraseña débil es incidente leve. Se ajusta con `"severity"` en `rules.json` o en una solicitud.
- **Economía.** +20 créditos por acierto, -15 por bloqueo erróneo, -25 por el primer incidente del día, -50 por el segundo, y así sucesivamente. Todo está en `game_config.json`.
- **El turno termina** al vaciar la cola, al agotarse el tiempo o a la tercera brecha grave. Las solicitudes sin atender se informan, sin penalización adicional.
- **Medidor de entropía educativo.** Muestra longitud y bits estimados (longitud por log2 del alfabeto usado). La decisión depende de la política, no del medidor.
- **Selección de día en el menú** para poder mostrar cualquier día en la feria. El saldo se acumula solo al avanzar de un día al siguiente.
- **Validadores y tipos de solicitud de los Días 4 a 7 incluidos**, con pruebas, para que esos días sean solo datos.
- **Sin dependencias externas.** Las pruebas usan un ejecutor propio en `tests/`.

## Problemas conocidos
- **No se ha probado una exportación.** Al exportar hay que incluir los archivos de datos con el filtro `*.json` en «Recursos» del ajuste de exportación; de lo contrario el juego exportado no encuentra `data/` ni `art/palette.json`.
- **Sin guardado de progreso.** Al volver al menú el saldo se reinicia.
- **Sin sonido, animaciones ni tutorial interactivo.**
- **Los Días 4 a 7 no tienen contenido** y sus solicitudes no se han visto en pantalla, solo sus validadores están probados.
- **Revisión visual limitada.** La interfaz se comprobó con capturas automáticas a 1280x720; no se ha revisado a 1920x1080 nativo ni en proporciones distintas de 16:9.
- **El equilibrio de tiempo y dificultad no se ha probado con jugadores.**
- **Los hashes de `references.json` son cadenas ficticias de 32 caracteres**, no SHA-256 reales.

## Equipo y coordinación
LuciproG utiliza Codex y Krex69 utiliza Claude Code. Consultar [COORDINATION.md](COORDINATION.md), AGENTS.md y CLAUDE.md antes de trabajar.
