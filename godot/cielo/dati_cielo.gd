class_name DatiCielo
extends RefCounted
## Legge i file cotti da cielo/cuoci/: la tabella dell'atmosfera, il colore del sole e le correzioni colore per momento.
## (Per l'esportazione: aggiungere `cielo/dati/*` ai file da includere.)

const CARTELLA := "res://cielo/dati/"
const LUT := Vector3i(64, 64, 32)      # come in cuoci/atmosfera.py
const TONI := 17                        # come in cuoci/toni.py
const MOMENTI := 5                      # alba, giorno, tramonto, notte, temporale
const SOLE_A0 := -0.890601              # come ARIA_SOLE_A0 e A1 in aria.gdshaderinc
const SOLE_A1 := 1.325818

var _sole_da: float = -4.0
var _sole_passo: float = 0.5
var _sole: Array = []
var _toni: PackedByteArray
var _lut: PackedByteArray              # la tabella dell'atmosfera, per le letture del processore
var _cubo := PackedByteArray()         # il cubo colore mescolato


func _init() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "sole.json"))
	_sole_da = j["gradi_da"]
	_sole_passo = j["gradi_passo"]
	_sole = j["luce"]
	_toni = FileAccess.get_file_as_bytes(CARTELLA + "toni.bin")
	_lut = FileAccess.get_file_as_bytes(CARTELLA + "cielo.bin")


func tabella_cielo() -> ImageTexture3D:
	var fetta: int = LUT.x * LUT.y * 8
	var immagini: Array[Image] = []
	for z: int in LUT.z:
		immagini.append(Image.create_from_data(LUT.x, LUT.y, false, Image.FORMAT_RGBAH, _lut.slice(z * fetta, (z + 1) * fetta)))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGBAH, LUT.x, LUT.y, LUT.z, false, immagini)
	return t


## la lettura di aria_tabella() fatta dal processore: seno dell'altezza del sole, coseno dell'angolo orizzontale dal
## sole, seno dell'altezza dello sguardo (interpolata come fa la scheda grafica)
func colore_cielo(seno_sole: float, cos_az: float, h: float) -> Vector3:
	var u := Vector3(
			sqrt(acos(clampf(cos_az, -1.0, 1.0)) / PI) * (LUT.x - 1),
			sqrt(asin(clampf(h, 0.0, 1.0)) * (2.0 / PI)) * (LUT.y - 1),
			clampf((atan(4.0 * seno_sole) - SOLE_A0) / (SOLE_A1 - SOLE_A0), 0.0, 1.0) * (LUT.z - 1))
	var i := Vector3i(mini(int(u.x), LUT.x - 2), mini(int(u.y), LUT.y - 2), mini(int(u.z), LUT.z - 2))
	var f: Vector3 = u - Vector3(i)
	var c := Vector3.ZERO
	for k: int in 8:
		var d := Vector3i(k & 1, (k >> 1) & 1, k >> 2)
		var peso: float = (f.x if d.x else 1.0 - f.x) * (f.y if d.y else 1.0 - f.y) * (f.z if d.z else 1.0 - f.z)
		var o: int = (((i.z + d.z) * LUT.y + i.y + d.y) * LUT.x + i.x + d.x) * 8
		c += Vector3(_lut.decode_half(o), _lut.decode_half(o + 2), _lut.decode_half(o + 4)) * peso
	return c


## luce diretta del sole (lineare, con la forza) per questa altezza in gradi
func luce_sole(gradi: float) -> Vector3:
	var f: float = clampf((gradi - _sole_da) / _sole_passo, 0.0, _sole.size() - 1.001)
	var i: int = int(f)
	var a := Vector3(_sole[i][0], _sole[i][1], _sole[i][2])
	var b := Vector3(_sole[i + 1][0], _sole[i + 1][1], _sole[i + 1][2])
	return a.lerp(b, f - i)


## Mescola nel cubo di correzione colore le fette [prima, prima + quante) secondo i pesi (somma 1) dei momenti. Il cubo
## si può preparare un pezzo per fotogramma: quando è intero si legge con fette_toni().
func mescola_toni(pesi: PackedFloat32Array, prima: int, quante: int) -> void:
	var voci: int = TONI * TONI * TONI * 3
	var fetta: int = TONI * TONI * 3
	_cubo.resize(voci)
	var accesi := PackedInt32Array()
	for m: int in MOMENTI:
		if pesi[m] > 0.0:
			accesi.append(m)
	var da: int = prima * fetta
	var a: int = mini(voci, (prima + quante) * fetta)
	# i casi di gran lunga più comuni (un momento solo, o due) senza il giro interno: in GDScript conta
	if accesi.size() == 1:
		var o: int = accesi[0] * voci
		for i: int in range(da, a):
			_cubo[i] = _toni[o + i]
	elif accesi.size() == 2:
		var o0: int = accesi[0] * voci
		var o1: int = accesi[1] * voci
		var p0: float = pesi[accesi[0]]
		var p1: float = pesi[accesi[1]]
		for i: int in range(da, a):
			_cubo[i] = int(p0 * _toni[o0 + i] + p1 * _toni[o1 + i] + 0.5)
	else:
		for i: int in range(da, a):
			var v: float = 0.0
			for m: int in accesi:
				v += pesi[m] * _toni[m * voci + i]
			_cubo[i] = int(v + 0.5)


func fette_toni() -> Array[Image]:
	var fette: Array[Image] = []
	var fetta: int = TONI * TONI * 3
	for z: int in TONI:
		fette.append(Image.create_from_data(TONI, TONI, false, Image.FORMAT_RGB8, _cubo.slice(z * fetta, (z + 1) * fetta)))
	return fette
