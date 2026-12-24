class_name PilotaCopione
extends PilotaFinto
## Gioca nel motore vero il piano di un giocatore finto della prova a secco (strumenti/campagna/copioni/<id>.mjs, letto da piani.mjs):
## gli stessi passi nello stesso ordine, ma con i comandi, le armi e le bombe di una partita vera.

const COLPO_D_ALA: float = 0.75      ## s di qua, s di là
const ALTA: float = 2.75             ## tangente di 70 gradi: la picchiata

var passi: Array = []
var k: int = 0
var da: float = 0.0                  ## quando è cominciato il passo
var quota: float = 0.0               ## la quota che si tiene se il passo non ne dice una
var _fatto: int = 0                  ## sganci o passate già fatte in questo passo
var _pronto: int = 0                 ## passo da cui si può premere di nuovo lo sgancio
var _via: bool = false               ## sta uscendo dalla passata
var _da_che_parte: float = 1.0       ## da che lato si esce
var _prua: Vector3 = Vector3.ZERO    ## da che parte si tira dritto


func _init(piano: Array, ogni: float, b: Battaglia) -> void:
	passi = piano
	quota = b.giocatore.pos.y
	bravura = 0.85 if ogni <= 10.0 else (0.7 if ogni <= 20.0 else (0.55 if ogni <= 35.0 else 0.35))


func decidi(b: Battaglia) -> ComandiVolo:
	mira_ferma(b)
	comandi.azzera()
	var io: Aereo = b.giocatore
	if not io.vivo:
		return comandi
	while k < passi.size() - 1 and (passi[k] as Dictionary).has("finche") and b.storia.vera(passi[k]["finche"], b):
		_avanti(b)
	var x: Dictionary = passi[k]
	comandi.carrello = x.get("carrello", false)
	match x["fai"]:
		"dritto":
			# la prua di quando è cominciato il passo: seguendo la velocità, col vento di lato l'aereo si girava piano piano col vento in coda
			if _prua == Vector3.ZERO:
				var muso: Vector3 = (io.assetto_volo if io.assetto_volo.length_squared() > 0.5 else io.assetto) * Vector3.FORWARD
				_prua = Vector3(muso.x, 0.0, muso.z).normalized()
			var h: Vector3 = _prua
			_punta(b, Vector3(io.pos.x + h.x * 1500.0, x.get("quota", quota), io.pos.z + h.z * 1500.0), x)
			if x.has("secondi") and b.secondi() - da >= float(x["secondi"]):
				_avanti(b)
		"ali":                                      # tira dritto, poi di qua e di là quante volte dice il passo
			var c: Vector3 = b.giocatore.pos + b.giocatore.vel * 10.0
			_punta(b, Vector3(c.x, quota, c.z), x)
			var colpo: int = int((b.secondi() - da) / COLPO_D_ALA)
			comandi.rollio = 1.0 if colpo % 2 == 0 else -1.0
			if colpo >= int(x["volte"]):
				_avanti(b)
		"vai" when x.has("accanto") and b.primo_di(StringName(x["a"])) != null:
			_accanto(b, x)
		"vai":
			var l: Vector3 = _luogo(b, x["a"])
			var d: Vector3 = Vector3(l.x - io.pos.x, 0.0, l.z - io.pos.z).rotated(Vector3.UP, -deg_to_rad(float(x.get("storto", 0.0))))
			# appena passato sopra: si allarga dritto e poi torna, se no gli gira intorno senza ripassarci mai
			_via = d.length() < (1400.0 if _via else 700.0) and (_via or d.dot(io.vel) < 0.0)
			if _via:
				d = Vector3(io.vel.x, 0.0, io.vel.z).normalized() * 1500.0
			_punta(b, Vector3(io.pos.x + d.x, x.get("quota", l.y), io.pos.z + d.z), x)
			if d.length() < float(x.get("entro_m", 200.0)) and not x.has("finche"):
				_avanti(b)
		"caccia":
			_caccia(b, x)
		"sgancia":
			_sgancia(b, x)
		"picchia":
			_picchia(b, x)
		"mitraglia":
			_mitraglia(b, x)
		"ordina":
			var chi: Aereo = b.primo_di(StringName(x.get("contro", "")))
			var va: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized() * 1500.0
			_punta(b, chi.pos if chi != null else Vector3(io.pos.x + va.x, quota, io.pos.z + va.z), x)
			if ordina(b, comandi, x) or (x.has("contro") and chi == null):
				_avanti(b)
		_:                           # fermo e ciò che ancora non sa fare: gira in tondo, in quota
			var v: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized() * 1500.0
			_punta(b, Vector3(io.pos.x + v.x - v.z * 0.4, quota, io.pos.z + v.z + v.x * 0.4), {})
	return comandi


func _avanti(b: Battaglia) -> void:
	k = mini(k + 1, passi.size() - 1)
	da = b.secondi()
	quota = b.giocatore.pos.y
	_fatto = 0
	_via = false
	_prua = Vector3.ZERO


## una nave, un gruppo, un punto della missione o tre numeri. Se non c'è più, si resta dove si è
func _luogo(b: Battaglia, dove: Variant) -> Vector3:
	if dove is Array:
		return Vector3(dove[0], dove[1], dove[2])
	var l: Vector3 = b.luogo(StringName(dove))
	return l if is_finite(l.x) else b.giocatore.pos + b.giocatore.vel * 10.0


## stick verso quel punto, motore e freno verso la velocità del passo
func _punta(b: Battaglia, meta: Vector3, x: Dictionary, basso: float = 60.0) -> Vector2:
	var io: Aereo = b.giocatore
	var suolo: float = maxf(b.mondo.quota_suolo(io.pos.x, io.pos.z), 0.0)
	if io.pos.y - suolo < basso + maxf(0.0, -io.vel.y) * 2.5 and meta.y < io.pos.y + 20.0 and basso > 0.0:
		meta.y = maxf(meta.y, io.pos.y + (40.0 if io.pos.y - suolo < basso else 0.0))
	var d: Vector3 = meta - io.pos
	# la quota si cambia a gradi: mai più di 35 di pendenza, se non si picchia o si mira
	if basso > 0.0 and not x.has("canne"):
		d.y = clampf(d.y, -0.7 * Vector2(d.x, d.z).length() - 1.0, 0.7 * Vector2(d.x, d.z).length() + 1.0)
		if absf(d.y) < 400.0 and Vector2(d.x, d.z).length() < 900.0:
			var p: Vector3 = Vector3(d.x, 0.0, d.z).normalized() * 900.0
			d = Vector3(p.x, d.y, p.z)
	# chi sta alle spalle si raggiunge virando in piano: la via più corta sarebbe un giro della morte
	var ora: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	if basso > 0.0 and not x.has("canne") and Vector3(d.x, 0.0, d.z).normalized().dot(ora) < -0.1:
		var destra: Vector3 = ora.cross(Vector3.UP)
		d = destra * (900.0 if d.dot(destra) >= 0.0 else -900.0) + Vector3(0.0, clampf(d.y, -300.0, 300.0), 0.0)
	var l: Vector3 = (io.assetto_volo if io.assetto_volo.length_squared() > 0.5 else io.assetto).inverse() * d.normalized()
	var di_lato: float = Numeri.arcotan2(l.x, -l.z)
	comandi.rollio = clampf(di_lato * 3.2, -1.0, 1.0)
	comandi.beccheggio = clampf(l.y * 3.2, -1.0, 1.0) if absf(di_lato) < 2.2 else 0.4
	if x.has("velocita"):
		comandi.emergenza = io.vel.length() < float(x["velocita"]) - 1.0
		comandi.freno = io.vel.length() > float(x["velocita"]) + 14.0
	return Vector2(di_lato, l.y)


## vola con qualcuno, al posto che dice «accanto» (metri avanti, metri a destra): lo raggiunge, poi gli tiene il passo
func _accanto(b: Battaglia, x: Dictionary) -> void:
	var io: Aereo = b.giocatore
	var a: Aereo = b.primo_di(StringName(x["a"]))
	var f: Vector3 = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
	var posto: Vector3 = a.pos + f * float(x["accanto"][0]) + Vector3(-f.z, 0.0, f.x) * float(x["accanto"][1])
	var manca: float = (posto - io.pos).dot(f)
	var via: Vector3 = posto + f * 900.0
	_punta(b, posto if (posto - io.pos).length() > 1500.0 else Vector3(via.x, x.get("quota", a.pos.y), via.z), {})
	comandi.emergenza = manca > 60.0
	comandi.freno = manca < -60.0
	if absf(manca) < 200.0 and (posto - io.pos).length() < float(x.get("entro_m", 300.0)) and not x.has("finche"):
		_avanti(b)


func _caccia(b: Battaglia, x: Dictionary) -> void:
	var fra: Array[Aereo] = []
	for g: String in x["gruppi"]:
		if fra.is_empty() and b.attivi(StringName(g)) > 0:
			fra = b.in_scena(StringName(g))
	if fra.is_empty():
		if x.get("poi_avanti", false):
			_avanti(b)
		var c: Vector3 = b.giocatore.pos + b.giocatore.vel * 10.0
		_punta(b, Vector3(c.x, quota, c.z), {})
		return
	if preda == null or not preda.vivo or preda not in fra or b.passo_n % 90 == 0:
		preda = _vicino(b, fra)
	if _di_fianco(b):
		return
	_insegue(b)


## a un bombardiere con più mitraglieri non si resta in coda: una raffica, poi via di lato e in alto, e si torna
func _di_fianco(b: Battaglia) -> bool:
	if (preda.danni as Danni).armamento.torrette.size() < 2:
		return false
	var io: Aereo = b.giocatore
	var dist: float = (preda.pos - io.pos).length()
	var lato: Vector3 = preda.vel.cross(Vector3.UP).normalized()
	if not _via and dist < 170.0:
		_via = true
		_da_che_parte = 1.0 if (io.pos - preda.pos).dot(lato) >= 0.0 else -1.0
	if not _via:
		return false
	var meta: Vector3 = preda.pos + preda.vel * 5.0 + lato * _da_che_parte * 520.0 + Vector3(0.0, 180.0, 0.0)
	_punta(b, meta, {})
	comandi.emergenza = true
	if (meta - io.pos).length() < 220.0 or dist > 900.0:
		_via = false
	return true


## come PilotaFinto, ma dietro a chi dice il piano
func _insegue(b: Battaglia) -> void:
	var io: Aereo = b.giocatore
	var dist: float = (preda.pos - io.pos).length()
	var meta: Vector3 = preda.pos + (preda.vel - io.vel) * dist / 850.0 if dist < 900.0 else preda.pos + Vector3(0.0, 60.0, 0.0)
	# troppo vicino e troppo svelto: si tira su, se no si finisce addosso a chi si insegue
	var arrivo: float = (io.vel - preda.vel).dot((preda.pos - io.pos).normalized())
	if dist < 45.0 + 1.3 * maxf(arrivo, 0.0):
		_punta(b, preda.pos + preda.vel * 1.5 + Vector3(0.0, 140.0, 0.0), {"canne": true})
		comandi.freno = true
		return
	if b.passo_n % 25 == 0:
		_tremo = Vector2(_caso.tra(-1.0, 1.0), _caso.tra(-1.0, 1.0)) * (0.004 + 0.05 * (1.0 - bravura))
	var mira: Vector2 = _punta(b, meta, {"canne": true} if dist < 600.0 else {}, 120.0 if preda.pos.y > 300.0 else 45.0)
	comandi.rollio = clampf(comandi.rollio + _tremo.x * 3.2, -1.0, 1.0)
	comandi.beccheggio = clampf(comandi.beccheggio + _tremo.y * 3.2, -1.0, 1.0)
	comandi.emergenza = dist > 230.0                     # a 380 m si va alla pari e non si colpisce niente: ci si stringe
	comandi.freno = dist < 130.0
	comandi.fuoco = dist < 420.0 and absf(mira.x + _tremo.x) < 0.05 and absf(mira.y + _tremo.y) < 0.05


## la bomba si lascia quando, andando dritti, cadrebbe sul bersaglio; il siluro e la bomba che rimbalza (o che va dritta nel fianco) alla
## distanza detta dal piano
func _sgancia(b: Battaglia, x: Dictionary) -> void:
	var io: Aereo = b.giocatore
	var l: Vector3 = _luogo(b, x["su"])
	var siluro: bool = x.get("cosa", "bomba") == "siluro"
	var raso: bool = siluro or x.get("cosa", "bomba") in ["rimbalzo", "diretta"]
	var cade: float = Ordigno.tempo_di_caduta(io.pos.y - l.y, io.vel.y)
	# troppo vicino per mirare: si allontana dritto, poi si volta
	if Compiti.piano(io.pos, l) > 2200.0:
		_via = false
	elif Compiti.piano(io.pos, l) < 900.0 and (l - io.pos).dot(io.vel) < 0.0:
		_via = true
	if _via:
		_punta(b, io.pos + Vector3(io.vel.x, 0.0, io.vel.z) * 15.0 + Vector3(0.0, float(x["quota"]) - io.pos.y, 0.0), x)
		return
	if raso and not siluro:
		l = b.anticipo(StringName(x["su"]), Compiti.piano(io.pos, l) / maxf(io.vel.length(), 50.0))
	elif not siluro:
		l = b.anticipo(StringName(x["su"]), cade)
	elif io.vel.length() > 1.0:
		l = b.anticipo(StringName(x["su"]), Compiti.piano(io.pos, l) / 17.0)
	var mira: Vector2 = _punta(b, Vector3(l.x, x["quota"], l.z), x, 25.0 if raso else 60.0)
	var d: float = Compiti.piano(io.pos, l)
	var corto: float = 0.0 if int(x.get("a_segno", 1)) > 0 else 350.0       # chi nel piano sbaglia, sgancia troppo presto
	var getto: float = Vector2(io.vel.x, io.vel.z).length() * cade + corto
	var ora: bool = d < float(x["entro_m"]) if raso else d < getto and d > getto - 30.0     # chi ci è già sopra passa e torna
	if ora and absf(mira.x) < 0.12 and b.passo_n >= _pronto:          # un tocco alla volta
		comandi.sgancio = true
		_pronto = b.passo_n + 20
		_fatto += 1
		if _fatto >= int(x.get("quante", 1)):
			_avanti(b)


func _picchia(b: Battaglia, x: Dictionary) -> void:
	var io: Aereo = b.giocatore
	var sotto: float = x["sgancio_m"]
	# dove sarà la nave quando la bomba arriva: la discesa a 115 metri al secondo e poi la caduta
	var cade: float = Ordigno.tempo_di_caduta(minf(io.pos.y, sotto), io.vel.y if _via else -100.0)
	var l: Vector3 = b.anticipo(StringName(x["su"]), maxf(io.pos.y - sotto, 0.0) / 115.0 + cade)
	if not is_finite(l.x):
		_avanti(b)
		return
	if not _via and Compiti.piano(io.pos, l) > io.pos.y / ALTA + io.vel.length():
		_punta(b, Vector3(l.x, x.get("quota", quota), l.z), x)
		return
	_via = true
	comandi.freni_picchiata = true
	# vicino allo sgancio si punta oltre di quanto la bomba scende sotto la linea del muso
	_punta(b, l + Vector3(0.0, 4.905 * cade * cade if io.pos.y - sotto < 900.0 else 0.0, 0.0), {}, 0.0)
	if io.pos.y - maxf(l.y, 0.0) <= sotto:
		comandi.sgancio = int(x.get("quante", 1)) > 0
		_avanti(b)


## arriva basso, tira finché è vicino, si allontana e torna
func _mitraglia(b: Battaglia, x: Dictionary) -> void:
	var io: Aereo = b.giocatore
	var l: Vector3 = _luogo(b, x["su"])
	var d: float = Compiti.piano(io.pos, l)
	if _via:
		var h: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
		_punta(b, Vector3(io.pos.x + h.x * 1500.0, float(x.get("quota", 120)) + 80.0, io.pos.z + h.z * 1500.0), x)
		if d > 1600.0:
			_via = false
			if _fatto >= int(x["passate"]):
				_avanti(b)
		return
	var mira: Vector2 = _punta(b, Vector3(l.x, l.y if d < 900.0 else float(x.get("quota", 120)), l.z), x, 40.0)
	comandi.fuoco = d < 800.0 and absf(mira.x) < 0.06 and absf(mira.y) < 0.08
	if d < 220.0:
		_via = true
		_fatto += 1
