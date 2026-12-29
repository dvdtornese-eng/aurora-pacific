class_name GrigliaQuote
extends RefCounted
## Una mappa di quote (contratto, sezione 6): interi a 16 bit senza segno, righe da nord a sud, byte basso prima. Il
## campione (i, j) sta in x0 + (i + 0,5) * passo: la lettura è la stessa che fa la scheda grafica su una texture.

var x0: float
var z0: float
var passo: float
var nx: int
var nz: int
var quota_min: float
var quota_max: float
var byte: PackedByteArray


## le mappe intere aperte (la terra e il suo contorno): le tiene in vita chi le usa, qui resta solo il segno
static var _aperte: Dictionary[String, WeakRef] = {}
static var _turno := Mutex.new()


func _init(x: float, z: float, ogni: float, colonne: int, righe: int, minima: float, massima: float, dati: PackedByteArray) -> void:
	x0 = x
	z0 = z
	passo = ogni
	nx = colonne
	nz = righe
	quota_min = minima
	quota_max = massima
	byte = dati


## i file del dettaglio sono compressi con gzip (il nome resta .bin: l'esportazione include solo quelli)
static func apri_gz(via: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(via).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)


## La mappa intera di un teatro, da `dati/mappe/<id>.json`. Il disegno e la simulazione leggono le stesse quote: chi arriva
## secondo prende quelle già aperte (8 MB in meno, che su un iPhone nel browser contano). Il .bin può essere compresso con gzip.
## Niente se il file non c'è: nel browser arriva col pacchetto della mappa, e il menu conta i mezzi di una missione prima
static func di_mappa(mappa: Dictionary) -> GrigliaQuote:
	var via: String = "res://dati/mappe/" + String(mappa["file"])
	if not FileAccess.file_exists(via):
		return null
	_turno.lock()
	var g: GrigliaQuote = _aperte[via].get_ref() as GrigliaQuote if _aperte.has(via) else null
	if g == null:
		var r: Array = mappa["rettangolo"]
		var lati: Array = mappa["lati"]
		g = GrigliaQuote.new(r[0], r[1], mappa["passo"], int(lati[0]), int(lati[1]), mappa["quota_min"], mappa["quota_max"], leggi(via))
		_aperte[via] = weakref(g)
	_turno.unlock()
	return g


## un file di quote: due byte per campione, così come sono, compressi con gzip o in un WebP senza perdita (nel browser: li scrive
## strumenti/pacchetti/quote_strette.gd)
static func leggi(via: String) -> PackedByteArray:
	var dati: PackedByteArray = FileAccess.get_file_as_bytes(via)
	if dati.slice(0, 4).get_string_from_ascii() == "RIFF":
		var im: Image = Image.new()
		im.load_webp_from_buffer(dati)
		im.convert(Image.FORMAT_RG8)
		return im.get_data()
	var gz: bool = dati.size() > 2 and dati[0] == 0x1f and dati[1] == 0x8b
	return dati.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP) if gz else dati


func contiene(x: float, z: float) -> bool:
	return x >= x0 and z >= z0 and x < x0 + nx * passo and z < z0 + nz * passo


## rettangolo in metri: x0, z0, largo, lungo
func rettangolo() -> Vector4:
	return Vector4(x0, z0, nx * passo, nz * passo)


## con `dimezzata` un punto ogni due per lato (la media di quattro): la legge solo il disegno, `quota()` resta piena.
## Nel browser sono gli stessi byte in due canali (vedi quote.gdshaderinc)
func texture(dimezzata: bool = false) -> ImageTexture:
	var img: Image = Image.create_from_data(nx, nz, false, Image.FORMAT_R16, byte)
	if dimezzata:
		img.convert(Image.FORMAT_RF)
		img.resize(nx / 2, nz / 2, Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_R16)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		img = in_due_canali(img)
	return ImageTexture.create_from_image(img)


## da un canale a 16 bit a due da 8, senza cambiare un byte
static func in_due_canali(img: Image) -> Image:
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RG8, img.get_data())


## quota in metri, interpolata; fuori dal rettangolo è la quota minima (mare aperto)
func quota(x: float, z: float) -> float:
	if not (x >= x0 and z >= z0 and x < x0 + nx * passo and z < z0 + nz * passo):   # `contiene`, senza la chiamata: centinaia a fotogramma
		return quota_min
	var u: float = clampf((x - x0) / passo - 0.5, 0.0, nx - 1.001)
	var v: float = clampf((z - z0) / passo - 0.5, 0.0, nz - 1.001)
	var i: int = int(u)
	var j: int = int(v)
	var o: int = (j * nx + i) * 2
	var a: float = lerpf(byte.decode_u16(o), byte.decode_u16(o + 2), u - i)
	var b: float = lerpf(byte.decode_u16(o + nx * 2), byte.decode_u16(o + nx * 2 + 2), u - i)
	return lerpf(quota_min, quota_max, lerpf(a, b, v - j) / 65535.0)


## la quota più alta che `quota` può dare nel rettangolo da (ax, az) a (bx, bz): guarda tutti i campioni che ci entrano
func massimo(ax: float, az: float, bx: float, bz: float) -> float:
	if bx < x0 or bz < z0 or ax >= x0 + nx * passo or az >= z0 + nz * passo:
		return quota_min
	var i0: int = int(clampf((ax - x0) / passo - 0.5, 0.0, nx - 1.001))
	var i1: int = int(clampf((bx - x0) / passo - 0.5, 0.0, nx - 1.001)) + 1
	var j0: int = int(clampf((az - z0) / passo - 0.5, 0.0, nz - 1.001))
	var j1: int = int(clampf((bz - z0) / passo - 0.5, 0.0, nz - 1.001)) + 1
	var piu: int = 0
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			piu = maxi(piu, byte.decode_u16((j * nx + i) * 2))
	return lerpf(quota_min, quota_max, piu / 65535.0)


## quota più bassa e più alta dentro un quadrato, a campioni: per scartare il mare e fare le scatole delle piastrelle
func estremi(x: float, z: float, lungo: float) -> Vector2:
	var salto: float = maxf(lungo / 24.0, passo)
	var basso: float = quota_max
	var alto: float = quota_min
	var pz: float = z
	while pz <= z + lungo + 0.1:
		var px: float = x
		while px <= x + lungo + 0.1:
			var q: float = quota(px, pz)
			basso = minf(basso, q)
			alto = maxf(alto, q)
			px += salto
		pz += salto
	return Vector2(basso, alto)
