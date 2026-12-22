class_name MotoriAudio
extends RefCounted
## I motori: quello del giocatore a strati (giri, manetta, velocità, carico; fuori e dentro l'abitacolo) e quelli
## degli altri aerei nel mondo, con Doppler e col suono che arriva a 343 m/s.

const SENTITI: float = 3500.0    ## m: oltre, un motore non si sente
const VICINI: int = 3            ## i più vicini non li zittisce nessuno scoppio

var velocita_suono: float = 343.0
var famiglie: Dictionary = {}
var per_squadra: Array = []
var tab: TabellaSuoni
var pool: PoolVoci

var giri_uditi: float = 0.0
var dentro: float = 0.0          ## 0 fuori, 1 nell'abitacolo (passaggio morbido)
var fermi: Dictionary[int, bool] = {}       ## mezzi col motore fermo o abbattuti
var _famiglia: StringName = &""
var _proprio: Dictionary[String, StratoAudio] = {}
var _altri: Dictionary[int, StratoAudio] = {}
var _presenza: float = 0.0       ## sfuma il motore proprio quando l'aereo è perso


func _init(t: TabellaSuoni, p: PoolVoci) -> void:
	tab = t
	pool = p
	var d: Dictionary = t.grezza.get("motori", {})
	famiglie = d.get("famiglie", {})
	per_squadra = d.get("per_squadra", [])


func famiglia(a: Aereo) -> StringName:
	for nome: String in famiglie:
		if (famiglie[nome]["aerei"] as Array).has(String(a.tipo)):
			return StringName(nome)
	return StringName(per_squadra[clampi(a.squadra, 0, per_squadra.size() - 1)])


## la scheda di uno strato nasce dalla famiglia: file <famiglia>_<strato>.ogg
func _scheda(fam: StringName, strato: String, posizionale: bool) -> SchedaSuono:
	var chiave: StringName = StringName("%s:%s:%s" % [fam, strato, "3d" if posizionale else "io"])
	if not tab.schede.has(chiave):
		var f: Dictionary = famiglie[String(fam)]
		var d: Dictionary = {"file": [f["file"] + "_" + strato], "bus": "Motori", "anello": true,
				"db": f["db_altri" if posizionale else "db"], "unit": f["unit"], "max": SENTITI, "priorita": 40 if posizionale else 95}
		tab.schede[chiave] = SchedaSuono.da(chiave, d, tab.grezza["cartella"], tab.errori)
	return tab.schede[chiave]


func proprio(a: Aereo, in_cabina: bool, delta: float) -> void:
	var fam: StringName = famiglia(a)
	if fam != _famiglia:
		for s: StratoAudio in _proprio.values():
			s.ferma(pool)
		_proprio.clear()
		for strato: String in ["basso", "alto", "basso_dentro", "alto_dentro"]:
			_proprio[strato] = StratoAudio.new(_scheda(fam, strato, false))
		_famiglia = fam
		giri_uditi = a.giri
		dentro = 1.0 if in_cabina else 0.0
		_presenza = 1.0 if a.vivo else 0.0
	var rotto: bool = fermi.has(a.id) or a.menomazioni.spinta <= 0.01
	var voluti: float = 0.12 if rotto else clampf(a.giri, 0.0, 1.0)
	# il motore ha la sua inerzia: sale in un secondo, scende in uno e mezzo
	giri_uditi = move_toward(giri_uditi, voluti, delta / (1.0 if voluti > giri_uditi else 1.5))
	dentro = move_toward(dentro, 1.0 if in_cabina else 0.0, delta / 0.25)
	_presenza = move_toward(_presenza, 1.0 if a.vivo else 0.0, delta / 0.6)
	var f: Dictionary = famiglie[String(fam)]
	var manetta: float = 0.0 if rotto else a.comandi.manetta
	var x: float = clampf(0.65 * giri_uditi + 0.35 * manetta, 0.0, 1.0)
	var sforzo: float = clampf((a.carico - 1.5) / 4.0, 0.0, 1.0)
	var spinta: bool = a.comandi.emergenza and not rotto
	var db: float = lerpf(-7.0, 0.0, x) + 2.5 * sforzo + (1.5 if spinta else 0.0) - (12.0 if rotto else 0.0)
	# in velocità l'elica si scarica e sale di tono; sotto carico fatica
	var corsa: float = 1.0 + clampf((a.tas - 90.0) / 400.0, -0.03, 0.14) - 0.04 * sforzo + (0.03 if spinta else 0.0)
	var tb: Array = f["tono_basso"]
	var ta: Array = f["tono_alto"]
	var basso: float = cos(x * PI / 2.0) * _presenza
	var alto: float = sin(x * PI / 2.0) * _presenza
	var tono_b: float = lerpf(tb[0], tb[1], giri_uditi) * corsa
	var tono_a: float = lerpf(ta[0], ta[1], giri_uditi) * corsa
	_proprio["basso"].regola(pool, basso * (1.0 - dentro), tono_b, Vector3.ZERO, db)
	_proprio["alto"].regola(pool, alto * (1.0 - dentro), tono_a, Vector3.ZERO, db)
	_proprio["basso_dentro"].regola(pool, basso * dentro, tono_b, Vector3.ZERO, db)
	_proprio["alto_dentro"].regola(pool, alto * dentro, tono_a, Vector3.ZERO, db)


## gli altri aerei: i `massimo` più vicini hanno una voce ciascuno
func altri(aerei: Array[Aereo], io: Aereo, ascolto: Vector3, vel_ascolto: Vector3, massimo: int) -> void:
	var presenti: Array[Aereo] = []
	for a: Aereo in aerei:
		if a != io and a.vivo and not fermi.has(a.id) and a.pos.distance_to(ascolto) < SENTITI:
			presenti.append(a)
	presenti.sort_custom(func(p: Aereo, q: Aereo) -> bool: return p.pos.distance_squared_to(ascolto) < q.pos.distance_squared_to(ascolto))
	presenti.resize(mini(presenti.size(), massimo))
	var tenuti: Dictionary[int, bool] = {}
	for i: int in presenti.size():
		var a: Aereo = presenti[i]
		tenuti[a.id] = true
		if not _altri.has(a.id):
			_altri[a.id] = StratoAudio.new(_scheda(famiglia(a), "alto", true), true)
		# si sente l'aereo dov'era quando il suono è partito
		var dove: Vector3 = a.pos - a.vel * (a.pos.distance_to(ascolto) / velocita_suono)
		_altri[a.id].priorita = 70 if i < VICINI else 40
		_altri[a.id].regola(pool, 1.0, lerpf(0.82, 1.08, a.giri) * doppler(dove, a.vel, ascolto, vel_ascolto), dove)
	for id: int in _altri.keys():
		if not tenuti.has(id):
			_altri[id].ferma(pool)
			_altri.erase(id)


func doppler(sorgente: Vector3, vel_sorgente: Vector3, ascolto: Vector3, vel_ascolto: Vector3) -> float:
	var n: Vector3 = (ascolto - sorgente).normalized()
	var sotto: float = maxf(velocita_suono - vel_sorgente.dot(n), 60.0)
	return clampf((velocita_suono - vel_ascolto.dot(n)) / sotto, 0.55, 1.9)


func voce_di(id: int) -> VoceAudio:
	return _altri[id].voce if _altri.has(id) else null


func voce_propria(strato: String) -> VoceAudio:
	return _proprio[strato].voce if _proprio.has(strato) else null


func ferma() -> void:
	for s: StratoAudio in _proprio.values() + _altri.values():
		s.ferma(pool)
	_proprio.clear()
	_altri.clear()
	fermi.clear()
	_famiglia = &""
