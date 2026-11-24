extends Control
## Sello de decisión: al pulsar PERMITIR o BLOQUEAR, una foto del correo
## recién decidido queda encima del panel de lectura, el sello cae sobre ella
## y luego la foto se desliza y se desvanece dejando ver el correo siguiente.
##
## La sesión ya avanzó cuando aparece el sello: es solo una animación y no
## bloquea el ratón. El sello dice lo que eligió el jugador, nunca si acertó.
## Se dibuja con draw_string (no es un Label) para no sumar texto al turno.

const SLAM_TIME := 0.12
const HOLD_TIME := 0.38
const EXIT_TIME := 0.26
const SLAM_SCALE := 1.8
const ANGLE := -0.12
const FONT_SIZE := 58
const BORDER := 6
const GAP := 6
const PAD := Vector2(28, 14)
const ALPHA := 0.9
const EXIT_SHIFT := -60.0

var _snapshot: Texture2D
var _allow := true
var _scale := SLAM_SCALE
var _stamp_alpha := 0.0
var _exit := 0.0


## "snapshot" es la imagen del correo decidido (puede ser null, por ejemplo
## sin pantalla en las pruebas); "area" es el rectángulo global que cubre.
func setup(snapshot: Texture2D, area: Rect2, allow: bool) -> void:
	_snapshot = snapshot
	_allow = allow
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = area.position
	size = area.size
	clip_contents = true


func _ready() -> void:
	var tween := create_tween()
	tween.tween_method(_set_slam, 0.0, 1.0, SLAM_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(HOLD_TIME)
	tween.tween_method(_set_exit, 0.0, 1.0, EXIT_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(queue_free)


func _set_slam(progress: float) -> void:
	_scale = lerpf(SLAM_SCALE, 1.0, progress)
	_stamp_alpha = progress
	queue_redraw()


func _set_exit(progress: float) -> void:
	_exit = progress
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - _exit
	if _snapshot != null:
		draw_texture_rect(_snapshot, Rect2(Vector2(EXIT_SHIFT * _exit, 0), size), false, Color(1, 1, 1, fade))
	var font := get_theme_font("font", "Label")
	if font == null:
		return
	var text := Loc.text("STAMP_ALLOWED" if _allow else "STAMP_BLOCKED")
	var ink := Color(Art.color("allow_dark" if _allow else "block"), ALPHA * _stamp_alpha * fade)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var box := text_size + PAD * 2.0
	var center := size / 2.0 + Vector2(EXIT_SHIFT * _exit, 0)
	draw_set_transform(center, ANGLE, Vector2(_scale, _scale))
	var outer := Rect2(-box / 2.0, box)
	draw_rect(outer, ink, false, BORDER)
	draw_rect(outer.grow(-(BORDER + GAP)), ink, false, BORDER / 2.0)
	var baseline := Vector2(-text_size.x / 2.0, font.get_ascent(FONT_SIZE) - text_size.y / 2.0)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, ink)
	draw_set_transform(Vector2.ZERO)
