# Informe de pruebas exploratorias — 19 de noviembre de 2026

Seis hallazgos reproducidos, pendientes de que Luciano los clasifique como comportamiento intencional o fallo. No se corrigió el juego.

Versión probada: `main`, commit `b6f24f799005e1e383e09524841159a2c1852130`, con Godot 4.7.2. Se conservaron los diez archivos `.import` que ya aparecían modificados al comenzar. No se cambiaron los scripts, datos, arte ni traducciones del producto. Los instrumentos y resultados de esta sesión están únicamente en esta carpeta.

La consulta de incidencias y solicitudes abiertas de `LuciproG/NexusMailManager` no devolvió resultados. No se enviaron mensajes ni se publicaron cambios.

## 1. Un doble clic al terminar puede reiniciar el día o avanzar sin leer la carta

**Tipo:** mecánica / navegación. **Impacto observado:** alto.

**Reproducción:** completar un día y hacer doble clic en PERMITIR sobre el último correo legítimo, con el directorio cerrado. El primer clic termina el turno; el segundo alcanza un botón de la pantalla de cierre recién aparecida.

Resultados reproducidos a 1280×720:

| Día | Semilla del instrumento | Resultado tras el doble clic |
| --- | --- | --- |
| 1 | 190000 | Se abre otra sesión del Día 1 en sus instrucciones. |
| 6 | 190001 | Se abre el Día 7 sin detenerse a leer la carta del Día 6. |
| 7 | 190006 | Tras resolver la solicitud 31 de 31, vuelve a las instrucciones del Día 7 y una cola inicial de 16 correos. |

La sesión anterior sí terminó: no es un error del contador. El segundo clic ejecuta una navegación nueva. La carta y la revisión del turno anterior dejan de estar accesibles en esa sesión.

Evidencia: [registro de las tres reproducciones](last_click_observations.json), [instrumento reproducible](last_click.gd).

Antes del último clic del Día 7:

![Solicitud 31 de 31 antes del doble clic](last_click_before_day_7.png)

Después del doble clic:

![Nueva sesión del Día 7 después del doble clic](last_click_after_day_7.png)

## 2. Un doble clic decide sobre dos correos o consume dos aplazamientos

**Tipo:** mecánica / entrada de ratón. **Impacto observado:** medio–alto.

**Reproducción:** durante el turno, hacer doble clic en BLOQUEAR. Se tramita el correo visible y también el siguiente, sin requerir que el jugador lo examine. El instrumento pasó de 0 a 2 decisiones. Con POSPONER pasó de 3 usos disponibles a 1 y aplazó dos correos.

En la partida manual del Día 6, el doble clic bloqueó «Factura pendiente» y también «Lista de asistencia», que acababa de entrar como evento entre ambos clics. La pantalla saltó de «Solicitud 1 de 14» a «Solicitud 3 de 19». El incremento de la cola corresponde a llegadas reales; los dos mensajes quedaron tramitados.

El jugador podría querer actuar rápido: se deja la clasificación a Luciano. Comparte el problema de entrada con el hallazgo 1, pero aquí el efecto es una segunda decisión o gasto de recurso dentro del turno.

Evidencia: [antes](double_click_before.png), [después](double_click_after.png), [observaciones y los dos registros del historial](observations_headless.json). Reproducido tanto con entrada nativa de Windows como con eventos de ratón de Godot.

![Dos correos tramitados después del doble clic manual](double_click_after.png)

## 3. Bell afirma que pasó una amenaza cuando todas fueron bloqueadas

**Tipo:** coherencia mecánica y narrativa. **Impacto observado:** medio.

**Reproducción:** Día 6, evento de la conversación sobre la renovación del contrato de aseo. Bloquear por error el primer correo legítimo de Valentina Rojas (`d6_e5_h1`), permitir la respuesta legítima y bloquear la respuesta falsa. Resolver correctamente todo lo demás. El instrumento usa la semilla 190000 y ejecuta cada decisión mediante los botones reales.

Resultado registrado: **0 incidentes y 1 bloqueo erróneo**. Sin embargo, la carta dice: «Una respuesta falsa se coló en una conversación en curso y ese hilo no quedó bien resuelto».

La penalización por el bloqueo erróneo corresponde a lo sucedido; el problema observado es que la explicación describe otra acción. Puede confundir al jugador que intenta entender su error.

Evidencia: [recorrido completo, decisiones y contadores](deep_observations.json), [correo legítimo antes del bloqueo](thread_legitimate_blocked.png), [amenaza antes de bloquearla](thread_threat_blocked.png).

![Carta que afirma que pasó una amenaza](thread_false_accusation.png)

## 4. Una carta repite la misma frase dos veces seguidas

**Tipo:** presentación / contenido visible. **Impacto observado:** bajo.

**Reproducción:** completar correctamente el Día 6 cuando salen los dos eventos de correcciones (`d6_e3` y `d6_e4`) junto al hilo (`d6_e5`). Semilla reproducida: 191120.

La carta repite exactamente: «Revisaste las supuestas correcciones como lo que eran: correos nuevos». Aparece dos veces consecutivas, tanto con el directorio abierto como cerrado. Son dos eventos distintos que aportan la misma frase al cierre.

Evidencia: [eventos elegidos y texto íntegro de la carta](deep_observations.json), [misma carta con directorio abierto](target_summary_directory.png).

![Frase duplicada en la carta de cierre](letter_duplicate_context.png)

## 5. Releer las instrucciones durante Comparar deja dos paneles y oculta Cerrar

**Tipo:** visual / navegación. **Impacto observado:** medio.

**Reproducción:** Día 6 → abrir la bandeja → COMPARAR → seleccionar otro correo → abrir las instrucciones de José Bell desde la lista.

Las instrucciones reemplazan el panel izquierdo, pero el correo comparado permanece a la derecha. El botón CERRAR de la comparación desaparece. El texto de Bell queda en una columna estrecha y obliga a desplazarse: se midieron **104 píxeles lógicos de contenido fuera de la vista inicial** a 1280×720. Antes de esta combinación, las instrucciones caben sin desplazar.

Hay recuperación: «Volver a la solicitud en turno» sale de esa vista. No es un bloqueo del juego. Lo que debe decidirse es si las instrucciones deberían conservar esta comparación y perder su botón de cierre.

Evidencia: [estado de comparación, visibilidad del botón y medida](observations_visual.json).

![Instrucciones estrechadas, segundo correo conservado y sin Cerrar](target_briefing_compare.png)

## 6. Comparar pide elegir un correo en una lista que está oculta

**Tipo:** interacción / claridad visual. **Impacto observado:** bajo. **Ya documentado parcialmente en el README.**

**Reproducción:** en el Día 6 o 7, abrir el directorio y, manteniéndolo abierto, pulsar COMPARAR.

El panel dice «Elige en la lista el correo que quieres comparar con el que está en turno», pero la lista ha sido sustituida por el directorio. No se puede elegir un segundo correo hasta cerrar el directorio. La vista deja de mostrar un solo correo a todo el ancho, aunque todavía no permite completar la selección indicada.

Hay recuperación: cerrar el directorio, escoger el correo y volver a abrir el directorio. Se incluye para decidir si esta secuencia es aceptable como característica intencional.

Evidencia: [estado de la lista y texto mostrado](observations_visual.json).

![Comparación pide usar una lista que no está visible](target_hidden_list.png)

## Observación adicional sin confirmación estable

En dos clics de la partida manual sobre asuntos de la lista en modo comparación, el segundo panel no cambió; al pulsar el margen de la misma fila sí cambió. Capturas: [asunto pulsado sin cambio](row_subject_ignored.png) y [margen con selección efectiva](row_margin_works.png).

**No se cuenta entre los seis hallazgos confirmados:** los clics sobre nombre, asunto y estado sí funcionaron en las reproducciones con ratón de Godot, tanto con renderizado como sin ventana. No quedó aislada la causa y podría estar ligada a la entrada nativa o al entorno. Requiere una segunda reproducción manual antes de tratarlo como bug del juego.

## Cobertura y resultados que sí funcionaron

- Partida manual de exploración en Windows: instrucciones, directorio previo al turno, comparación, consultas de correos tramitados, reapertura de instrucciones y doble clic.
- **18.174 comprobaciones existentes, 0 fallos** en la ejecución definitiva: validadores, datos, sesión, cartas e importación de arte. [Registro](baseline_confirmed.log).
- Recorrido existente de los **siete días completos**, incluido despido, reintento y avance. [Registro](smoke.log).
- **700 turnos aleatorios del motor**, con **12.321 decisiones y 987 aplazamientos**: sin decisiones duplicadas sobre el mismo identificador, pérdidas de correo, saldos incoherentes, cierres con pendientes ni avance después del despido. [Registro](exploration_headless.log).
- **21 turnos de interfaz con acciones mezcladas** — bandeja, reglamento, directorio, comparación, instrucciones, decisiones y aplazamientos — completados sin bloqueo. El instrumento sin ventana registró **936 clics en total**, incluidos sus casos dirigidos.
- Revisión renderizada a **1280×720, 1920×1080 y 1024×768**: instrucciones y directorio de los siete días, además de comparación en Días 6 y 7. Las instrucciones en vista normal no necesitaron desplazamiento. [Mediciones](observations_visual.json).
- Barrido adicional de **225 correos reales del banco**, incluidos originales, variantes, eventos y seguimientos: 63 del Día 4, 50 del Día 5, 49 del Día 6 y 63 del Día 7. Se mostraron con el directorio abierto; además con comparación en Días 6 y 7. **No se detectaron adjuntos partidos en varias líneas ni desbordamientos verticales del correo** a 1280×720. Este barrido muestra el contenido directamente para medirlo; las reproducciones de los seis hallazgos usan secuencias de interfaz. [Mediciones](deep_observations.json).
- Reintentar dejó vacíos el historial y el contador de aplazamientos. Consultar material de referencia no cambió por sí solo las decisiones.

La primera ejecución de pruebas falló al escribir el `.kra` temporal en `user://`; al repetir con acceso a esa carpeta pasaron las 18.174 comprobaciones. Los avisos del controlador gráfico sobre la caché no impidieron el renderizado. Estos problemas del entorno no se presentan como fallos del juego.

No se probó una exportación independiente, pantallas táctiles ni una partida con otro jugador humano. Las mediciones automáticas no sustituyen una valoración humana de legibilidad o dificultad.

## Repetición de los instrumentos

Desde la raíz del proyecto, usando el ejecutable de Godot 4.7.2:

```text
godot --headless --path . --scene res://docs/beta_testing_2026_11_19/exploration.tscn
godot --path . --scene res://docs/beta_testing_2026_11_19/exploration.tscn -- --visual
godot --path . --scene res://docs/beta_testing_2026_11_19/deep_cases.tscn
godot --path . --scene res://docs/beta_testing_2026_11_19/last_click.tscn
```

Las capturas se guardan en esta carpeta y las nuevas ejecuciones sustituyen sus resultados anteriores. Las semillas sirven para repetir el contenido exacto; no se añadieron correos ficticios de prueba ni se cambió la evaluación del juego.

## Clasificación pendiente de Luciano

| Número | Comportamiento | Decisión |
| --- | --- | --- |
| 1 | Doble clic final reinicia o avanza | Pendiente |
| 2 | Doble clic tramita o pospone dos correos | Pendiente |
| 3 | Carta atribuye una amenaza permitida a un bloqueo erróneo | Pendiente |
| 4 | Frase duplicada en el cierre | Pendiente |
| 5 | Instrucciones dentro de comparación sin botón Cerrar | Pendiente |
| 6 | Comparación pide una lista oculta por el directorio | Pendiente |
