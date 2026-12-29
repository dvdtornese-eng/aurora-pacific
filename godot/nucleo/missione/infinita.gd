class_name Infinita
extends RefCounted
## La regia di una battaglia che non finisce (chiave `infinita` della missione, docs/godot/g1/modi/BATTAGLIA-APERTA.md). Non comanda chi
## combatte: gli aerei, le navi e i cannoni decidono da soli. Qui si decide che cosa chiedere a chi gioca, e chi torna.
##  - ondate e ronde: chi parte dai ponti e dalle piste, e quando (Ondate); le navi le comanda Flotta, i carri Schiera;
##  - strati: il compagno di chi gioca; caduto, dopo una pausa ne arriva un altro;
##  - bersagli a terra: distrutti, tornano dove nessuno guarda;
##  - episodi: ogni pista (nella battaglia aperta sono i fronti: portaerei, scorta, difesa, terra) ne tiene aperto uno per volta, scelto fra ciò
##    che sta succedendo davvero lì vicino: non fa comparire nessuno. Il suo obiettivo si apre con lo stesso nome fra gli obiettivi della
##    missione, e così segni, radio e guida lo mostrano. Con `facoltativi` chi gioca ne fa quanti ne vuole: quello a cui non ha badato si
##    chiude in silenzio, e se ne va lontano il fronte gli propone qualcosa di più vicino;
##  - navi con `presa`: all'inizio bruciano già, la battaglia era cominciata prima;
##  - nessun momento vuoto: se chi gioca non ha nessuno con cui battersi per qualche secondo, dalle portaerei nemiche qualcuno gli viene incontro;
##  - equilibrio: chi sta perdendo riceve di più. I punti si contano qui.
## Lo stato sta tutto nei campi con un tipo: un ritratto della partita (Copia) riparte identico. `dati` viene dalla missione e non si tocca.

const OGNI: int = 6                    ## passi fra uno sguardo e l'altro
const TERRA_OGNI: int = 30
const ARIA_MAX: int = 17               ## aerei in volo tutti insieme, chi gioca compreso, se la missione non dice `tetto_aerei`
const ADDOSSO: float = 1200.0          ## m: sempre almeno un nemico così vicino (Davide, 29/12: «molto più ravvicinati»). Più in là è un puntino
const ARRIVA_S: float = 10.0           ## s: chi ci arriva entro tanto conta come se ci fosse già
const VUOTO_S: float = 0.5             ## s senza nessuno prima che qualcuno venga a cercare chi gioca
const RINCALZO_S: float = 6.0          ## s con un nemico solo: i prossimi partono già, così arrivano prima che finisca
const INTANTO_S: float = 9.0           ## s dati a chi è appena partito per arrivare
const SUBITO_S: float = 3.0            ## s, se nel frattempo non c'è più nessuno: chi è partito sta andando dalla parte sbagliata
const DAVANTI_M: float = 3400.0        ## m: chi viene incontro parte da qui, dove è ancora due punti; a 230 m/s in due è addosso in nove secondi (da 3700, con chi gioca lento, si restava soli 6,5 s)
const FIANCO_M: float = 1900.0          ## m: se non c'è nessuno si entra da qui, appena fuori dallo schermo e davanti alle ali: tagliando la strada ci vogliono cinque secondi
const FIANCO: float = 84.0             ## gradi dalla prua di chi gioca
const DUELLO_S: float = 60.0           ## s: chi si sta battendo con chi gioca non se ne va prima
const FRA_CACCIA: float = 40.0           ## s fra un «Caccia in arrivo!» e l'altro
const POSTI_CACCIA: int = 3            ## aerei tenuti da parte per chi viene a cercare chi gioca
const FRA_RADIO: float = 5.0           ## s
const RESPIRO: Vector2 = Vector2(4.0, 8.0)      ## s fra un episodio e il prossimo della stessa pista
const EPISODI_A_GRADO: int = 3         ## quanti episodi finiti per salire di un grado
const GRADO_MAX: int = 8
const MOLT_S: float = 22.0             ## s senza un colpo riuscito prima che il moltiplicatore scenda
const MOLT_MAX: int = 5
const PUNTI: Dictionary[String, int] = {"caccia": 100, "altri": 150, "nave": 800, "portaerei": 2500, "terra": 250, "mezzo": 120, "perso": -300}
const ESPERTI: Array[String] = ["novellino", "novellino", "normale", "normale", "veterano", "veterano", "asso", "asso", "asso"]
const ULTIMI: int = 2                  ## episodi che non si ripescano subito
const CI_PROVA_M: float = 3500.0       ## m: più vicino di così chi gioca se ne sta occupando
const CI_PROVAVA_S: float = 30.0
const TROPPO_IN_LA: float = 6000.0     ## m: un obiettivo facoltativo così lontano, a cui non si bada da un po', cede il posto a uno più vicino
const NON_CI_BADA_S: float = 40.0
const FUOCHI: Array[float] = [-0.3, 0.05, 0.32]   ## dove brucia chi è già stato preso: parti della lunghezza, da prua a poppa
const GRANDE: int = 6              ## bombe che ci vogliono: da qui in su una nave mezza distrutta fa la colonna di fumo
const FINE_MAX: int = 6
const LONTANO_EPISODIO: float = 14000.0   ## m: più in là non si chiede di andare
const VEL_GIOCATORE: float = 150.0        ## m/s: per dire se si arriva in tempo
const SUL_POSTO: float = 1500.0           ## m
const IN_TEMPO: float = 0.5               ## parte del tempo di uno sbarco che si può passare in viaggio: il resto serve a fermarlo
const FRA_TROPPO: float = 150.0           ## s: un'ondata così lontana si dirà più avanti

var dati: Dictionary = {}
var caso: Caso = Caso.new(1)
var punti: int = 0
var molt: int = 1
var grado: int = 1
var fatti: int = 0                              ## episodi vinti
var persi: int = 0
var vantaggio: int = 0                          ## + = chi gioca sta vincendo: decide chi riceve di più
var aperti: Dictionary[String, String] = {}     ## pista → episodio in corso
var prossimo: Dictionary[String, float] = {}    ## pista → quando si pesca
var libero_da: Dictionary[String, float] = {}   ## gruppo o bersaglio → da quando non c'è più
var giro: Dictionary[String, int] = {}          ## episodio → quante volte è già uscito
var ultimi: Array[String] = []
var provato: Dictionary[String, float] = {}     ## pista → l'ultima volta che chi gioca era lì, o quando si è aperto
var c_era: Dictionary[String, float] = {}       ## episodio → l'ultima volta che chi gioca era davvero lì
var cominciata: bool = false
var ondate: Ondate = Ondate.new()
var fine: Array[String] = []                    ## le ultime cose riuscite, per lo schermo: «chiave|punti|secondi»

var _colpo: float = -INF                        ## s: l'ultimo punto fatto
var _visto: float = -VUOTO_S                    ## s: l'ultima volta che c'era un nemico addosso. Appena aperti gli occhi ce n'è già
var _in_tanti: float = 0.0                      ## s: l'ultima volta che ce n'erano almeno due
var duello_da: Dictionary[String, float] = {}   ## gruppo di cacciatori → s: da quando si batte con chi gioca
var _mandati: float = -INF                      ## s: l'ultima volta che qualcuno è partito a cercarlo
var _caccia_al: float = -INF                    ## s: l'ultimo «Caccia in arrivo!»
var _vuoto_da: float = 0.0                      ## s: da quando non ha più niente da sganciare
var _radio_al: float = -INF
var _frasi: Dictionary[String, int] = {}


func prepara(d: Dictionary, seme: int) -> void:
	dati = d
	caso = Caso.new((seme * 7919 + 101) & Numeri.M32)
	for p: String in dati["piste"]:
		prossimo[p] = float((dati["piste"] as Dictionary)[p])
	ondate.prepara(dati)


func passo(b: Battaglia) -> void:
	for e: Evento in b.eventi:
		_conta(e, b)
		ondate.conta(e, b)
	if b.passo_n % OGNI != 0 or not b.giocatore.vivo or b.storia.esito != &"":
		return
	var t: float = b.secondi()
	if not cominciata:
		cominciata = true
		_gia_prese(b)
	_fumi(b)
	if molt > 1 and t - _colpo > MOLT_S:
		molt -= 1
		_colpo = t
	Riserve.libera(b.congedati, b.congedati_al, b.passo_n - int(Riserve.RICORDA_S / Partita.DT))
	ondate.passo(b, self, t)
	_episodi(b, t)
	_nessun_vuoto(b, t)
	_strati(b, t)
	_riarma(b, t)
	if b.passo_n % TERRA_OGNI == 0:
		_terra(b, t)


## chi gioca ha detto basta: la battaglia finisce qui e i punti sono suoi
func smetti(b: Battaglia) -> void:
	if b.storia.esito == &"":
		b.smessa = true
		b.storia.esito = &"vittoria"
		b.storia._fine = 0.0


func resoconto() -> Dictionary:
	return {"punti": punti, "grado": grado, "episodi": fatti, "persi": persi}


## i punti fatti negli ultimi `s` secondi: lo schermo li mostra accanto al totale
func appena_fatti(ora: float, s: float) -> int:
	var n: int = 0
	for f: String in fine:
		if ora - f.get_slice("|", 2).to_float() < s:
			n += f.get_slice("|", 1).to_int()
	return n


## la battaglia era già cominciata: certe navi hanno già preso le loro bombe e bruciano
func _gia_prese(b: Battaglia) -> void:
	for d: Dictionary in b._dati["navi"]:
		if not d.has("presa"):
			continue
		var n: Nave = b.per_nave[StringName(d["id"])]
		n.bombe = d["presa"]
		n.integrita = 1.0 - float(n.bombe) / n.resiste
		for k: float in FUOCHI:
			var e: Evento = b.evento(Evento.Tipo.INCENDIO, n.pos + n.assetto * Vector3(0.0, n.ponte(), n.lunga() * k), n.id)
			e.nome = &"ponte"
			e.forza = 1.0


# una nave grande ridotta male fa una colonna nera che si vede da lontano: così si sa dov'è la battaglia. Riparata, smette (Nave.riparata)
func _fumi(b: Battaglia) -> void:
	for chi: StringName in b.per_nave:
		var n: Nave = b.per_nave[chi]
		if n.resiste >= GRANDE and n.bombe * 2 >= n.resiste:
			n.fumo_alto = true


# ---- chi c'è sempre ----

func _strati(b: Battaglia, t: float) -> void:
	for s: Dictionary in dati["strati"]:
		var nome: String = s["gruppo"]
		if not _finito(b, nome):
			continue
		if not libero_da.has(nome):
			libero_da[nome] = t
			continue
		var pausa: Array = s["pausa_s"]
		if t - libero_da[nome] >= lerpf(pausa[0], pausa[1], _tiro(nome)) and t >= float(s.get("dal_s", 0.0)):
			_manda(b, s)


## un numero da 0 a 1 fermo finché quel gruppo non torna: la pausa non si ritira a ogni sguardo
func _tiro(nome: String) -> float:
	return fposmod(libero_da[nome] * 0.37 + nome.length() * 0.21, 1.0)


## non ha più niente da fare e non ne resta traccia. Chi se ne sta andando esce appena nessuno lo guarda
func _finito(b: Battaglia, nome: String) -> bool:
	var g: GruppoMissione = b.gruppi[StringName(nome)]
	if g.in_volo and g.attivi() == 0:
		Riserve.congeda(b, g.nome)
	return Riserve.pronto(b, g.nome)


## in volo adesso: chi è ancora in fila sul ponte non conta
func in_aria(b: Battaglia) -> int:
	var n: int = 0
	for a: Aereo in b.aerei:
		n += int(a.vivo and not a.modello is Rullaggio)
	return n


func tetto() -> int:
	return dati.get("tetto_aerei", ARIA_MAX)


func esperienza(nostro: bool) -> String:
	return "veterano" if nostro else ESPERTI[clampi(grado - 1, 0, ESPERTI.size() - 1)]


## quanti ne partono: [di partenza, in più a ogni grado, al massimo]. Chi sta perdendo ne ha uno in più, chi sta vincendo uno in meno
func quanti(v: Array, nostro: bool) -> int:
	var n: int = int(float(v[0]) + float(v[1]) * (grado - 1))
	if v[2] > 1:
		n += clampi(-vantaggio if nostro else vantaggio, -1, 1)
	return clampi(n, mini(1, int(v[0])), int(v[2]))


## un gruppo in volo, nuovo: `v` = { gruppo, quanti, m, su, da (i ponti e le piste da cui viene), largo }. Viene verso chi gioca dalla parte del
## ponte più vicino fra i suoi, e il tratto che nessuno vede è già fatto. Falso se adesso non c'è posto, se non ha più un ponte, o se
## comparirebbe davanti agli occhi
func _manda(b: Battaglia, v: Dictionary) -> bool:
	var nome: StringName = StringName(v["gruppo"])
	var nostro: bool = b.gruppi[nome].squadra == b.giocatore.squadra
	# il posto tenuto da parte vale per chi viene a cercare chi gioca e per il suo compagno: gli altri aspettano che si liberi
	var suo: bool = b.gruppi[nome].gregario or (dati["cacciatori"]["gruppi"] as Array).has(v["gruppo"])
	var n: int = mini(quanti(v["quanti"], nostro), ondate.posti(b, self) + (POSTI_CACCIA if suo else -POSTI_CACCIA))
	var ponte: Ponte = Ondate.ponte_vicino(b, v["da"], b.giocatore.pos)
	if n <= 0 or ponte == null:
		return false
	var centro: Vector3 = b.giocatore.pos
	centro.y = minf(centro.y, dati.get("quota_massima_m", INF))
	var da: Vector3 = ponte.punto(0.0, 0.0) - centro
	var m: float = v["m"]
	var largo: float = v.get("largo", 50.0)
	var lato: float = 0.0
	if v.get("incontro", "") != "":                   # da dietro chi vola dritto non si raggiunge: gli si va incontro
		da = b.giocatore.avanti()
		m = DAVANTI_M
		largo = 35.0
		if v["incontro"] == "fianco":
			lato = FIANCO if caso.tra(-1.0, 1.0) > 0.0 else -FIANCO
			m = FIANCO_M
			largo = 5.0
	var p: Vector3 = Riserve.posto(b, centro, m, rad_to_deg(Numeri.arcotan2(da.x, -da.z)) + lato, largo, v["su"], caso)
	if is_inf(p.x):
		return false
	Riserve.rifai(b, nome, {"quanti": n, "esperienza": esperienza(nostro)})
	var verso: Vector3 = centro - p + (b.giocatore.vel * p.distance_to(centro) / 250.0 if v.get("incontro", "") != "" else Vector3.ZERO)      # dove sarà, non dov'è
	verso.y = 0.0
	Riserve.metti(b, nome, p, verso.normalized())
	libero_da.erase(String(nome))
	return true


# ---- nessun momento vuoto ----

func _nessun_vuoto(b: Battaglia, t: float) -> void:
	var c: Dictionary = dati["cacciatori"]
	var vicini: int = _con_cui_battersi(b)
	if vicini > 0:
		_visto = t
	if vicini > 1:
		_in_tanti = t
	for x: String in c["gruppi"]:
		if not duello_da.has(x) and _piu_vicino_di(b, b.gruppi[StringName(x)]) < ADDOSSO:
			duello_da[x] = t
	if (t - _visto < VUOTO_S and t - _in_tanti < RINCALZO_S) or t - _mandati < (INTANTO_S if vicini > 0 else SUBITO_S):
		return
	for x: String in c["gruppi"]:
		var nome: StringName = StringName(x)
		if b.gruppi[nome].in_volo and t - duello_da.get(x, -INF) > DUELLO_S:      # ci sono ma si sono persi per strada: si richiamano da un'altra parte
			Riserve.congeda(b, nome)
		if not Riserve.pronto(b, nome):
			continue
		var come: Dictionary = c.merged({"gruppo": x, "incontro": "fronte"})
		if t <= 1.0:                               # il volo si apre adesso: davanti c'è già chi affrontare, senza dieci secondi di mare
			come.merge(c.get("subito", {}).merged({"incontro": ""}), true)
		if (vicini == 0 and t > 1.0 and _manda(b, come.merged({"incontro": "fianco"}, true))) or _manda(b, come) or _manda(b, come.merged({"incontro": ""}, true)):
			duello_da.erase(x)
			_mandati = t
			if t > 1.0 and t - _caccia_al > FRA_CACCIA:      # detto ogni volta sembra un disco
				_caccia_al = t
				parla(b, c.get("radio", []), t)
			return


## quanti nemici in volo ha addosso, o ce li avrà fra pochi secondi. Un caccia a due chilometri che gli va dietro senza raggiungerlo, o uno che
## scappa, è come se non ci fosse: in scorta passavano novanta secondi così (28/12)
func _con_cui_battersi(b: Battaglia) -> int:
	var io: Aereo = b.giocatore
	var n: int = 0
	for a: Aereo in b.aerei:
		if not a.vivo or a.squadra == io.squadra or a.modello is Rullaggio:
			continue
		var d: Vector3 = a.pos - io.pos
		var l: float = d.length()
		n += int(l < ADDOSSO or (l < DAVANTI_M * 1.2 and l + d.dot(a.vel - io.vel) / maxf(l, 1.0) * ARRIVA_S < ADDOSSO))
	return n


static func _piu_vicino_di(b: Battaglia, g: GruppoMissione) -> float:
	var r: float = INF
	for a: Aereo in g.membri:
		if g.in_volo and a.vivo:
			r = minf(r, a.pos.distance_to(b.giocatore.pos))
	return r


## finite le bombe, dopo un po' ne ha altre appese: in una battaglia senza fine non si torna alla base
func _riarma(b: Battaglia, t: float) -> void:
	var carico: String = (b._dati["giocatore"] as Dictionary).get("carico", "")
	if carico == "" or b.giocatore.carico_rimasto > 0:
		_vuoto_da = t
	elif t - _vuoto_da >= float(dati["ricarica_s"]):
		b.carica(b.giocatore, StringName(carico))
		parla(b, dati.get("riarmato", []), t)


# ---- gli episodi ----

func _episodi(b: Battaglia, t: float) -> void:
	for pista: String in dati["piste"]:
		if not aperti.has(pista):
			if t >= prossimo[pista]:
				_pesca(b, pista, t)
			continue
		var e: Dictionary = episodio(aperti[pista])
		var stato: StringName = b.storia.stati.get(e["id"], &"")
		if _lontano(b, e) < CI_PROVA_M:
			provato[pista] = t
			c_era[e["id"]] = t
		if stato != &"riuscito" and stato != &"fallito":
			if _facoltativi() and t - provato[pista] > NON_CI_BADA_S:
				_piu_vicino(b, pista, e, t)
			continue
		aperti.erase(pista)
		prossimo[pista] = t + caso.tra(RESPIRO.x, RESPIRO.y)
		if stato == &"riuscito":
			vantaggio = mini(vantaggio + 1, 3)
			for chi: String in e.get("ripara", []):
				if b.in_piedi(StringName(chi)):
					b.ripara(StringName(chi))
			if not tuo(e["id"], t):
				continue
			fatti += 1
			grado = mini(1 + fatti / EPISODI_A_GRADO, GRADO_MAX)
			_punti(e["id"], int(e["punti"]), t, false)
			parla(b, e.get("bene", []), t)
		elif tuo(e["id"], t):                          # di ciò a cui non ha badato la radio tace: non è andata male a lui
			persi += 1
			vantaggio = maxi(vantaggio - 1, -3)
			parla(b, e.get("male", []), t)


## vero se quell'obiettivo riguarda chi gioca. Uno facoltativo che gli altri hanno compiuto senza di lui non dà «Fatto!», punti né stelle, e se è fallito
## lontano da lui nessuno glielo rinfaccia
func tuo(id: String, t: float) -> bool:
	return not _facoltativi() or t - float(c_era.get(id, -INF)) < CI_PROVAVA_S


func _facoltativi() -> bool:
	return dati.get("facoltativi", false)


## quello aperto è lontano e nessuno ci bada: se sullo stesso fronte c'è di meglio lì attorno si passa a quello, senza dirlo
func _piu_vicino(b: Battaglia, pista: String, e: Dictionary, t: float) -> void:
	var lontano: float = _lontano(b, e)
	provato[pista] = t                             # la prossima occhiata fra un altro po'
	if lontano < TROPPO_IN_LA:
		return
	for x: Dictionary in _buoni(b, pista, t, false):
		if x["id"] != e["id"] and not x.has("gruppo") and _lontano(b, x) < lontano * 0.5:
			b.storia.stati.erase(e["id"])
			b.storia.scattati.erase(e["id"])
			aperti.erase(pista)
			_apri(b, x, t)
			return


func episodio(id: String) -> Dictionary:
	for e: Dictionary in dati["episodi"]:
		if e["id"] == id:
			return e
	return {}


## fra ciò che sta succedendo si sceglie più facilmente quello vicino: chi gioca si trova sempre qualcosa da fare lì attorno
func _pesca(b: Battaglia, pista: String, t: float) -> void:
	var somma: float = 0.0
	var buoni: Array[Dictionary] = _buoni(b, pista, t, true)
	var pesi: PackedFloat64Array = []
	for e: Dictionary in buoni:
		if e.get("subito", false) and not giro.has(e["id"]):      # il primo che si chiede, appena aperti gli occhi
			_apri(b, e, t)
			return
		pesi.append(float(e["peso"]) / (1.0 + _lontano(b, e) / 3000.0) / (1.0 + _fra(b, e) / 40.0))      # e prima ciò che succede prima
		somma += pesi[-1]
	if buoni.is_empty():
		prossimo[pista] = t + 2.0
		if not ultimi.is_empty():                  # meglio ripetersi che non chiedere niente
			ultimi.remove_at(0)
		return
	var tiro: float = caso.numero() * somma
	for k: int in buoni.size():
		tiro -= pesi[k]
		if tiro <= 0.0 or k == buoni.size() - 1:
			_apri(b, buoni[k], t)
			return


## gli episodi di quella pista che si possono aprire adesso; `nuovi`: non quelli appena fatti
func _buoni(b: Battaglia, pista: String, t: float, nuovi: bool) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for e: Dictionary in dati["episodi"]:
		if e["pista"] == pista and grado >= int(e.get("dal_grado", 1)) and t >= float(e.get("dal_s", 0.0)) and not (nuovi and ultimi.has(e["id"])) \
				and _si_puo(b, e) and _lontano(b, e) <= LONTANO_EPISODIO and _fra(b, e) <= FRA_TROPPO:
			r.append(e)
	return r


## m fra chi gioca e il posto di cui parla l'episodio
func _lontano(b: Battaglia, e: Dictionary) -> float:
	if not e.has("dove"):
		return 0.0
	var dove: String = e["dove"]
	if e.get("dove_va", false) and ondate.in_corso(StringName(e["ondata"])):       # affondata la prima, l'ondata va su un'altra
		dove = ondate.ultimo[StringName(e["ondata"])].bersagli[0]
	var p: Vector3 = b.luogo(StringName(dove))
	return Compiti.piano(p, b.giocatore.pos) if not is_inf(p.x) else INF


## fra quanti secondi l'ondata di cui parla è sul posto; 0 se non parla di un'ondata
func _fra(b: Battaglia, e: Dictionary) -> float:
	return (ondate.manca(b, StringName(e["ondata"])) - SUL_POSTO) / b.gruppi[StringName(e["ondata"])].velocita if e.has("ondata") else 0.0


## le navi, i bersagli, le squadre e l'ondata di cui parla ci sono, e si fa in tempo ad arrivarci
func _si_puo(b: Battaglia, e: Dictionary) -> bool:
	if e.get("carico", false) and (b._dati["giocatore"] as Dictionary).get("carico", "") == "":
		return false
	if e.has("ondata"):
		var chi: StringName = StringName(e["ondata"])
		var manca: float = ondate.manca(b, chi)
		if is_inf(manca) or b.gruppi[chi].attivi() < int(e.get("almeno_aerei", 2)):
			return false
		if _fra(b, e) < maxf(12.0, (_lontano(b, e) - SUL_POSTO) / VEL_GIOCATORE):
			return false
	if e.has("gruppo") and not (_finito(b, e["gruppo"]) and _puo_venire(b, e)):
		return false
	for chi: String in e.get("servono", []):
		if not b.in_piedi(StringName(chi)):
			return false
	if e.has("nome") and b.per_nave[StringName(e["su"][0])].insegna != (e["nome"] as String).to_upper():
		return false                               # è quello di un'altra nave, che prima o dopo prende quel posto
	if e.has("corrono") and _lontano(b, e) / VEL_GIOCATORE > float(e["entro_s"]) * IN_TEMPO:
		return false                               # i mezzi toccherebbero la spiaggia prima che lui arrivi
	var a_terra: Dictionary = e.get("agenti", {})      # le squadre di terra di cui parla: quanti almeno, e quanti al massimo
	for chi: String in a_terra:
		var n: int = b.schiera.vivi(b, StringName(chi))
		if n < int(a_terra[chi][0]) or n > int(a_terra[chi][1]):
			return false
	return not e.has("corrono") or b.schiera.sbarchi.in_corsa(b, StringName(e["corrono"][0])) >= int(e["corrono"][1])


func _puo_venire(b: Battaglia, e: Dictionary) -> bool:
	return in_aria(b) + 2 <= tetto() and Ondate.ponte_vicino(b, e["da"], b.giocatore.pos) != null


func _apri(b: Battaglia, e: Dictionary, t: float) -> void:
	var id: String = e["id"]
	if e.has("gruppo") and not _manda(b, e):          # gli assi vengono a cercare chi gioca: se adesso non possono, un'altra volta
		prossimo[e["pista"]] = t + 1.0
		return
	aperti[e["pista"]] = id
	provato[e["pista"]] = t
	giro[id] = giro.get(id, 0) + 1
	ultimi.append(id)
	if ultimi.size() > maxi(ULTIMI, (dati["piste"] as Dictionary).size()):
		ultimi.remove_at(0)
	b.storia.stati.erase(id)
	b.storia.scattati[id] = t                      # le condizioni «dopo» del suo obiettivo contano da qui
	var lo_dice: bool = not e.get("subito", false) or giro[id] > 1      # il primo lo ha già detto la radio alla partenza
	if _facoltativi():                                # di ciò che succede lontano parla la lettera sullo schermo, non la radio
		lo_dice = lo_dice and _lontano(b, e) < CI_PROVA_M * 1.5
	if lo_dice:
		parla(b, e.get("via", []), t, not _facoltativi())


# ---- cose a terra (le navi si comandano e tornano da sole: nucleo/agenti/flotta.gd) ----

func _terra(b: Battaglia, t: float) -> void:
	var r: Dictionary = dati["terra"]
	for nome: StringName in b.installazioni:
		if b.installazioni[nome].vivo or b.installazioni[nome] is Veicolo:      # carri, jeep e cannoni autonomi li fa tornare la Schiera
			continue
		if not libero_da.has(String(nome)):
			libero_da[String(nome)] = t
		elif t - libero_da[String(nome)] >= float(r["torna_s"]) and Riserve.fuori_vista(b, b.installazioni[nome].pos, Riserve.LONTANO, Riserve.RIFATTO):
			Riserve.terra(b, nome)
			libero_da.erase(String(nome))
			return                                 # uno per volta: un modello nuovo costa un attimo


# ---- punti e radio ----

func _conta(e: Evento, b: Battaglia) -> void:
	var mio: bool = e.da == b.giocatore.id
	var t: float = b.secondi()
	match e.tipo:
		Evento.Tipo.ABBATTUTO:
			var g: GruppoMissione = b.gruppi.get(b.gruppo_di(e.chi))
			if mio and g != null and g.squadra != b.giocatore.squadra:
				var vale: Dictionary = dati.get("valgono", {})
				_punti("asso" if vale.has(String(g.nome)) else ("caccia" if g.ruolo == &"caccia" else "bombardiere"),
						int(vale.get(String(g.nome), PUNTI["caccia" if g.ruolo == &"caccia" else "altri"])), t)
		Evento.Tipo.NAVE_AFFONDA:
			var n: Nave = b.mezzo(e.chi) as Nave
			if n == null:
				return
			vantaggio = clampi(vantaggio + (1 if n.squadra != b.giocatore.squadra else -1), -3, 3)
			if n.squadra == b.giocatore.squadra:
				if not b.mezzo(e.da) is Nave:              # persa in un duello fra navi: non è colpa di chi vola
					punti = maxi(0, punti + PUNTI["perso"])
				parla(b, dati.get("nave_persa", []), t, true)
			elif mio:
				_punti("nave", PUNTI["portaerei" if n.classe == &"portaerei" else "nave"], t)
		Evento.Tipo.ESPLOSIONE:
			var x: Installazione = b.mezzo(e.chi) as Installazione
			if mio and x != null and x.squadra != b.giocatore.squadra:
				var cosa: String = "mezzo" if x is Veicolo else "terra"
				_punti(cosa, PUNTI[cosa], t)


func _punti(cosa: String, quanti_punti: int, t: float, per: bool = true) -> void:
	var v: int = quanti_punti * (molt if per else 1)
	punti += v
	if per:
		molt = mini(molt + 1, MOLT_MAX)
	_colpo = t
	fine.append("%s|%d|%.1f" % [cosa, v, t])
	if fine.size() > FINE_MAX:
		fine.remove_at(0)


## una frase del compagno, a turno fra quelle date. Le urgenti passano sempre, le altre aspettano che la radio taccia
func parla(b: Battaglia, frasi: Array, t: float, urgente: bool = false) -> void:
	if frasi.is_empty() or (not urgente and t - _radio_al < FRA_RADIO):
		return
	_radio_al = t
	var k: int = _frasi.get(frasi[0], 0)
	_frasi[frasi[0]] = k + 1
	var a: Dictionary = {"tipo": "radio", "battuta": frasi[k % frasi.size()], "urgente": urgente}
	if b.vivi(&"gregario") > 0:
		a["da"] = "gregario"
	b.storia._radio(a, 0, b)
