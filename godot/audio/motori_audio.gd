class_name MotoriAudio
extends RefCounted
## I motori: quello del giocatore a strati (giri, manetta, velocità, carico; fuori e dentro l'abitacolo) e quelli
## degli altri aerei nel mondo, con Doppler e col suono che arriva a 343 m/s.

const SENTITI: float = 3500.0    ## m: oltre, un motore non si sente
const VICINI: int = 3            ## i più vicini non li zittisce nessuno scoppio
const RESTA: float = 0.8         ## chi ha già la voce si conta più vicino di così: due aerei alla stessa distanza non se la passano di continuo
const RIPARTE: float = 4.0       ## s: il motore dello stesso aereo non riparte da capo prima
const STRATI: Array = ["basso", "crociera", "alto"]     ## una famiglia che ne ha meno lo dice in «strati»

var velocita_suono: float = 343.0
var famiglie: Dictionary = {}
var per_squadra: Array = []
var passaggio: Dictionary = {}     ## quando un aereo che passa raso fa sentire il suo passaggio
var tab: TabellaSuoni
var pool: PoolVoci

var giri_uditi: float = 0.0
var dentro: float = 0.0          ## 0 fuori, 1 nell'abitacolo (passaggio morbido)
var fermi: Dictionary[int, bool] = {}       ## mezzi col motore fermo o abbattuti
var _famiglia: StringName = &""
var _proprio: Dictionary[String, StratoAudio] = {}
var _altri: Dictionary[int, StratoAudio] = {}
var _partiti: Dictionary[int, float] = {}          ## quando è partita l'ultima voce di ogni altro aereo
var _presenza: float = 0.0       ## sfuma il motore proprio quando l'aereo è perso
var _passaggi: Dictionary[int, VoceAudio] = {}     ## chi è già passato: la voce, finché non si allontana


func _init(t: TabellaSuoni, p: PoolVoci) -> void:
	tab = t
	pool = p
	var d: Dictionary = t.grezza.get("motori", {})
	famiglie = d.get("famiglie", {})
	per_squadra = d.get("per_squadra", [])
	passaggio = d.get("passaggio", {})


func famiglia(a: Aereo) -> StringName:
	for nome: String in famiglie:
		if (famiglie[nome]["aerei"] as Array).has(String(a.tipo)):
			return StringName(nome)
	return StringName(per_squadra[clampi(a.squadra, 0, per_squadra.size() - 1)])


func strati(fam: StringName) -> Array:
	return famiglie[String(fam)].get("strati", STRATI)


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
		for strato: String in strati(fam):
			for nome: String in [strato, strato + "_dentro"]:
				_proprio[nome] = StratoAudio.new(_scheda(fam, nome, false))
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
	# fra due strati vicini si passa a potenza costante
	var suoi: Array = strati(fam)
	var passo: float = x * (suoi.size() - 1)
	for k: int in suoi.size():
		var strato: String = suoi[k]
		var peso: float = cos(minf(absf(passo - k), 1.0) * PI / 2.0) * _presenza
		var t: Array = f["tono_" + strato]
		var tono: float = lerpf(t[0], t[1], giri_uditi) * corsa
		_proprio[strato].regola(pool, peso * (1.0 - dentro), tono, Vector3.ZERO, db)
		_proprio[strato + "_dentro"].regola(pool, peso * dentro, tono, Vector3.ZERO, db)


## gli altri aerei: i `massimo` più vicini hanno una voce ciascuno, e chi ce l'ha la tiene finché un altro non è più vicino di un bel po'
func altri(aerei: Array[Aereo], io: Aereo, ascolto: Vector3, vel_ascolto: Vector3, massimo: int) -> void:
	var presenti: Array[Aereo] = []
	for a: Aereo in aerei:
		if a != io and a.vivo and not fermi.has(a.id) and a.pos.distance_to(ascolto) < SENTITI:
			presenti.append(a)
	var conta: Dictionary[int, float] = {}
	for a: Aereo in presenti:
		conta[a.id] = a.pos.distance_to(ascolto) * (RESTA if _suona(a.id) else 1.0)
	presenti.sort_custom(func(p: Aereo, q: Aereo) -> bool: return conta[p.id] < conta[q.id])
	presenti.resize(mini(presenti.size(), massimo))
	var tenuti: Dictionary[int, bool] = {}
	for i: int in presenti.size():
		var a: Aereo = presenti[i]
		tenuti[a.id] = true
		var muto: bool = not _suona(a.id)
		if muto and pool.tempo() - _partiti.get(a.id, -RIPARTE) < RIPARTE:
			continue
		if not _altri.has(a.id):
			var fam: StringName = famiglia(a)
			var suoi: Array = strati(fam)
			_altri[a.id] = StratoAudio.new(_scheda(fam, "crociera" if suoi.has("crociera") else suoi[-1], true), true)
		# si sente l'aereo dov'era quando il suono è partito
		var dove: Vector3 = a.pos - a.vel * (a.pos.distance_to(ascolto) / velocita_suono)
		_altri[a.id].priorita = 70 if i < VICINI else 40
		_altri[a.id].regola(pool, 1.0, lerpf(0.82, 1.08, a.giri) * doppler(dove, a.vel, ascolto, vel_ascolto), dove)
		if muto and _suona(a.id):
			_partiti[a.id] = pool.tempo()
	for id: int in _altri.keys():
		if not tenuti.has(id):
			_altri[id].ferma(pool)
			_altri.erase(id)
	_passa(aerei, io, ascolto, vel_ascolto)


## chi sta per sfrecciare accanto: il suono del passaggio parte in anticipo, così il suo colmo cade sul punto più
## vicino, e la voce segue l'aereo a destra e a sinistra
func _passa(aerei: Array[Aereo], io: Aereo, ascolto: Vector3, vel_ascolto: Vector3) -> void:
	if passaggio.is_empty():
		return
	for a: Aereo in aerei:
		if a == io or not a.vivo:
			continue
		var p: Vector3 = a.pos - ascolto
		var v: Vector3 = a.vel - vel_ascolto
		if _passaggi.has(a.id):
			var voce: VoceAudio = _passaggi[a.id]
			if voce.viva:
				voce.pos = ascolto + p.limit_length(float(passaggio["entro_m"]))
			elif p.length() > float(passaggio["di_nuovo_oltre_m"]):
				_passaggi.erase(a.id)
			continue
		var veloce: float = v.length()
		if veloce < float(passaggio["almeno_ms"]):
			continue
		var fra: float = -p.dot(v) / (veloce * veloce)
		if fra < 0.0 or fra > float(passaggio["anticipo_s"]) or (p + v * fra).length() > float(passaggio["entro_m"]):
			continue
		var s: SchedaSuono = tab.scheda(StringName(famiglie[String(famiglia(a))]["passaggio"]))
		var nuova: VoceAudio = pool.avvia(s, s.db, 1.0, true, ascolto + p.limit_length(float(passaggio["entro_m"])))
		if nuova != null:
			_passaggi[a.id] = nuova


func voce_del_passaggio(id: int) -> VoceAudio:
	return _passaggi.get(id)


func doppler(sorgente: Vector3, vel_sorgente: Vector3, ascolto: Vector3, vel_ascolto: Vector3) -> float:
	var n: Vector3 = (ascolto - sorgente).normalized()
	var sotto: float = maxf(velocita_suono - vel_sorgente.dot(n), 60.0)
	return clampf((velocita_suono - vel_ascolto.dot(n)) / sotto, 0.55, 1.9)


func _suona(id: int) -> bool:
	return _altri.has(id) and _altri[id].suona()


func voce_di(id: int) -> VoceAudio:
	return _altri[id].voce if _altri.has(id) else null


func voce_propria(strato: String) -> VoceAudio:
	return _proprio[strato].voce if _proprio.has(strato) else null


func ferma() -> void:
	for s: StratoAudio in _proprio.values() + _altri.values():
		s.ferma(pool)
	_proprio.clear()
	_altri.clear()
	_partiti.clear()
	_passaggi.clear()
	fermi.clear()
	_famiglia = &""
