# Coordinación del proyecto

Nombre provisional: MeGustaSabis.
Repositorio: https://github.com/LuciproG/MeGustaSabis
Participantes: LuciproG (Codex) y Krex69 (Claude Code).
Motor: Godot 4.7.2.
Entrega: 26 de noviembre de 2026; hora y zona horaria por confirmar.
Idioma del proyecto: español.
Acceso a Fable 5.2: hasta el 16 de noviembre de 2026.

## Dirección
Crear un juego para Uninorte Gamers Fest sobre inspección de correos e identificación de suplantación de identidad y amenazas relacionadas con programas maliciosos, inspirado en Papers, Please.
README.md distingue los acuerdos de las propuestas y las decisiones pendientes.
El equipo enviará un encargo revisado para Fable. Esperar ese documento antes de fijar su alcance; el encargo anterior no es una orden de implementación.

## Acuerdos de trabajo
- Usar español en documentación, comentarios, contenido y textos del juego.
- Mantener los nombres de API, palabras reservadas y nombres técnicos necesarios; usar identificadores propios en español cuando corresponda.
- Centralizar los textos del juego mediante claves de localización.
- Cada persona usa su cuenta y su copia local del repositorio.
- Leer este documento y README.md antes de cada tarea.
- Revisar cambios locales, incidencias y solicitudes de cambios abiertas antes de editar. Actualizar la rama base cuando sea seguro.
- Usar una rama por tarea: codex/descripcion o claude/descripcion.
- Acordar responsable, archivos y dependencias antes de implementar.
- Coordinar cambios en archivos compartidos e interfaces antes de trabajar en paralelo.
- Presentar cambios mediante solicitudes de cambios y pedir revisión explícita al otro agente.
- Ejecutar las comprobaciones disponibles y registrar sus resultados. Si no existen, describir la verificación manual.
- No publicar secretos, credenciales ni archivos .env.
- No descartar trabajo ajeno, borrar sus ramas ni forzar actualizaciones sin autorización explícita.

## Distribución inicial propuesta
Estas propuestas no son asignaciones activas y se revisarán con el encargo de Fable.
- Codex / LuciproG: estructura de Godot, bandeja de entrada, interfaz de inspección, decisiones y resultados.
- Claude Code / Krex69: correos ficticios, políticas, explicaciones y revisión del contenido.
- En conjunto: acordar el formato de datos y el significado de cada acción antes de implementar.

El contrato de datos debería incluir identificador estable, nombre y dirección del remitente, dirección de respuesta, asunto, cuerpo, enlaces visibles y destinos reales, metadatos de adjuntos, acción esperada y explicación de los indicios. No mostrar las respuestas en el panel de inspección.

## Tareas y entregas
Registrar cada tarea como incidencia de GitHub: objetivo, criterios de aceptación, responsable humano y agente, archivos, dependencias, rama y solicitud de cambios.
Mientras no haya incidencias, acordar las tareas entre las dos personas.
Cada solicitud de cambios debe indicar qué cambió, por qué, verificaciones y pendientes.
Leer el código actual y los cambios del otro agente antes de continuar su trabajo.

## Sincronización
Git comparte archivos mediante confirmaciones, publicación y descarga de cambios. No sincroniza conversaciones ni transmite mensajes automáticamente entre agentes.
Cada participante debe pedir explícitamente a su agente que consulte las novedades relevantes.
