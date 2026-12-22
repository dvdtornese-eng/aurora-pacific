class_name DatiIsole
extends RefCounted
## I dati cotti da `cuoci/` (quote, rilievo, maschere) di un'area quadrata, e la lettura della quota dal processore
## uguale a quella che fa lo shader del terreno (campioni al centro dei texel, interpolazione lineare).

const CARTELLA := "res://isole/dati/"
## sotto questa quota non c'è niente da vedere: è il mare aperto
const FONDO := -60.0

var x0: float
var z0: float
var lato: float
var n: int
var quote: ImageTexture
var rilievo: ImageTexture
var maschere: ImageTexture
var _nome: String
var _byte: PackedByteArray


static func leggi(nome: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(CARTELLA + nome).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)


func _init(nome: String, info: Dictionary) -> void:
	x0 = info["x0"]
	z0 = info["z0"]
	lato = info["lato"]
	n = int(info["n"])
	_byte = leggi(nome + "_quote.bin.gz")
	quote = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RH, _byte))
	_nome = nome
	risoluzione(false)


## rilievo e maschere: intere sul PC, a metà lato sul telefono (un quarto della memoria). Le quote restano intere.
func risoluzione(meta: bool) -> void:
	var lato_px: int = n >> 1 if meta else n
	if rilievo != null and rilievo.get_width() == lato_px:
		return
	rilievo = _rgba(_nome + "_rilievo.bin.gz", lato_px)
	maschere = _rgba(_nome + "_maschere.bin.gz", lato_px)


func _rgba(file: String, lato_px: int) -> ImageTexture:
	var i: Image = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, leggi(file))
	if lato_px != n:
		i.resize(lato_px, lato_px, Image.INTERPOLATE_BILINEAR)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func contiene(x: float, z: float) -> bool:
	return x >= x0 and z >= z0 and x < x0 + lato and z < z0 + lato


func rettangolo() -> Vector4:
	return Vector4(x0, z0, lato, float(n))


func quota(x: float, z: float) -> float:
	var u: float = clampf((x - x0) / lato * n - 0.5, 0.0, n - 1.001)
	var v: float = clampf((z - z0) / lato * n - 0.5, 0.0, n - 1.001)
	var i: int = int(u)
	var j: int = int(v)
	var o: int = (j * n + i) * 2
	var a: float = lerpf(_byte.decode_half(o), _byte.decode_half(o + 2), u - i)
	var b: float = lerpf(_byte.decode_half(o + n * 2), _byte.decode_half(o + n * 2 + 2), u - i)
	return lerpf(a, b, v - j)


## quota più alta (e più bassa) dentro un riquadro, a campioni: serve per scartare e per le scatole delle piastrelle
func estremi(x: float, z: float, lungo: float) -> Vector2:
	var passo: float = maxf(lungo / 16.0, lato / n)
	var alto: float = FONDO
	var basso: float = 1200.0
	var pz: float = z
	while pz <= z + lungo + 0.1:
		var px: float = x
		while px <= x + lungo + 0.1:
			var q: float = quota(px, pz)
			alto = maxf(alto, q)
			basso = minf(basso, q)
			px += passo
		pz += passo
	return Vector2(basso, alto)
