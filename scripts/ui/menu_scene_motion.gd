extends Control
## Animación del menú principal sobre la ilustración "menu_scene", sin arte
## adicional: lee los píxeles del dibujo y repinta encima algunos de ellos.
## - El aviso rojo del monitor destella (se aclara; apagarlo dejaría el hueco del sobre).
## - La pantalla respira y una línea de barrido la recorre.
## - Las ventanas encendidas de la ciudad se apagan y encienden al azar.
## - La baliza de la antena y el piloto del monitor parpadean.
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

const ALERT_FLASH := Color("ff6a5c")
const ALERT_PERIOD := 1.3
const ALERT_BRIGHT := 0.35
const GLOW_PERIOD := 4.0
const GLOW_ALPHA := Vector2(0.03, 0.11)
const SCAN_PERIOD := 3.2
const SCAN_ALPHA := 0.16
const WINDOW_INTERVAL := Vector2(0.8, 2.6)
const WINDOW_DARK_TIME := Vector2(1.5, 6.0)
const WINDOW_MAX_DARK := 3
const BEACON_PERIOD := 2.2
const BEACON_ON := 0.5
const STEAM_INTERVAL := 0.32
const STEAM_LIFE := 2.4
const STEAM_SPEED := 4.5
const STEAM_ALPHA := 0.4

var _image_size := Vector2.ZERO
var _alert: Array[Vector2i] = []
## Pantalla como tramos por fila: [y, x_inicial, ancho].
var _screen_runs: Array[Vector3i] = []
var _screen_rows := Vector2i(-1, -1)
## Ventanas: {"rect": Rect2i, "dark": Color, "off_until": float}.
var _windows: Array[Dictionary] = []
var _beacon: Array[Vector2i] = []
var _beacon_dark := Color.BLACK
var _led: Array[Vector2i] = []
var _led_dark := Color.BLACK
var _steam_origin := Rect2i()
var _steam: Array = []

var _time := 0.0
var _next_window := 1.0
var _next_steam := 0.0
var _led_off_until := 0.0
var _next_led := 2.0
var _rng := RandomNumberGenerator.new()


func setup(texture: Texture2D) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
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


func _scan(image: Image) -> void:
	var width := image.get_width()
	var height := image.get_height()
	var lit := {}
	var mug_rim := Rect2i()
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
			elif _same(color, BEACON_COLOR):
				_beacon.append(point)
			elif _same(color, LED_COLOR):
				_led.append(point)
			elif _same(color, MUG_RIM_COLOR):
				mug_rim = Rect2i(point, Vector2i.ONE) if mug_rim.size == Vector2i.ZERO else mug_rim.expand(point).expand(point + Vector2i.ONE)
			else:
				for window_color in WINDOW_COLORS:
					if _same(color, window_color):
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
			rect = rect.expand(point).expand(point + Vector2i.ONE)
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


func _process(delta: float) -> void:
	if _image_size == Vector2.ZERO:
		return
	_time += delta
	_update_windows()
	_update_led()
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


func _draw() -> void:
	if _image_size == Vector2.ZERO:
		return
	# Mismo encaje que el TextureRect de fondo (cubrir y centrar).
	var scale_factor := maxf(size.x / _image_size.x, size.y / _image_size.y)
	var offset := (size - _image_size * scale_factor) / 2.0
	draw_set_transform(offset, 0.0, Vector2(scale_factor, scale_factor))
	_draw_screen()
	if fmod(_time, ALERT_PERIOD) < ALERT_BRIGHT:
		for point in _alert:
			draw_rect(Rect2(Vector2(point), Vector2.ONE), ALERT_FLASH)
	for window in _windows:
		if window.off_until > _time:
			draw_rect(Rect2(window.rect), window.dark)
	if fmod(_time, BEACON_PERIOD) >= BEACON_ON:
		for point in _beacon:
			draw_rect(Rect2(Vector2(point), Vector2.ONE), _beacon_dark)
	if _led_off_until > _time:
		for point in _led:
			draw_rect(Rect2(Vector2(point), Vector2.ONE), _led_dark)
	_draw_steam()


## Brillo que respira sobre toda la pantalla y una fila más clara que baja.
func _draw_screen() -> void:
	if _screen_runs.is_empty():
		return
	var glow := _screen_glow()
	var rows := _screen_rows.y - _screen_rows.x + 1
	var scan_row := _screen_rows.x + int(fmod(_time, SCAN_PERIOD) / SCAN_PERIOD * (rows + 6)) - 3
	for run in _screen_runs:
		var rect := Rect2(run.y, run.x, run.z, 1)
		draw_rect(rect, glow)
		if run.x == scan_row:
			draw_rect(rect, Color(SCREEN_LIGHT, SCAN_ALPHA))
		elif absi(run.x - scan_row) == 1:
			draw_rect(rect, Color(SCREEN_LIGHT, SCAN_ALPHA * 0.4))


func _screen_glow() -> Color:
	var breath := 0.5 - 0.5 * cos(_time * TAU / GLOW_PERIOD)
	return Color(SCREEN_LIGHT, lerpf(GLOW_ALPHA.x, GLOW_ALPHA.y, breath))


## Cada bocanada sube ondulando y se desvanece; siempre en píxeles enteros.
func _draw_steam() -> void:
	for puff in _steam:
		var life: float = puff.age / STEAM_LIFE
		var alpha := STEAM_ALPHA * sin(life * PI)
		var x := roundf(puff.x + sin(puff.age * 2.2 + puff.phase) * 1.2)
		var y := roundf(puff.y)
		draw_rect(Rect2(x, y, 1, 1), Color(MUG_RIM_COLOR, alpha))
