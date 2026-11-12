# MeGustaSabis

Nombre provisional. Juego de inspección sobre ciberseguridad para Uninorte Gamers Fest, con presentación el 26 de noviembre de 2026. Inspirado únicamente en la mecánica de Papers, Please; arte, nombre e interfaz originales.

## Estado
El repositorio contiene la documentación inicial. La base jugable se construirá con el encargo de [Fable](FABLE_PROMPT.md), que es la fuente de requisitos y prevalece sobre propuestas anteriores.

## Concepto y ciclo
El jugador es analista en la puerta de entrada digital de una empresa ficticia. Inspecciona solicitudes una por una y decide PERMITIR o BLOQUEAR.
El concepto incluye correos, inicios de sesión, descargas, memorias USB y llamadas.
Cada día comienza con un briefing. El turno dura unos tres minutos; se consultan documentos, reglamento y directorio.
Los aciertos dan puntos. Permitir por error causa incidentes y penalizaciones crecientes; tres brechas graves en un día provocan el fin del juego. Bloquear por error penaliza la productividad.
El resumen muestra aciertos, errores, dinero y consecuencias. Todo es una simulación ficticia.

## Alcance de la primera sesión
Motor completo y Días 1 a 3, conservando las reglas anteriores:
1. Dominio del remitente exactamente igual al de la empresa.
2. Política de contraseñas nuevas y medidor de entropía.
3. Ubicación y hora del inicio de sesión según el perfil del empleado.

Preparar los Días 4 a 7 para que sean principalmente datos: hash de software aprobado, certificados, coincidencia de código 2FA con el panel del dispositivo y verificación de llamadas mediante el directorio. Los requisitos completos están en FABLE_PROMPT.md.

## Tecnología y convenciones
- Godot 4; versión acordada por el equipo: 4.7.2.
- Texto del juego, datos JSON, comentarios, README y mensajes de commit en español.
- Variables, funciones, clases y archivos con nombres en inglés.
- Días, reglas, solicitudes y empleados en JSON bajo res://data/.
- Un validador separado por regla, con interfaz clara.
- Un solo archivo de traducción para todo texto visible, inicialmente en español.
- Arte provisional de consola oscura, reemplazable por nombre bajo res://art/.
- Resolución de referencia 1920x1080, adaptable a tamaños menores; solo mouse.

## Pruebas y entregables
Pruebas automáticas con casos válidos e inválidos por validador. Ejecutar el proyecto y las pruebas sin interfaz si el entorno lo permite y corregir errores.
Cada día implementado debe ser jugable de principio a fin.
La implementación debe completar este README con instrucciones reales de ejecución, estructura de carpetas y pasos para añadir solicitudes, empleados y días en JSON.
Entregar commits claros, decisiones tomadas y problemas conocidos.

## Equipo y coordinación
LuciproG utiliza Codex y Krex69 utiliza Claude Code. El acceso a Fable 5.2 está disponible hasta el 16 de noviembre de 2026.
Consultar [COORDINATION.md](COORDINATION.md), AGENTS.md y CLAUDE.md antes de trabajar. La distribución de tareas complementarias y la plataforma de entrega quedan por acordar.
