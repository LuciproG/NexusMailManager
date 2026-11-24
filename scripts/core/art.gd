extends Node
## Autoload que entrega todo el arte desde res://art/ por nombre.
## Para reemplazar un recurso basta con poner un archivo con el mismo nombre
## (png, svg, webp o jpg) en esa carpeta; los colores están en palette.json.
##
## Piezas pixel art (art/pieces.json): paneles y botones dibujados a mano.
## Si existe el PNG de una pieza, sustituye al rectángulo de color que usa
## hoy la interfaz; si no existe, todo sigue igual. Las piezas se dibujan a
## tamaño real y se agrandan "pixel_scale" veces sin suavizado.

const DataLoader := preload("res://scripts/core/data_loader.gd")
const ART_DIR := "res://art/"
const PALETTE_FILE := "res://art/palette.json"
const PIECES_FILE := "res://art/pieces.json"
const TEXTURE_EXTENSIONS := ["png", "svg", "webp", "jpg"]
const FONT_FILES := ["font.ttf", "font.otf"]
const FALLBACK_COLOR := Color(1, 0, 1)
## Si falta la pieza de un estado, se tiñe la normal.
const STATE_MODULATE := {"normal": Color(1, 1, 1), "hover": Color(1.2, 1.2, 1.2), "pressed": Color(0.8, 0.8, 0.8), "disabled": Color(0.55, 0.55, 0.55)}

var pixel_scale := 4
var pieces: Dictionary = {}

var _palette: Dictionary = {}
var _textures: Dictionary = {}
var _scaled: Dictionary = {}


func _ready() -> void:
	_palette = DataLoader.read_dictionary(PALETTE_FILE).get("colors", {})
	var piece_data := DataLoader.read_dictionary(PIECES_FILE)
	pieces = piece_data.get("pieces", {})
	pixel_scale = maxi(int(piece_data.get("pixel_scale", 4)), 1)


func color(color_name: String) -> Color:
	if _palette.has(color_name):
		return Color.html(String(_palette[color_name]))
	push_warning("Color no definido en la paleta: %s" % color_name)
	return FALLBACK_COLOR


func texture(art_name: String) -> Texture2D:
	var found := find_texture(art_name)
	if found == null:
		push_warning("No se encontró el arte: %s" % art_name)
	return found


## Igual que texture(), pero sin aviso si no existe: sirve para preguntar.
func find_texture(art_name: String) -> Texture2D:
	if _textures.has(art_name):
		return _textures[art_name]
	var loaded: Texture2D = null
	for extension in TEXTURE_EXTENSIONS:
		var path: String = ART_DIR + art_name + "." + extension
		if ResourceLoader.exists(path):
			loaded = load(path)
			break
	_textures[art_name] = loaded
	return loaded


## Ancho en pantalla de un icono. Un icono PNG dibujado a mano se muestra al
## mayor múltiplo entero de su ancho real que quepa en "box", para que cada
## píxel del dibujo ocupe un número exacto de píxeles de pantalla. Los demás
## iconos conservan "default_size".
func icon_size(art_name: String, box: int, default_size: int) -> int:
	var piece: Dictionary = pieces.get(art_name, {})
	if not piece.get("kind", "") in ["icon", "portrait"] or not ResourceLoader.exists(ART_DIR + art_name + ".png"):
		return default_size
	return pixel_icon_size(int(piece.get("size", [16, 16])[0]), box)


## Retrato dibujado para el nombre que muestra un correo, o "" si todavía no
## está en art/ (entonces se usa el sobre).
func portrait_for(display_name: String) -> String:
	# Se buscan por ruta: este script también se carga en las pruebas, sin los nodos globales.
	var game_data := get_node("/root/GameData")
	var loc := get_node("/root/Loc")
	var piece_name := find_portrait(pieces, game_data.data.get("employee_list", []), display_name, loc.text)
	if piece_name.is_empty() or not ResourceLoader.exists(ART_DIR + piece_name + ".png"):
		return ""
	return piece_name


## Pieza de retrato ("kind": "portrait") que corresponde a un nombre, esté
## dibujada o no. Se busca por el nombre que dice el correo y nunca por su
## dirección: un correo falso con el nombre de un empleado muestra la misma
## cara, así que el retrato no delata ningún ataque. "also" lista claves de
## nombres que imitan a una cuenta, como «Soporte NEXUS» para Soporte.
## "translate" convierte una clave en el texto visible.
static func find_portrait(piece_list: Dictionary, employees: Array, display_name: String, translate: Callable) -> String:
	for piece_name in piece_list:
		var piece: Dictionary = piece_list[piece_name]
		if piece.get("kind", "") != "portrait":
			continue
		for key in piece.get("also", []):
			if translate.call(str(key)) == display_name:
				return piece_name
		for employee in employees:
			if str(employee.get("id", "")) == str(piece.get("employee", "")) and translate.call(str(employee.get("name", ""))) == display_name:
				return piece_name
	return ""


static func pixel_icon_size(native_width: int, box: int) -> int:
	return native_width * maxi(box / maxi(native_width, 1), 1)


## Icono para botones: los botones no agrandan sus iconos, así que un icono
## dibujado en PNG a tamaño real se entrega ya agrandado "pixel_scale" veces.
func icon_texture(art_name: String) -> Texture2D:
	var source := texture(art_name)
	if source == null or not ResourceLoader.exists(ART_DIR + art_name + ".png"):
		return source
	var key := "icon:" + art_name
	if not _scaled.has(key):
		_scaled[key] = scale_texture(source, pixel_scale)
	return _scaled[key]


## Crea el estilo de un panel. Si hay una pieza dibujada para ese fondo
## ("box" en pieces.json) se usa la imagen; si no, un rectángulo plano con
## los colores de la paleta.
func box(background: String, border: String = "", border_width: int = 2, padding: int = 16) -> StyleBox:
	var piece_name := piece_for("box", background)
	if not piece_name.is_empty():
		var textured := piece_box(piece_name, padding)
		if textured != null:
			return textured
	var style := StyleBoxFlat.new()
	style.bg_color = color(background)
	if not border.is_empty():
		style.border_color = color(border)
		style.set_border_width_all(border_width)
	style.anti_aliasing = false
	style.set_content_margin_all(padding)
	return style


## Estilo de un botón dibujado ("allow", "block" o "neutral") en un estado
## ("normal", "hover", "pressed", "disabled"). Devuelve null si no hay pieza
## base, para que quien llama use su estilo de siempre.
func button_box(button_kind: String, state: String, padding: int = 16) -> StyleBox:
	var base := piece_for("button", button_kind)
	if base.is_empty() or find_texture(base) == null:
		return null
	var state_piece := piece_for("button", button_kind, state)
	if not state_piece.is_empty() and find_texture(state_piece) != null:
		return piece_box(state_piece, padding)
	return piece_box(base, padding, STATE_MODULATE.get(state, Color(1, 1, 1)))


## Nombre de la pieza que cumple un papel ("box" o "button"), o "".
## Sin estado se busca la pieza normal (sin "state" en pieces.json).
func piece_for(role: String, value: String, state: String = "") -> String:
	for piece_name in pieces:
		var piece: Dictionary = pieces[piece_name]
		if str(piece.get(role, "")) == value and str(piece.get("state", "")) == state:
			return piece_name
	return ""


func piece_box(piece_name: String, padding: int, modulate: Color = Color(1, 1, 1)) -> StyleBox:
	var source := find_texture(piece_name)
	if source == null:
		return null
	if not _scaled.has(piece_name):
		_scaled[piece_name] = scale_texture(source, pixel_scale)
	var piece: Dictionary = pieces.get(piece_name, {})
	return make_piece_box(_scaled[piece_name], int(piece.get("slice", 0)) * pixel_scale, padding, modulate)


## Agranda una textura un número entero de veces sin suavizado, para que
## los bordes de la pieza midan lo mismo que el resto de la interfaz.
static func scale_texture(source: Texture2D, factor: int) -> Texture2D:
	var image := source.get_image()
	if image == null:
		return source
	if image.is_compressed():
		image.decompress()
	image.resize(image.get_width() * factor, image.get_height() * factor, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


## Panel de nueve partes: las esquinas quedan fijas y los bordes y el centro
## se repiten, así los dibujos no se deforman al cambiar de tamaño.
static func make_piece_box(scaled: Texture2D, margin: int, padding: int, modulate: Color = Color(1, 1, 1)) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = scaled
	style.texture_margin_left = margin
	style.texture_margin_right = margin
	style.texture_margin_top = margin
	style.texture_margin_bottom = margin
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.modulate_color = modulate
	style.set_content_margin_all(maxi(padding, margin))
	return style


## Fuente pixel art opcional (art/font.ttf u otf). Null si no hay.
## - Sin ligaduras: Pixelify Sans une «fi» en un solo glifo que en pantalla
##   parece una «A» («firma» se leía «Arma»).
## - Con suavizado en grises: sin él, en tamaños que no coinciden con la
##   cuadrícula de la fuente algunas letras se deforman (la «B» parecía «G»).
const FONT_DISABLED_FEATURES := ["liga", "clig", "dlig"]


func font() -> Font:
	for file_name in FONT_FILES:
		var path: String = ART_DIR + file_name
		if ResourceLoader.exists(path):
			var loaded: Font = load(path)
			if loaded is FontFile:
				loaded.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
				loaded.hinting = TextServer.HINTING_NONE
			var variation := FontVariation.new()
			variation.base_font = loaded
			var features := {}
			var text_server := TextServerManager.get_primary_interface()
			for feature in FONT_DISABLED_FEATURES:
				features[text_server.name_to_tag(feature)] = 0
			variation.opentype_features = features
			return variation
	return null
