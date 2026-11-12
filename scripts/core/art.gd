extends Node
## Autoload que entrega todo el arte desde res://art/ por nombre.
## Para reemplazar un recurso basta con poner un archivo con el mismo nombre
## (png, svg, webp o jpg) en esa carpeta; los colores están en palette.json.

const DataLoader := preload("res://scripts/core/data_loader.gd")
const ART_DIR := "res://art/"
const PALETTE_FILE := "res://art/palette.json"
const TEXTURE_EXTENSIONS := ["png", "svg", "webp", "jpg"]
const FALLBACK_COLOR := Color(1, 0, 1)

var _palette: Dictionary = {}
var _textures: Dictionary = {}


func _ready() -> void:
	_palette = DataLoader.read_dictionary(PALETTE_FILE).get("colors", {})


func color(color_name: String) -> Color:
	if _palette.has(color_name):
		return Color.html(String(_palette[color_name]))
	push_warning("Color no definido en la paleta: %s" % color_name)
	return FALLBACK_COLOR


func texture(art_name: String) -> Texture2D:
	if _textures.has(art_name):
		return _textures[art_name]
	for extension in TEXTURE_EXTENSIONS:
		var path: String = ART_DIR + art_name + "." + extension
		if ResourceLoader.exists(path):
			var loaded: Texture2D = load(path)
			_textures[art_name] = loaded
			return loaded
	push_warning("No se encontró el arte: %s" % art_name)
	_textures[art_name] = null
	return null


## Crea un panel plano con los colores de la paleta.
func box(background: String, border: String = "", border_width: int = 2, radius: int = 8, padding: int = 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color(background)
	if not border.is_empty():
		style.border_color = color(border)
		style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style
