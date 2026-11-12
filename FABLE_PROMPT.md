Vas a construir un juego completo y jugable en Godot 4 dentro de este repositorio, para un equipo de estudiantes que lo presentará en una feria gamer el 26 de noviembre. Trabaja de forma autónoma: planea, implementa, prueba y haz commits. No te detengas a hacer preguntas pequeñas; toma decisiones razonables y enuméralas al final.

IDIOMA
• Todo el texto del juego, los datos JSON, los comentarios del código, el README y los mensajes de commit van en español.
• Los nombres de variables, funciones, clases y archivos van en inglés (convención de Godot).

CONCEPTO
Un juego de inspección estilo "Papers, Please" sobre ciberseguridad. Arte, nombre e interfaz originales; solo se inspira en la mecánica. El jugador es un analista de seguridad en la puerta de entrada digital de una empresa ficticia. Cada día llegan solicitudes una por una (correos, intentos de inicio de sesión, descargas de archivos, memorias USB, llamadas). El jugador las inspecciona según el reglamento del día y presiona PERMITIR o BLOQUEAR. Todo es una simulación ficticia: nada de código de hackeo real.

CICLO PRINCIPAL
• Cada día empieza con una pantalla de briefing con las reglas nuevas.
• Turno con tiempo (unos 3 minutos). Las solicitudes llegan en cola; el jugador revisa los documentos adjuntos (datos del remitente, carné del empleado, hash del archivo, certificado, etc.) y puede abrir el reglamento y el directorio de empleados en cualquier momento.
• Decisión correcta: puntos. PERMITIR por error: incidente de seguridad (penalizaciones crecientes; 3 brechas graves en un día = fin del juego). BLOQUEAR por error: penalización por productividad perdida.
• Resumen al final del día: aciertos/errores, dinero y un texto corto de consecuencias.

REGLAS POR DÍA (cada día conserva las reglas anteriores)
1. El dominio del remitente debe coincidir exactamente con el de la empresa (detectar dominios falsos con letras o números parecidos).
2. Las contraseñas nuevas deben cumplir la política (longitud, tipos de caracteres); mostrar un medidor de entropía como elemento educativo.
3. La ubicación y la hora del inicio de sesión deben coincidir con el perfil del empleado en el directorio.
4. El hash del archivo descargado debe coincidir con la lista de software aprobado.
5. Los certificados de los sitios web deben ser válidos, no estar vencidos y estar emitidos para el dominio correcto.
6. El código 2FA de la solicitud debe coincidir con el panel del dispositivo del empleado.
7. Llamadas telefónicas: "ejecutivos" que exigen acceso urgente; verificar llamando al número del directorio (ingeniería social).
Alcance de esta sesión: implementar todo el motor más los Días 1 a 3. Estructurarlo para que los Días 4 a 7 sean principalmente datos.

REQUISITOS DE ARQUITECTURA
• Basado en datos: días, reglas, solicitudes y empleados definidos en archivos JSON en res://data/, para que personas que no programan puedan añadir contenido sin tocar código.
• Cada regla es un script validador separado con una interfaz clara, para que las reglas nuevas se conecten fácilmente.
• Todo el texto visible para el jugador en un solo archivo de traducción, en español, estructurado para poder añadir inglés después.
• Arte provisional: formas y colores planos y limpios con un tema oscuro consistente de "consola de seguridad"; todo el arte se carga desde res://art/ para poder reemplazarlo por nombre más adelante.
• Funciona a 1920x1080 y escala bien a resoluciones menores; solo mouse.

PRUEBAS
• Escribe pruebas automáticas para cada validador de reglas (casos válidos e inválidos).
• Si puedes instalar Godot en modo headless en tu entorno, ejecuta el proyecto y las pruebas así y corrige los errores antes de terminar.
• Cada día debe poder jugarse de principio a fin sin bloqueos.

ENTREGABLES
• Proyecto funcional con commits claros.
• README en español: cómo ejecutarlo, estructura de carpetas, y paso a paso cómo añadir una solicitud, un empleado y un día nuevo en JSON.
• Una lista corta de las decisiones que tomaste y los problemas conocidos.
