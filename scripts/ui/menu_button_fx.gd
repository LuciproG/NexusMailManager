extends Control
## Efectos de un botón del menú principal, dibujados encima sin tapar el clic:
## - Al pasar el ratón aparece una flecha de píxeles que parpadea y una franja
##   de luz cruza el botón una vez.
## - Si el botón es la sección abierta, la flecha queda fija.
## - Al pulsarlo destella.
## - Con "invite", el borde late suave cada pocos segundos para invitar a jugar.

const PIXEL := 4
## Flecha de 3x5 píxeles del dibujo.
const ARROW := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(0, 4)]
const ARROW_LEFT := 14
const ARROW_BLINK := 0.45
const SWEEP_TIME := 0.42
const SWEEP_WIDTH := 30.0
const SWEEP_SLANT := 3
const SWEEP_ALPHA := 0.16
const FLASH_TIME := 0.2
const FLASH_ALPHA := 0.3
const INVITE_PERIOD := 3.2
## Fracción del periodo que dura el latido.
const INVITE_SPAN := 0.4
const INVITE_ALPHA := 0.85
const BORDER := 2

var invite := false
var _button: Button
var _time := 0.0
var _hovered := false
var _hover_time := 0.0
var _flash := 0.0


func setup(button: Button, invite_player: bool = false) -> void:
	_button = button
	invite = invite_player
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.mouse_entered.connect(_on_mouse_entered)
	button.mouse_exited.connect(func() -> void: _hovered = false)
	button.button_down.connect(func() -> void:
		_flash = FLASH_TIME
		Sfx.play("click"))


func _on_mouse_entered() -> void:
	_hovered = true
	_hover_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	_hover_time += delta
	_flash = maxf(0.0, _flash - delta)
	queue_redraw()


func _draw() -> void:
	if _button == null or _button.disabled:
		return
	var accent := Art.color("accent")
	if invite and not _hovered:
		var phase := fmod(_time, INVITE_PERIOD) / INVITE_PERIOD
		if phase < INVITE_SPAN:
			var strength := sin(phase / INVITE_SPAN * PI)
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Color(accent, INVITE_ALPHA * strength), false, BORDER)
	if _hovered and _hover_time < SWEEP_TIME:
		_draw_sweep(_hover_time / SWEEP_TIME)
	var selected := _button.toggle_mode and _button.button_pressed
	if selected or (_hovered and fmod(_hover_time, ARROW_BLINK * 2.0) < ARROW_BLINK):
		var top := roundf(size.y / 2.0 - 2.5 * PIXEL)
		for cell in ARROW:
			draw_rect(Rect2(ARROW_LEFT + cell.x * PIXEL, top + cell.y * PIXEL, PIXEL, PIXEL), accent)
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-BORDER), Color(accent, FLASH_ALPHA * _flash / FLASH_TIME))


## Franja inclinada en escalones de píxeles, recortada al interior del botón.
func _draw_sweep(progress: float) -> void:
	var light := Color(Art.color("text"), SWEEP_ALPHA * sin(progress * PI))
	var inner := Rect2(Vector2.ZERO, size).grow(-BORDER)
	var left := lerpf(-SWEEP_WIDTH - size.y / SWEEP_SLANT, size.x, progress)
	var row := 0.0
	while row < inner.size.y:
		var height := minf(PIXEL * 2.0, inner.size.y - row)
		var x := roundf(left + (inner.size.y - row) / SWEEP_SLANT)
		var band := Rect2(x, inner.position.y + row, SWEEP_WIDTH, height).intersection(inner)
		if band.size.x > 0.0:
			draw_rect(band, light)
		row += height
