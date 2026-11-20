extends Control
## Animación del menú principal sobre la ilustración "menu_scene", sin arte
## adicional: lee los píxeles del dibujo y repinta encima algunos de ellos.
## - El aviso rojo del monitor destella (se aclara; apagarlo dejaría el hueco del sobre).
## - El sobre da un pequeño doble salto de vez en cuando, como correo nuevo.
## - La pantalla respira y una línea de barrido la recorre.
## - Las ventanas encendidas de la ciudad se apagan y encienden al azar.
## - Las nubes se desplazan por detrás de los edificios y a veces cruza un avión.
## - La baliza de la antena y el piloto del monitor parpadean.
## - Los sellos PERMITIR y BLOQUEAR se levantan por turnos y golpean la mesa.
## - Sale vapor de la taza.
## Los colores son los del dibujo actual. Si el dibujo cambia y un color ya no
## aparece, ese efecto simplemente no se ve.

const ALERT_COLOR := Color("bd3534")
const SCREEN_BACK := Color("062c38")
const SCREEN_LIGHT := Color("76e7d1")
const WINDOW_COLORS := [Color("edc176"), Color("7ac8ae"), Color("7ac9b3")]
const BEACON_COLOR := Color("df3637")
const LED_COLOR := Color("53d746")
const MUG_RIM_COLOR := Color("c5bbb1")
const SKY_COLOR := Color("101e31")
const CLOUD_COLOR := Color("17293f")
## El cielo solo se busca en la parte alta del dibujo.
const SKY_MAX_ROW := 40

const ALERT_FLASH := Color("ff6a5c")
const ALERT_PERIOD := 1.3
const ALERT_BRIGHT := 0.35
const HOP_PERIOD := 6.5
## Momentos del salto (segundos desde que empieza) en que el sobre está arriba.
const HOP_UP := [Vector2(0.0, 0.12), Vector2(0.24, 0.36)]
const GLOW_PERIOD := 4.0
const GLOW_ALPHA := Vector2(0.03, 0.11)
const SCAN_PERIOD := 3.2
const SCAN_ALPHA := 0.16
const WINDOW_INTERVAL := Vector2(0.8, 2.6)
const WINDOW_DARK_TIME := Vector2(1.5, 6.0)
const WINDOW_MAX_DARK := 3
const CLOUD_STEP := 1.6
const PLANE_FIRST := 4.0
const PLANE_INTERVAL := Vector2(22.0, 38.0)
const PLANE_SPEED := 7.0
const PLANE_LIGHT := Color("fff1d6")
const PLANE_NAV := Color("ff5a4f")
const BEACON_PERIOD := 2.2
const BEACON_ON := 0.5
const STEAM_INTERVAL := 0.32
const STEAM_LIFE := 2.4
const STEAM_SPEED := 4.5
const STEAM_ALPHA := 0.4
## Sellos PERMITIR (verde) y BLOQUEAR (rojo): zona que ocupa cada uno, color del
## mango para comprobar que siguen ahí y momento del ciclo en que sellan.
const STAMPS := [
	{"rect": Rect2i(95, 48, 16, 21), "handle": Color("145d3d"), "at": 0.8},
	{"rect": Rect2i(112, 49, 15, 20), "handle": Color("b83535"), "at": 3.3},
]
const STAMP_OUTLINE := Color("030911")
const STAMP_PERIOD := 5.0
## Golpe de sello: [desde, hasta, filas hacia arriba]. Sube, baja y aprieta.
const STAMP_STEPS := [
	Vector3(0.0, 0.1, 1), Vector3(0.1, 0.4, 2), Vector3(0.4, 0.46, 1),
	Vector3(0.46, 0.56, 0), Vector3(0.56, 0.64, -1),
]
const STAMP_IMPACT := Vector2(0.46, 0.62)
const STAMP_SHADOW_ALPHA := 0.45
const STAMP_PUFF_ALPHA := 0.55

var _texture: Texture2D
var _image_size := Vector2.ZERO
var _alert: Array[Vector2i] = []
## Pantalla como tramos por fila: [y, x_inicial, ancho].
var _screen_runs: Array[Vector3i] = []
var _screen_rows := Vector2i(-1, -1)
## Rectángulo del sobre y el aviso, que es lo que salta.
var _mail_rect := Rect2i()
## Ventanas: {"rect": Rect2i, "dark": Color, "off_until": float}.
var _windows: Array[Dictionary] = []
## 1 donde hay cielo o nube: por ahí pasan las nubes y el avión.
var _sky_mask := PackedByteArray()
var _clouds: Array[Vector2i] = []
var _sky_rows := Vector2i(-1, -1)
var _beacon: Array[Vector2i] = []
var _beacon_dark := Color.BLACK
var _led: Array[Vector2i] = []
var _led_dark := Color.BLACK
var _steam_origin := Rect2i()
var _steam: Array = []
## Sellos encontrados: {"pixels": [[Vector2i, Color]], "fill": {fila: Color},
## "base": Rect2i de su fila inferior, "at": float}.
var _stamps: Array[Dictionary] = []

var _time := 0.0
var _next_window := 1.0
var _next_steam := 0.0
var _led_off_until := 0.0
var _next_led := 2.0
var _plane := {}
var _next_plane := PLANE_FIRST
var _rng := RandomNumberGenerator.new()


func setup(texture: Texture2D) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	_texture = texture
	var image := texture.get_image()
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	_image_size = Vector2(image.get_size())
	_scan(image)


## Número de ventanas encendidas que se pueden apagar (para las pruebas).
func window_count() -> int:
	return _windows.size()


func has_alert() -> bool:
	return not _alert.is_empty()


func cloud_count() -> int:
	return _clouds.size()


func _scan(image: Image) -> void:
	var width := image.get_width()
	var height := image.get_height()
	var lit := {}
	var mug_rim := Rect2i()
	_sky_mask.resize(width * height)
	for y in height:
		var run_start := -1
		for x in width + 1:
			var color := image.get_pixel(x, y) if x < width else Color.TRANSPARENT
			var on_screen := _same(color, SCREEN_BACK) or _same(color, SCREEN_LIGHT)
			if on_screen and run_start < 0:
				run_start = x
			elif not on_screen and run_start >= 0:
				_screen_runs.append(Vector3i(y, run_start, x - run_start))
				run_start = -1
			if x == width:
				continue
			var point := Vector2i(x, y)
			if _same(color, ALERT_COLOR):
				_alert.append(point)
				_mail_rect = _grow(_mail_rect, point)
			elif _same(color, SCREEN_LIGHT):
				_mail_rect = _grow(_mail_rect, point)
			elif _same(color, BEACON_COLOR):
				_beacon.append(point)
			elif _same(color, LED_COLOR):
				_led.append(point)
			elif _same(color, MUG_RIM_COLOR):
				mug_rim = _grow(mug_rim, point)
			elif y < SKY_MAX_ROW and (_same(color, SKY_COLOR) or _same(color, CLOUD_COLOR)):
				_sky_mask[y * width + x] = 1
				_sky_rows = Vector2i(y, y) if _sky_rows.x < 0 else Vector2i(_sky_rows.x, y)
				if _same(color, CLOUD_COLOR):
					_clouds.append(point)
			elif _matches(color, WINDOW_COLORS):
				lit[point] = true
	if not _screen_runs.is_empty():
		_screen_rows = Vector2i(_screen_runs[0].x, _screen_runs[-1].x)
	if not _beacon.is_empty():
		_beacon_dark = _neighbor(image, _beacon, BEACON_COLOR)
	if not _led.is_empty():
		_led_dark = _neighbor(image, _led, LED_COLOR)
	if mug_rim.size != Vector2i.ZERO:
		# El vapor nace justo encima del borde de la taza, por dentro.
		_steam_origin = Rect2i(mug_rim.position.x + 1, mug_rim.position.y - 1, maxi(1, mug_rim.size.x - 2), 1)
	_group_windows(image, lit)
	for stamp in STAMPS:
		_find_stamp(image, stamp)


## Toma los píxeles del sello que no son fondo. El fondo de cada fila es el
## color justo a la izquierda de la zona: con él se tapa el hueco al levantarlo.
func _find_stamp(image: Image, stamp: Dictionary) -> void:
	var rect: Rect2i = stamp.rect
	if not Rect2i(Vector2i(1, 0), image.get_size() - Vector2i(1, 0)).encloses(rect):
		return
	var pixels: Array = []
	var fill := {}
	var has_handle := false
	var bottom := Rect2i()
	for y in range(rect.position.y, rect.end.y):
		var back := image.get_pixel(rect.position.x - 1, y)
		fill[y] = back
		for x in range(rect.position.x, rect.end.x):
			var color := image.get_pixel(x, y)
			# El contorno negro coincide con la línea del borde de la mesa: siempre es sello.
			if _same(color, back) and not _same(color, STAMP_OUTLINE):
				continue
			pixels.append([Vector2i(x, y), color])
			has_handle = has_handle or _same(color, stamp.handle)
			if y == rect.end.y - 1:
				bottom = _grow(bottom, Vector2i(x, y))
	if has_handle and not pixels.is_empty():
		_stamps.append({"pixels": pixels, "fill": fill, "base": bottom, "at": stamp.at})


func stamp_count() -> int:
	return _stamps.size()


## Filas que el sello está levantado ahora (negativo: aprieta hacia abajo).
func _stamp_lift(stamp: Dictionary) -> int:
	var moment := fposmod(_time - stamp.at, STAMP_PERIOD)
	for step in STAMP_STEPS:
		if moment >= step.x and moment < step.y:
			return int(step.z)
	return 0


func _grow(rect: Rect2i, point: Vector2i) -> Rect2i:
	if rect.size == Vector2i.ZERO:
		return Rect2i(point, Vector2i.ONE)
	return rect.expand(point).expand(point + Vector2i.ONE)


## Agrupa los píxeles encendidos en ventanas (bloques conectados) y guarda el
## color del edificio que las rodea, para pintarlas apagadas.
func _group_windows(image: Image, lit: Dictionary) -> void:
	var seen := {}
	for start in lit:
		if seen.has(start):
			continue
		var stack: Array = [start]
		var pixels: Array[Vector2i] = []
		seen[start] = true
		while not stack.is_empty():
			var point: Vector2i = stack.pop_back()
			pixels.append(point)
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = point + step
				if lit.has(next) and not seen.has(next):
					seen[next] = true
					stack.append(next)
		var rect := Rect2i(pixels[0], Vector2i.ONE)
		for point in pixels:
			rect = _grow(rect, point)
		var color := image.get_pixelv(pixels[0])
		_windows.append({"rect": rect, "dark": _neighbor(image, pixels, color), "off_until": 0.0})


## Primer color vecino distinto de "own": el fondo sobre el que está la pieza.
func _neighbor(image: Image, pixels: Array, own: Color) -> Color:
	var bounds := Rect2i(Vector2i.ZERO, image.get_size())
	for point in pixels:
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = point + step
			if bounds.has_point(next) and not pixels.has(next):
				var color := image.get_pixelv(next)
				if not _same(color, own):
					return color
	return Color.BLACK


func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01 and a.a > 0.5


func _matches(color: Color, palette: Array) -> bool:
	for entry in palette:
		if _same(color, entry):
			return true
	return false


func _is_sky(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= int(_image_size.x) or y >= int(_image_size.y):
		return false
	return _sky_mask[y * int(_image_size.x) + x] == 1


func _process(delta: float) -> void:
	if _image_size == Vector2.ZERO:
		return
	_time += delta
	_update_windows()
	_update_led()
	_update_plane(delta)
	_update_steam(delta)
	queue_redraw()


func _update_windows() -> void:
	if _windows.is_empty() or _time < _next_window:
		return
	_next_window = _time + _rng.randf_range(WINDOW_INTERVAL.x, WINDOW_INTERVAL.y)
	var dark := 0
	for window in _windows:
		if window.off_until > _time:
			dark += 1
	if dark >= WINDOW_MAX_DARK:
		return
	var window: Dictionary = _windows[_rng.randi_range(0, _windows.size() - 1)]
	if window.off_until <= _time:
		window.off_until = _time + _rng.randf_range(WINDOW_DARK_TIME.x, WINDOW_DARK_TIME.y)


## El piloto del monitor queda encendido y a veces titila, como actividad.
func _update_led() -> void:
	if _led.is_empty() or _time < _next_led:
		return
	_led_off_until = _time + _rng.randf_range(0.05, 0.12)
	_next_led = _time + (_rng.randf_range(0.15, 0.3) if _rng.randf() < 0.6 else _rng.randf_range(1.5, 4.0))


## El avión entra por la derecha a una altura con cielo y sale por la izquierda.
func _update_plane(delta: float) -> void:
	if _sky_rows.x < 0:
		return
	if _plane.is_empty():
		if _time >= _next_plane:
			var top := _sky_rows.x + 1
			var bottom := mini(_sky_rows.y, top + 10)
			_plane = {"x": _image_size.x + 2.0, "y": _rng.randi_range(top, bottom)}
		return
	_plane.x -= PLANE_SPEED * delta
	if _plane.x < -3.0:
		_plane = {}
		_next_plane = _time + _rng.randf_range(PLANE_INTERVAL.x, PLANE_INTERVAL.y)


func _update_steam(delta: float) -> void:
	if _steam_origin.size == Vector2i.ZERO:
		return
	if _time >= _next_steam:
		_next_steam = _time + STEAM_INTERVAL
		var x := _steam_origin.position.x + _rng.randi_range(0, _steam_origin.size.x - 1)
		_steam.append({"x": float(x), "y": float(_steam_origin.position.y), "age": 0.0, "phase": _rng.randf() * TAU})
	for puff in _steam:
		puff.age += delta
		puff.y -= STEAM_SPEED * delta
	_steam = _steam.filter(func(puff: Dictionary) -> bool: return puff.age < STEAM_LIFE)




## 1 mientras el sobre está arriba durante el salto; 0 el resto del tiempo.
func _hop_offset() -> int:
	var moment := fmod(_time, HOP_PERIOD)
	for span in HOP_UP:
		if moment >= span.x and moment < span.y:
			return 1
	return 0


func _alert_flashing() -> bool:
	return fmod(_time, ALERT_PERIOD) < ALERT_BRIGHT


func _draw() -> void:
	if _image_size == Vector2.ZERO:
		return
	# Mismo encaje que el TextureRect de fondo (cubrir y centrar).
	var scale_factor := maxf(size.x / _image_size.x, size.y / _image_size.y)
	var offset := (size - _image_size * scale_factor) / 2.0
	draw_set_transform(offset, 0.0, Vector2(scale_factor, scale_factor))
	_draw_sky()
	var hop := _hop_offset()
	if hop > 0 and _mail_rect.size != Vector2i.ZERO:
		# Repinta el sobre una fila más arriba y tapa la fila que queda libre.
		draw_rect(Rect2(_mail_rect), SCREEN_BACK)
		var dest := Rect2(_mail_rect.position - Vector2i(0, hop), _mail_rect.size)
		draw_texture_rect_region(_texture, dest, Rect2(_mail_rect))
	_draw_screen()
	if _alert_flashing():
		for point in _alert:
			draw_rect(Rect2(Vector2(point - Vector2i(0, hop)), Vector2.ONE), ALERT_FLASH)
	for window in _windows:
		if window.off_until > _time:
			draw_rect(Rect2(window.rect), window.dark)
	if fmod(_time, BEACON_PERIOD) >= BEACON_ON:
		for point in _beacon:
			draw_rect(Rect2(Vector2(point), Vector2.ONE), _beacon_dark)
	if _led_off_until > _time:
		for point in _led:
			draw_rect(Rect2(Vector2(point), Vector2.ONE), _led_dark)
	_draw_stamps()
	_draw_steam()


## Borra las nubes del dibujo y las vuelve a pintar desplazadas a la derecha,
## solo donde hay cielo: así pasan por detrás de los edificios.
func _draw_sky() -> void:
	if not _clouds.is_empty():
		var width := int(_image_size.x)
		var shift := int(_time / CLOUD_STEP)
		for point in _clouds:
			draw_rect(Rect2(Vector2(point), Vector2.ONE), SKY_COLOR)
		for point in _clouds:
			var x := posmod(point.x + shift, width)
			if _is_sky(x, point.y):
				draw_rect(Rect2(x, point.y, 1, 1), CLOUD_COLOR)
	if not _plane.is_empty():
		var x := int(roundf(_plane.x))
		var y: int = _plane.y
		if _is_sky(x, y):
			var strobe := fmod(_time, 1.0) < 0.12
			draw_rect(Rect2(x, y, 1, 1), PLANE_LIGHT if strobe else Color(PLANE_NAV, 0.7))


## Brillo que respira sobre toda la pantalla y una fila más clara que baja.
func _draw_screen() -> void:
	if _screen_runs.is_empty():
		return
	var glow := Color(SCREEN_LIGHT, lerpf(GLOW_ALPHA.x, GLOW_ALPHA.y, _breath()))
	var rows := _screen_rows.y - _screen_rows.x + 1
	var scan_row := _screen_rows.x + int(fmod(_time, SCAN_PERIOD) / SCAN_PERIOD * (rows + 6)) - 3
	for run in _screen_runs:
		var rect := Rect2(run.y, run.x, run.z, 1)
		draw_rect(rect, glow)
		if run.x == scan_row:
			draw_rect(rect, Color(SCREEN_LIGHT, SCAN_ALPHA))
		elif absi(run.x - scan_row) == 1:
			draw_rect(rect, Color(SCREEN_LIGHT, SCAN_ALPHA * 0.4))


func _breath() -> float:
	return 0.5 - 0.5 * cos(_time * TAU / GLOW_PERIOD)


## Cada sello se levanta por turnos con su sombra debajo y cae con un golpe:
## se tapan sus píxeles con el fondo de cada fila y se repintan desplazados.
func _draw_stamps() -> void:
	for stamp in _stamps:
		var lift := _stamp_lift(stamp)
		var base: Rect2i = stamp.base
		if lift != 0:
			for entry in stamp.pixels:
				var point: Vector2i = entry[0]
				draw_rect(Rect2(Vector2(point), Vector2.ONE), stamp.fill[point.y])
			if lift > 0:
				var shadow := Rect2(base.position.x + 1, base.position.y, base.size.x - 2, 1)
				draw_rect(shadow, Color(0, 0, 0, STAMP_SHADOW_ALPHA))
			for entry in stamp.pixels:
				var point: Vector2i = entry[0]
				draw_rect(Rect2(point.x, point.y - lift, 1, 1), entry[1])
		var moment := fposmod(_time - stamp.at, STAMP_PERIOD)
		if moment >= STAMP_IMPACT.x and moment < STAMP_IMPACT.y:
			# Dos chispas a cada lado de la base al golpear la mesa.
			var puff := Color(MUG_RIM_COLOR, STAMP_PUFF_ALPHA)
			var left := base.position.x
			var right := base.end.x - 1
			var y := base.position.y
			for spark in [Vector2(left - 2, y), Vector2(left - 3, y - 1), Vector2(right + 2, y), Vector2(right + 3, y - 1)]:
				draw_rect(Rect2(spark, Vector2.ONE), puff)


## Cada bocanada sube ondulando y se desvanece; siempre en píxeles enteros.
func _draw_steam() -> void:
	for puff in _steam:
		var life: float = puff.age / STEAM_LIFE
		var alpha := STEAM_ALPHA * sin(life * PI)
		var x := roundf(puff.x + sin(puff.age * 2.2 + puff.phase) * 1.2)
		var y := roundf(puff.y)
		draw_rect(Rect2(x, y, 1, 1), Color(MUG_RIM_COLOR, alpha))


