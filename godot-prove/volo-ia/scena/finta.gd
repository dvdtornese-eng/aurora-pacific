extends RefCounted
## Movimento di prova, finché non c'è nucleo/battaglia.gd: stessa interfaccia (aerei, passo, colpi_pos, colpi_vel, colpi_vivi).
## Non è fisica di volo: virate coordinate calcolate da una bancata scritta nel copione. Quattro F4U dietro a due Zero.

const DT: float = 1.0 / 60.0
const QUOTA: float = 520.0
const VELOCITA: float = 96.0
## [istante, bancata in gradi (+ = ala destra giù)]
const COPIONE: Array = [[0.0, 24.0], [2.8, 4.0], [4.6, -30.0], [7.2, -4.0], [8.8, 75.0], [11.6, 72.0], [13.0, 40.0], [15.0, 10.0]]

var aerei: Array[Aereo] = []
var colpi_pos: PackedVector3Array = PackedVector3Array()
var colpi_vel: PackedVector3Array = PackedVector3Array()
var colpi_vivi: int = 0

var _t: float = 0.0
var _ritardi: PackedFloat32Array = PackedFloat32Array()
var _rotte: PackedFloat32Array = PackedFloat32Array()
var _bancate: PackedFloat32Array = PackedFloat32Array()
var _centri: PackedVector3Array = PackedVector3Array()
var _scarti: PackedVector3Array = PackedVector3Array()
var _eta: PackedFloat32Array = PackedFloat32Array()
var _prossimo_colpo: float = 0.0


func _init() -> void:
	# gli F4U rifanno la rotta del primo Zero con un ritardo: stanno dietro di lui (ritardo × velocità metri)
	_metti(&"f4u", Aereo.USA, 1.1, Vector3(0.0, 0.0, 0.0), true)
	_metti(&"f4u", Aereo.USA, 1.22, Vector3(17.0, -2.5, 8.0), false)
	_metti(&"f4u", Aereo.USA, 1.3, Vector3(-20.0, 3.0, 6.0), false)
	_metti(&"f4u", Aereo.USA, 1.45, Vector3(-39.0, 6.0, 16.0), false)
	_metti(&"zero", Aereo.GIAPPONE, 0.0, Vector3(0.0, 4.0, 0.0), false)
	_metti(&"zero", Aereo.GIAPPONE, 0.3, Vector3(34.0, 10.0, -6.0), false)
	for a: Aereo in aerei:
		a.giri = 0.85


func _metti(tipo: StringName, squadra: int, ritardo: float, scarto: Vector3, giocatore: bool) -> void:
	var a: Aereo = Aereo.new()
	a.id = aerei.size()
	a.tipo = tipo
	a.squadra = squadra
	a.giocatore = giocatore
	aerei.append(a)
	_ritardi.append(ritardo)
	_rotte.append(0.0)
	_bancate.append(deg_to_rad(float(COPIONE[0][1])))
	_centri.append(Vector3(0.0, QUOTA, VELOCITA * ritardo))
	_scarti.append(scarto)
	_muovi(a.id, 0.0)


static func bancata_voluta(t: float) -> float:
	var b: float = float(COPIONE[0][1])
	for voce: Array in COPIONE:
		if t >= float(voce[0]):
			b = float(voce[1])
	return deg_to_rad(b)


func passo() -> void:
	_t += DT
	for i: int in aerei.size():
		_muovi(i, DT)
	_spara()
	_muovi_colpi()


func _muovi(i: int, dt: float) -> void:
	var a: Aereo = aerei[i]
	var t: float = _t - _ritardi[i]
	var scarto_banca: float = bancata_voluta(t) - _bancate[i]
	_bancate[i] += clampf(scarto_banca * 3.0, -1.7, 1.7) * dt
	var banca: float = _bancate[i]
	_rotte[i] += Numeri.G * tan(banca) / VELOCITA * dt
	var avanti: Vector3 = Vector3(sin(_rotte[i]), 0.0, -cos(_rotte[i]))
	_centri[i] += avanti * VELOCITA * dt
	# piccoli movimenti: ognuno i suoi, perché nessuno sembri fermo
	var f: float = float(i) * 2.3
	var molle: Vector3 = Vector3(sin(_t * 0.9 + f) * 0.9, sin(_t * 1.3 + f * 1.7) * 0.7, sin(_t * 0.7 + f) * 0.5)
	var rollio: float = banca + sin(_t * 1.9 + f) * 0.025 + sin(_t * 3.1 + f) * 0.008
	var destra: Vector3 = avanti.cross(Vector3.UP)
	a.carico = 1.0 / maxf(cos(banca), 0.2)
	var muso: float = 0.012 * a.carico + sin(_t * 1.6 + f) * 0.008
	var su0: Vector3 = Vector3.UP
	var su: Vector3 = su0 * cos(rollio) + destra * sin(rollio)
	var fianco: Vector3 = destra * cos(rollio) - su0 * sin(rollio)
	var base: Basis = Basis(fianco, su, -avanti)
	a.assetto = (Quaternion(base) * Quaternion(Vector3.RIGHT, muso)).normalized()
	a.pos = _centri[i] + _scarti[i] + molle
	a.vel = avanti * VELOCITA
	a.tas = VELOCITA
	a.bancata = banca


func _spara() -> void:
	var raffica: bool = (_t > 9.9 and _t < 11.2) or (_t > 11.7 and _t < 13.4)
	if not raffica:
		return
	_prossimo_colpo -= DT
	if _prossimo_colpo > 0.0:
		return
	_prossimo_colpo += 0.05
	var a: Aereo = aerei[0]
	for lato: float in [-1.0, 1.0]:
		var bocca: Vector3 = a.pos + a.assetto * Vector3(3.2 * lato, -0.45, -2.7)
		# convergenza a 250 m, leggermente sopra per la caduta
		var mira: Vector3 = a.pos + a.avanti() * 250.0 + a.sopra() * 2.0
		colpi_pos.append(bocca)
		colpi_vel.append((mira - bocca).normalized() * (820.0 + VELOCITA))
		_eta.append(0.0)
	colpi_vivi = colpi_pos.size()


func _muovi_colpi() -> void:
	var i: int = colpi_pos.size() - 1
	while i >= 0:
		_eta[i] += DT
		if _eta[i] > 0.75:
			colpi_pos.remove_at(i)
			colpi_vel.remove_at(i)
			_eta.remove_at(i)
		else:
			colpi_vel[i] += Vector3.DOWN * Numeri.G * DT
			colpi_pos[i] += colpi_vel[i] * DT
		i -= 1
	colpi_vivi = colpi_pos.size()
