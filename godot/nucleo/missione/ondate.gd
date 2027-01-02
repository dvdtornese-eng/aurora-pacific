class_name Ondate
extends RefCounted
## Chi parte dai ponti e dalle piste in una battaglia che non finisce (docs/godot/g1/modi/BATTAGLIA-APERTA.md). Tre cose, tutte scritte nello scenario:
##  - ondate: a intervalli regolari, da una parte e dall'altra, un gruppo di bombardieri, siluranti o caccia parte per il suo bersaglio con
##    la sua scorta. Aspetta in fila sul ponte, decolla, fa tutta la strada, attacca e torna. Quello che trova lo decide la partita. Un
##    trasporto (compito «atterra») parte da un ponte, posa le ruote sulla pista dell'isola, rulla al suo posto e lì resta;
##  - traversate: ogni tanto una grande formazione di bombardieri attraversa tutta la zona, da un bordo all'altro;
##  - ronde: i caccia che girano sopra una flotta o un'isola. Ci sono solo se chi gioca è da quelle parti; chi cade lo rimpiazza un decollo.
## Nessuno nasce in aria a partita cominciata: una portaerei affondata non manda più nessuno finché non ne arriva un'altra. Fanno eccezione
## chi all'inizio è già per strada, la ronda che era già lì quando chi gioca arriva da lontano, e chi viene da una base fuori dalla mappa
## (`dal_largo`: un punto al bordo, a più di dieci chilometri da tutti): entra solo se chi gioca non è da quelle parti.

const PRONTI_S: float = 40.0           ## s prima della partenza: l'ondata è già in fila sul ponte, chi ci passa sopra la vede e la può colpire
const RONDA_DA: float = 9500.0         ## m: più lontano di così da chi gioca una ronda non serve
const RONDA_VIA: float = 12500.0
const ARRIVATI: float = 1800.0         ## m dal bersaglio: chi mitraglia o guarda (`dura_s`) comincia a contare il suo tempo
const DA_SOLI: Array[String] = ["atterra", "ricognizione"]     ## un aereo solo
const TROPPO_S: float = 420.0          ## s: qualunque cosa sia successa, si torna
const INSIEME_S: float = 6.0           ## s dopo che si è staccato l'ultimo
const SENZA_FINE: int = 7              ## un bersaglio solo per tutto il gruppo
const RECUPERA: float = 0.35            ## parte dell'intervallo che un'ondata partita tardi può recuperare
const FERMO: float = 1.5               ## m/s: chi è atterrato è arrivato al suo posto
const VERSO_CHI_GIOCA: float = 0.7     ## quanto la strada di una traversata si sposta dal centro della zona verso chi gioca
const BORDO: float = 0.97              ## parte del raggio della zona dove una traversata comincia e finisce
const GIRA_SOPRA: float = 900.0          ## m: raggio di chi copre dall'alto un trasporto che atterra

class Volo:
	extends RefCounted
	var id: StringName = &""
	var parte: String = ""
	var ponte: StringName = &""
	var ingresso: String = ""              ## il punto in mare aperto da cui entra chi non parte da un ponte
	var bersagli: Array[String] = []
	var partita_a: float = 0.0
	var stato: StringName = &"pronta"      ## pronta (in fila sul ponte), decolla, in_volo, finita
	var arrivata_a: float = -1.0
	var danni: int = 0                     ## bombe e siluri a segno, edifici distrutti
	var tornano: int = 0                   ## quanti erano vivi quando hanno finito

var dati: Dictionary = {}                                  ## dalla missione: si condivide
var voli: Array[Volo] = []                                 ## dal ponte fino a quando l'ultimo non è uscito
var ultimo: Dictionary[StringName, Volo] = {}              ## ondata → il suo volo più recente
var prossima: Dictionary[String, float] = {}               ## parte → quando decolla la prossima
var turno: Dictionary[String, int] = {}                    ## parte → quale tocca
var _era_lontano: Dictionary[String, bool] = {}            ## ronda → chi gioca non la vede da un po': tornando la trova già in volo
var _manca_da: Dictionary[String, float] = {}
var _di_passaggio: Dictionary[StringName, bool] = {}       ## i gruppi delle traversate: grandi bombardieri che non tolgono il posto a nessuno
var _traversata: int = 0                                   ## quante ne sono già passate
var _traversata_a: float = 0.0                             ## s: quando entra la prossima


func prepara(d: Dictionary) -> void:
	dati = d
	for parte: String in dati.get("ondate", {}):
		prossima[parte] = float(dati["ondate"][parte]["prima_s"])
		turno[parte] = 0
	for r: Dictionary in dati.get("ronde", []):
		_era_lontano[r["id"]] = true
	_traversata_a = dati.get("traversate", {}).get("prima_s", 0.0)
	for x: Dictionary in dati.get("traversate", {}).get("giro", []):
		_di_passaggio[StringName(x["id"])] = true


func passo(b: Battaglia, i: Infinita, t: float) -> void:
	for parte: String in dati.get("ondate", {}):
		if t <= 1.0 and not voli.any(func(v: Volo) -> bool: return v.parte == parte):
			_gia_per_strada(b, i, parte, t)
		_prepara(b, i, parte, t)
		_lancia(b, i, parte, t)
	for v: Volo in voli.duplicate():
		_segui(b, v, t)
	for r: Dictionary in dati.get("ronde", []):
		_ronda(b, i, r, t)
	_attraversano(b, i, t)


## un fatto della partita: ha fatto danni qualcuno di un'ondata?
func conta(e: Evento, b: Battaglia) -> void:
	if e.tipo != Evento.Tipo.NAVE_COLPITA and e.tipo != Evento.Tipo.ESPLOSIONE or e.da < 0:
		return
	var v: Volo = ultimo.get(b.gruppo_di(e.da))
	if v != null and (e.tipo == Evento.Tipo.NAVE_COLPITA or b.mezzo(e.chi) is Installazione):
		v.danni += 1


# ---- com'è andata: lo chiedono gli obiettivi (condizione «ondata») e gli episodi ----

func finita(id: StringName) -> bool:
	return ultimo.has(id) and ultimo[id].stato == &"finita"


func in_corso(id: StringName) -> bool:
	return ultimo.has(id) and (ultimo[id].stato == &"in_volo" or ultimo[id].stato == &"decolla")


## m fra chi guida l'ondata e il suo bersaglio; INF se non è in volo
func manca(b: Battaglia, id: StringName) -> float:
	if not in_corso(id):
		return INF
	var a: Aereo = b.primo_di(id)
	return Compiti.piano(a.pos, b.luogo(StringName(ultimo[id].bersagli[0]))) if a != null else INF


# ---- partire ----

func _voce(parte: String, id: StringName) -> Dictionary:
	for x: Dictionary in dati["ondate"][parte]["giro"]:
		if x["id"] == String(id):
			return x
	return {}


## all'inizio la battaglia è già cominciata: le ondate con `gia_per_strada` sono a quel punto del viaggio
func _gia_per_strada(b: Battaglia, i: Infinita, parte: String, t: float) -> void:
	var giro: Array = dati["ondate"][parte]["giro"]
	for k: int in giro.size():
		var x: Dictionary = giro[k]
		if not x.has("gia_per_strada"):
			continue
		var v: Volo = _scegli(b, x, parte, false)
		if v == null:
			continue
		var da: Vector3 = _partenza(b, v)
		var a: Vector3 = b.luogo(StringName(v.bersagli[0]))
		var qui: Vector3 = da.lerp(a, float(x["gia_per_strada"]))
		var verso: Vector3 = Vector3(a.x - da.x, 0.0, a.z - da.z).normalized()
		var quanti: Vector2i = _rifai(b, i, v, x)
		qui.y = x["quota_m"]
		Riserve.metti(b, v.id, qui, verso)
		if quanti.y > 0:
			Riserve.metti(b, _scorta(v.id), qui + verso * 250.0 + Vector3(0.0, 180.0, 0.0), verso)
		v.stato = &"in_volo"
		_parte(v, t)
		turno[parte] = (k + 1) % giro.size()


## la prossima ondata sale sul ponte e scalda i motori
func _prepara(b: Battaglia, i: Infinita, parte: String, t: float) -> void:
	if t < prossima[parte] - PRONTI_S or voli.any(func(v: Volo) -> bool: return v.parte == parte and v.stato == &"pronta"):
		return
	var giro: Array = dati["ondate"][parte]["giro"]
	for k: int in giro.size():
		var n: int = (turno[parte] + k) % giro.size()
		var x: Dictionary = giro[n]
		var v: Volo = _scegli(b, x, parte, true)
		if v == null:
			continue
		var quanti: Vector2i = _rifai(b, i, v, x)
		if v.ponte != &"":
			_in_fila(b, v.id, v.ponte, x.get("fila", 0), x["quota_m"], true)
		if v.ponte != &"" and quanti.y > 0:
			_in_fila(b, _scorta(v.id), v.ponte, quanti.x, float(x["quota_m"]) + 200.0, true)
		voli.append(v)
		turno[parte] = (n + 1) % giro.size()
		return


func _lancia(b: Battaglia, i: Infinita, parte: String, t: float) -> void:
	for v: Volo in voli:
		if v.parte != parte or v.stato != &"pronta":
			continue
		var in_giro: int = voli.filter(func(x: Volo) -> bool: return x.parte == parte and (x.stato == &"in_volo" or x.stato == &"decolla")).size()
		var n: int = b.gruppi[v.id].vivi() + (b.gruppi[_scorta(v.id)].vivi() if b.gruppi.has(_scorta(v.id)) else 0)
		var nave: Nave = b.per_nave.get(v.ponte)
		var affonda: bool = nave != null and nave.affonda          # chi fa in tempo parte lo stesso
		if not affonda and (t < prossima[parte] or in_giro >= int(dati["ondate"][parte]["in_volo_insieme"]) or (v.ponte != &"" and posti_di(b, i, parte) < n)):
			return
		if v.ponte == &"":
			if _dal_largo(b, i, v, t):
				_prenota(parte, t)
			return
		for nome: StringName in [v.id, _scorta(v.id)]:
			if b.gruppi.has(nome):
				b.gruppi[nome].fermi = false
		v.stato = &"decolla"
		_parte(v, t)
		_prenota(parte, t)
		return


## quando tocca alla prossima: chi è partito tardi recupera, ma non tanto da averne due di fila
func _prenota(parte: String, t: float) -> void:
	var ogni: float = dati["ondate"][parte]["ogni_s"]
	prossima[parte] = maxf(prossima[parte], t - RECUPERA * ogni) + ogni


## quanti aerei possono ancora alzarsi: chi corre già sul ponte fra poco è in aria anche lui
func posti(b: Battaglia, i: Infinita) -> int:
	var in_corsa: int = 0
	for a: Aereo in b.aerei:
		in_corsa += int(a.vivo and a.modello is Rullaggio and b.gruppi.has(b.gruppo_di(a.id)) and not b.gruppi[b.gruppo_di(a.id)].fermi)
	return i.tetto() - i.in_aria(b) - in_corsa


## quanti ne può ancora alzare una parte. Con «fetta_nemica» nello scenario il cielo è diviso: i nostri non si prendono tutti i posti lasciando
## chi gioca con pochi nemici
func posti_di(b: Battaglia, i: Infinita, parte: String) -> int:
	var loro: float = dati.get("fetta_nemica", 0.0)
	if loro <= 0.0:
		return posti(b, i)
	var squadra: int = Mezzo.USA if parte == "usa" else Mezzo.GIAPPONE
	var suoi: int = 0
	for a: Aereo in b.aerei:
		suoi += int(a.vivo and a.squadra == squadra and not di_passaggio(b, a) and (not a.modello is Rullaggio or (b.gruppi.has(b.gruppo_di(a.id)) and not b.gruppi[b.gruppo_di(a.id)].fermi)))
	return mini(posti(b, i), int(i.tetto() * (1.0 - loro if squadra == b.giocatore.squadra else loro)) - suoi)


## gli aerei di un'ondata che dovrebbe già essere partita e aspetta posto: le ronde non glielo prendono uno alla volta
func _in_ritardo(b: Battaglia, t: float) -> int:
	var n: int = 0
	for v: Volo in voli:
		if v.stato == &"pronta" and v.ponte != &"" and t >= prossima[v.parte]:
			n += b.gruppi[v.id].vivi() + (b.gruppi[_scorta(v.id)].vivi() if b.gruppi.has(_scorta(v.id)) else 0)
	return n


## chi viene da una base lontana entra dal bordo della mappa, già in rotta, in quanti ci stanno. Falso se chi gioca lo vedrebbe comparire: aspetta
func _dal_largo(b: Battaglia, i: Infinita, v: Volo, t: float) -> bool:
	var x: Dictionary = _voce(v.parte, v.id)
	var liberi: int = posti_di(b, i, v.parte)
	if liberi < (1 if x["compito"] in DA_SOLI else 2):
		return false
	var da_dove: Array = _ingressi(x).filter(func(n: String) -> bool: return Riserve.fuori_vista(b, b.luogo(StringName(n)), Riserve.LONTANO_ARIA + 2.0 * Riserve.LARGO))
	if da_dove.is_empty():
		return false
	v.ingresso = da_dove[0]                     # se chi gioca sta guardando il primo, si entra dal secondo
	var qui: Vector3 = _partenza(b, v)
	var scortati: bool = _rifai(b, i, v, x, liberi).y > 0
	var a: Vector3 = b.luogo(StringName(v.bersagli[0]))
	var verso: Vector3 = Vector3(a.x - qui.x, 0.0, a.z - qui.z).normalized()
	qui.y = x["quota_m"]
	Riserve.metti(b, v.id, qui, verso)
	if scortati:
		Riserve.metti(b, _scorta(v.id), qui + verso * 250.0 + Vector3(0.0, 180.0, 0.0), verso)
	v.stato = &"in_volo"
	_parte(v, t)
	return true


func _parte(v: Volo, t: float) -> void:
	v.partita_a = t
	ultimo[v.id] = v
	if not voli.has(v):
		voli.append(v)


## da dove e contro chi: un ponte a galla e libero (e, se deve comparirci qualcuno, che chi gioca non sta guardando), un bersaglio ancora in piedi. Null = adesso no
func _scegli(b: Battaglia, x: Dictionary, parte: String, di_nascosto: bool) -> Volo:
	var id: StringName = StringName(x["id"])
	if not Riserve.pronto(b, id) or voli.any(func(v: Volo) -> bool: return v.id == id) or (b.gruppi.has(_scorta(id)) and not Riserve.pronto(b, _scorta(id))):
		return null
	if x["compito"] == "atterra" and voli.any(func(v: Volo) -> bool: return _voce(v.parte, v.id).get("pista", "") == x["pista"]):
		return null                             # su quella pista si sta già posando un altro
	var v: Volo = Volo.new()
	v.id = id
	v.parte = parte
	v.bersagli = _contro(b, x)
	if x.has("dal_largo"):
		v.ingresso = _ingressi(x)[0]
	v.ponte = &"" if x.has("dal_largo") else ponte_libero(b, x["da"], di_nascosto)
	return null if v.bersagli.is_empty() or (v.ponte == &"" and not x.has("dal_largo")) else v


## i bersagli rimasti: contro le navi si va tutti su una, a terra ci si divide
static func _contro(b: Battaglia, x: Dictionary) -> Array[String]:
	var r: Array[String] = []
	if x["compito"] in DA_SOLI:                # non attacca niente: va in un posto
		r.assign(x["bersagli"])
		return r
	for chi: String in x["bersagli"]:
		if b.in_piedi(StringName(chi)):
			r.append(chi)
			if x["contro"] == "navi":
				break
	return r


static func _scorta(id: StringName) -> StringName:
	return StringName("scorta_" + id)


## aerei nuovi per l'ondata e per la sua scorta, in attesa. Quanti sono: (ondata, scorta). Insieme stanno su un ponte solo
## chi parte, e con quanta scorta: al massimo `posti` in tutto
func _rifai(b: Battaglia, i: Infinita, v: Volo, x: Dictionary, posti: int = Portaerei.POSTI) -> Vector2i:
	var nostro: bool = b.gruppi[v.id].squadra == b.giocatore.squadra
	var n: int = maxi(i.quanti(x["quanti"], nostro), 2) if not x["compito"] in DA_SOLI else 1
	var s: int = i.quanti(x["scorta"]["quanti"], nostro) if x.has("scorta") else 0
	n = mini(n, mini(posti, Portaerei.POSTI - s))
	s = mini(s, posti - n)
	Riserve.rifai(b, v.id, {"quanti": n, "compito": compito(b, x, v), "esperienza": i.esperienza(nostro)})
	if s > 0:
		Riserve.rifai(b, _scorta(v.id), {"quanti": s, "esperienza": i.esperienza(nostro)})
	return Vector2i(n, s)


## il compito di tutto il gruppo, come lo scriverebbe una missione
func compito(b: Battaglia, x: Dictionary, v: Volo) -> Dictionary:
	var c: Dictionary = {"tipo": x["compito"], "bersagli": v.bersagli.duplicate(), "uscita": casa(v), "aerei_per_bersaglio": x.get("per_bersaglio", SENZA_FINE)}
	match x["compito"]:
		"bombarda":
			c.merge({"separa_a_m": 2500 if v.bersagli.size() > 1 else 0, "errore_m": x["errore_m"], "quota_m": x["quota_m"]})
		"picchiata":
			c.merge({"separa_a_m": 1500, "sgancio_quota_m": 600, "intervallo_s": 4, "errore_m": x.get("errore_m", 40)})
		"silura":
			c.merge({"separa_a_m": 3200})
		"atterra":
			c.merge({"pista": x["pista"], "punti": x["punti"], "posto": x["posto"]})
		"ricognizione":                        # passa sui punti scritti nello scenario, resta a guardare e torna a riferire
			c.merge({"tipo": "rotta", "punti": x["punti"], "poi": "gira", "osserva": true}, true)
		"mitraglia":
			var d: Vector3 = b.luogo(StringName(v.bersagli[0])) - _partenza(b, v)
			c.merge({"rotta": rad_to_deg(Numeri.arcotan2(d.x, -d.z)), "giro": "destra", "quota_m": 24, "ogni_s": 22})
	return c


## il punto dello scenario vicino a cui sta il suo ponte, o quello da cui è entrato: chi ha finito torna lì
func casa(v: Volo) -> String:
	return v.ingresso if v.ponte == &"" else dati["case"][String(v.ponte)]


static func _ingressi(x: Dictionary) -> Array:
	return x["dal_largo"] if x["dal_largo"] is Array else [x["dal_largo"]]


func _partenza(b: Battaglia, v: Volo) -> Vector3:
	return b.luogo(StringName(casa(v))) if v.ponte == &"" else _dove(b, v.ponte)


static func _dove(b: Battaglia, ponte: StringName) -> Vector3:
	return Portaerei.di(b, ponte).punto(0.0, 0.0)


## un gruppo pronto sul ponte, dal posto `posto` in poi
static func _in_fila(b: Battaglia, nome: StringName, ponte: StringName, posto: int, quota: float, fermi: bool) -> void:
	var g: GruppoMissione = b.gruppi[nome]
	b.entra(nome)
	Portaerei.imbarca(b, g, {"nave": ponte, "posto": posto, "fermi": fermi})
	g.inizio.y = quota                       # la quota a cui salirà, non quella del ponte
	for a: Aereo in g.membri:
		(a.pilota as PilotaIA).casa = g.inizio
	b.rinnovi += 1


## un ponte che può mandare qualcuno: la nave è a galla, non c'è già gente sopra. «» = nessuno
static func ponte_libero(b: Battaglia, da: Array, di_nascosto: bool) -> StringName:
	for nome: String in da:
		var p: Ponte = Portaerei.di(b, StringName(nome))
		if p == null or not a_galla(p) or b.aerei.any(func(a: Aereo) -> bool: return a.modello is Rullaggio and (a.modello as Rullaggio).ponte == p):
			continue
		# chi decolla sta in fila a poppa, e su una pista lunga la fila è a mezzo chilometro dal centro: si guardano tutti e due i punti
		if not di_nascosto or b.secondi() < Riserve.APRE_S or (_sgombro(b, p.punto(0.0, 0.0)) and _sgombro(b, p.punto(0.0, p.poppa))):
			return p.nome
	return &""


## nessuno guarda, e nemmeno alle spalle di chi gioca c'è un ponte così vicino che il primo della fila gli sbuchi accanto
static func _sgombro(b: Battaglia, p: Vector3) -> bool:
	return Riserve.fuori_vista(b, p, Riserve.LONTANO_ARIA + 2.0 * Riserve.LARGO, Riserve.VICINO + 2.0 * Riserve.LARGO)


static func a_galla(p: Ponte) -> bool:
	return p.nave == null or p.nave.vivo and not p.nave.affonda


## il ponte o la pista più vicini a un punto fra quelli ancora buoni; null = non ce n'è più
static func ponte_vicino(b: Battaglia, da: Array, qui: Vector3) -> Ponte:
	var r: Ponte = null
	for nome: String in da:
		var p: Ponte = Portaerei.di(b, StringName(nome))
		if p != null and a_galla(p) and (r == null or Compiti.piano(p.punto(0.0, 0.0), qui) < Compiti.piano(r.punto(0.0, 0.0), qui)):
			r = p
	return r


# ---- in volo ----

func _segui(b: Battaglia, v: Volo, t: float) -> void:
	var g: GruppoMissione = b.gruppi[v.id]
	var s: GruppoMissione = b.gruppi.get(_scorta(v.id))
	match v.stato:
		&"decolla":
			for x: GruppoMissione in [g, s]:
				if x != null and x.partenza == GruppoMissione.Partenza.SUL_PONTE and t - x.staccato > INSIEME_S and not x.membri.any(func(a: Aereo) -> bool: return a.modello is Rullaggio):
					x.partenza = GruppoMissione.Partenza.FATTA      # l'ultimo è in aria: si va, e in formazione ci si mette per strada
					x.sq.ha_meta = false
					x.sq.vel_crociera = x.velocita
					for a: Aereo in x.sq.membri:                    # chi si è staccato in questo passo ha ancora il comando del carrello giù
						if a.comandi.carrello:
							a.comandi.azzera()
			if g.vivi() == 0 or g.partenza != GruppoMissione.Partenza.SUL_PONTE:
				v.stato = &"in_volo"
		&"in_volo":
			_bersaglio_perso(b, v, g)
			if _voce(v.parte, v.id).has("dura_s"):
				_tempo_di_tornare(b, v, g, t)
			elif g.compito["tipo"] == "atterra":
				_scorta_in_quota(b, v, g, s)
			if arrivato(b, v.id):
				v.stato = &"finita"
				v.tornano = g.vivi()
			elif t - v.partita_a > TROPPO_S and not g.via:
				b.ordina(v.id, {"tipo": "rientra", "verso": casa(v)})
			if g.attivi() == 0 and not _in_arrivo(b, v.id):
				v.stato = &"finita"
				v.tornano = g.vivi()
		&"finita":
			if s != null and s.in_volo and not s.via and s.vivi() > 0 and s.partenza != GruppoMissione.Partenza.SUL_PONTE:
				b.ordina(s.nome, {"tipo": "rientra", "verso": casa(v)})
			if g.compito["tipo"] == "atterra":
				Riserve.congeda(b, v.id)             # resta parcheggiato finché qualcuno lo guarda; poi la pista serve al prossimo
			if Riserve.pronto(b, v.id) and (s == null or Riserve.pronto(b, s.nome)):
				voli.erase(v)


## una bomba in caduta, o un siluro che non ha ancora passato la nave a cui era diretto. Quello che l'ha mancata corre altri quattro minuti (il Mk 13 fa
## 5 km a 33 nodi): chi l'ha lanciato ha finito lo stesso, e il suo obiettivo e il suo posto fra le ondate non lo aspettano
static func _in_arrivo(b: Battaglia, id: StringName) -> bool:
	for o: Ordigno in b.ordigni:
		if o.gruppo != id:
			continue
		var n: Nave = o.mirato as Nave
		if not o.in_acqua or (n != null and not n.affonda and (n.pos - o.pos).dot(o.vel.normalized()) > -n.lunga()):
			return true
	return false


## chi scorta un trasporto non gli va dietro fino a terra, dove resterebbe senza velocità: mentre scende gli gira sopra, alla sua quota
static func _scorta_in_quota(b: Battaglia, v: Volo, g: GruppoMissione, s: GruppoMissione) -> void:
	if s == null or s.via or s.vivi() == 0 or s.compito["tipo"] != "scorta" or g.vivi() == 0 or not b.primo_di(v.id).intento.si_posa:
		return
	b.ordina(s.nome, {"tipo": "pattuglia", "centro": String(v.id), "raggio_m": GIRA_SOPRA, "ingaggia_m": s.compito["ingaggia_m"]})


## un trasporto con le ruote sulla pista dell'isola, fermo
static func arrivato(b: Battaglia, id: StringName) -> bool:
	var a: Aereo = b.primo_di(id)
	if a == null or b.gruppi[id].compito["tipo"] != "atterra":
		return false
	var r: Rullaggio = a.modello as Rullaggio
	return r != null and r.ponte.nave == null and Rullaggio.velocita_a_terra(a) < FERMO


## la nave che cercavano è affondata: si va su un'altra della lista, se no a casa. Un edificio in rovina un posto ce l'ha ancora
func _bersaglio_perso(b: Battaglia, v: Volo, g: GruppoMissione) -> void:
	if g.via or not v.bersagli.any(func(x: String) -> bool: return b.per_nave.has(StringName(x)) and not b.in_piedi(StringName(x))):
		return
	v.bersagli = _contro(b, _voce(v.parte, v.id))
	if v.bersagli.is_empty():
		v.bersagli = [casa(v)]
		b.ordina(v.id, {"tipo": "rientra", "verso": casa(v)})
	else:
		g.compito = g.compito.merged({"bersagli": v.bersagli.duplicate()}, true)


## chi mitraglia e chi guarda non finisce mai da solo: dopo il suo tempo sul posto, o quando non resta niente in piedi, torna
func _tempo_di_tornare(b: Battaglia, v: Volo, g: GruppoMissione, t: float) -> void:
	var a: Aereo = b.primo_di(v.id)
	if a == null or g.via:
		return
	if v.arrivata_a < 0.0:
		if Compiti.piano(a.pos, b.luogo(StringName(v.bersagli[0]))) < ARRIVATI:
			v.arrivata_a = t
	elif t - v.arrivata_a > float(_voce(v.parte, v.id)["dura_s"]):
		b.ordina(v.id, {"tipo": "rientra", "verso": casa(v)})


# ---- le ronde ----

func _ronda(b: Battaglia, i: Infinita, r: Dictionary, t: float) -> void:
	var id: String = r["id"]
	var nome: StringName = StringName(id)
	var g: GruppoMissione = b.gruppi[nome]
	var centro: Vector3 = b.luogo(StringName(r["dove"]))
	var lontano: float = Compiti.piano(b.giocatore.pos, centro)
	if not Riserve.pronto(b, nome):
		_manca_da.erase(id)
		if lontano > RONDA_VIA and g.attivi() > 0:
			b.ordina(nome, {"tipo": "rientra", "verso": r["dove"]})
			_era_lontano[id] = true
		return
	if lontano > RONDA_DA:
		_era_lontano[id] = true
		return
	var ponte: Ponte = ponte_vicino(b, r["da"], centro)
	if ponte == null:
		return
	var nostro: bool = g.squadra == b.giocatore.squadra
	var n: int = mini(i.quanti(r["quanti"], nostro), posti(b, i) - _in_ritardo(b, t))
	if n <= 0:
		return
	if _era_lontano[id]:
		var p: Vector3 = Riserve.posto(b, centro, float(r["raggio_m"]) * 0.8, i.caso.tra(0.0, 360.0), 180.0, 0.0, i.caso)
		if is_inf(p.x):
			return
		Riserve.rifai(b, nome, {"quanti": n, "esperienza": i.esperienza(nostro)})
		Riserve.metti(b, nome, p, (centro - p).cross(Vector3.UP).normalized())
		_era_lontano[id] = false
		return
	if not _manca_da.has(id):
		_manca_da[id] = t
	var pausa: Array = r["pausa_s"]
	if t - _manca_da[id] < lerpf(pausa[0], pausa[1], fposmod(_manca_da[id] * 0.37, 1.0)):
		return
	var da: StringName = ponte_libero(b, r["da"], true)
	if da == &"":
		return
	Riserve.rifai(b, nome, {"quanti": n, "esperienza": i.esperienza(nostro)})
	_in_fila(b, nome, da, 0, centro.y, false)


## le navi con qualcuno sul ponte, fermo o di corsa: il ponte sotto le ruote deve muoversi a ogni passo
static func ponti_occupati(b: Battaglia) -> Dictionary:
	var t: Dictionary = {}
	for a: Aereo in b.aerei:
		var r: Rullaggio = a.modello as Rullaggio
		if r != null and r.ponte.nave != null:
			t[r.ponte.nave] = true
	return t


## c'è qualcuno che sta correndo su quel ponte: la nave va dritta (Flotta)
static func decolla_da(b: Battaglia, ponte: StringName) -> bool:
	for a: Aereo in b.aerei:
		var r: Rullaggio = a.modello as Rullaggio
		if r != null and a.vivo and r.ponte.nome == ponte:
			var g: GruppoMissione = b.gruppi.get(b.gruppo_di(a.id))
			if g != null and not g.fermi:
				return true
	return false


# ---- le traversate: i grandi bombardieri ----

## fa parte di una grande formazione di passaggio: non si conta nel tetto degli aerei, così i caccia restano quelli di sempre
func di_passaggio(b: Battaglia, a: Aereo) -> bool:
	return _di_passaggio.has(b.gruppo_di(a.id))


## ogni tanto una grande formazione compare a un bordo della zona, l'attraversa tutta, passando dalle parti di chi gioca, e sparisce al bordo
## opposto. Non bombarda e non si ferma: i suoi mitraglieri sparano a chi le si avvicina
func _attraversano(b: Battaglia, i: Infinita, t: float) -> void:
	var d: Dictionary = dati.get("traversate", {})
	if d.is_empty() or t < _traversata_a:
		return
	var giro: Array = d["giro"]
	var x: Dictionary = giro[_traversata % giro.size()]
	var id: StringName = StringName(x["id"])
	if not Riserve.pronto(b, id):               # di quella di prima resta in giro un ferito
		return
	var rotte: Array = x["rotte"]
	var dir: Vector3 = Campagna.verso(rotte[_traversata / giro.size() % rotte.size()])
	var via: PackedVector3Array = traversata(b._centro, b._raggio, b.giocatore.pos, dir, x.get("lato_m", 0.0))
	var qui: Vector3 = via[0]
	if t <= Riserve.APRE_S:                     # all'inizio la battaglia è già cominciata: la prima è quasi arrivata
		qui = via[1] - dir * minf(float(d["prima_a_m"]), via[1].distance_to(via[0]))
	elif not Riserve.fuori_vista(b, qui, Riserve.LONTANO_ARIA + 2.0 * Riserve.LARGO):
		return
	qui.y = x["quota_m"]
	var quanti: int = x["quanti"]
	Riserve.rifai(b, id, {"quanti": mini(quanti, int(d["se_fatica"])) if b.fatica else quanti, "esperienza": i.esperienza(b.gruppi[id].squadra == b.giocatore.squadra),
		"compito": {"tipo": "rotta", "punti": [[via[2].x, x["quota_m"], via[2].z]], "poi": "esci", "passo_suo": true}})
	for a: Aereo in b.gruppi[id].membri:        # si copre tutta la formazione: spara anche chi sta dall'altra parte
		for torretta: Armi.Torretta in (a.danni as Danni).armamento.torrette:
			torretta.portata = maxf(torretta.portata, d["mitraglieri_m"])
	Riserve.metti(b, id, qui, dir)
	_traversata += 1
	_traversata_a = t + float(d["ogni_s"])


## la strada: dove si entra, dove si passa più vicino a chi gioca, dove si esce
static func traversata(centro: Vector3, raggio: float, chi: Vector3, dir: Vector3, lato: float) -> PackedVector3Array:
	var passa: Vector3 = centro.lerp(chi, VERSO_CHI_GIOCA) + dir.cross(Vector3.UP) * lato - centro
	passa.y = 0.0
	var lungo: float = passa.dot(dir)
	var mezza: float = sqrt(maxf(raggio * raggio * BORDO * BORDO - (passa - dir * lungo).length_squared(), 0.0))
	var piano: Vector3 = Vector3(centro.x, 0.0, centro.z) + passa
	return [piano - dir * (lungo + mezza), piano, piano + dir * (mezza - lungo)]
