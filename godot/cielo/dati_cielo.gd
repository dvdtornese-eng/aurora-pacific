class_name DatiCielo
extends RefCounted
## Legge i file cotti da cielo/cuoci/: la tabella dell'atmosfera, il colore del sole e le correzioni colore per momento.
## (Per l'esportazione: aggiungere `cielo/dati/*` ai file da includere.)

const CARTELLA := "res://cielo/dati/"
const LUT := Vector3i(64, 64, 32)      # come in cuoci/atmosfera.py
const TONI := 17                        # come in cuoci/toni.py
const MOMENTI := 5                      # alba, giorno, tramonto, notte, temporale

var _sole_da: float = -4.0
var _sole_passo: float = 0.5
var _sole: Array = []
var _toni: PackedByteArray


func _init() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "sole.json"))
	_sole_da = j["gradi_da"]
	_sole_passo = j["gradi_passo"]
	_sole = j["luce"]
	_toni = FileAccess.get_file_as_bytes(CARTELLA + "toni.bin")


func tabella_cielo() -> ImageTexture3D:
	var dati: PackedByteArray = FileAccess.get_file_as_bytes(CARTELLA + "cielo.bin")
	var fetta: int = LUT.x * LUT.y * 8
	var immagini: Array[Image] = []
	for z: int in LUT.z:
		immagini.append(Image.create_from_data(LUT.x, LUT.y, false, Image.FORMAT_RGBAH, dati.slice(z * fetta, (z + 1) * fetta)))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGBAH, LUT.x, LUT.y, LUT.z, false, immagini)
	return t


## luce diretta del sole (lineare, con la forza) per questa altezza in gradi
func luce_sole(gradi: float) -> Vector3:
	var f: float = clampf((gradi - _sole_da) / _sole_passo, 0.0, _sole.size() - 1.001)
	var i: int = int(f)
	var a := Vector3(_sole[i][0], _sole[i][1], _sole[i][2])
	var b := Vector3(_sole[i + 1][0], _sole[i + 1][1], _sole[i + 1][2])
	return a.lerp(b, f - i)


## cubo di correzione colore mescolato secondo i pesi (somma 1) dei momenti
func toni(pesi: PackedFloat32Array) -> Array[Image]:
	var voci: int = TONI * TONI * TONI * 3
	var mix := PackedByteArray()
	mix.resize(voci)
	for i: int in voci:
		var v: float = 0.0
		for m: int in MOMENTI:
			if pesi[m] > 0.0:
				v += pesi[m] * _toni[m * voci + i]
		mix[i] = int(v + 0.5)
	var fette: Array[Image] = []
	var fetta: int = TONI * TONI * 3
	for z: int in TONI:
		fette.append(Image.create_from_data(TONI, TONI, false, Image.FORMAT_RGB8, mix.slice(z * fetta, (z + 1) * fetta)))
	return fette
