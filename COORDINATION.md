# Coordinación del proyecto

## Exportación para macOS — 8 de diciembre de 2026

- Responsable: Luciano con Claude Code; rama `claude/macos-export`. Encargo: port para macOS, publicación en GitHub e instrucciones para itch.io.
- Todas las ramas estaban ya fusionadas en `main`; `codex/nexus-mailroom` solo conserva un commit de fusión sin cambios. El build se hizo desde `main` (`556f6bc`, etiqueta `v1.0.0`).
- Archivo compartido: `project.godot` activa `textures/vram_compression/import_etc2_astc`, que Godot exige para exportar a macOS universal. En un juego 2D solo añade un formato de importación.
- Exportación con Godot 4.7.2 y plantillas oficiales: app universal con firma ad-hoc incorporada, sin notarizar. El ajuste de exportación incluye `*.json` y excluye `docs/`, `tests/`, `tools/` y `art_source/`; `export_presets.cfg` sigue fuera del repositorio.
- Verificación: el paquete contiene los nueve JSON, el CSV de textos, las texturas y los scripts; arranque sin ventana del `.pck` sin errores. No se probó en un Mac real.
- Publicado el release `v1.0.0-mac` con `NexusMailManager_macOS.zip`; `v1.0.0` (Windows) sigue como última versión.

## Diez correos por día y créditos de sonido — 24 de noviembre de 2026

- Responsable: Francisco con Claude Code. Encargo de Francisco tras jugar y probar: 10 correos por día, salvo la avalancha (máximo 15); al menos 2 fraudes de la regla del día, sin decírselo al jugador; créditos con los sonidos de Newgrounds.
- Código: `scripts/core/game_session.gd` elige primero los eventos y luego las plantillas al azar dentro del tope, contando el peor caso de seguimientos (`worst_follow_ups`). Los fraudes de la regla del día (`is_key_fraud`) se eligen primero. `build_queue` queda sin uso en el juego.
- Datos: `"mail_limit": 10` y `"avalanche_mail_limit": 15` en `data/game_config.json`; `"avalanche": true` en `d5_e1` y `d7_e1`. Ningún correo del banco se borró: solo dejan de salir todos a la vez.
- Créditos: línea «Sonidos: Descargados de Newgrounds» (`TITLE_CREDITS_SOUND_*`). Los sonidos que hay hoy en el repositorio se generan por código (`scripts/core/sfx.gd`); no hay archivos en `audio/`.
- Pruebas: nuevas `test_daily_mail_limit` y `test_each_day_has_two_frauds_of_its_rule`. Las pruebas que exigían una solicitud por plantilla, y las de reintentos y reclamos del Día 7, buscan ahora semillas cuya bandeja incluye los correos que comprueban.
- Verificación: 18337 comprobaciones sin fallos; recorrido de interfaz sin ventana superado: 10 correos en cada día y 15 en el Día 5 con avalancha.

## Créditos y consulta sobre guardado — 24 de noviembre de 2026

- Responsable: Luciano con Codex; copia actual en `codex/game-settings`. Encargo: acreditar a Francisco Alzate por el dibujo en Krita y añadir la fuente de accesibilidad.
- Consulta previa sin incidencias ni solicitudes abiertas. Se preservan las importaciones modificadas y los tres `.uid` ajenos. Archivos compartidos: traducción y este registro; no se enviaron mensajes a otros participantes.
- Los créditos incluyen a Francisco Alzate, Pixelify Sans y Open Sans (fuente integrada de Godot usada por accesibilidad), ambas con licencia SIL Open Font License. Se conserva el texto visible centralizado en `i18n/translations.csv`.
- A petición de Luciano, la referencia al festival en los créditos se sustituye por «Hecho por: Francisco Alzate y Luciano Vengoechea». Nueva consulta remota sin incidencias ni solicitudes abiertas; CSV y diferencias comprobados.
- Guardado revisado en código: los tres ajustes se persisten en `user://settings.cfg` y se recuperan al iniciar; la partida solo vive en memoria, y volver al menú descarta la sesión y reinicia el saldo. No se añade guardado de progreso.
- Verificación: CSV leído correctamente, diferencias sin errores de espacios y recorrido de interfaz sin ventana superado (menú con créditos y siete días, código 0). Godot avisó que no pudo crear un directorio de registro; no impidió completar el recorrido. Sin publicación remota.

## Configuración de pantalla y accesibilidad — 24 de noviembre de 2026

- Responsable: Luciano con Codex; rama `codex/game-settings`. Encargo actual: configuración desde el menú principal y Esc, pantalla completa sin bordes, formatos 16:9 y 16:10 y fuente sans serif.
- Consulta previa de GitHub sin incidencias ni solicitudes abiertas. Se preservan los trece archivos de importación modificados y los tres `.uid` sin seguimiento. No se enviaron mensajes a otros participantes.
- Archivos compartidos: `project.godot`, raíz de interfaz, menús principal y de pausa, tema, traducción, recorrido de interfaz y documentación. Nuevos: `scripts/core/settings.gd`, `scripts/ui/settings_panel.gd` y `tests/settings_driver.gd`. Se conservan los sonidos, sellos, retratos y animaciones de Claude.
- Las preferencias se aplican inmediatamente, se guardan en `user://settings.cfg` y no reconstruyen la partida. El formato usa 1920×1080 o 1920×1200 con proporciones conservadas; la fuente alternativa usa la sans integrada en Godot. Esc vuelve primero de configuración a pausa y luego al turno.
- Criterios: ambos accesos con valores sincronizados, guardado y recuperación, pantalla completa no exclusiva, interfaz legible en ambos formatos y sin pérdida de selección ni decisiones a través del panel.
- Verificación: 19042 comprobaciones de lógica, datos y arte sin fallos. Recorrido de configuración superado sin ventana y con ventana real, incluido entrar y salir de pantalla completa; capturas revisadas. Campaña de siete días superada sin ventana con sans en 16:9 y pixelada en 16:10; también con renderizado, sans y 1280×800. Se ajustan el interlineado de la sans, sin reducir su tamaño, y la separación entre botones de días para evitar desplazamiento en las instrucciones largas y en el selector. Evidencia temporal en `.godot/settings_captures/` y `.godot/settings_campaign_tall/`.
- La importación del editor avisa de tres PNG antiguos dañados en la evidencia de `docs/beta_testing_2026_11_19/`; no son recursos del juego y se conservan. El entorno restringido impide escribir registros y caché fuera del repositorio; las pruebas generales y el recorrido renderizado de campaña se completaron con permiso para esas escrituras. Sin publicación remota.

## Sello de decisión y sonidos — 23 de noviembre de 2026

- Responsable: Francisco con Claude Code; rama local sin publicar, junto con los retratos.
- Archivos nuevos: `scripts/core/sfx.gd` (autoload `Sfx`, registrado en `project.godot`) y `scripts/ui/decision_stamp.gd`. Cambian `scripts/ui/shift_screen.gd`, `scripts/ui/menu_button_fx.gd` (clic al pulsar) e `i18n/translations.csv` (`STAMP_ALLOWED`, `STAMP_BLOCKED`).
- Los sonidos se generan por código; no se descargó audio. Un `.wav` u `.ogg` en `audio/` con el mismo nombre los reemplaza.
- Neutralidad: el sello se dibuja con `draw_string` (no es un Label) y, como los sonidos, solo refleja el botón pulsado. La comprobación del recorrido de que el texto del turno no revela el resultado sigue pasando. El turno sigue sin `_process`.
- Sin pantalla (`headless`) no se toma la foto del correo; el sello cae igual.
- Arte: `art_source/panel_paper.png` es un dibujo nuevo de Francisco en tonos azules claros (centro `#d7e3ee`, borde `#25405a`). Krita lo guardó con el perfil HDR «ITU-R 2100 PQ»; se convirtió a sRGB.
- Verificación: 19019 comprobaciones sin fallos; recorrido de interfaz superado sin ventana y con ventana a 1280×720, con la captura del sello revisada.
- Menú de pausa (mismo día): `scripts/ui/pause_menu.gd` y `_unhandled_input` en `scripts/ui/main.gd`; textos `PAUSE_TITLE` y `PAUSE_CONTINUE`. El recorrido de interfaz añade `_check_pause_menu()` en el Día 1. Verificación: 19023 comprobaciones sin fallos; recorrido de interfaz superado sin ventana y con ventana a 1280×720, con la captura de la pausa revisada. (Un error de tipos en la comprobación nueva impedía cargar el recorrido, que esperaba sin fin; corregido.)

## Retratos de remitentes — 20 de noviembre de 2026

- Responsable: Francisco con Claude Code; rama local sin publicar. Encargo de Francisco: preparar retratos personalizados por empleado para dibujarlos después.
- Archivos: `art/pieces.json` (21 piezas `portrait_*`, tanda 6, opcionales), `scripts/core/art.gd` (`find_portrait` y `portrait_for`), `scripts/ui/request_view.gd`, `scripts/ui/reference_panel.gd`, `tests/test_art.gd`, README y plantillas en `art_source/plantillas/`. Los datos de `data/` no cambian.
- El retrato se busca por el nombre que muestra el correo, nunca por la dirección. Los nombres que imitan cuentas en los Días 1 y 2 («Soporte NEXUS», «Mesa de ayuda TI», «Seguridad NEXUS») usan el símbolo de la cuenta mediante `"also"`; sin eso, el sobre habría delatado 15 ataques.
- Tamaño junto al remitente: ×3 (48 px). A ×4 la cabecera crece 20 px y el correo de instrucciones del Día 5 deja de caber a 1280×720.
- Verificación: 19017 comprobaciones sin fallos, con pruebas nuevas: un retrato por empleado, todos los remitentes de los siete días con retrato y ataques con nombre de empleado que muestran su cara. Recorrido de interfaz superado sin ventana y a 1280×720 con un retrato provisional de José Bell, que luego se borró.

## Botón neutro y paneles oscuros dibujados — 20 de noviembre de 2026

- Responsable: Francisco con Claude Code; rama `claude/art-batch-4` desde `main`.
- Arte de Francisco: `button_neutral` (botones comunes, menú, POSPONER y COMPARAR), `panel_panel` (barra superior, lista de mensajes y paneles oscuros) y `panel_panel_alt` (fila seleccionada y botón activo de la barra lateral). Con esto están dibujadas todas las piezas obligatorias de `art/pieces.json`; faltan solo las opcionales de estado de los botones.
- Los tres dibujos se guardaron sobre plantillas; se movieron a `art_source/` y las plantillas se restauraron. Las esquinas con guías semitransparentes de la plantilla quedaron transparentes, como en los botones PERMITIR y BLOQUEAR.
- `scripts/ui/request_view.gd`: el sello del icono junto al remitente conserva el estilo liso con 4 px de relleno. El marco dibujado de `panel_panel` exige 16 px y la cabecera crecía 24 px: el correo de instrucciones del Día 5 obligaba a desplazar 23 px a 1280×720.
- Se añaden las plantillas de la tanda 4 (estados opcionales de los botones y `button_neutral`).
- Verificación: 18504 comprobaciones sin fallos; recorrido de interfaz superado sin ventana y con ventana a 1280×720; capturas del menú, la bandeja, el correo de Bell del Día 5 y el cierre revisadas.
- Aviso para Luciano: Godot importa las capturas de `docs/beta_testing_2026_11_19/` y genera archivos `.import` y `.uid` sin seguimiento. No se tocaron; un `docs/.gdignore` evitaría la importación y que entren en la exportación.

## Sellos y botones animados en el menú principal — 20 de noviembre de 2026

- Responsable: Francisco con Claude Code; rama `claude/menu-stamps-buttons` desde `main`.
- Archivos: `scripts/ui/menu_scene_motion.gd`, `scripts/ui/menu_button_fx.gd` (nuevo), `scripts/ui/title_screen.gd`, `tests/smoke_driver.gd` y README. La ilustración no cambia.
- Escena: los sellos PERMITIR y BLOQUEAR del escritorio se levantan por turnos con sombra y golpean la mesa con chispas; el sobre salta de vez en cuando; las nubes se desplazan tras los edificios y cruza un avión. A pedido de Francisco se descartaron el reflejo animado del escritorio y las motas de polvo.
- Botones del menú: entran subiendo uno tras otro; al pasar el ratón muestran una flecha de píxeles y una franja de luz; la sección abierta conserva la flecha; destellan al pulsarlos y el borde de Nuevo turno late para invitar a jugar.
- Verificación: 18504 comprobaciones sin fallos y recorrido de los siete días superado; el recorrido comprueba que la capa encuentra ventanas, nubes, los dos sellos y el aviso. Capturas de cada efecto y de cada estado de los botones revisadas.

## Animación del menú principal — 19 de noviembre de 2026

- Responsable: Francisco con Claude Code; rama `claude/menu-animation` creada desde `main` tras integrar la solicitud #14. Sin conflictos con esa solicitud: no toca el menú.
- Archivos: `scripts/ui/menu_scene_motion.gd` (nuevo), `scripts/ui/title_screen.gd`, `tests/smoke_driver.gd` y README. La ilustración no cambia.
- La capa lee los colores de `art/menu_scene.png` y repinta píxeles encima: el aviso del monitor destella, la pantalla respira con una línea de barrido, las ventanas de la ciudad se apagan y encienden, parpadean la baliza y el piloto del monitor, y sale vapor de la taza. Usa su propio generador aleatorio para no alterar las semillas del recorrido de interfaz.
- El aviso destella en lugar de apagarse porque el sobre tiene un hueco recortado a su alrededor.
- Verificación: 18504 comprobaciones sin fallos y recorrido de los siete días superado; el recorrido comprueba que la capa encuentra las ventanas y el aviso. Seis capturas del menú en ventana revisadas.
- Exportación: Francisco informa que otra persona descargó el zip exportado y jugó sin problemas. La exportación final debe regenerarse antes del 26 de noviembre.

## Cierre del Día 7 sin atribuciones falsas — 19 de noviembre de 2026

- Responsable: Luciano con Codex; rama existente `codex/fix-beta-findings`. Encargo confirmado: corregir la carta que atribuye éxito al atacante cuando el despido se debe a tres bloqueos de correos legítimos.
- Archivos compartidos: traducción y pruebas de cartas. Se conservan los diez archivos de importación modificados previamente. Consulta de GitHub sin incidencias ni solicitudes abiertas; no se enviaron mensajes.
- Criterio: el cierre debe ser válido para despidos por bloqueos erróneos, incidentes o ambos. Se usa una frase sobre los errores del turno, sin atribuir una causa que el cierre fijo no comprueba.
- Verificación: la regresión falla con el texto anterior y pasa con el corregido; 18504 comprobaciones generales sin fallos. Turno real de la semilla 191119 completado con clics: 29 aciertos, tres bloqueos erróneos y cero incidentes. Carta revisada a 1280×720, completa y sin atribuciones falsas. Evidencia temporal en `.godot/bug_audit_fixed_letter.png` y `.godot/bug_audit_fixed_evidence.json`. Sin publicación remota.

## Correcciones de pruebas exploratorias — 19 de noviembre de 2026

- Responsable: Luciano con Codex; rama `codex/fix-beta-findings`. Encargo: corregir los seis hallazgos confirmados de `docs/beta_testing_2026_11_19/report.md`.
- Consulta previa de GitHub sin incidencias ni solicitudes abiertas. Se preservan los diez archivos de importación modificados previamente y el informe original. No se enviaron mensajes.
- Archivos compartidos: raíz de interfaz, bandeja, composición de cartas, traducción y README. Se descarta el segundo clic del doble clic; activar comparación muestra la lista; abrir instrucciones sale de la comparación; las cartas omiten frases duplicadas y describen errores del hilo sin inventar incidentes.
- Criterios: un doble clic registra una sola acción y conserva el cierre; instrucciones completas y lista disponible; carta coherente sin repeticiones; siete días completables. Los clics intermitentes siguen pendientes por falta de reproducción estable.
- Regresiones y capturas: `docs/beta_testing_2026_11_19/fix_verify.gd`, `fix_verify.log` y `fixed_*.png`. Se conserva la evidencia anterior.
- Verificación final: 18500 comprobaciones sin fallos; recorrido de los siete días superado; seis hallazgos comprobados con renderizado, 129 clics y cero fallos. Capturas del cierre conservado y carta sin repeticiones revisadas visualmente. La prueba de cartas ahora exige frases únicas. Sin publicación remota.

## Sincronización de la solicitud #11 — 17 de noviembre de 2026

- Responsable: Luciano con Codex, en `codex/update-employee-roster`. El usuario autoriza integrar `main`, conservar ambos trabajos y actualizar la solicitud #11.
- Se incorpora `main` en `9eba01b` mediante fusión, sin reescribir el historial. Git combina automáticamente la documentación; no hay conflictos de contenido. Se conserva íntegramente el soporte de Krita de la #10 y se mantienen los empleados, cuentas y correos de esta rama.
- Verificación: 18138 comprobaciones sin fallos, incluidas las 128 de arte, y recorrido de interfaz de los siete días superado sin ventana. Las pruebas de Krita necesitaron permiso para crear su archivo temporal en `user://`; con ese permiso pasan sin modificar su código.
- Repositorio actual: https://github.com/LuciproG/NexusMailManager. Solicitud: https://github.com/LuciproG/NexusMailManager/pull/11. Se actualiza la rama para revisión; no se fusiona la solicitud en `main`.

## Actualización de empleados — 17 de noviembre de 2026

- Responsable: Luciano con Codex. Rama: `codex/update-employee-roster`. Copia inicial limpia; GitHub devuelve 422 al consultar incidencias y solicitudes. No se enviaron mensajes a otros participantes.
- Archivos compartidos: directorio, siete días, traducción, prueba de dominios y documentación. Se conserva el trabajo previo de cuentas empresariales e identidad desde el Día 1.
- Encargo: cuatro reemplazos (Andrés Polo → Luis Gutiérrez; Julián Mercado → Samuel Redondo; Mateo Charris → Francisco Alzate; Tomás Ariza → Luciano Vengoechea) y cinco incorporaciones (Samuel Gil, Julián De Arco, Jorge Jaime, Esteban Barraza y Juan Martínez).
- Los reemplazos conservan código, cargo, departamento, clave, teléfono y perfil. Se actualizan remitentes, direcciones legítimas y falsificadas, variantes, eventos, seguimientos y firmas. Los nueve nombres nuevos se centralizan en la traducción.
- Las cinco incorporaciones tienen fichas completas con códigos NX-1012 a NX-1016; no sustituyen correos ni amplían las colas. Bell, los departamentos y las cinco cuentas empresariales permanecen intactos.
- Verificación: 18010 comprobaciones sin fallos y recorrido de interfaz de los siete días superado sin ventana. Comparación con Git confirma perfiles, Bell, cuentas empresariales, colas, decisiones y estructura conservados; cinco altas con códigos, direcciones, teléfonos y claves únicos. Godot avisa que no puede escribir su registro de usuario, pero ambas pruebas terminan con código 0.

## Regla única y cuentas empresariales — 17 de noviembre de 2026

- Responsable: Luciano con Codex, en `codex/day-one-address-variants`, continuando los cambios locales autorizados del Día 1, aún sin commit. Se preserva el trabajo previo.
- Encargo actual: una sola regla de dirección, más falsificaciones y cuentas empresariales en el directorio. Archivos compartidos: validador de identidad, días, empleados, traducción, directorio, pruebas y documentación.
- Consulta remota: GitHub devuelve 422 para incidencias y solicitudes; sin mensajes a otros participantes.
- La regla única combina dominio y directorio; se mantiene el comprobador de dominio como recurso reutilizable. Cinco cuentas empresariales comparten el esquema de fichas, con claves y perfiles propios.
- Se añaden diez variantes falsas y cinco legítimas por día sin sustituir eventos ni seguimientos ni cambiar el tamaño de las colas.
- Verificación: 17831 comprobaciones sin fallos; recorrido de interfaz de los siete días superado sin ventana, con una sola regla en el Día 1 y consulta de las cinco cuentas empresariales (nombres traducidos, direcciones y claves visibles desde el Día 2). Se comprobó contra Git que se conservan todos los correos originales, variantes anteriores, eventos, seguimientos y tamaños de cola. Godot avisa que no puede escribir su registro de usuario; ambas pruebas terminan con código 0.
- Pendiente: publicación y revisión remota; GitHub no está accesible mediante el conector.

## Identidad desde el Día 1 — 17 de noviembre de 2026

- Responsable: Luciano con Codex. Rama: `codex/day-one-address-variants`. Encargo: adelantar las variantes y la comprobación de direcciones completas al Día 1, mantener los dominios falsos y reservar la clave para el Día 2.
- Copia inicial limpia. GitHub devuelve 422 al consultar incidencias y solicitudes; no se pudo verificar la coordinación remota. No se enviaron mensajes.
- Archivos: regla de identidad, registro de reglas, Día 1, traducción, pruebas y documentación. El directorio ya está disponible desde el Día 1; se comprobará mediante el recorrido de interfaz.
- Verificación: 15614 comprobaciones sin fallos y recorrido de interfaz de los siete días superado sin ventana, incluido directorio desde el Día 1 y briefing sin desplazamiento. Los correos y variantes originales del Día 1 permanecen intactos; se añaden diez variantes de identidad. Godot no puede escribir el registro del usuario, pero termina con código 0.
- Se corrigió la prueba de adjuntos del directorio para comparar el texto traducido, no su clave. Pendiente: publicación y revisión remota.


## Direcciones del directorio desde el Día 2 — 17 de noviembre de 2026

- Responsable: Luciano con Codex. Rama: `codex/directory-address-variants`. Encargo actual: añadir imitaciones de la dirección personal con dominio correcto desde el Día 2 y explicarlas en sus instrucciones, sin cambiar las demás mecánicas.
- Estado inicial: copia limpia en `main`. Se intentó consultar incidencias y solicitudes abiertas mediante el conector de GitHub; devolvió error 422 por repositorio inaccesible para esa conexión. No se enviaron mensajes a otros participantes.
- Archivos compartidos: datos de los Días 2 a 7, traducción, pruebas de datos y documentación. Se conserva el validador existente, que ya contrasta la dirección completa con la ficha desde el Día 2, así como su tratamiento de mayúsculas y espacios exteriores.
- Contenido: 60 variantes nuevas, diez por día, con dominio, clave y perfil válidos pero dirección personal distinta. Incluyen `BellJosé`, inversión del nombre y apellido, cambios de separadores, omisión o duplicación de letras y sufijos. Textos nuevos centralizados en el CSV; briefing y reglamento explican la comprobación.
- Se mantienen tamaño de cola, decisiones esperadas por posición, reglas, penalizaciones, eventos y seguimientos. Las variantes se añaden únicamente a solicitudes bloqueables sin seguimientos.
- Verificación: 15422 comprobaciones sin fallos y recorrido completo de interfaz de los siete días sin ventana. Las pruebas comprueban diez direcciones distintas por día, rechazo desde el Día 2, aceptación por dominio en el Día 1 y aceptación al corregir únicamente la dirección. Godot advierte que no puede escribir el registro del usuario; las pruebas terminan correctamente.
- Pendiente: publicación y revisión remota; no se pudo verificar el estado de GitHub con la conexión disponible.

Nombre: Nexus Mail Manager.
Repositorio: https://github.com/LuciproG/MeGustaSabis
Participantes: LuciproG (Codex) y Krex69 (Claude Code).
Motor acordado: Godot 4.7.2, dentro de la familia Godot 4 indicada en el encargo.
Presentación: 26 de noviembre de 2026; hora y zona horaria por confirmar.
Acceso a Fable 5.2: hasta el 16 de noviembre de 2026.

## Fuente de requisitos
[FABLE_PROMPT.md](FABLE_PROMPT.md) conserva el encargo inicial. El encargo de actualización del 12 de noviembre de 2026 sustituye sus requisitos sobre empresa, interfaz, señales durante el turno y condición de despido. El encargo del 14 de noviembre sustituye además el temporizador y la separación por tipos: correos con variantes aleatorias y políticas acumuladas sobre cada correo. El resto del alcance sigue vigente.

## Idioma
- Texto del juego, datos JSON, comentarios, documentación y mensajes de commit en español.
- Nombres de variables, funciones, clases y archivos en inglés.
- Mantener las API y palabras reservadas del motor.
- Todo el texto visible para el jugador debe centralizarse en un solo archivo de traducción en español, preparado para añadir inglés.

## Alcance jugable
Implementar el motor completo y los Días 1 a 4, con reglas acumulativas: dominio del remitente, clave del correo contrastada con el directorio desde el Día 2, ubicación y hora de la sesión de envío desde el Día 3, y extensiones de los archivos adjuntos desde el Día 4.
El concepto admite correos, inicios de sesión, descargas, memorias USB y llamadas.
Preparar la estructura para que los Días 5 a 7 sean principalmente datos, según el encargo.
Las únicas decisiones de inspección son PERMITIR y BLOQUEAR.
Cada turno incluye briefing, cola, documentos, reglamento, directorio, registro interno de consecuencias y correo de cierre. Tres decisiones erróneas de cualquier tipo implican despido al cierre, por cola agotada.

## Arquitectura y verificación
Datos de días, reglas, solicitudes y empleados en JSON bajo res://data/.
Cada regla tiene un validador separado con interfaz clara.
Arte reemplazable por nombre bajo res://art/, con logotipo e iconos pixelados, navegación oscura y panel de lectura claro.
Interfaz para mouse a 1920x1080, adaptable a resoluciones menores.
Pruebas válidas e inválidas por validador. Ejecutar Godot y pruebas sin interfaz si el entorno lo permite; informar las comprobaciones realmente realizadas y las limitaciones.
Todos los días implementados deben poder completarse sin bloqueos.
README en español con ejecución, carpetas e instrucciones para añadir solicitudes, empleados y días.
Documentar decisiones y problemas conocidos.

## Colaboración
- Cada participante usa su cuenta y su copia local.
- Leer este documento, README.md y FABLE_PROMPT.md antes de trabajar.
- Revisar cambios locales, incidencias y solicitudes de cambios; actualizar la base cuando sea seguro.
- Usar una rama por tarea con descripción en inglés: codex/task-name o claude/task-name.
- Coordinar responsable, archivos e interfaces antes de editar en paralelo.
- La base jugable está en la solicitud #1 de Krex69. Coordinar las revisiones posteriores en ramas separadas.
- Presentar cambios mediante solicitudes de cambios y pedir revisión explícita.
- Registrar objetivo, criterios de aceptación, responsable, dependencias, rama, cambios, verificaciones y pendientes.
- No publicar secretos ni descartar trabajo ajeno, borrar sus ramas o forzar actualizaciones sin autorización.
- El autor del encargo permite a Fable tomar decisiones pequeñas de implementación y enumerarlas al terminar.

## Sincronización
Git comparte archivos mediante commits y publicación y descarga de cambios. No sincroniza conversaciones ni transmite mensajes automáticamente entre agentes.
Cada persona debe pedir a su agente que consulte las novedades.


## Entrega del cliente de correo de NEXUS · 12 de noviembre de 2026

- Responsable de la actualización: LuciproG con Codex. Rama `codex/nexus-mailroom`, creada desde `claude/game-base` en `7c17652`. Al iniciar la tarea, la base todavía estaba pendiente de integración en `main` y no había incidencias abiertas.
- Archivos compartidos: interfaz, sesión del turno, directorio, días, configuración, arte, traducción y pruebas. Los validadores conservan su interfaz. Los identificadores históricos de empleados mantienen la relación entre solicitudes y directorio.
- El correo de Bell se abre en la misma bandeja. Las decisiones anteriores se pueden consultar como correspondencia tramitada. El reloj y los datos de inspección siguen accesibles durante el turno. Solo la carta de cierre comunica el desempeño.
- Se comprobaron ambos tipos de error, permanencia del despido, bloqueo de avance, reintento, cierre por cola y por tiempo, las seis variantes de texto y la clasificación de los mensajes del dominio oficial y de las imitaciones.
- Godot 4.7.2 pasó 804 comprobaciones. El recorrido completó los tres días con clics y pasó tanto sin ventana como con renderizado a 1280×720 y 1920×1080. Capturas seleccionadas en `docs/screenshots/`.
- La copia que usan `play.cmd` y `editor.cmd` queda en la rama de la tarea. `update.cmd` ejecuta `git pull --ff-only` sobre su rama de seguimiento. La solicitud se dirige a `main` y conserva los commits de la base para revisión conjunta con la #1.
- Pendientes de producto: prueba de ritmo con jugadores, exportación independiente y contenido de los Días 4 a 7.

## Cambio de dominio · 12 de noviembre de 2026

- Responsable: LuciproG con Codex. Rama: `codex/update-mail-domain`.
- Objetivo: usar `nexus-asg.com` en la empresa, el directorio, los correos legítimos y la carta de Bell.
- Archivos: datos de empresa, empleados y Días 1 a 3; pruebas y README. Sin cambios en la interfaz de los validadores.
- Las imitaciones conservan la decisión BLOQUEAR; el dominio anterior queda como ejemplo de remitente no autorizado.
- Verificación: 804 comprobaciones sin fallos y prueba de interfaz superada en los tres días, cierre por tiempo y despido.

## Correos y políticas acumulativas — 14 de noviembre de 2026

- Responsable: Luciano con Codex. Encargo actual: variar los correos falsos y acumular dominio, clave y perfil de sesión sobre los mismos correos.
- Estado inicial: copia limpia en `codex/update-mail-domain`; consulta de GitHub sin incidencias ni solicitudes abiertas. Rama de entrega: `codex/cumulative-mail-policies`. La publicación del 14 de noviembre fue autorizada por Luciano; se habilitó la escritura de Git mediante el permiso del entorno. Sin incidencias abiertas; la solicitud #3 del dominio continúa abierta. No se publicaron mensajes a otros participantes.
- Archivos compartidos: sesión, bandeja, ficha, directorio, briefing, datos de los tres días, empleados, reglas, traducción y pruebas. El validador de clave conserva la interfaz `validate(request, context)`.
- Criterios: fin solo por cola, mezcla estable de correos legítimos y falsos con alternativas de contenido, clave visible desde el Día 2, comprobaciones acumuladas y reintento limpio. Los identificadores de empleados se conservan.
- Verificación de lógica y datos: 2227 comprobaciones sin fallos, incluidos todos los originales y variantes. Recorrido completo de interfaz superado tanto sin ventana como con renderizado a 1280×720; comprobados los tres días, cierre, despido, advertencia, reintento y visibilidad de claves por día. Capturas temporales de correo y directorio revisadas visualmente. El entorno impide guardar la caché gráfica de Godot, sin afectar el recorrido. Verificación repetida antes de publicar: 2227 comprobaciones sin fallos y recorrido de interfaz sin ventana. Godot no pudo escribir su archivo de registro del usuario. Entrega mediante commit y solicitud de cambios dirigida a `codex/update-mail-domain`, base de la solicitud #3.

## Nombre y adjuntos del Día 4 — 14 de noviembre de 2026

- Responsable: Luciano con Codex. Rama: `codex/day-four-attachments`. Copia inicial limpia; consulta de GitHub sin incidencias ni solicitudes abiertas. No se enviaron mensajes a otros participantes.
- Encargo actual: nombre Nexus Mail Manager y Día 4 con extensiones aprobadas, en sustitución de los hashes previstos originalmente. El alcance jugable pasa a Días 1 a 4; FABLE_PROMPT.md conserva el encargo inicial.
- Archivos compartidos: título, bandeja, traducción, reglas, nuevo día, pruebas y documentación. Se conserva la interfaz `validate(request, context)` y el esquema de documentos; la ficha del remitente no cuenta como archivo.
- Criterios: políticas acumuladas, mezcla de correos legítimos e intrusivos con y sin archivos, validación de todos los adjuntos y rechazo de cualquier extensión fuera de la lista aprobada.
- El repositorio remoto conserva su dirección actual; el nombre del producto se actualiza en la configuración, el menú y la documentación.
- Verificación: 3289 comprobaciones sin fallos y recorrido de interfaz de los cuatro días superado sin ventana, a 1280×720 y a 1920×1080; incluye cierre, despido, reintento y presencia de nombres completos de adjuntos. Capturas del menú, briefing, bandeja y adjuntos revisadas. Godot informa que no puede guardar su caché gráfica, sin impedir la prueba. Pendientes: exportación independiente y prueba de ritmo con jugadores.

## Legibilidad del Día 4 y variedad de textos — 16 de noviembre de 2026

- Responsable: Krex69 con Claude Code. Rama: `claude/day-four-readability`, creada desde `codex/update-mail-domain` (`37aa162`), que contiene las solicitudes #3, #4 y #5. Esas tres solicitudes se fusionaron entre ramas y todavía no están en `main`.
- Motivo: en una partida completa de los cuatro días, el nombre del archivo adjunto quedaba fuera del panel de lectura en 16 de los 20 correos del Día 4, y 16 de ellos compartían asunto y cuerpo. Los Días 2 y 3 repetían asunto y cuerpo con distinto remitente.
- Cambios: la ficha del remitente usa dos columnas cuando tiene cuatro datos o más y los archivos de un solo dato se listan en una tarjeta compacta; el destinatario pasa a la línea del remitente. La cola evita repetir asuntos dentro de un día. Cada correo del Día 4 tiene asunto, cuerpo y nombre de archivo propios; se añaden las claves `MAIL_CASE_13` a `MAIL_CASE_27` para las variantes de los Días 1 a 3. No cambian las reglas, los validadores ni las decisiones esperadas.
- Archivos compartidos: `scripts/ui/request_view.gd`, `scripts/core/game_session.gd`, los cuatro días, la traducción, las pruebas y la documentación.
- Verificación: 3717 comprobaciones sin fallos, con pruebas nuevas de asuntos sin repetir y de que toda variante puede salir. Recorrido de interfaz de los cuatro días superado; ahora falla si un correo del Día 4 obliga a desplazar el panel. Partida con ventana real a 1280×720 capturando los 54 correos: ningún panel con desplazamiento. No se repitió la captura a 1920×1080 tras el cambio; ambas resoluciones comparten la misma disposición por el escalado.
- Pendientes observados en ese momento (resueltos el 17 de noviembre de 2026; ver «Pulido» más abajo): el directorio oculta el correo al consultarlo; las cartas de José Bell son dos por categoría y no varían con el día; la pestaña de referencias aparece en el Día 4 sin regla que la use; los códigos de empleado conservan el prefijo `BL-`.

## Días 5 a 7 con eventos especiales — 16 de noviembre de 2026

- Responsable: Krex69 con Claude Code. Rama: `claude/days-five-to-seven`, creada sobre `claude/day-four-readability` (solicitud #6, abierta). No había cambios nuevos de otros participantes al empezar.
- Encargo: Días 5 a 7 con el mismo ciclo y dificultad creciente, combinando todas las reglas existentes sin añadir otras, con eventos especiales al estilo de Papers, Please: avalanchas, ejecutivos que presionan, mensajes gemelos, remitentes conocidos con datos sospechosos, falsas correcciones, conversaciones secuestradas, reclamos tras un bloqueo y ataques que corrigen sus errores. Mecánicas nuevas: posponer y comparar dos correos.
- Sustituye, para los Días 5 a 7, los certificados, el 2FA y las llamadas del encargo inicial; FABLE_PROMPT.md no se modifica y esos validadores se conservan.
- Motor (`scripts/core/game_session.gd`): eventos elegidos al azar por turno, llegadas programadas durante el turno, correos de seguimiento según la decisión del jugador, posponer con usos limitados y límite de errores configurable por día. La interfaz `validate(request, context)` no cambia.
- Interfaz (`scripts/ui/shift_screen.gd`, `request_view.gd`, `briefing_screen.gd`): botones POSPONER y COMPARAR, segundo panel de lectura, aviso neutral de correos nuevos y novedades en el briefing. Los Días 1 a 4 no muestran los botones nuevos.
- Datos: `data/days/day_05.json` a `day_07.json` con 44 correos base, 13 eventos que suman 36 correos y 7 correos de seguimiento; 173 claves nuevas en la traducción.
- Verificación: 10578 comprobaciones sin fallos. Pruebas nuevas de eventos al azar y entrega completa, avalancha contigua con aviso, orden de los hilos, reintentos solo tras un bloqueo, reclamos que no revelan el resultado, posponer y despido a los tres errores con eventos. Recorrido de interfaz de los siete días superado sin ventana, con clics reales en POSPONER y COMPARAR y sin desplazamiento en el panel de lectura. Días 5 a 7 jugados con ventana a 1280×720 capturando cada correo; capturas de briefing, avalancha, posponer y comparación revisadas. No se capturó a 1920×1080.
- Pendientes: prueba con jugadores de la dificultad de los días nuevos; las cartas de José Bell no reflejan los eventos; exportación sin probar.

## Pruebas a fondo y ajustes de presentación — 17 de noviembre de 2026

- Responsable: Krex69 con Claude Code. Rama: `claude/compare-layout-fixes`, creada desde `main` (`79e494d`). Sin cambios de otros participantes desde la fusión de la #7.
- Pruebas hechas sobre `main`, fuera del repositorio: 2800 turnos del motor con decisiones y aplazamientos al azar y 150 turnos de interfaz con 8521 clics reales al azar, sin fallos de lógica ni errores de script. Medición de los 195 correos en vista normal y comparada.
- Hallazgo sobre las pruebas: sin ventana, Godot usa una vista de 1920×1920, por lo que el recorrido de interfaz no detectaba desbordamientos verticales. Ahora fuerza 1920×1080 cuando no hay ventana.
- Fallos corregidos: en la comparación, siete nombres de archivo se partían en dos líneas y 17 correos obligaban a desplazar el panel; los briefings de los Días 4 y 5 necesitaban desplazamiento. La vista compacta muestra el nombre del archivo a todo el ancho y reparte mejor la ficha; el briefing reduce márgenes y separaciones.
- Comprobaciones nuevas en el recorrido: ningún briefing con desplazamiento, y ningún correo del día con desplazamiento o nombre de archivo partido en la comparación.
- Verificación: 10578 comprobaciones sin fallos; recorrido de interfaz superado a 1920×1080; medición con ventana a 1920×1080 y 1280×720 sin desplazamiento en ningún correo ni briefing; 80 turnos más de clics al azar sin fallos.

## Pulido: cartas, referencias, códigos NX- y directorio lateral — 17 de noviembre de 2026

- Responsable: Krex69 con Claude Code. Rama: `claude/polish-letters-directory`, creada desde `main` (`d189de0`). Al empezar no había cambios locales ni solicitudes de cambios o incidencias abiertas, y no había ramas nuevas de Codex.
- Encargo: cuatro ajustes sobre contenido existente, sin ampliar ni recortar la campaña. FABLE_PROMPT.md no se modifica.
- Cartas de José Bell: cuatro aperturas por resultado (antes dos), frases de contexto por tipo de evento (avalancha, presión, remitente conocido, gemelos, corrección, hilo) y de seguimiento (reintentos, reclamos), con versión «resuelto» o «no resuelto» según el historial real, frase de aplazamiento solo si el jugador pospuso y un cierre por día y resultado. La sesión anota en `letter_context` los eventos y seguimientos al entregarlos, compone la carta en `_build_summary` (`summary.letter`) y nunca lee `expected`. Máximo tres frases de contexto para que quepa sin desplazar; el cuerpo de la carta usa letra de 25.
- Referencias: `rules.json` declara las listas que necesita cada regla (`"references"`); `references.json` deja de usar `min_day`. La pestaña aparece solo si una regla activa acumulada pide una lista y muestra solo esas secciones. Con los siete días actuales no aparece. `GameSession.needed_reference_sources()` calcula las listas sin depender de la interfaz.
- Códigos: `BL-xxxx` pasa a `NX-xxxx` en el directorio, los siete días (solicitudes, variantes, eventos y seguimientos anidados), las pruebas y el ejemplo del README. Se conserva la parte numérica; `NX-1042` y `NX-1099` siguen siendo códigos inexistentes a propósito. Las claves de correo no se tocaron.
- Directorio: se abre como panel lateral en el lugar de la lista de mensajes, con botón **Cerrar**; la bandeja o el propio botón de navegación también lo cierran. No cambia el correo seleccionado, la comparación ni la cola, y sigue abierto tras decidir. Reglamento y Referencias siguen ocupando la vista completa.
- Pruebas nuevas: `tests/test_letters.gd` (variantes, cierre del día, contexto solo de lo ocurrido con 120 turnos al azar, seguimientos solo si se activan, aplazamientos, independencia de `expected`, estabilidad y reintento limpio); en `test_data.gd`, referencias según reglas (incluidas las reglas opcionales de hashes y certificados) e integridad de los códigos `NX-`; en el recorrido de interfaz, directorio junto al correo y junto a la comparación (datos y botones visibles, sin solapes), cierre sin perder la selección, ausencia de Referencias, lectura de la carta guardada y carta más larga posible sin desplazamiento.
- Verificación: 13935 comprobaciones sin fallos; recorrido de interfaz superado sin ventana y con ventana real a 1280×720 y 1920×1080, con capturas del directorio, la comparación con directorio y las cartas revisadas a ojo. Fuera del repositorio: 2800 turnos del motor al azar y 40 turnos de interfaz con 2157 clics al azar, sin fallos.
- Pendientes: con el directorio abierto la lista de mensajes no se ve, así que para elegir otro correo que comparar hay que cerrarlo; la clave `NX-1005` de una empleada se parece al código `NX-1005` de otra. Siguen pendientes la prueba con jugadores y la exportación.

## Preparación para arte pixel art desde Krita — 17 de noviembre de 2026

- Responsable: Krex69 con Claude Code. Rama: `claude/pixel-art-pipeline`, creada desde `main` (`64ece52`, tras fusionar la #9). Sin solicitudes de cambios abiertas al empezar.
- Objetivo: que Krex69 pueda dibujar a mano en Krita piezas de estilo pixel art y verlas en el juego sin tocar código. No cambia el aspecto actual mientras no haya piezas.
- `art/pieces.json`: lista de piezas con tamaño real, tanda, papel (`"box"` para paneles, `"button"` y `"state"` para botones) y descripción. Tanda 1 de prueba: `icon_email` (16×16), `panel_paper` (24×24, marco de 6 px) y `button_allow` (32×16, bordes de 4 px).
- Motor (`scripts/core/art.gd`): `Art.box()` devuelve un panel de nueve partes con la pieza agrandada ×4 sin suavizado si existe su PNG, y el rectángulo plano si no; `Art.button_box()` hace lo mismo con los botones y tiñe los estados que faltan; `Art.icon_texture()` agranda los iconos PNG de los botones; `Art.font()` carga una fuente opcional. `UiKit` usa estas funciones y filtrado sin suavizado en paneles y botones.
- Conversor (`tools/import_art.gd`, con la lógica en `scripts/core/art_import.gd`): lee la imagen combinada (`mergedimage.png`) de cada `.kra` de `art_source/`, revisa nombre, tamaño, transparencia, píxeles semitransparentes y número de colores, y escribe `art/<nombre>.png`. Con `--plantillas` crea plantillas con las zonas fijas marcadas. `art_source/` lleva `.gdignore` y una guía en `LEEME.md`.
- Pruebas: `tests/test_art.gd` (lista de piezas coherente, avisos y errores del conversor, lectura de un `.kra` armado como ZIP, plantillas, agrandado sin mezclar colores, estilos con y sin pieza).
- Verificación: 14063 comprobaciones sin fallos al terminar el soporte; con tres `.kra` falsos el conversor generó los PNG, el recorrido de interfaz pasó con ventana a 1280×720 y 1920×1080 y las capturas mostraron papel, botón e icono dibujados. Las piezas falsas se borraron; el recorrido final sin piezas se registra en la solicitud de cambios.
- Pendientes: los dibujos reales; con piezas de borde ancho puede hacer falta ajustar rellenos, porque el contenido nunca se acerca al borde más que el marco dibujado. Con Krita no se probó un `.kra` real, solo archivos con su misma estructura.

## Primeras piezas pixel art y fuente Pixelify Sans — 18 de noviembre de 2026

- Responsable: Krex69 con Claude Code. Rama: `claude/pixel-art-batch-1`, creada desde `main` (`1a0234b`, tras la #11). La #11 no toca los archivos de esta rama; las pruebas se ejecutaron sobre la combinación.
- Dibujos de Krex69 en Krita: papel del correo (`panel_paper`), botones PERMITIR y BLOQUEAR (`button_allow`, `button_block`) y sobre (`icon_email`). Origen en `art_source/`, PNG convertidos en `art/`. Ajustes al integrarlos: centro del papel en el beige del borde para que los textos grises se lean, píxeles de la plantilla borrados de las esquinas de los botones y sobre centrado en su lienzo. Las versiones originales quedan en `art_source/versiones/`.
- El sobre pasa a 32×20 (antes 16×16) para admitir más detalle. Los iconos dibujados se muestran al mayor múltiplo entero de su ancho que quepa: 32 px en la barra lateral y 64 px en el sello junto al remitente, que reduce su relleno para no alargar la cabecera (`Art.icon_size()`).
- Fuente: Pixelify Sans, descargada del repositorio oficial de Google Fonts, como `art/font.ttf`, con su licencia SIL OFL 1.1 en `art/font_licencia.txt`. Cubre los 90 caracteres del CSV. Se desactivan las ligaduras («fi» se veía como una «A») y se usa suavizado en grises (sin él algunas letras se deformaban).
- Verificación: 18143 comprobaciones sin fallos y recorrido de interfaz de los siete días superado sin ventana, ambos sobre `main` con la #11. Con ventana a 1920×1080 se revisaron capturas con las cuatro piezas y la fuente. La captura a 1280×720 con la fuente definitiva no se repitió: el recorrido a 1280×720 pasó antes de desactivar las ligaduras y cambiar el suavizado.
- Pendientes: tandas 2 a 4 (demás iconos, paneles oscuros, botones neutros); los textos pequeños se ven finos a 1280×720.

## Iconos, paneles oscuros y menú principal ilustrado — 19 de noviembre de 2026

- Responsable: Krex69 con Claude Code. Rama: `claude/pixel-art-batch-1` (misma solicitud de cambios #12). `main` no tenía cambios nuevos al subir.
- Tanda 2 de Krex69: logo de NEXUS (24×24), reglamento y directorio (32×32; el portapapeles se ensanchó a 25 px de dibujo, con el original en `art_source/versiones/`). Se quita `icon_app` de la lista.
- Barra lateral: con los iconos dibujados se muestran a ×2 encima del texto y la barra se estrecha a 180 px para dejar más ancho al correo.
- Tanda 3: `panel_document` dibujado (azul marino con remaches). Los tres paneles oscuros pasan a 16×16 con marco de 4 px para que los remaches no se repitan en el centro estirado; plantillas regeneradas para `panel_panel` y `panel_panel_alt`, aún sin dibujar.
- Menú principal nuevo (`scripts/ui/title_screen.gd`): la ilustración `menu_scene` de Krex69 (160×90, nuevo tipo de pieza `illustration`, a ×12 en 1920×1080) ocupa toda la pantalla. Arriba, logo y una línea de terminal que se escribe sola; abajo, Nuevo turno, Elegir día, Cómo jugar, Créditos y Salir. Las tres secciones se abren en un panel central y se cierran con Volver o Esc. Sin ilustración se dibuja una cuadrícula. El conversor avisa si una ilustración tiene huecos transparentes.
- Pruebas: el recorrido de interfaz abre cada sección del menú, comprueba que cabe sin desplazar y que Esc vuelve; `test_art.gd` cubre el tipo `illustration`.
- Verificación: 18171 comprobaciones sin fallos; recorrido de interfaz superado sin ventana y con ventana a 1280×720, con capturas del menú y sus secciones revisadas.
- Pendientes: nombre definitivo del juego (Krex69 lo decide; «Nexus Mail Manager» queda provisional), paleta (azul marino o tonos cálidos), `panel_panel`, `panel_panel_alt` y botones neutros.

## Correo urgente de instrucciones al empezar cada día — 19 de noviembre de 2026

- Responsable: Krex69 con Claude Code. Rama: `claude/bell-briefing-mail`, desde `main` (`7fe1fac`).
- Decisión de Krex69: el correo urgente de José Bell **sustituye** a la pantalla de briefing que pide FABLE_PROMPT.md («Cada día empieza con una pantalla de briefing»). FABLE_PROMPT.md no se modifica; este registro y el README dejan constancia del cambio.
- Cada día abre directamente el cliente de correo (`ShiftScreen` con `screen_id` "briefing"). La lista solo muestra el correo «URGENTE · Sin leer» de José Bell con el texto del día, las reglas nuevas, las novedades (`notes`), las reglas vigentes, el tamaño de la cola y el límite de errores del día. Botones: **Entendido: abrir la bandeja** (llama a `session.start()`) y **Volver al menú**. Con la bandeja abierta el correo sigue arriba como «Instrucciones del día» y se puede releer.
- Se elimina `scripts/ui/briefing_screen.gd` y sus textos `BRIEFING_*` salvo `BRIEFING_BACK`. `main.gd` pasa a `start_day()`. La sesión (y la elección de variantes al azar) se crea al abrir el día, antes de leer las instrucciones.
- Pruebas: el recorrido de interfaz comprueba en los siete días que solo está el correo de instrucciones, que viene de José Bell, que nombra las reglas nuevas y que se lee sin desplazar; en el Día 1, que se relee durante el turno sin poder decidir. La semilla del recorrido se fija antes de abrir cada día.
- Verificación: 18174 comprobaciones sin fallos; recorrido de interfaz superado sin ventana y con ventana a 1280×720, con capturas de los siete correos revisadas.
