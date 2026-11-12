# Coordinación del proyecto

Nombre provisional: MeGustaSabis.
Repositorio: https://github.com/LuciproG/MeGustaSabis
Participantes: LuciproG (Codex) y Krex69 (Claude Code).
Motor acordado: Godot 4.7.2, dentro de la familia Godot 4 indicada en el encargo.
Presentación: 26 de noviembre de 2026; hora y zona horaria por confirmar.
Acceso a Fable 5.2: hasta el 16 de noviembre de 2026.

## Fuente de requisitos
[FABLE_PROMPT.md](FABLE_PROMPT.md) contiene el encargo revisado del usuario y tiene prioridad sobre resúmenes y propuestas anteriores del repositorio.
No modificar el encargo para adaptarlo a propuestas anteriores; actualizar los otros documentos si hay discordancias.
La actualización documental no significa que el juego ya esté implementado.

## Idioma
- Texto del juego, datos JSON, comentarios, documentación y mensajes de commit en español.
- Nombres de variables, funciones, clases y archivos en inglés.
- Mantener las API y palabras reservadas del motor.
- Todo el texto visible para el jugador debe centralizarse en un solo archivo de traducción en español, preparado para añadir inglés.

## Alcance aprobado para Fable
Implementar el motor completo y los Días 1 a 3, con reglas acumulativas: dominio del remitente, política de contraseñas con medidor de entropía, y ubicación y hora del inicio de sesión.
El concepto admite correos, inicios de sesión, descargas, memorias USB y llamadas.
Preparar la estructura para que los Días 4 a 7 sean principalmente datos, según el encargo.
Las únicas decisiones de inspección son PERMITIR y BLOQUEAR.
Cada turno dura unos tres minutos e incluye briefing, cola, documentos, reglamento, directorio, penalizaciones y resumen. Tres brechas graves en un día provocan el fin del juego.

## Arquitectura y verificación
Datos de días, reglas, solicitudes y empleados en JSON bajo res://data/.
Cada regla tiene un validador separado con interfaz clara.
Arte reemplazable por nombre bajo res://art/, con estilo provisional de consola oscura.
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
- La construcción de la base se destina a Fable según el encargo. Acordar las tareas complementarias de Codex y Claude para evitar cambios simultáneos en los mismos archivos.
- Presentar cambios mediante solicitudes de cambios y pedir revisión explícita.
- Registrar objetivo, criterios de aceptación, responsable, dependencias, rama, cambios, verificaciones y pendientes.
- No publicar secretos ni descartar trabajo ajeno, borrar sus ramas o forzar actualizaciones sin autorización.
- El autor del encargo permite a Fable tomar decisiones pequeñas de implementación y enumerarlas al terminar.

## Sincronización
Git comparte archivos mediante commits y publicación y descarga de cambios. No sincroniza conversaciones ni transmite mensajes automáticamente entre agentes.
Cada persona debe pedir a su agente que consulte las novedades.
