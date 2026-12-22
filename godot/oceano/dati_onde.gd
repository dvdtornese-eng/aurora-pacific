class_name DatiOnde
extends RefCounted
## Le onde cotte da cuoci/cuoci_onde.py: texture per lo shader e la stessa lettura dal processore (per le navi).
## La lettura dal processore ripete passo per passo quella di onde.gdshaderinc: se si cambia una, si cambia l'altra.

const VIA_DATI := "res://oceano/dati/onde.bin"
const VIA_INFO := "res://oceano/dati/onde.json"
const STATI: PackedStringArray = ["calmo", "agitato"]
## le pendenze di ogni cascata: pila compressa di 64 strati (32 calmi, 32 agitati), importata da un atlante
const VIA_PEND := "res://oceano/dati/pend%d.png"

var info: Dictionary
var fotogrammi: int
var cascate_caricate: int
var lato: Vector3          # metri delle tre cascate
var periodo: Vector3       # secondi del ciclo di ciascuna
var smax: Array[Vector3] = []     # per stato: scala delle pendenze per cascata
var m2: Array[Vector3] = []       # per stato: media del quadrato della pendenza per cascata
var raggio: Array[Vector2] = []   # per stato: scala dello spostamento (cascate 0 e 1)
## altezza significativa dei due stati (m)
var hs: Vector2

var dettagli: ImageTexture
var tex_spost: Array[Texture2DArray] = []   # cascate 0 e 1: strati 0..31 calmo, 32..63 agitato
var tex_pend: Array[TextureLayered] = []    # cascate 0, 1 e 2 (sul telefono la 2 è un fotogramma solo)

# copie per il processore: [cascata][strato] = byte dell'immagine con tutte le mipmap
var _spost: Array[Array] = [[], []]
var _mip_inizio: PackedInt32Array = []
var _n_spost: int


func carica(cascate: int) -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(VIA_INFO))
	var atlanti: PackedByteArray = FileAccess.get_file_as_bytes(VIA_DATI)
	fotogrammi = int(info["fotogrammi"])
	_n_spost = int(info["n_spost"])
	var c: Array = info["cascate"]
	lato = Vector3(c[0]["lato"], c[1]["lato"], c[2]["lato"])
	periodo = Vector3(c[0]["periodo"], c[1]["periodo"], c[2]["periodo"])
	for s: String in STATI:
		var k: Array = info["stati"][s]["cascate"]
		smax.append(Vector3(k[0]["smax"], k[1]["smax"], k[2]["smax"]))
		m2.append(Vector3(k[0]["m2_medio"], k[1]["m2_medio"], k[2]["m2_medio"]))
		raggio.append(Vector2(k[0]["raggio"], k[1]["raggio"]))
	hs = Vector2(info["stati"]["calmo"]["hs"], info["stati"]["agitato"]["hs"])

	for i: int in 2:
		var immagini: Array[Image] = _immagini(atlanti, ["spost%d_calmo" % i, "spost%d_agitato" % i])
		for im: Image in immagini:
			_spost[i].append(im.get_data())
		if _mip_inizio.is_empty():
			for l: int in immagini[0].get_mipmap_count() + 1:
				_mip_inizio.append(immagini[0].get_mipmap_offset(l))
		tex_spost.append(_pila(immagini))
	for i: int in 2:
		tex_pend.append(load(VIA_PEND % i) as TextureLayered)
	# il profilo leggero tiene della cascata corta solo un fotogramma del mare calmo (lo shader lo fa scorrere)
	if cascate >= 3:
		tex_pend.append(load(VIA_PEND % 2) as TextureLayered)
	else:
		tex_pend.append(_pila(_immagini(atlanti, ["pend2_fermo"])))
	cascate_caricate = cascate
	dettagli = ImageTexture.create_from_image(_immagini(atlanti, ["dettagli"])[0])


## gli strati di ogni voce, tagliati dal suo atlante WebP senza perdita (cuoci/impacca_onde.py)
func _immagini(atlanti: PackedByteArray, nomi: Array) -> Array[Image]:
	var fuori: Array[Image] = []
	for nome: String in nomi:
		var v: Dictionary = info["voci"][nome]
		var n: int = int(v["lato"])
		var colonne: int = int(v["colonne"])
		var a: int = int(v["inizio"])
		var atlante: Image = Image.new()
		if atlante.load_webp_from_buffer(atlanti.slice(a, a + int(v["byte"]))) != OK:
			push_error("onde.bin: non si legge «%s»" % nome)
		atlante.convert(Image.FORMAT_RGBA8)   # senza trasparenze WebP torna a tre canali
		for s: int in int(v["strati"]):
			var im: Image = atlante.get_region(Rect2i(s % colonne * n, s / colonne * n, n, n))
			im.generate_mipmaps()
			fuori.append(im)
	return fuori


func _pila(immagini: Array[Image]) -> Texture2DArray:
	var t := Texture2DArray.new()
	t.create_from_images(immagini)
	return t


## spostamento (dx, altezza, dz) della cascata `i` nel punto (x, z), al tempo e al livello di mipmap dati
func spostamento(i: int, x: float, z: float, tempo: float, tempesta: float, mip: float) -> Vector3:
	var f: float = fposmod(tempo / periodo[i], 1.0) * fotogrammi
	var f0: int = int(f) % fotogrammi
	var f1: int = (f0 + 1) % fotogrammi
	var w: float = f - floorf(f)
	var q: Vector2 = TramaMare.storto(i, Vector2(x, z))
	var u: float = q.x / lato[i]
	var v: float = q.y / lato[i]
	var somma := Vector3.ZERO
	for s: int in 2:
		var peso: float = tempesta if s == 1 else 1.0 - tempesta
		if peso < 0.001:
			continue
		var base: int = s * fotogrammi
		var a: Vector3 = _campiona(_spost[i][base + f0], u, v, mip)
		var b: Vector3 = _campiona(_spost[i][base + f1], u, v, mip)
		somma += a.lerp(b, w) * (raggio[s][i] * peso)
	return somma


func _campiona(dati: PackedByteArray, u: float, v: float, mip: float) -> Vector3:
	var l0: int = clampi(int(mip), 0, _mip_inizio.size() - 1)
	var a: Vector3 = _bilineare(dati, l0, u, v)
	var t: float = mip - float(l0)
	if t <= 0.0 or l0 + 1 >= _mip_inizio.size():
		return a
	return a.lerp(_bilineare(dati, l0 + 1, u, v), t)


func _bilineare(dati: PackedByteArray, livello: int, u: float, v: float) -> Vector3:
	var n: int = maxi(1, _n_spost >> livello)
	var x: float = u * n - 0.5
	var y: float = v * n - 0.5
	var x0: int = posmod(floori(x), n)
	var y0: int = posmod(floori(y), n)
	var x1: int = (x0 + 1) % n
	var y1: int = (y0 + 1) % n
	var fx: float = x - floorf(x)
	var fy: float = y - floorf(y)
	var o: int = _mip_inizio[livello]
	var a: Vector3 = _texel(dati, o + (y0 * n + x0) * 4)
	var b: Vector3 = _texel(dati, o + (y0 * n + x1) * 4)
	var c: Vector3 = _texel(dati, o + (y1 * n + x0) * 4)
	var d: Vector3 = _texel(dati, o + (y1 * n + x1) * 4)
	return a.lerp(b, fx).lerp(c.lerp(d, fx), fy)


func _texel(dati: PackedByteArray, i: int) -> Vector3:
	return Vector3(dati[i] - 128, dati[i + 1] - 128, dati[i + 2] - 128) / 127.0
