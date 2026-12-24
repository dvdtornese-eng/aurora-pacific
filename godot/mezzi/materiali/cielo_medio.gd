extends RefCounted
## Zenit e orizzonte medio del cielo per la vernice nel browser (browser.gdshaderinc): valgono uguali per ogni vertice, quindi li
## calcola il processore (Cielo.cielo_medio) e qui diventano un'immagine di due puntini, data a tutti i materiali dello shader.

## solo la vernice dei mezzi e le eliche: sono loro a disegnare decine di migliaia di vertici a fotogramma
const VIE: Array[String] = ["res://mezzi/materiali/vernice.gdshader", "res://mezzi/materiali/elica.gdshader"]

static var immagine: Image            ## quello che sta sulla scheda grafica (per le prove)
static var _texture: ImageTexture


static func scritto() -> bool:
	return _texture != null


static func scrivi(zenit: Vector3, orizzonte: Vector3) -> void:
	if immagine == null:
		immagine = Image.create_empty(2, 1, false, Image.FORMAT_RGBAH)
	immagine.set_pixel(0, 0, Color(zenit.x, zenit.y, zenit.z))
	immagine.set_pixel(1, 0, Color(orizzonte.x, orizzonte.y, orizzonte.z))
	if _texture == null:
		_texture = ImageTexture.create_from_image(immagine)
		_dai(_texture)
	else:
		_texture.update(immagine)


## senza cielo montato lo shader torna a calcolarli da sé: mai due colori rimasti dalla scena di prima
static func togli() -> void:
	if _texture != null:
		_texture = null
		_dai(null)


static func _dai(t: Texture2D) -> void:
	for via: String in VIE:
		(load(via) as Shader).set_default_texture_parameter(&"cielo_medio", t)
