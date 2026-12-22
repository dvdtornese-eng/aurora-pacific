class_name Filmato
extends RefCounted
## Una sequenza di inquadrature sopra la partita VERA: gli aerei volano davvero (simulazione, IA, autopilota), qui si muove solo la
## camera. Così un filmato finisce nel gioco senza stacchi, cambia insieme alla partita e non chiede animazioni a parte.
##
## Un filmato è un JSON (dati/campagna/filmati/<id>.json):
##   { "id": "op3-m1", "comandi_fermi": true, "inquadrature": [ { … }, … ], "battute": [ { "a": 0.8, "frase": "chiave.radio" } ] }
##   comandi_fermi: mentre va, l'aereo del giocatore vola dritto da solo
## Un'inquadratura:
##   dura      secondi veri (almeno 1)
##   camera    "legata" al soggetto, oppure "ferma" nel mondo
##   chi       il soggetto: giocatore, gregario_1, nemico_1, nave_1, id:12 (Partita.cerca)
##   assetto   legata a che cosa: "aereo" (si inclina con lui), "volo" (di partenza: l'orizzonte resta dritto), "rotta" (solo la direzione)
##   da, a     dove sta la camera all'inizio e alla fine, metri nel riferimento del soggetto (x destra, y alto, −z davanti)
##   guarda    il punto guardato, stesso riferimento; guarda_chi = un altro mezzo al posto del soggetto
##   davanti, lato, su   per "ferma": dov'è il punto rispetto al soggetto quando l'inquadratura comincia
##   fov       [inizio, fine] in gradi verticali      vicino  piano vicino in metri
##   mano      0..1, quanto si sente la mano dell'operatore      tempo  1 = velocità vera, 0.35 = rallentatore
##   arrivo    "gioco": l'inquadratura scivola da sola nella camera di gioco e finisce esattamente lì, su qualunque schermo
##   resta     se il soggetto sparisce (un aereo che esplode in volo) la camera resta lì a guardare, invece di passare alla prossima
##   in_piedi  gli stessi campi, da usare sul telefono in piedi: ogni inquadratura ha la SUA versione verticale

signal inquadratura(n: int)
signal battuta(frase: StringName)

const CAMPI: Array[String] = ["dura", "camera", "chi", "assetto", "da", "a", "guarda", "guarda_chi", "davanti", "lato", "su", "fov", "vicino", "mano", "tempo", "arrivo", "resta", "in_piedi", "nota"]
const MINIMA: float = 1.0
const SOPRA_TERRA: float = 0.6

var id: StringName = &""
var inquadrature: Array = []
var battute: Array = []
var comandi_fermi: bool = false
var _regia: Regia
var _n: int = -1
var _t: float = 0.0                 ## secondi veri dentro l'inquadratura
var _totale: float = 0.0
var _ora: Dictionary = {}
var _ferma: Vector3 = Vector3.ZERO
var _detta: int = 0
var _ultimo: Transform3D = Transform3D.IDENTITY   ## dove stava la camera, in coordinate della simulazione


static func da_file(via: String) -> Filmato:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(via)) if FileAccess.file_exists(via) else null
	if not d is Dictionary:
		push_error("filmato illeggibile: " + via)
		return null
	return da_dizionario(d as Dictionary)


static func da_dizionario(d: Dictionary) -> Filmato:
	var sbagli: Array[String] = errori(d)
	if not sbagli.is_empty():
		push_error("filmato «%s»: %s" % [d.get("id", "?"), "; ".join(sbagli)])
		return null
	var f: Filmato = Filmato.new()
	f.id = StringName(d["id"])
	f.inquadrature = d["inquadrature"]
	f.battute = d.get("battute", [])
	f.comandi_fermi = d.get("comandi_fermi", false)
	return f


## il momento dopo un abbattimento: un giro corto attorno a chi cade, al rallentatore
static func abbattimento(id_mezzo: int, lato: float) -> Filmato:
	return da_dizionario({ "id": "abbattimento", "inquadrature": [{
		"dura": 2.2, "camera": "legata", "chi": "id:%d" % id_mezzo, "assetto": "rotta", "tempo": 0.4, "mano": 0.4, "fov": [46.0, 38.0],
		"da": [17.0 * lato, 4.0, 12.0], "a": [21.0 * lato, 6.0, -7.0], "in_piedi": { "da": [12.0 * lato, 5.0, 19.0], "a": [16.0 * lato, 8.0, 2.0] },
	}] })


static func errori(d: Dictionary) -> Array[String]:
	var e: Array[String] = []
	if not d.get("id") is String or not d.get("inquadrature") is Array or (d["inquadrature"] as Array).is_empty():
		return ["servono id e almeno un'inquadratura"]
	var n: int = 0
	for q: Dictionary in d["inquadrature"]:
		n += 1
		if float(q.get("dura", 0.0)) < MINIMA:
			e.append("inquadratura %d: meno di un secondo" % n)
		if not q.get("camera") in ["legata", "ferma"] or not q.has("chi"):
			e.append("inquadratura %d: camera o soggetto" % n)
		if q.get("camera") == "legata" and not q.has("da"):
			e.append("inquadratura %d: manca «da»" % n)
		if q.has("arrivo") and (q["arrivo"] != "gioco" or n < (d["inquadrature"] as Array).size()):
			e.append("inquadratura %d: «arrivo» vale solo «gioco», nell'ultima" % n)
		for c: String in q.keys() + (q.get("in_piedi", {}) as Dictionary).keys():
			if not c in CAMPI:
				e.append("inquadratura %d: campo sconosciuto «%s»" % [n, c])
	return e


func durata() -> float:
	var s: float = 0.0
	for q: Dictionary in inquadrature:
		s += float(q["dura"])
	return s


## vero se si sta scivolando nella camera di gioco: chi chiude il filmato non deve rimetterla a posto
func arriva_al_gioco() -> bool:
	return _ora.has("arrivo")


func inizia(r: Regia) -> void:
	_regia = r
	_n = -1
	_t = 0.0
	_totale = 0.0
	_detta = 0
	_ora = {}
	Sessione.comandi_fermi = comandi_fermi


func finisci() -> void:
	Engine.time_scale = 1.0
	Sessione.comandi_fermi = false


## falso quando è finito. Muove la camera, in coordinate di scena
func aggiorna(delta: float, camera: Camera3D) -> bool:
	var vero: float = delta / maxf(0.01, Engine.time_scale)
	_t += vero
	_totale += vero
	while _n < 0 or _t >= float(_ora["dura"]) or (_vista(_ora["chi"]) == null and not (_ora.get("resta", false) and _t > vero)):
		if _n >= 0:
			_t = maxf(0.0, _t - float(_ora["dura"]))
		_n += 1
		if _n >= inquadrature.size():
			return false
		_comincia()
	while _detta < battute.size() and float(battute[_detta]["a"]) <= _totale:
		battuta.emit(StringName(battute[_detta]["frase"]))
		_detta += 1
	_disegna(camera, delta)
	return true


func _comincia() -> void:
	_ora = (inquadrature[_n] as Dictionary).duplicate()
	if _in_piedi():
		_ora.merge(_ora.get("in_piedi", {}) as Dictionary, true)
	Engine.time_scale = float(_ora.get("tempo", 1.0))
	var v: VistaMezzo = _vista(_ora["chi"])
	if v != null and _ora["camera"] == "ferma":
		var b: Basis = _riferimento(v, "rotta")
		_ferma = Mondo.in_simulazione(v.global_position) + b * Vector3(float(_ora.get("lato", 20.0)), float(_ora.get("su", 0.0)), -float(_ora.get("davanti", 250.0)))
		if Sessione.partita != null:
			_ferma.y = maxf(_ferma.y, Sessione.partita.mondo.quota_suolo(_ferma.x, _ferma.z) + Regia.SOPRA_SUOLO)
	inquadratura.emit(_n)


func _in_piedi() -> bool:
	return _regia.get_viewport().get_visible_rect().size.aspect() < 1.0


func _vista(chi: String) -> VistaMezzo:
	var m: Mezzo = Sessione.partita.cerca(chi) if Sessione.partita != null else null
	return _regia.viste.get(m.id) if m != null else null


func _riferimento(v: VistaMezzo, assetto: String) -> Basis:
	var b: Basis = v.global_basis.orthonormalized()
	if assetto == "aereo":
		return b
	var avanti: Vector3 = -b.z
	if assetto == "rotta":
		avanti.y = 0.0
	if avanti.length_squared() < 1e-4 or absf(avanti.normalized().y) > 0.999:
		return b
	return Basis.looking_at(avanti, Vector3.UP)


func _disegna(camera: Camera3D, delta: float) -> void:
	var v: VistaMezzo = _vista(_ora["chi"])
	if v == null:
		camera.global_transform = Transform3D(_ultimo.basis, Mondo.in_scena(_ultimo.origin))
		return
	var gioco: Transform3D
	var campo_gioco: float = 0.0
	if arriva_al_gioco():
		_regia.camera_di_gioco(delta)
		gioco = camera.global_transform
		campo_gioco = camera.fov
	var f: float = clampf(_t / float(_ora["dura"]), 0.0, 1.0)
	var liscio: float = f * f * (3.0 - 2.0 * f)
	var b: Basis = _riferimento(v, _ora.get("assetto", "volo"))
	var p: Vector3 = Mondo.in_scena(_ferma)
	if _ora["camera"] == "legata":
		var da: Vector3 = _punto(_ora["da"])
		p = v.global_position + b * da.lerp(_punto(_ora.get("a", _ora["da"])), liscio)
		if Sessione.partita != null:                     # mai dentro una collina o sott'acqua
			var vero: Vector3 = Mondo.in_simulazione(p)
			p.y += maxf(Sessione.partita.mondo.quota_suolo(vero.x, vero.z) + SOPRA_TERRA - vero.y, 0.0)
	var altro: VistaMezzo = _vista(_ora["guarda_chi"]) if _ora.has("guarda_chi") else v
	if altro == null:
		altro = v
	var mira: Vector3 = altro.global_position + (b if altro == v else altro.global_basis) * _punto(_ora.get("guarda", [0.0, 0.0, 0.0]))
	var su: Vector3 = b.y if _ora.get("assetto") == "aereo" else Vector3.UP
	var campo: Array = _ora.get("fov", [45.0, 45.0])
	camera.fov = lerpf(float(campo[0]), float(campo[1]), liscio)
	camera.near = float(_ora.get("vicino", 0.3))
	if p.distance_squared_to(mira) > 1e-4:
		camera.global_transform = Transform3D(Basis.looking_at(mira - p, su), p)
	if arriva_al_gioco():
		camera.global_transform = camera.global_transform.interpolate_with(gioco, liscio)
		camera.fov = lerpf(camera.fov, campo_gioco, liscio)
		camera.near = minf(camera.near, Regia.VICINO)
	# la mano dell'operatore: due onde lente che non si ripetono, in gradi
	var mano: float = float(_ora.get("mano", 0.25)) * (1.0 - liscio if arriva_al_gioco() else 1.0) * deg_to_rad(0.45) * camera.fov / 45.0
	camera.rotate_object_local(Vector3.RIGHT, mano * (sin(_totale * 1.9) + 0.6 * sin(_totale * 3.7 + 1.0)))
	camera.rotate_object_local(Vector3.UP, mano * (sin(_totale * 1.5 + 2.0) + 0.6 * sin(_totale * 4.1)))
	_ultimo = Transform3D(camera.global_basis, Mondo.in_simulazione(camera.global_position))


static func _punto(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
