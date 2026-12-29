class_name RipresaFilm
extends RefCounted
## Una ripresa del trailer, letta da trailer.json: chi c'è, che strada fa, chi spara a chi, che cosa succede e dove sta la camera a ogni
## secondo. Qui ci sono solo conti, niente scena: la usano la scena che filma (trailer.gd), le prove e chi monta i suoni.
## Coordinate vere, tempi in secondi dall'inizio della ripresa (possono essere negativi: ciò che è successo appena prima dello stacco).
## Come si scrive una ripresa: docs/godot/g1/effetti/TRAILER.md

const DATI: String = "res://effetti/trailer/trailer.json"
const PASSO_CAMERA: float = 1.0 / 60.0
const CONVERGE: float = 250.0             ## m: a questa distanza si incrociano i colpi delle armi nelle ali
const SPARSI: float = 0.0035              ## rad: quanto si aprono i colpi di un'arma
const MANO: float = deg_to_rad(0.22)      ## quanto trema una camera tenuta in mano, con «mano» = 1


## un aereo: la sua strada, o il posto in formazione di uno che segue; più i ritocchi continui di chi pilota, che non si ripetono mai uguali
class Attore:
	extends RefCounted
	var id: int
	var tipo: StringName
	var squadra: int
	var livrea: StringName = &""          ## dal copione, voce "livree": numero dell'aereo → livrea; vuota = quella di serie
	var volo: VoloFilm
	var posto: Vector3 = Vector3.ZERO     ## destra, su, indietro (m) rispetto a chi segue
	var ritardo: float = 0.0              ## s: quanto dopo il capo comincia la manovra
	var vita: float = 1.0                 ## 0 = immobile nell'aria, 1 = normale
	var giri: float = 0.85
	var guarda: Variant = null            ## dove gira la testa il pilota: id di un altro, "sole", o niente
	var guarda_da: float = -10.0          ## s: quando comincia a girarla
	var parla: String = ""                ## battuta dei briefing che il pilota dice in primo piano, "" se tace
	var parla_frase: int = 0              ## quale sua frase
	var parla_da: float = 0.0             ## s: quando apre bocca
	var punta: Attore = null              ## chi tiene nel collimatore: il muso va dove deve andare il colpo, anticipo compreso
	var mira: Variant = [0.0, 0.0, 0.0]   ## il punto di quell'aereo a cui mira, nel tempo
	var mira_peso: Variant = 1.0          ## 0..1 nel tempo: quanto il muso segue la mira e quanto la strada
	var velocita_colpo: float = 850.0
	var via: float = INF                  ## s: da qui l'aereo non c'è più
	var finto: bool = false               ## "nessuno": non si vede, è la strada su cui corre la camera

	func _seme() -> float:
		return id * 2.17

	func ritocchi(t: float) -> Vector2:
		var s: float = _seme()
		return Vector2(deg_to_rad(1.5 * sin(1.3 * t + s) + 0.7 * sin(2.9 * t + 3.0 * s)), deg_to_rad(0.45 * sin(1.4 * t + 2.0 * s) + 0.18 * sin(3.3 * t + s))) * vita

	func pos(t: float) -> Vector3:
		var s: float = _seme()
		var molle := Vector3(0.45 * sin(0.7 * t + s), 0.35 * sin(1.1 * t + 2.0 * s), 0.6 * sin(0.5 * t + 3.0 * s)) * vita
		if posto == Vector3.ZERO:
			return volo.pos(t) + volo.rotta(t) * molle * 0.5
		var telaio: Basis = volo.rotta(t - ritardo) * Basis(Vector3.BACK, -volo.bancata(t - ritardo) * 0.5)
		return volo.pos(t) + telaio * (posto + molle)

	func assetto(t: float) -> Basis:
		var b: Basis = volo.assetto(t - ritardo, ritocchi(t))
		var peso: float = VoloFilm.nel_tempo(mira_peso, t) if punta != null else 0.0
		if peso <= 0.0:
			return b
		var qui: Vector3 = pos(t)
		var arriva: float = qui.distance_to(punta.pos(t)) / velocita_colpo
		var meta: Vector3 = punta.posa(t + arriva) * VoloFilm.punto_nel_tempo(mira, t) - vel(t) * arriva
		meta.y += 0.5 * Numeri.G * arriva * arriva
		return Basis(Quaternion.IDENTITY.slerp(Quaternion(b * Vector3.FORWARD, (meta - qui).normalized()), peso)) * b

	func posa(t: float) -> Transform3D:
		return Transform3D(assetto(t), pos(t))

	func vel(t: float) -> Vector3:
		return (pos(t + 0.01) - pos(t - 0.01)) / 0.02


## una nave: rotta e virata costanti (la scia che si è lasciata dietro la disegna il mare)
class Scafo:
	extends RefCounted
	var id: int
	var tipo: StringName
	var squadra: int
	var classe: StringName
	var da: Vector3
	var prua: float
	var nodi: float
	var virata: float                     ## rad/s

	func rotta(t: float) -> float:
		return prua + virata * t

	func pos(t: float) -> Vector3:
		var v: float = nodi * 0.5144
		if absf(virata) < 1e-5:
			return da + Vector3(sin(prua), 0.0, -cos(prua)) * v * t
		return da + Vector3(-cos(rotta(t)) + cos(prua), 0.0, -sin(rotta(t)) + sin(prua)) * v / virata

	func posa(t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, -rotta(t)), pos(t))


## una bomba o un siluro che si stacca da un aereo: cade con la sua velocità, il muso segue la caduta
class Caduta:
	extends RefCounted
	var id: int
	var tipo: StringName
	var squadra: int
	var da: float                         ## s: quando si stacca
	var fino: float                       ## s: quando tocca l'acqua
	var pos0: Vector3
	var vel0: Vector3

	func pos(t: float) -> Vector3:
		var x: float = maxf(t - da, 0.0)
		return pos0 + vel0 * x + Vector3.DOWN * 0.5 * Numeri.G * x * x

	func vel(t: float) -> Vector3:
		return vel0 + Vector3.DOWN * Numeri.G * maxf(t - da, 0.0)

	func posa(t: float) -> Transform3D:
		return Transform3D(Basis.looking_at(vel(t).normalized(), Vector3.UP), pos(t))


var numero: int
var nome: String
var mappa: String                         ## le isole su cui si gira: un trailer può stare in più posti
var inizio: float                         ## s nel trailer
var durata: float
var dati: Dictionary
var ambiente: Dictionary
var attori: Dictionary[int, Attore] = {}
var scafi: Dictionary[int, Scafo] = {}
var cadute: Dictionary[int, Caduta] = {}
var eventi: Array[Dictionary] = []        ## in ordine di tempo: { "t", "evento", … }, gli spari compresi
var _armi: ArmiViste = ArmiViste.new()
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()
var _camera: Dictionary
var _cam_da := PackedVector3Array()
var _cam_verso := PackedVector3Array()


static func leggi(via: String = DATI) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(via))
	return d if d is Dictionary else {}


## la ripresa come va girata con questo protagonista: dove il primo piano è del pilota ma il tettuccio del modello è opaco vale «se_opaco»,
## lo stesso momento visto da fuori. Quando il modello avrà il vetro e il punto «occhi» il primo piano torna da solo
static func scritta(film: Dictionary, n: int) -> Dictionary:
	var d: Dictionary = film["riprese"][n - 1]
	if not d.has("se_opaco"):
		return d
	var s: SchedaMezzo = SchedaMezzo.di(StringName(film["protagonista"]))
	return d if s != null and not (s.punti.get(&"occhi", []) as Array).is_empty() else d.merged(d["se_opaco"] as Dictionary, true)


static func mappa_di(film: Dictionary, n: int) -> String:
	return (film["riprese"][n - 1] as Dictionary).get("mappa", film["mappa"])


## `n` da 1. in_piedi = la versione per il telefono in verticale: ogni ripresa ha la sua camera, non un ritaglio
func _init(film: Dictionary, n: int, in_piedi: bool) -> void:
	dati = scritta(film, n)
	numero = n
	nome = dati["nome"]
	mappa = mappa_di(film, n)
	inizio = float(dati["da"])
	durata = float(dati["a"]) - inizio
	ambiente = (film["ambiente"] as Dictionary).merged(dati.get("ambiente", {}) as Dictionary, true)
	_caso.seed = 1942 + n
	for d: Dictionary in dati.get("aerei", []):
		_aereo(d, film)
	for d: Dictionary in dati.get("aerei", []):             # dopo, così si può puntare anche chi è scritto più sotto
		if d.has("punta"):
			attori[int(d["id"])].punta = attori[int(d["punta"])]
	for d: Dictionary in dati.get("navi", []):
		_nave(d)
	for d: Dictionary in dati.get("ordigni", []):
		_ordigno(d)
	for e: Dictionary in dati.get("eventi", []):
		if e.has("dove"):                                # [id, s]: nel punto della strada in cui quell'aereo sarà a quel secondo
			e = e.merged({"pos": _elenco(attori[int(e["dove"][0])].pos(float(e["dove"][1])))})
		if e.has("nave"):                                # [id, [x, y, z]]: in quel punto della nave, dov'è a quel secondo
			e = e.merged({"pos": _elenco(scafi[int(e["nave"][0])].posa(float(e["t"])) * VoloFilm.punto(e["nave"][1]))})
		eventi.append(e)
		if e.get("sparisce", false):
			attori[int(e["chi"])].via = float(e["t"])
	for s: Dictionary in dati.get("spari", []):
		_raffica(s)
	for s: Dictionary in dati.get("contraerea", []):
		_contraerea(s)
	eventi.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	_camera = (dati["camera"] as Dictionary).merged(dati.get("camera_in_piedi", {}) as Dictionary, true) if in_piedi else dati["camera"]
	_prepara_camera()


func _aereo(d: Dictionary, film: Dictionary) -> void:
	var a := Attore.new()
	a.id = int(d["id"])
	var chi: String = d["tipo"]
	a.tipo = StringName(film.get(chi, chi))             # "protagonista" e "avversario" stanno in cima al file: si cambiano in un posto solo
	a.squadra = int(d.get("squadra", Mezzo.GIAPPONE if chi == "avversario" else Mezzo.USA))
	if chi == "protagonista":
		a.livrea = StringName((film.get("livree", {}) as Dictionary).get(str(a.id), ""))
	a.giri = d.get("giri", 0.85)
	a.vita = d.get("vita", 1.0)
	a.guarda = d.get("guarda")
	a.guarda_da = d.get("guarda_da", -10.0)
	a.parla = d.get("parla", "")
	a.parla_frase = d.get("parla_frase", 0)
	a.parla_da = d.get("parla_da", 0.0)
	a.finto = chi == "nessuno"
	if a.finto:
		a.vita = 0.0
	if d.has("segue"):
		a.volo = attori[int(d["segue"])].volo
		a.posto = VoloFilm.punto(d["posto"])
		a.ritardo = d.get("ritardo", 0.3)
	else:
		var strada: Dictionary = d
		if d.has("passa_vicino"):                       # il punto è dato rispetto a dov'è un altro a quel secondo
			var chi_e: Attore = attori[int(d["passa_vicino"])]
			var quando: float = float(d.get("passa_a", 0.0))
			strada = d.duplicate()
			strada["passa"] = _elenco(chi_e.pos(quando) + chi_e.volo.rotta(quando) * VoloFilm.punto(d["passa"]))
		a.volo = VoloFilm.new(strada, durata)
	if d.has("punta"):
		a.mira = d.get("mira", a.mira)
		a.mira_peso = d.get("mira_peso", 1.0)
	attori[a.id] = a


## { "id", "tipo", "chi": l'aereo che lo porta, "t": quando lo lascia }: dal suo attacco, con la sua velocità; dove tocca l'acqua lo dice la caduta
func _ordigno(d: Dictionary) -> void:
	var chi: Attore = attori[int(d["chi"])]
	var o := Caduta.new()
	o.id = int(d["id"])
	o.tipo = StringName(d["tipo"])
	o.squadra = chi.squadra
	o.da = float(d["t"])
	o.pos0 = chi.posa(o.da) * SchedaMezzo.di(chi.tipo).punto(&"carichi")
	o.vel0 = chi.vel(o.da)
	o.fino = o.da + (o.vel0.y + sqrt(maxf(o.vel0.y * o.vel0.y + 2.0 * Numeri.G * o.pos0.y, 0.0))) / Numeri.G
	cadute[o.id] = o
	eventi.append({"t": o.fino, "evento": "SILURO_IN_ACQUA", "chi": o.id, "pos": _elenco(o.pos(o.fino)), "vel": _elenco(o.vel(o.fino))})


static func _elenco(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


func _nave(d: Dictionary) -> void:
	var s := Scafo.new()
	s.id = int(d["id"])
	s.tipo = StringName(d["tipo"])
	s.squadra = int(d.get("squadra", Mezzo.USA))
	s.classe = StringName(d.get("classe", "cacciatorpediniere"))
	s.da = VoloFilm.punto(d["pos"])
	s.prua = deg_to_rad(float(d["prua"]))
	s.nodi = d.get("nodi", 28.0)
	s.virata = deg_to_rad(d.get("virata", 0.0))
	scafi[s.id] = s


# --- chi spara ------------------------------------------------------------------------------------------------------------

## una raffica: ogni bocca del modello spara al suo ritmo lungo la sua canna, puntata a incrociare le altre a CONVERGE metri. Niente è deciso
## a tavolino: il colpo va a segno se la sua strada passa davvero dentro la sagoma dell'altro aereo, e lì nascono scintille e fori.
##   { "chi", "su", "arma", "bocche": [quali], "da", "a" }
func _raffica(s: Dictionary) -> void:
	var chi: Attore = attori[int(s["chi"])]
	var su: Attore = attori[int(s["su"])]
	var arma: ArmiViste.Vista = _armi.di(StringName(s["arma"]), chi.squadra)
	var bocche: Array = _bocche(chi.tipo, s.get("bocche", []))
	var n: int = 0
	for g: int in bocche.size():
		var t: float = float(s["da"]) + arma.intervallo * g / bocche.size()
		while t < float(s["a"]):
			var posa: Transform3D = chi.posa(t)
			var bocca: Vector3 = posa * (bocche[g] as Vector3)
			var verso: Vector3 = (posa * Vector3(0.0, 0.0, -CONVERGE) - bocca).normalized()
			verso = (verso + posa.basis.x * _caso.randfn(0.0, SPARSI) + posa.basis.y * _caso.randfn(0.0, SPARSI)).normalized()
			eventi.append({"t": t, "evento": "SPARO", "chi": chi.id, "nome": s["arma"], "locale": bocche[g], "verso": verso, "forza": 1.0})
			var preso: Vector4 = _dove_prende(bocca, chi.vel(t) + verso * arma.velocita, su, t, arma)
			if preso.w > 0.0 and t + preso.w < su.via:
				eventi.append({"t": t + preso.w, "evento": "COLPO_AEREO", "chi": su.id, "da": chi.id, "locale": Vector3(preso.x, preso.y, preso.z), "verso": verso, "forza": 0.7 if n % 5 == 0 else 0.3})
			n += 1
			t += arma.intervallo


## dove il colpo incontra le ali o la fusoliera di `su`, nei suoi metri, e dopo quanto (w); w = 0 se passa fuori
func _dove_prende(da: Vector3, vel: Vector3, su: Attore, t: float, arma: ArmiViste.Vista) -> Vector4:
	var m: Vector3 = SchedaMezzo.di(su.tipo).misure
	var k: float = arma.resistenza * MondoSim.densita_relativa(da.y)
	var volo: float = 0.0
	var qui: Vector3 = Vector3.INF
	for i: int in 5:                                     # il secondo in cui è più vicino al baricentro dell'altro
		qui = Traccianti.lungo_volo(da, vel, k, volo) - su.pos(t + volo)
		var corre: Vector3 = vel - su.vel(t + volo)
		volo = maxf(volo - qui.dot(corre) / corre.length_squared(), 0.0)
	var p: Vector3 = su.posa(t + volo).affine_inverse() * Traccianti.lungo_volo(da, vel, k, volo)
	var ala: bool = absf(p.x) < m.x * 0.48 and absf(p.y) < 0.45
	var corpo: bool = absf(p.x) < 0.7 and absf(p.y) < 1.0
	return Vector4(p.x, clampf(p.y, -0.3, 0.3) if ala and not corpo else p.y, clampf(p.z, -0.6, 1.4), volo) if ala or corpo else Vector4.ZERO


## direzione della canna e tempo di volo perché un colpo partito da `da` incontri il punto `locale` di `su`, resistenza e caduta comprese
func _mira(da: Vector3, vel: Vector3, su: Attore, locale: Vector3, t: float, arma: ArmiViste.Vista) -> Array:
	var volo: float = 0.0
	var verso: Vector3 = Vector3.FORWARD
	var scarto: Vector3 = Vector3.ZERO
	var k: float = arma.resistenza * MondoSim.densita_relativa(da.y)
	for i: int in 6:
		var meta: Vector3 = su.posa(t + volo) * locale
		var strada: Vector3 = meta + scarto - da - vel * volo
		verso = strada.normalized()
		volo = strada.length() / arma.velocita if i == 0 else volo * (meta - da).length() / maxf((Traccianti.lungo_volo(da, vel + verso * arma.velocita, k, volo) - da).length(), 0.1)
		scarto += (su.posa(t + volo) * locale) - Traccianti.lungo_volo(da, vel + verso * arma.velocita, k, volo) if i > 1 else Vector3.ZERO
	return [verso, volo]


static func _bocche(tipo: StringName, quali: Array) -> Array:
	var s: SchedaMezzo = SchedaMezzo.di(tipo)
	var tutte: Array = s.punti.get(&"bocche", []) if s != null else []
	if quali.is_empty():
		return tutte
	return quali.map(func(i: float) -> Vector3: return tutte[int(i)])


## le navi sparano ai nemici: traccianti dalle loro bocche e scoppi attorno al bersaglio, mai addosso a un amico
##   { "chi": nave, "su": aereo, "da", "a", "colpi": al secondo, "scoppi": al secondo, "raggio": m }
func _contraerea(s: Dictionary) -> void:
	var nave: Scafo = scafi[int(s["chi"])]
	var su: Attore = attori[int(s["su"])]
	var arma: ArmiViste.Vista = _armi.di(StringName(s.get("arma", "contraerea_40")), nave.squadra)
	var bocche: Array = SchedaMezzo.di(nave.tipo, &"nave").punti.get(&"bocche", [])
	var t: float = float(s["da"])
	var n: int = 0
	while t < float(s["a"]) and float(s.get("colpi", 8.0)) > 0.0:
		var b: Vector3 = bocche[(n / 4) % bocche.size()]
		var largo: Vector3 = Vector3(_caso.randfn(0.0, 1.0), _caso.randfn(0.0, 1.0), _caso.randfn(0.0, 1.0)) * float(s.get("raggio", 40.0)) * 0.4
		var tiro: Array = _mira(nave.posa(t) * b, Vector3.ZERO, su, largo, t, arma)
		eventi.append({"t": t, "evento": "SPARO", "chi": nave.id, "nome": s.get("arma", "contraerea_40"), "locale": b, "verso": tiro[0], "forza": 1.0})
		n += 1
		t += 1.0 / float(s.get("colpi", 8.0))
	t = float(s["da"])
	var grandi: Array = s.get("grandi", [13.0, 24.0])
	for p: Array in s.get("posti", []):          # scoppi messi a mano: [secondo, x, y, z]
		eventi.append({"t": float(p[0]), "evento": "SCOPPIO_FLAK", "pos": [float(p[1]), float(p[2]), float(p[3])], "forza": _caso.randf_range(float(grandi[0]), float(grandi[1]))})
	if s.has("posti"):
		return
	while t < float(s["a"]) and float(s.get("scoppi", 3.0)) > 0.0:
		var dove: Vector3 = Vector3.ZERO
		for prova: int in 12:
			dove = su.pos(t) + Vector3(_caso.randfn(0.0, 1.0), _caso.randfn(0.0, 0.6), _caso.randfn(0.0, 1.0)) * float(s.get("raggio", 40.0)) + su.vel(t) * _caso.randf_range(-0.2, 0.5)
			if attori.values().all(func(a: Attore) -> bool: return a.pos(t).distance_to(dove) > float(s.get("minima", 22.0))):
				break
		eventi.append({"t": t, "evento": "SCOPPIO_FLAK", "pos": [dove.x, dove.y, dove.z], "forza": _caso.randf_range(float(grandi[0]), float(grandi[1]))})
		t += _caso.randf_range(0.6, 1.4) / float(s.get("scoppi", 3.0))


# --- la camera ------------------------------------------------------------------------------------------------------------
## { "chi": id a cui è attaccata, 0 = ferma nel mondo      "telaio": "rotta" (orizzonte dritto) | "aereo" (si inclina con lui)
##   "da": dove sta, nel tempo, metri nel telaio (o nel mondo se è ferma; con "vicino_a" e "vicino_quando" parte da dov'è un aereo a quel secondo)
##   "dagli_occhi": true = "da" e "guarda" partono dagli occhi del pilota, che ogni modello ha nel suo punto, e non dal centro dell'aereo
##   "guarda_chi": id, 0 = un punto del mondo      "guarda": punto guardato nel tempo, nel telaio di chi si guarda
##   "campo": gradi in verticale nel tempo   "rollio": gradi   "morbida": s, il peso della camera   "mano": 0..1   "scosse": [[s, forza], …] }

func _prepara_camera() -> void:
	var n: int = int((durata + 2.0) / PASSO_CAMERA) + 2
	var da := PackedVector3Array()
	var verso := PackedVector3Array()
	for i: int in n:
		var t: float = i * PASSO_CAMERA - 1.0
		var a: Vector3 = _ancora(t)
		da.append(_voluta(t) - a)
		verso.append(_guardata(t) - a)
	var s: float = float(_camera.get("morbida", 0.12))
	_cam_da = _liscia(da, s)
	_cam_verso = _liscia(verso, s)


static func _liscia(v: PackedVector3Array, s: float) -> PackedVector3Array:
	if s <= 0.0:
		return v
	var fuori := PackedVector3Array()
	var largo: int = ceili(2.5 * s / PASSO_CAMERA)
	for i: int in v.size():
		var somma: Vector3 = Vector3.ZERO
		var peso: float = 0.0
		for k: int in range(-largo, largo + 1):
			var w: float = exp(-0.5 * pow(k * PASSO_CAMERA / s, 2.0))
			somma += v[clampi(i + k, 0, v.size() - 1)] * w
			peso += w
		fuori.append(somma / peso)
	return fuori


func _ancora(t: float) -> Vector3:
	var chi: int = int(_camera.get("chi", 0))
	return attori[chi].pos(t) if chi > 0 else Vector3.ZERO


func _telaio(chi: int, quale: String, t: float) -> Basis:
	return attori[chi].assetto(t) if quale == "aereo" else attori[chi].volo.rotta(t - attori[chi].ritardo)


func _occhi(chi: int) -> Vector3:
	var occhi: Array = SchedaMezzo.di(attori[chi].tipo).punti.get(&"occhi", []) if _camera.get("dagli_occhi", false) else []
	return occhi[0] if not occhi.is_empty() else Vector3.ZERO


func _voluta(t: float) -> Vector3:
	var p: Vector3 = VoloFilm.punto_nel_tempo(_camera["da"], t)
	var chi: int = int(_camera.get("chi", 0))
	if chi > 0:
		return attori[chi].pos(t) + _telaio(chi, _camera.get("telaio", "rotta"), t) * (p + _occhi(chi))
	if _camera.has("vicino_a"):
		var q: float = float(_camera.get("vicino_quando", 0.0))
		return attori[int(_camera["vicino_a"])].pos(q) + attori[int(_camera["vicino_a"])].volo.rotta(q) * p
	return p


func _guardata(t: float) -> Vector3:
	var p: Vector3 = VoloFilm.punto_nel_tempo(_camera.get("guarda", [0.0, 0.0, 0.0]), t)
	var chi: int = int(_camera.get("guarda_chi", _camera.get("chi", 0)))
	if scafi.has(chi):
		return scafi[chi].posa(t) * p
	return attori[chi].pos(t) + _telaio(chi, _camera.get("guarda_telaio", _camera.get("telaio", "rotta")), t) * (p + _occhi(chi)) if chi > 0 else p


## dove sta la camera al secondo t, in coordinate vere, col tremito della mano e delle scosse
func camera(t: float) -> Transform3D:
	var i: float = clampf((t + 1.0) / PASSO_CAMERA, 0.0, _cam_da.size() - 1.001)
	var f: float = i - floorf(i)
	var a: Vector3 = _ancora(t)
	var da: Vector3 = a + _cam_da[int(i)].lerp(_cam_da[int(i) + 1], f)
	var verso: Vector3 = a + _cam_verso[int(i)].lerp(_cam_verso[int(i) + 1], f)
	var su: Vector3 = _telaio(int(_camera["chi"]), "aereo", t).y if _camera.get("telaio", "rotta") == "aereo" and int(_camera.get("chi", 0)) > 0 else Vector3.UP
	var b: Basis = Basis.looking_at(verso - da, su) * Basis(Vector3.BACK, deg_to_rad(VoloFilm.nel_tempo(_camera.get("rollio", 0.0), t)))
	var mano: float = MANO * float(_camera.get("mano", 0.3)) * campo(t) / 45.0
	var x: float = mano * (0.6 * sin(2.9 * t + 4.0 + numero) + 0.4 * sin(6.7 * t))
	var y: float = mano * (0.6 * sin(2.3 * t + 1.0) + 0.4 * sin(5.3 * t + 2.0 + numero))
	for s: Array in _camera.get("scosse", []):
		var e: float = t - float(s[0])
		if e >= 0.0:
			var forza: float = deg_to_rad(float(s[1])) * exp(-e * 5.0) * minf(e * 60.0, 1.0)
			x += forza * sin(e * 71.0) * 0.8
			y += forza * sin(e * 57.0 + 1.3)
	b = b * Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, x) * Basis(Vector3.BACK, y * 0.7)
	return Transform3D(b, da)


## un punto del mondo nel quadro: x e y da -1 a 1 dentro i bordi (y in su), z = metri davanti alla camera (negativo = alle spalle)
func nel_quadro(p: Vector3, t: float, aspetto: float) -> Vector3:
	var c: Vector3 = camera(t).affine_inverse() * p
	var alto: float = tan(deg_to_rad(campo(t)) * 0.5) * maxf(-c.z, 0.01)
	return Vector3(c.x / (alto * aspetto), c.y / alto, -c.z)


func campo(t: float) -> float:
	return VoloFilm.nel_tempo(_camera.get("campo", 45.0), t)


func vicino() -> float:
	return float(_camera.get("vicino", 0.3))


## in parole: per ogni aereo e nave, in sette istanti, dove sta nel quadro, a quanti metri, quanto è largo (1 = tutto il quadro),
## bancata, rollio al secondo, g e quota
func racconta(aspetto: float) -> String:
	var r: String = "== %d «%s» %.2f s\n" % [numero, nome, durata]
	for a: Attore in attori.values():
		if a.finto:
			continue
		r += "%3d %s " % [a.id, a.tipo]
		for i: int in 7:
			var t: float = durata * i / 6.0
			var q: Vector3 = nel_quadro(a.pos(t), t, aspetto)
			r += "| %+.2f %+.2f %4.0f m, %.2f " % [q.x, q.y, q.z, SchedaMezzo.di(a.tipo).misure.x / (2.0 * tan(deg_to_rad(campo(t)) * 0.5) * maxf(q.z, 0.1) * aspetto)]
		r += "\n        "
		for i: int in 7:
			var t: float = durata * i / 6.0 - a.ritardo
			r += "| b%+4.0f %+4.0f/s %.1fg %4.0f " % [rad_to_deg(a.volo.bancata(t)), rad_to_deg(a.volo.bancata(t + 0.05) - a.volo.bancata(t - 0.05)) / 0.1, a.volo.carico(t), a.pos(t + a.ritardo).y]
		r += "\n"
	for s: Scafo in scafi.values():
		r += "%3d %s " % [s.id, s.tipo]
		for i: int in 7:
			var t: float = durata * i / 6.0
			var q: Vector3 = nel_quadro(s.pos(t), t, aspetto)
			r += "| %+.2f %+.2f %4.0f m " % [q.x, q.y, q.z]
		r += "\n"
	var fuori: float = 0.0
	for e: Dictionary in eventi:
		if e["evento"] == "SPARO" and attori.has(int(e["chi"])):
			fuori = maxf(fuori, rad_to_deg((attori[int(e["chi"])].assetto(float(e["t"])) * Vector3.FORWARD).angle_to(e["verso"])))
	return r + "    colpi sparati %d, a segno %d, dal muso al massimo %.1f gradi" % [quanti("SPARO"), quanti("COLPO_AEREO"), fuori]


func quanti(evento: String) -> int:
	return eventi.filter(func(e: Dictionary) -> bool: return e["evento"] == evento).size()


## ciò che serve a montare i suoni (strumenti/effetti/trailer_audio.py): per ogni motore distanza e lato rispetto alla camera nel tempo,
## per ogni evento quando si vede, quanto è lontano e da che parte
func suoni() -> Dictionary:
	var motori: Array = []
	for a: Attore in attori.values():
		if a.finto:
			continue
		var strada: Array = []
		var t: float = -0.5
		while t <= durata + 0.5:
			strada.append(_da_qui(a.pos(t), t) + [snappedf(a.volo.carico(t - a.ritardo), 0.01)] if t < a.via else [])
			t += PASSO_CAMERA
		motori.append({"id": a.id, "tipo": a.tipo, "squadra": a.squadra, "strada": strada})
	var fatti: Array = []
	for e: Dictionary in eventi:
		var t: float = float(e["t"])
		if t < -1.0 or t > durata:
			continue
		var pos: Vector3 = VoloFilm.punto(e["pos"]) if e.has("pos") else (scafi[int(e["chi"])].pos(t) if scafi.has(int(e["chi"])) else attori[int(e["chi"])].pos(t))
		fatti.append({"t": snappedf(t, 0.001), "evento": e["evento"], "nome": e.get("nome", ""), "chi": int(e.get("chi", -1)), "forza": e.get("forza", 1.0), "qui": _da_qui(pos, t)})
	return {"numero": numero, "nome": nome, "da": inizio, "durata": durata, "motori": motori, "eventi": fatti, "suoni": dati.get("suoni", [])}


## [metri, lato: -1 tutto a sinistra, 1 tutto a destra]
func _da_qui(p: Vector3, t: float) -> Array:
	var c: Vector3 = camera(clampf(t, -0.9, durata + 0.5)).affine_inverse() * p
	return [snappedf(c.length(), 0.1), snappedf(c.x / maxf(c.length(), 0.1), 0.01)]
