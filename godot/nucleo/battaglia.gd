class_name Battaglia
extends Partita
## La partita vera: mette insieme volo, piloti del computer, armi, danni, bersagli a terra e la storia della missione.
## Ordine di un passo: comandi del giocatore → compiti e piloti (intenti) → navi → aerei → bombe e siluri → proiettili → chi spara →
## contraerea → danni e urti → eventi → storia della missione. Le missioni sono dati (dati/campagna/missioni/); senza missione è volo libero.

const RAGGIO_GUARDIA: float = 1200.0          ## m oltre l'area prima del bordo che non si passa
const FUORI_MAX: float = 60.0                 ## s fuori dall'area, con la radio che richiama ogni 20: poi ha abbandonato la battaglia
const AIUTO_RAZZO: Dictionary[String, float] = {"facile": 0.10, "medio": 0.07, "difficile": 0.035}  ## rad: un bersaglio così vicino al mirino il razzo lo trova
const RAZZO_VEDE: float = 3500.0       ## m: più lontano non lo si aiuta
const RAZZI_PER_BOMBA: int = 3         ## quanti a segno su una nave valgono una bomba [scelta di gioco]
const AIUTO_BOMBA: Dictionary[String, float] = {"facile": 6.0, "medio": 3.5, "difficile": 1.5}   ## m/s di correzione alla bomba lasciata nel posto quasi giusto
const CORREGGE_FRENATE: float = 4.0              ## e quella di un compagno alle bombe col paracadutino
const FILA_DI_LATO: float = 60.0                ## m dalla strada entro cui una bomba col paracadutino si lascia portare verso un bersaglio
const FILA_AVANTI: float = 26.0                 ## m lungo la strada: il bersaglio di ogni bomba è quello che ha di fianco
const DANNO_GIOCATORE: Dictionary[String, float] = {"facile": 0.13, "medio": 0.28, "difficile": 0.6}  ## quanto male gli fanno
const BOMBE_NEMICHE: Dictionary[String, float] = {"facile": 1.4, "medio": 1.0, "difficile": 0.85}   ## quanto cadono lontano dal punto, rispetto alla missione
const ENTRA_SOPRA: float = 150.0               ## m: chi entra accanto a qualcuno sta almeno così sopra il terreno
const COMPAGNI: float = 0.3                   ## i compagni aiutano, ma la missione la vince chi gioca
const REGGONO: float = 0.33                   ## fase di prova: quanto male si fa a chi, perduto lui, fa perdere la missione
const COLPI_BOTTO: float = 1.0
const NAVE_LONTANA: float = 4500.0            ## m: più in là, in una battaglia con decine di navi e di aerei, chi non si vede si muove a passi più lunghi
const GRUPPO_LONTANO: float = 3000.0   ## come gli agenti a terra: a quella distanza un aereo è un puntino
const DI_RADO_NAVE: int = 6
const DI_RADO: int = 3                        ## primo con Compiti.GUARDA e divisore dei 30 passi di chi esce: nessuno sguardo si perde
const PRIMA_DEL_SALTO: int = 36               ## passi fra l'annuncio di un salto e il salto: il tempo di fare nero (Sipario.SECONDI)
const ESPERIENZA: Dictionary[String, int] = {
	"novellino": ProfiliIA.Esperienza.NOVELLINO, "normale": ProfiliIA.Esperienza.NORMALE,
	"veterano": ProfiliIA.Esperienza.VETERANO, "asso": ProfiliIA.Esperienza.ASSO,
}

var gruppi: Dictionary[StringName, GruppoMissione] = {}
var elenco: Array[GruppoMissione] = []        ## gli stessi, nell'ordine del file
var installazioni: Dictionary[StringName, Installazione] = {}
var per_nave: Dictionary[StringName, Nave] = {}   ## le navi con il loro nome nella missione; in `navi` stanno nell'ordine del file
var ponti: Array[Ponte] = []                  ## dove si può stare con le ruote: i ponti delle portaerei, poi le piste della mappa
var batterie: Array[Batteria] = []
var sorpresa: bool = false                              ## «sorpresa_contraerea»: il nemico non sa ancora che arriviamo, si sveglia con la missione
var tacete: bool = false                                ## la missione ha dato il cessato allarme a tutti
var quota_scoppi: float = 0.0            ## m sopra terra o mare sotto cui la contraerea non scoppia (regola «quota_scoppi_m»); 0 = ovunque
var tetto_scoppi: float = 0.0            ## m sopra cui la contraerea non arriva, e con lui il fuoco a cono sopra le navi (regola «tetto_scoppi_m»); 0 = come prima
var fuoco_bordo: FuocoDiBordo = FuocoDiBordo.new()     ## il fuoco fitto di navi e terra che si vede attorno a chi gioca
var schiera: Schiera = Schiera.new()   ## gli agenti autonomi (nucleo/agenti/)
var mare_mosso: float = 1.0                   ## 1 = calmo: quanto ballano le navi
var ordigni: Array[Ordigno] = []
var storia: MotoreMissione = MotoreMissione.new()
var conto: Resoconto = Resoconto.new()
var caso: Caso = Caso.new()
var esposizione: Esposizione = Esposizione.new()   ## quanto chi gioca è stato sotto il fuoco di navi e terra
var sit: Situazione = Situazione.new()
var coordinatore: Coordinatore = Coordinatore.new()   ## gli attacchi in squadra (Insieme)
var armi: Armi = null
var sagome: Sagome = null
var difficolta: String = "medio"
var inizio_giocatore: Vector3 = Vector3.ZERO
var verso_iniziale: Vector3 = Vector3.FORWARD
var presa: Presa = Presa.new()                ## chi il giocatore ha nel cerchio del mirino (l'HUD legge presa.chi); aiuta i suoi colpi di poco
var si_scortano: Array[StringName] = []       ## i gruppi amici che, persi loro, fanno perdere la missione: chi resta indietro lo aspettano
var _condannati: Dictionary[int, bool] = {}    ## quelli che la missione fa cadere: per loro la protezione del gruppo non vale più
var _preziosi: Array[StringName] = []         ## fase di prova: i gruppi amici che, persi loro, fanno perdere la missione
var _difesi: Array[StringName] = []            ## navi, edifici e gruppi che, persi loro, fanno perdere
var _riservati: Array[StringName] = []        ## ciò che la missione nomina: gli agenti non lo scelgono
var mischia: Mischia = Mischia.new()          ## la battaglia sta attorno a chi gioca, e qualcuno gli taglia la strada
var inseguimento: Inseguimento = Inseguimento.new()   ## chi gli sta davanti tiene il suo passo e fa le figure da seguire
var strada: Strada = Strada.new()             ## i tratti vuoti di chi gioca a dito passano in fretta
var posti: Array[Vector3] = []                ## i punti scritti nella missione
var secondo: Secondo = Secondo.new()          ## carrello, flap, decollo e atterraggio di chi gioca a dito
var benzina: Benzina = Benzina.new()          ## il serbatoio di chi gioca e il rifornimento a terra
var postazioni: Postazioni = Postazioni.new()  ## le torrette e il traguardo dei grandi aerei, e chi porta l'aereo intanto
var regole: Dictionary = {}                   ## le regole di questa partita, complete (Regole): tutti leggono qui, nessuno chiede che partita è
var infinita: Infinita = null                 ## la regia delle battaglie che non finiscono; null in tutte le altre
var resistenza_nuova: bool = false                     ## quanto reggono aerei e navi dal 29/12 (tiro.json «battaglia_aperta»). Queste quattro sono in `regole`: qui per chi le legge a ogni passo
var duello_ravvicinato: bool = false                   ## i nemici ti vengono addosso e restano (29/12)
var duello_vivo: bool = false                          ## il duello molto ravvicinato (29/12)
var comandi_facili: bool = false                       ## a dito: l'atterraggio si chiede col freno, il tasto FIRE sul telefono non serve
var vicino: DuelloVicino = DuelloVicino.new()                     ## chi guida i caccia del duello vivo e fa scartare chi è sotto tiro (nucleo/ia/duello.gd)
var duello: Dictionary                                 ## i suoi numeri e la lente: dati/volo/duello.json
var limite_bot: bool = false                           ## chi non è chi gioca distrugge al massimo uno su tre (29/12)
var _giu_dai_bot: Dictionary[StringName, int] = {}        ## per gruppo, quanti ne hanno distrutti gli altri (bot_puo_finire)
var congedati: Array[Aereo] = []              ## chi è caduto e il cui posto è stato ripreso da altri (Riserve), finché qualcuno può averlo in mente
var congedati_al: Array[int] = []
var volo_fisico: AiutiVolo = null             ## con quali aiuti vola il giocatore sul modello fisico; null = volo arcade

var _dati: Dictionary = {}
var _punti: Dictionary = {}
var _ev: Eventi = Eventi.new()
var _prossimo_id: int = 1
var _per_id: Dictionary[int, Aereo] = {}
var _gruppo_di: Dictionary[int, StringName] = {}
var _centro: Vector3 = Vector3.ZERO
var _raggio: float = 0.0
var _richiamo: StringName = &""
var _richiamato: float = -100.0
var _dentro: float = 0.0                          ## s, l'ultima volta che il giocatore era nell'area
var _max_assalitori: int = 2
var _carichi: Dictionary[int, Array] = {}     ## id → bombe ancora appese
var _in_fila: Dictionary[int, Array] = {}     ## chi sta lasciando una fila di bombe frenate → [quante ancora, passo della prossima, gruppo, bersaglio, errore]
var _sgancio_prima: bool = false
var _ordini_dati: int = 0             ## quante risposte alla radio: servono ad alternare le due frasi
var _lancio: Dictionary[int, int] = {}        ## id → passo in cui si aprirà il paracadute
var _fumo_detto: Dictionary[int, int] = {}
var _salto: Dictionary = {}                   ## l'azione «salto» che sta per succedere, vuoto = nessuna
var _salto_al: int = 0                        ## in che passo
var cima_al: int = -1                         ## in che passo chi è appontato torna in cima al ponte (Portaerei.in_cima), -1 = no


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PREDELETE:
		# un pilota ricorda i nemici e i nemici ricordano lui: senza sciogliere questi nodi la memoria non si libera
		for a: Aereo in _per_id.values():
			a.pilota = null
			a.modello = null
			a.danni = null
		Riserve.libera(congedati, congedati_al, passo_n)


## ciò che leggono il debriefing e la carriera a volo finito (chiavi in Resoconto.dati)
func resoconto() -> Dictionary:
	return conto.dati(self)


## colpito a morte da poco: il paracadute si aprirà fra un attimo
func sta_per_lanciarsi(id: int) -> bool:
	return _lancio.has(id)


func istantanea() -> Partita:
	eventi.clear()
	var c: Battaglia = Copia.di(self) as Battaglia
	c.sit.aerei = c.aerei              # la copia duplica gli elenchi: i piloti devono guardare quello della loro partita
	return c


# ---- preparare ----

func prepara(dati_missione: Dictionary, seme_partita: int) -> void:
	_dati = dati_missione if dati_missione.has("giocatore") else VoloLibero.dati(dati_missione)
	regole = Regole.di(_dati)
	seme = seme_partita
	caso = Caso.new(seme_partita)
	mischia = Mischia.new(seme_partita)
	strada.spenta = not bool(_dati.get("strada", true))
	armi = Armi.new()
	sagome = Sagome.new()
	colpi = Balistica.new(armi)
	colpi.letalita = armi.letalita("arcade")
	colpi.margine = float(armi.giocatore.get("margine_m", 0.0))
	presa.quota = armi.giocatore["aiuto"]["quota"]
	presa.piega = deg_to_rad(armi.giocatore["aiuto"]["gradi"])
	difficolta = _dati.get("difficolta", "medio")
	if not DANNO_GIOCATORE.has(difficolta):
		difficolta = "medio"
	var volo: Dictionary = _dati.get("volo", {})        # {profilo: arcade | realistica | personalizzata, aiuti: {…}}
	match volo.get("profilo", "arcade"):
		"realistica": volo_fisico = AiutiVolo.realistica()
		"personalizzata": volo_fisico = AiutiVolo.personalizzata(volo.get("aiuti", {}))
	_punti = _dati.get("punti", {})
	posti.clear()
	for nome: String in _punti:
		posti.append(Campagna.punto(_punti[nome]))
	mondo.apri((_dati["ambiente"] as Dictionary)["mappa"], (_dati["ambiente"] as Dictionary).get("contorno", ""))
	_metti_ambiente(_dati["ambiente"])
	storia.prepara(_dati, mondo)
	_riservati = storia.bersagli()
	si_scortano = storia.preziosi()
	_difesi = storia.preziosi(true)
	_preziosi = storia.preziosi() if _dati.get("senza_danni", false) else ([] as Array[StringName])
	sit.mondo = mondo
	sit.aerei = aerei
	_max_assalitori = int(regole["attaccanti_sul_giocatore_max"])
	var area: Dictionary = _dati["area"]
	_metti_area(area)
	_richiamo = StringName(area.get("richiamo", ""))
	_metti_giocatore(_dati["giocatore"])
	for g: Dictionary in _dati["gruppi"]:
		_metti_gruppo(g)
	for x: Dictionary in _dati.get("navi", []):
		_metti_nave(x)
	for n: Nave in navi:                     # solo da vedere, e solo col buio (EffettiNotte)
		n.illuminata = ambiente.get("luci", false)
	Portaerei.prepara(self)
	for g: GruppoMissione in [gruppi[&"giocatore"]] + elenco:
		_sul_ponte(g)
	Gregario.assicura(self, _dati)
	for x: Dictionary in _dati.get("bersagli", []):
		_metti_installazione(x)
	for x: Dictionary in _dati.get("contraerea", []):
		_metti_batteria(x)
	esposizione.leggi(armi.esposizione)
	fuoco_bordo.prepara(seme_partita)
	fuoco_bordo.spento = not _dati.get("fuoco_di_bordo", true)
	sorpresa = _dati.get("sorpresa_contraerea", false)
	quota_scoppi = regole["quota_scoppi_m"]
	tetto_scoppi = regole["tetto_scoppi_m"]
	schiera.prepara(self, _dati["agenti"] if _dati.has("agenti") else Contorno.agenti(self, _dati))
	if _dati.has("infinita"):
		infinita = Infinita.new()
		infinita.prepara(_dati["infinita"], seme)
	resistenza_nuova = regole["resistenza_nuova"]
	duello = DatiAerei.leggi_json("res://dati/volo/duello.json")
	vicino.prepara()
	duello_vivo = regole["duello_vivo"]
	comandi_facili = regole["comandi_facili"]
	duello_ravvicinato = duello_vivo or regole["duello_ravvicinato"]
	limite_bot = regole["limite_bot"]
	inseguimento.quanti = int(regole.get("duello_suoi", Inseguimento.SUOI))
	inseguimento.chiama_m = float(regole.get("duello_chiama_m", Inseguimento.CHIAMA_M))
	if resistenza_nuova:
		colpi.letalita /= float(regole["resistenza_aerei"])   # gli aerei reggono di più (29/12), l'aiuto al tiro no
	benzina.prepara(self, _dati)          # dopo ponti, batterie e installazioni: «casa» vuol dire una pista dei nostri


func _metti_ambiente(a: Dictionary) -> void:
	ambiente = a
	var v: Array = a.get("vento", [0, 0, 0])
	mondo.vento = Campagna.punto(v)
	mondo.sole = _sole(a)
	mondo.livello = a.get("livello", 0.0)
	if v[0] != 0 or v[2] != 0:
		mondo.vento_nuvole = Vector2(v[0], v[2])
	mare_mosso = 1.0 + 1.2 * mondo.livello


func _metti_area(a: Dictionary) -> void:
	_centro = Vector3(a["centro"][0], a["tetto_m"], a["centro"][1])
	_raggio = a["raggio_m"]


## i muri invisibili del volo arcade stanno attorno all'area
func _metti_muri(m: VoloArcade) -> void:
	m.centro_x = _centro.x
	m.centro_z = _centro.z
	m.raggio_area = _raggio + RAGGIO_GUARDIA
	m.tetto = _centro.y


## verso il sole di quel giorno e di quell'ora. Arrotondato: l'astronomia usa la matematica del sistema, che può cambiare
## all'ultima cifra da un dispositivo all'altro, e la partita no
static func _sole(a: Dictionary) -> Vector3:
	if not a.has_all(["data", "fuso", "lat", "lon"]):
		return Vector3(0.5, 0.6, 0.62)
	var g: PackedStringArray = (a["data"] as String).split("-")
	var p: Vector2 = SoleVero.posizione(g[0].to_int(), g[1].to_int(), g[2].to_int(), a["ora"], a["fuso"], a["lat"], a["lon"])
	return SoleVero.direzione(p.x, p.y).snappedf(0.01).normalized() if p.x > 0.0 else Vector3.ZERO


func _nuovo_aereo(tipo_aereo: StringName, squadra_aereo: int, p: Vector3, verso: Vector3, velocita: float, di: StringName, versione: StringName) -> Aereo:
	var a: Aereo = Aereo.new()
	a.id = _prossimo_id
	_prossimo_id += 1
	a.tipo = tipo_aereo
	a.versione = versione              # prima di Danni.prepara, che sceglie le armi
	a.squadra = squadra_aereo
	a.metti(p, verso, velocita)
	a.secondi_carrello = SchedeVolo.scheda(tipo_aereo).carrello_s
	Danni.prepara(a, sagome, armi)
	_per_id[a.id] = a
	_gruppo_di[a.id] = di
	a.riservato = di in _riservati
	return a


static func _parte(nome: String) -> int:
	return Mezzo.USA if nome == "usa" else Mezzo.GIAPPONE


func _metti_giocatore(d: Dictionary) -> void:
	verso_iniziale = Campagna.verso(Campagna.rotta(_dati, &"giocatore"))
	inizio_giocatore = Campagna.partenza(_dati, &"giocatore")
	# le sole armi che hanno fatto in tempo a caricare sono una versione dell'aereo come le altre
	var cariche: String = d.get("armi_cariche", "tutte")
	var versione: String = d.get("versione", "" if cariche == "tutte" else cariche)
	giocatore = _nuovo_aereo(StringName(d["tipo"]), _parte(d["parte"]), inizio_giocatore, verso_iniziale, d.get("velocita", 60.0), &"giocatore", StringName(versione))
	giocatore.giocatore = true
	giocatore.livrea = StringName(d.get("livrea", ""))
	giocatore.scritte = d.get("scritte", {})
	giocatore.ruolo = StringName(d["ruolo"])
	giocatore.comandi.manetta = d.get("manetta", 0.7)
	var dn: Danni = giocatore.danni as Danni
	dn.sconto = DANNO_GIOCATORE[difficolta]
	dn.pilota_tenace = true
	dn.intoccabile = _dati.get("senza_danni", false)
	dn.armamento.presa = presa
	dn.cede_sotto = 0.999 if volo_fisico != null else 0.0
	var dotazione: Dictionary = d.get("dotazione", {})
	Dotazione.monta(dotazione, giocatore, armi)
	if volo_fisico != null:
		volo_fisico.molt_potenza *= Dotazione.numero(dotazione, "spinta")
		giocatore.modello = VoloFisico.new(SchedeVolo.scheda(giocatore.tipo), volo_fisico)
	elif volo_fisico == null:
		var m: VoloArcade = VoloArcade.new()
		m.muri = false
		m.motore = Dotazione.numero(dotazione, "spinta")
		_metti_muri(m)
		if regole["acrobazie"]:
			m.accendi_acrobazie(giocatore.tipo)
		giocatore.modello = m
	carica(giocatore, StringName(d.get("carico", "")))
	aerei.append(giocatore)
	var g: GruppoMissione = GruppoMissione.new()
	g.nome = &"giocatore"
	g.squadra = giocatore.squadra
	g.membri.append(giocatore)
	g.inizio = inizio_giocatore
	gruppi[&"giocatore"] = g


func _metti_gruppo(d: Dictionary) -> void:
	var g: GruppoMissione = GruppoMissione.new()
	g.nome = StringName(d["id"])
	g.squadra = _parte(d["parte"])
	g.ruolo = StringName(d["ruolo"])
	g.obbedisce = d.get("obbedisce", true)
	g.gregario = d.get("gregario", false)
	g.figure_piane = d.get("figure", "") == "piane"
	g.inizio = Campagna.punto(d["pos"]) if d.has("verso") else Campagna.partenza(_dati, g.nome)   # «verso»: un agente, che la missione non ha
	var rotta: Vector3 = d["verso"] if d.has("verso") else Campagna.verso(Campagna.rotta(_dati, g.nome))
	g.velocita = d.get("velocita", (_dati["giocatore"] as Dictionary).get("velocita", VoloLontano.vel_crociera(StringName(d["tipo"]))))
	var esperto: int = ESPERIENZA[d["esperienza"]]
	if g.squadra != giocatore.squadra and difficolta == "facile":
		esperto = maxi(esperto - 1, 0)
	elif g.squadra != giocatore.squadra and difficolta == "difficile":
		esperto = mini(esperto + 1, ProfiliIA.Esperienza.ASSO)
	g.sq = Squadriglia.new((seme * 31 + elenco.size() * 977 + 7) & Numeri.M32, float(esperto) / 3.0)
	g.sq.quota_massima = d.get("quota_massima_m", INF)
	g.sq.mondo = mondo                 # le formazioni stanno sopra i monti, non solo sopra il mare
	for i: int in int(d["quanti"]):
		var a: Aereo = _nuovo_aereo(StringName(d["tipo"]), g.squadra, g.inizio, rotta, g.velocita, g.nome, StringName(d.get("versione", "")))
		a.ruolo = g.ruolo
		a.livrea = StringName(d.get("livrea", ""))
		a.visto_come = StringName(d.get("visto_come", ""))
		a.modello = VoloLontano.new()
		var p: PilotaIA = PilotaIA.new(a, esperto, seme)
		p.casa = g.inizio
		p.inseguibile = volo_fisico == null and difficolta != "difficile" and g.squadra != giocatore.squadra
		a.pilota = p
		carica(a, StringName(d.get("carico", "")))
		if g.squadra == giocatore.squadra:
			colpi.fattori[a.id] = COMPAGNI
			if g.nome in _preziosi:
				(a.danni as Danni).sconto = REGGONO
		elif g.ruolo != &"caccia":
			colpi.duri[a.id] = float(armi.giocatore["bombardiere"])
		else:
			colpi.duri_caccia[a.id] = float(armi.giocatore["caccia"][difficolta])
		g.membri.append(a)
		g.sq.aggiungi(a)
	g.sq.vel_min = VoloLontano.scheda(StringName(d["tipo"]))[5]
	if g.velocita < g.sq.vel_min * 1.15:            # si è appena staccato da terra: poi prende la sua velocità
		g.velocita = VoloLontano.vel_crociera(StringName(d["tipo"]))
	g.sq.vel_max = VoloLontano.vel_massima(StringName(d["tipo"]))
	g.sq.vel_crociera = g.velocita
	g.sq.disponi(StringName(d["formazione"]), true)
	g.sq.schiera()
	g.assegna(d["compito"], 0)
	g.in_volo = not d.get("in_attesa", false)
	gruppi[g.nome] = g
	elenco.append(g)
	if g.in_volo:
		aerei.append_array(g.membri)


# ---- agenti: chi entra e chi esce a partita cominciata (li conduce Schiera) ----

func arruola(x: Installazione) -> void:
	x.id = _prossimo_id
	_prossimo_id += 1
	_gruppo_di[x.id] = x.nome
	installazioni[x.nome] = x
	altri.append(x)
	rinnovi += 1


func congeda(x: Veicolo) -> void:
	installazioni.erase(x.nome)
	altri.erase(x)
	if x.batteria != null:
		batterie.erase(x.batteria)
	_gruppo_di.erase(x.id)
	rinnovi += 1


func arruola_in_volo(d: Dictionary) -> void:
	_metti_gruppo(d)
	for a: Aereo in (gruppi[StringName(d["id"])] as GruppoMissione).membri:
		a.agente = true
	rinnovi += 1


## toglie dalla partita un gruppo caduto. Falso finché i suoi relitti sono ancora in aria
func sciogli(nome: StringName) -> bool:
	var g: GruppoMissione = gruppi[nome]
	for a: Aereo in g.membri:
		if aerei.has(a) or _lancio.has(a.id) or _in_fila.has(a.id):
			return false
	for a: Aereo in g.membri:
		_per_id.erase(a.id)
		_gruppo_di.erase(a.id)
		_carichi.erase(a.id)
		_fumo_detto.erase(a.id)
		colpi.fattori.erase(a.id)
		colpi.duri.erase(a.id)
		colpi.duri_caccia.erase(a.id)
	gruppi.erase(nome)
	elenco.erase(g)
	return true


## chi nella missione ha «sul_ponte» comincia lì, in fila, e non in volo
func _sul_ponte(g: GruppoMissione) -> void:
	var d: Dictionary = Campagna.gruppo(_dati, g.nome)
	if not d.has("sul_ponte") or not g.in_volo:
		return
	Portaerei.imbarca(self, g, d["sul_ponte"])
	if g.nome == &"giocatore":
		inizio_giocatore = giocatore.pos


## l'azione «salto»: lo si dice subito, così la scena si fa nera, e succede poco dopo
func salta(d: Dictionary) -> void:
	if not _salto.is_empty() or not giocatore.vivo:
		return
	_salto = d
	_salto_al = passo_n + PRIMA_DEL_SALTO
	_di_un_salto(0.0)


func _di_un_salto(forza: float) -> void:
	var e: Evento = evento(Evento.Tipo.SALTO, giocatore.pos, giocatore.id)
	e.nome = StringName(_salto["scritta"])
	e.forza = forza


## il taglio: il giocatore è in volo in un altro posto, a un'altra ora, con un altro tempo. Si porta dietro danni e carico; tutti gli altri
## restano dove sono. Non carica niente: la mappa è la stessa
func _taglia() -> void:
	var d: Dictionary = _salto
	if giocatore.vivo:
		if d.has("area"):
			_metti_area(d["area"])
		if d.has("ambiente"):
			mondo = mondo.gemello()
			sit.mondo = mondo
			var nuovo: Dictionary = (_dati["ambiente"] as Dictionary).merged(d["ambiente"], true)
			for x: String in ["rovesci", "fumi"]:     # erano dell'altro posto: di qua ci sono solo se il salto lo dice
				if not (d["ambiente"] as Dictionary).has(x):
					nuovo.erase(x)
			_metti_ambiente(nuovo)
		if giocatore.modello is Rullaggio:            # era ancora sul ponte: si ritrova in volo con il suo modello
			(giocatore.modello as Rullaggio).riprende_il_volo(giocatore)
		giocatore.a_terra = false
		giocatore.carrello = 0.0
		giocatore.metti(Campagna.punto(d["pos"]), Campagna.verso(d["rotta"]), d["velocita"])
		giocatore.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
		if giocatore.modello is VoloArcade:
			(giocatore.modello as VoloArcade).inizia(giocatore)
			_metti_muri(giocatore.modello as VoloArcade)
		elif giocatore.modello is VoloFisico:
			(giocatore.modello as VoloFisico).riparte()
		_dentro = secondi()
		_di_un_salto(1.0)
		Gregario.segui_il_salto(self)
	_salto = {}


## alla partenza e, con l'azione «carica», ogni volta che a terra o sul ponte gliene appendono un altro
func carica(a: Aereo, carico: StringName) -> void:
	if a == giocatore:
		benzina.carico = carico
	if carico == &"":
		return
	_carichi[a.id] = (Ordigno.CARICHI[carico] as Array).duplicate()
	if Ordigno.TANTE.has(carico):
		var una: StringName = _carichi[a.id][0]
		_carichi[a.id].resize(Ordigno.TANTE[carico])
		_carichi[a.id].fill(una)
	a.carico_rimasto = _carichi[a.id].size()
	a.appeso = StringName(_carichi[a.id][0])
	a.portati.assign(_carichi[a.id])
	a.ritardate = Ordigno.RITARDATI.has(carico)
	a.frenate = Ordigno.FRENATE.has(carico)


func _a_terra(m: Mezzo, d: Dictionary) -> void:
	m.id = _prossimo_id
	_prossimo_id += 1
	m.squadra = _parte(d["parte"])
	var p: Array = d["pos"]
	m.pos = Vector3(p[0], mondo.quota_suolo(p[0], p[1]), p[1])
	var mezzo_giro: float = -float(d.get("rotta", 0.0)) * Numeri.GRADI * 0.5
	m.assetto = Quaternion(0.0, Numeri.sen(mezzo_giro), 0.0, Numeri.coseno(mezzo_giro))
	_gruppo_di[m.id] = StringName(d["id"])
	m.riservato = _gruppo_di[m.id] in _riservati
	altri.append(m)


func _metti_installazione(d: Dictionary) -> void:
	var x: Installazione = Installazione.new()
	x.nome = StringName(d["id"])
	x.tipo = StringName(d["tipo"])
	x.riservato = x.nome in _riservati
	x.raggio = d["raggio_m"]
	x.grandezza = EDIFICI_GRANDI if regole["a_terra_grande"] else 1.0
	x.bombe_per_cadere = int(d["bombe_per_cadere"])
	x.raffiche_per_cadere = int(d.get("raffiche_per_cadere", 0))
	x.brucia = StringName(d["brucia"])
	_a_terra(x, d)
	installazioni[x.nome] = x
	if d.get("gia_in_fiamme", false):
		x.vivo = false
		x.colpi = x.bombe_per_cadere


func _metti_nave(d: Dictionary) -> void:
	var n: Nave = Nave.new()
	n.id = _prossimo_id
	_prossimo_id += 1
	n.nome = StringName(d["id"])
	n.tipo = StringName(d["tipo"])
	n.classe = StringName(d["classe"])
	n.squadra = _parte(d["parte"])
	n.pos = Campagna.punto(d["pos"])
	n.rotta = Navigazione._giro(float(d["rotta"]) * Numeri.GRADI)
	n.rotta_ordinata = n.rotta
	n.rotta_voluta = n.rotta
	n.nodi = d["nodi"]
	n.nodi_ordinati = n.nodi
	n.resiste = int(d.get("resiste", 0))
	n.come_prima = bool(d.get("come_prima", regole["navi_come_prima"]))
	n.visto_come = StringName(d.get("visto_come", ""))
	n.insegna = d.get("insegna", "")
	n.esplode = d.get("esplode", false)
	n.vira_m = d.get("vira_m", 0.0)
	n.urta = StringName(d.get("urta", ""))
	n.compito = d["compito"]
	Navigazione.posa(n, 0.0, mare_mosso)
	_gruppo_di[n.id] = n.nome
	navi.append(n)
	per_nave[n.nome] = n


const CANNONE_RAGGIO: float = 10.0      ## m: quanto è larga una postazione contraerea [scelta di gioco]
## mezzi e cannoni a terra sono il doppio, da vedere e da colpire: prima si notavano solo quando sparavano (29/12, regola «a_terra_grande»)
const TERRA_GRANDI: float = 2.0
## carri e jeep si disegnano già 1,7 volte il vero (`ModelliLeggeri.GRANDI_A_TERRA`): sopra quello arrivano a 2,6 in tutto. Gli aerei
## fermi sono 1,9 volte il vero (`VistaParcheggio`): un carro resta più piccolo di un caccia
const CARRI_GRANDI: float = 2.6 / 1.7

## hangar, baracche e file di aerei fermi: un terzo in più, se no da un chilometro erano sassolini in mezzo al verde
const EDIFICI_GRANDI: float = 1.3


func scala_terra() -> float:
	return TERRA_GRANDI if regole.get("a_terra_grande", false) else 1.0


func _metti_batteria(d: Dictionary) -> void:
	var x: Batteria = Batteria.new()
	x.nome = StringName(d["id"])
	x.tipo = StringName(d["arma"])
	x.arma = x.tipo
	x.portata = d["portata_m"]
	x.efficacia = d["efficacia"]
	x.a_tutti = d.get("spara_a_tutti", false)
	x.respiro = d.get("respiro", 1.0)
	batterie.append(x)
	if not d.has("nave"):
		# il cannone a terra è un bersaglio come gli altri: una bomba o due passate di mitraglia
		x.grandezza = scala_terra()
		x.raggio = CANNONE_RAGGIO * x.grandezza
		x.bombe_per_cadere = 1
		x.raffiche_per_cadere = 2
		x.brucia = &"piccolo"
		_a_terra(x, d)
		installazioni[x.nome] = x
		return
	# a bordo: si muove con la nave e non ha un modello suo, i cannoni sono già in quello della nave
	x.id = _prossimo_id
	_prossimo_id += 1
	x.squadra = _parte(d["parte"])
	x.a_bordo = per_nave[StringName(d["nave"])]
	x.scarto = Vector3(x.a_bordo.larga() * (0.42 if x.id % 2 == 0 else -0.42), x.a_bordo.ponte() + 1.5, x.a_bordo.lunga() * -0.12)
	x.pos = x.a_bordo.pos + x.a_bordo.assetto * x.scarto
	_gruppo_di[x.id] = x.a_bordo.nome


# ---- stare dietro a qualcuno ----

const CODA_LONTANO: float = 1300.0     ## m: fin qui ci si regola su chi si insegue
const SUOI_PRIMA_M: float = 900.0      ## m di vantaggio nel turno a chi è del duello di chi gioca
const CODA_NEMICO: float = 230.0       ## m: a questa distanza si va alla sua stessa velocità, e si spara
const CODA_AMICO: float = 140.0
const CODA_APERTA: float = 180.0      ## m: col duello ravvicinato della campagna; il duello vivo tiene il suo in duello.json (coda_m)
const CODA_FRETTA: float = 0.05        ## m/s in più per ogni metro di troppo
const CODA_TURBO: float = 12.0         ## m/s: vicino a chi si insegue TURBO non dà di più, se no lo si passa in due secondi
const CODA_SCATTO: float = 0.2         ## …e per ogni metro di distanza in più
var _davanti: int = -1                 ## chi si sta seguendo: lo si lascia andare un po' più tardi di come lo si è preso

func _segue_me(a: Aereo) -> bool:
	return gruppi[_gruppo_di[a.id]].compito.get("capo", "") == "giocatore"


const MIRATO: float = 0.98           ## coseno: un nemico così al centro lo si sta mirando

## la velocità (m/s) per restare dietro a chi si ha davanti al muso e va dalla stessa parte: prima i nemici, poi i compagni in
## formazione. 0 = nessuno
func _passo_di_chi_e_davanti() -> float:
	var io: Aereo = giocatore
	var volo: VoloArcade = io.modello as VoloArcade
	volo.serrato = 0.0
	volo.tetto_turbo = INF
	if volo.acrobazie != null:
		volo.acrobazie.occupato = false
	if io.comandi.automatico and secondo.passo > 0.0 and io.vivo and not io.a_terra:
		volo.serrato = 1.0                    # sta portando l'aereo alla pista: la velocità la dice lui
		return secondo.passo
	# all'atterraggio e sul ponte la velocità la decide chi gioca
	if not io.vivo or io.a_terra or io.comandi.carrello:
		return 0.0
	var muso: Vector3 = io.avanti()
	var meglio: Aereo = null
	var voto: float = 0.0
	for a: Aereo in aerei:
		if a == io or not a.vivo or a.a_terra:
			continue
		var r: Vector3 = a.pos - io.pos
		var d: float = r.length()
		var nemico: bool = a.pare_nemico(io)
		if not nemico and _segue_me(a):          # chi si regola su di noi non può farci da riferimento
			continue
		if d > CODA_LONTANO * (1.0 if nemico else 0.6) or d < 1.0:
			continue
		var c: float = r.dot(muso) / d
		var stretto: float = (0.88 if nemico else 0.94) - (0.06 if a.id == _davanti else 0.0)
		if c < stretto or a.vel.dot(muso) < 0.35 * a.tas:
			continue
		if nemico and c > MIRATO and volo.acrobazie != null:
			volo.acrobazie.occupato = true
		var v: float = (2.0 if nemico else 1.0) + c - d / CODA_LONTANO * 0.5 + (0.2 if a.id == _davanti else 0.0)
		if v > voto:
			voto = v
			meglio = a
	_davanti = meglio.id if meglio != null else -1
	if meglio == null:
		return 0.0
	var coda_nemico: float = CODA_APERTA if duello_ravvicinato else CODA_NEMICO
	if duello_vivo:
		coda_nemico = duello["inseguimento"]["coda_m"]
	var giusta: float = coda_nemico if meglio.pare_nemico(io) else CODA_AMICO
	var troppo: float = io.pos.distance_to(meglio.pos) - giusta
	volo.serrato = clampf((-troppo / giusta - 0.25) * 2.0, 0.0, 1.0)
	# nel duello la velocità la decide chi gioca: dietro a un nemico non la perde da solo e il TURBO spinge tutto
	if duello_vivo and meglio.pare_nemico(io):
		volo.serrato = 0.0
		return maxf(meglio.tas, volo.crociera()) + clampf(troppo * float(duello["inseguimento"]["coda_fretta"]), 0.0, 24.0)
	if meglio.pare_nemico(io):
		volo.tetto_turbo = meglio.vel.dot(muso) + CODA_TURBO + maxf(0.0, troppo) * CODA_SCATTO
	if meglio.passo_coda > 0.0:
		# è lui che tiene il nostro passo (Inseguimento): qui si va almeno di crociera e non si frena perché sta virando, se no
		# ci si rallenta a vicenda un giro dopo l'altro fino a stare tutti e due appesi
		return maxf(meglio.tas, volo.crociera()) + clampf(troppo * CODA_FRETTA, -10.0, 24.0)
	return maxf(1.0, meglio.vel.dot(muso) + clampf(troppo * CODA_FRETTA * (1.0 if troppo > 0.0 else 2.0), -14.0, 24.0))


# ---- un passo ----

func passo(c: ComandiVolo) -> void:
	if passo_n == 0:
		for x: Installazione in installazioni.values():
			if not x.vivo:
				_brucia(x)
	if not _salto.is_empty() and passo_n >= _salto_al:
		_taglia()
	Gregario.passo(self)
	_comandi(c)
	if passo_n % Compiti.GUARDA == 0:
		_turni()
	mischia.passo(self)
	inseguimento.passo(self)
	var tutti_i_passi: bool = not regole["lontani_di_rado"]
	for g: GruppoMissione in elenco:
		if tutti_i_passi or not _lontano_da_tutti(g):
			Compiti.passo(self, g, DT)
		elif passo_n % DI_RADO == 0:
			Compiti.passo(self, g, DT * DI_RADO)
		Gesti.muovi(g, secondi())
	inseguimento.scansa(self)
	vicino.passo(self)
	var occupati: Dictionary = {} if tutti_i_passi else Ondate.ponti_occupati(self)      # una volta per passo, non per ogni nave
	for n: Nave in navi:
		if tutti_i_passi or n.pos.distance_squared_to(giocatore.pos) < NAVE_LONTANA * NAVE_LONTANA or occupati.has(n):
			Navigazione.passo(self, n, DT)
		elif (passo_n + n.id) % DI_RADO_NAVE == 0:
			Navigazione.passo(self, n, DT * DI_RADO_NAVE, DI_RADO_NAVE)
		Cannoni.passo(self, n)
	for p: Ponte in ponti:
		p.aggiorna()
	if giocatore.modello is VoloArcade:
		(giocatore.modello as VoloArcade).accanto = _passo_di_chi_e_davanti()
		(giocatore.modello as VoloArcade).raddrizza = c.automatico
	for a: Aereo in aerei:
		if a.vivo or not a.a_terra:
			(a.modello as ModelloVolo).passo(a, DT, mondo)
			a.muovi_carrello(DT)
	strada.passo(self, giocatore)
	Portaerei.passo(self)
	_file()
	_bombe()
	if (giocatore.danni as Danni).intoccabile:
		esposizione.azzera()
	else:
		esposizione.passo(DT, secondi())
	colpi.passo(DT, aerei, mondo, _ev, caso, navi)
	for i: int in colpi.segni_da_terra:
		da_terra(false)
	_mirino(c)
	for a: Aereo in aerei:
		if a.vivo:
			armi.spara(a, colpi, _ev, DT, caso)
			# i mitraglieri senza bersaglio di un aereo lontano si guardano attorno di rado: da lì non si vede la differenza
			armi.difesa(a, aerei, colpi, _ev, DT, caso, 0.4 if not tutti_i_passi and a.pos.distance_squared_to(giocatore.pos) > GRUPPO_LONTANO * GRUPPO_LONTANO else 0.1)
	schiera.passo(self, DT)
	benzina.passo(self, DT)
	for x: Batteria in batterie:
		x.passo(DT, self)
	fuoco_bordo.passo(DT, self)
	_danni()
	_vani()
	_traduci()
	var gia: int = eventi.size()
	storia.passo(self)
	for i: int in range(gia, eventi.size()):          # anche ciò che la storia fa succedere (bombe di «colpisci») conta per le sue condizioni
		storia.ascolta(eventi[i], self)
		conto.ascolta(eventi[i], self)
	Portaerei.in_cima(self)                           # dopo la storia: che era fermo a bordo l'ha già visto
	if infinita != null:
		infinita.passo(self)
	Allarme.passo(self)
	_togli_relitti()


func _lontano_da_tutti(g: GruppoMissione) -> bool:
	var a: Aereo = g.sq.capo if g.sq != null else null
	return a != null and a.pos.distance_squared_to(giocatore.pos) > GRUPPO_LONTANO * GRUPPO_LONTANO


## i comandi del giocatore, tali e quali. Una bomba si stacca quando il tasto si preme, non finché resta premuto
func _comandi(c: ComandiVolo) -> void:
	var m: ComandiVolo = giocatore.comandi
	m.azzera()
	if not giocatore.vivo:
		return
	m.rollio = c.rollio
	m.beccheggio = c.beccheggio
	m.imbardata = c.imbardata
	m.manetta = c.manetta
	m.emergenza = c.emergenza
	m.freno = c.freno
	m.freni_picchiata = c.freni_picchiata
	m.flap = c.flap
	m.carrello = c.carrello
	m.fuoco = c.fuoco
	m.fuoco_cannone = c.fuoco_cannone or c.fuoco
	m.automatico = c.automatico
	m.manovra = c.manovra
	postazioni.cambia(self, giocatore, c.postazione)
	m.postazione = postazioni.attivo
	if postazioni.attivo > 0:            # chi gioca è a una torretta o al traguardo: l'aereo lo porta il copilota
		postazioni.copilota.guida(self, giocatore, c.rollio if postazioni.al_traguardo() else 0.0, m)
		m.fuoco = false
		m.fuoco_cannone = false
		m.freni_picchiata = false
		m.manovra = false
	elif c.automatico:
		secondo.guida(self, giocatore, c, m)
	if c.automatico or postazioni.attivo > 0:
		secondo.tieni_su(self, giocatore, m, postazioni.attivo > 0)
	benzina.comandi(giocatore)
	if c.sgancio and not _sgancio_prima and giocatore.carico_rimasto > 0 and not giocatore.a_terra:
		if giocatore.frenate:
			semina(giocatore, &"giocatore", Ordigno.A_FILA)
		else:
			_molla(giocatore, &"giocatore", null, _aiuta_la_bomba())
			if giocatore.carico_rimasto > 0 and ordigni[-1].razzo():       # i razzi partono a coppie, uno per ala
				_molla(giocatore, &"giocatore", null, _aiuta_la_bomba())
	_sgancio_prima = c.sgancio
	if c.ordine > 0:
		var o: int = c.ordine
		if o == Ordini.TASTO:
			o = Ordini.Ordine.COPRIMI if Ordini.attacca_per_me(self) else Ordini.Ordine.ATTACCA
		_ordina(o as Ordini.Ordine)
	for g: Armi.Gruppo in (giocatore.danni as Danni).armamento.gruppi:
		g.colpi = 100000                 # i colpi del giocatore non finiscono (DECISIONI: niente gestione delle munizioni)
	giocatore.munizioni = -1.0
	# fuori dall'area la radio lo richiama
	if _richiamo == &"" or Compiti.piano(giocatore.pos, _centro) <= _raggio:
		_dentro = secondi()
	elif secondi() - _dentro > FUORI_MAX and infinita == null:      # una battaglia senza fine lo richiama e basta: la finisce lui
		storia.abbandona()
	elif secondi() - _richiamato > 20.0:
		_richiamato = secondi()
		var e: Evento = evento(Evento.Tipo.RADIO, giocatore.pos)
		e.nome = _richiamo
		e.forza = 2.0


## quanto fanno male i colpi di chi gioca: i numeri stanno in dati/volo/tiro.json
func _quanto_fa_male(con_la_presa: bool) -> float:
	return float(armi.giocatore["presa" if con_la_presa else "senza_presa"][difficolta])


## chi c'è nel cerchio del mirino, adesso che tutti si sono mossi; e lo sparo di chi gioca a dito
func _mirino(c: ComandiVolo) -> void:
	if postazioni.attivo > 0:            # alla torretta il cerchio del muso non serve: spara la mano sulle canne di quel posto
		presa.chi = -1
		presa.bersaglio = null
		colpi.fattori[giocatore.id] = _quanto_fa_male(true)
		colpi.chi_gioca = giocatore.id
		postazioni.tiro(self, giocatore, c)
		return
	var a_dito: bool = c.fuoco_automatico
	var cono: float = Presa.CONO[difficolta] * (Presa.A_DITO if a_dito else 1.0) if a_dito or volo_fisico == null else 0.0
	presa.guarda(giocatore, aerei, cono, (giocatore.danni as Danni).armamento.principale())
	colpi.fattori[giocatore.id] = _quanto_fa_male(cono > 0.0)
	colpi.chi_gioca = giocatore.id if cono > 0.0 else -1
	if not a_dito or not giocatore.vivo:
		return
	var a_terra: Array[Mezzo] = []
	a_terra.append_array(navi)
	for x: Installazione in installazioni.values():
		if x.raffiche_per_cadere > 0:
			a_terra.append(x)
	if presa.spara(self, a_terra, comandi_facili):
		giocatore.comandi.fuoco = true
		giocatore.comandi.fuoco_cannone = true


## l'ordine ai gregari e la risposta alla radio: risponde il più vicino, con due frasi a turno. Se non sente nessuno se ne accorge il pilota
func _ordina(o: Ordini.Ordine) -> void:
	var chi: Array[GruppoMissione] = Ordini.gregari(self)
	var e: Evento = evento(Evento.Tipo.ORDINE, giocatore.pos, giocatore.id)
	e.nome = Ordini.NOMI[o]
	var frase: String = "nessuno_risponde"
	var parla: Aereo = giocatore
	if not chi.is_empty():
		frase = "ordine_%d" % o if Ordini.dai(self, o) else "niente_bersaglio"   # hanno sentito, ma non c'è niente da attaccare
		parla = Ordini.vicino(self, chi)
	_ordini_dati += 1
	e = evento(Evento.Tipo.RADIO, parla.pos, parla.id)
	e.nome = StringName("comune.radio." + frase + ("" if _ordini_dati % 2 == 1 else "_b"))


## la bomba del giocatore: se cadrebbe vicino a una nave o a un bersaglio nemico la si porta un poco verso di lui, come per i compagni.
## Un siluro no: quello va dove punta l'aereo
func _aiuta_la_bomba() -> Vector3:
	var v: Vector3 = giocatore.vel
	var tipo: StringName = StringName(_carichi[giocatore.id][0])
	if giocatore.frenate or Ordigno.SILURI.has(tipo):
		return v
	if Ordigno.RAZZI.has(tipo):
		return _aiuta_il_razzo(tipo)
	if giocatore.ritardate and Ordigno.archi(giocatore.pos, v).size() > 2:
		return _aiuta_il_rimbalzo(v)
	var limite: float = 80.0
	var meglio: float = INF
	var dove: Vector3 = Vector3(INF, 0.0, 0.0)
	var possibili: Array[Mezzo] = []
	possibili.append_array(navi)
	possibili.append_array(installazioni.values())
	for m: Mezzo in possibili:
		if m.squadra == giocatore.squadra or not m.vivo:
			continue
		var t: float = Ordigno.tempo_di_caduta(giocatore.pos.y - m.pos.y, v.y)
		var li: Vector3 = m.pos + m.vel * t
		var manca: float = Compiti.piano(giocatore.pos + v * t, li)
		if manca >= limite:
			continue
		manca += 1.0e6 if m is Batteria else 0.0
		if manca < meglio:
			meglio = manca
			dove = li
	return Ordigno.mira(giocatore.pos, v, dove, AIUTO_BOMBA[difficolta]) if is_finite(dove.x) else v


## un razzo va dove guarda il muso; se lì vicino c'è una nave o un bersaglio a terra, va su quello, tenendo conto di quanto si sposta e di
## quanto il razzo cade per strada
func _aiuta_il_razzo(tipo: StringName) -> Vector3:
	var v: float = giocatore.vel.length()
	var via: Vector3 = giocatore.avanti()
	var limite: float = Numeri.coseno(AIUTO_RAZZO[difficolta])
	var meglio: float = -INF
	var possibili: Array[Mezzo] = []
	possibili.append_array(navi)
	possibili.append_array(installazioni.values())
	for m: Mezzo in possibili:
		if m.squadra == giocatore.squadra or not m.vivo:
			continue
		var d: Vector3 = m.pos + Vector3.UP * (3.0 if m is Nave else 0.5) - giocatore.pos
		if d.length() > RAZZO_VEDE:
			continue
		var t: float = Ordigno.tempo_di_razzo(tipo, v, d.length())
		d += m.vel * t + Vector3.UP * Ordigno.calo_del_razzo(tipo, t)
		var quanto: float = d.normalized().dot(giocatore.avanti())
		if quanto <= limite:
			continue
		quanto -= 10.0 if m is Batteria else 0.0      # un cannone solo se nel mirino non c'è altro
		if quanto > meglio:
			meglio = quanto
			via = d.normalized()
	return via * v


## una bomba che rimbalza si corregge solo di lato, verso la nave più vicina alla sua strada
func _aiuta_il_rimbalzo(v: Vector3) -> Vector3:
	var h: Vector3 = Vector3(v.x, 0.0, v.z)
	var meglio: float = 60.0
	var r: Vector3 = v
	for n: Nave in navi:
		if n.squadra == giocatore.squadra or not n.vivo or n.immersa():
			continue
		var li: Vector3 = n.pos + n.vel * (Compiti.piano(giocatore.pos, n.pos) / maxf(h.length(), 1.0))
		var d: Vector3 = Vector3(li.x - giocatore.pos.x, 0.0, li.z - giocatore.pos.z)
		var avanti: float = d.dot(h.normalized())
		var lato: float = (d - h.normalized() * avanti).length()
		if avanti > 0.0 and avanti < 800.0 and lato < meglio:
			meglio = lato
			r = Ordigno.mira_di_lato(giocatore.pos, v, li, AIUTO_BOMBA[difficolta])
	return r


## chi può attaccare il giocatore in questo momento: solo i più vicini, tanti quanti dice la missione. Gli altri cercano altro
func _turni() -> void:
	var vicini: Array[Aereo] = []
	for a: Aereo in aerei:
		if a.vivo and a.squadra != giocatore.squadra and a.pilota != null and (a.pilota as PilotaIA).libero:
			vicini.append(a)
	vicini.sort_custom(func(x: Aereo, y: Aereo) -> bool: return _distanza_turno(x) < _distanza_turno(y))
	for i: int in vicini.size():
		(vicini[i].pilota as PilotaIA).vietato = -1 if i < _max_assalitori else giocatore.id


## chi lo sta già attaccando ha la precedenza, così il turno non cambia di continuo. Nel duello vivo viene prima chi sta con lui
## (Inseguimento.suoi): uno di passaggio gli toglierebbe il posto e dopo un giro se ne andrebbe
func _distanza_turno(a: Aereo) -> float:
	var d: float = (a.pos - giocatore.pos).length() - (SUOI_PRIMA_M if duello_vivo and inseguimento.suoi.has(a.id) else 0.0)
	return d - (900.0 if (a.pilota as PilotaIA).bersaglio_corrente == giocatore.id else 0.0) + 0.001 * a.id


## i portelli del vano bombe stanno aperti nella corsa di bombardamento (compiti.gd), finché chi gioca è al traguardo e qualche secondo
## dopo ogni sgancio. Serve solo a chi disegna: non cambia niente di quello che succede
func _vani() -> void:
	for a: Aereo in aerei:
		a.vano_s = maxf(a.vano_s - DT, 0.0)
	if giocatore != null and postazioni.al_traguardo() and giocatore.carico_rimasto > 0:
		giocatore.vano_s = 1.0


func _danni() -> void:
	var t: float = secondi()
	for a: Aereo in aerei:
		var d: Danni = a.danni as Danni
		var g: GruppoMissione = gruppi[_gruppo_di[a.id]]
		d.minimo = g.salute_minima if t < g.protetto_fino and not _condannati.has(a.id) else 0.0
		d.passo(a, DT, _ev, caso, mondo)
		a.salute = d.salute()
		if a.pilota != null and not d.armamento.gruppi.is_empty():
			(a.pilota as PilotaIA).munizioni = clampf(float(d.armamento.colpi_rimasti()) / 400.0, 0.0, 1.0)
		if a.vivo and d.fuori_combattimento():
			a.vivo = false
		if not a.vivo and d.presente() and not (a.modello is VoloCaduta):
			a.modello = VoloCaduta.new()
			inseguimento.scarta(self, a)
	Danni.collisioni(aerei, DT, _ev)
	_contro_le_navi()
	for id: int in _lancio.keys():
		if passo_n >= _lancio[id]:
			_lancio.erase(id)
			var a: Aereo = _per_id[id]
			if (a.danni as Danni).presente() and a.pos.y - mondo.quota_suolo(a.pos.x, a.pos.z) > 150.0:
				evento(Evento.Tipo.PARACADUTE, a.pos + a.sopra() * 3.0, id).vel = a.vel


## chi si è schiantato o è esploso esce dall'elenco: da lì in poi ci sono solo gli effetti. Il giocatore resta, la camera lo guarda
func _togli_relitti() -> void:
	var i: int = aerei.size() - 1
	while i >= 0:
		var a: Aereo = aerei[i]
		if a != giocatore and not a.vivo and not (a.danni as Danni).presente():
			aerei.remove_at(i)
		i -= 1


# ---- bombe ----

## un aereo del computer sgancia: la bomba va verso `punto`, con l'errore di chi mira e quel poco che il puntatore può correggere
func sgancia(a: Aereo, gruppo: StringName, bersaglio_scelto: Mezzo, punto: Vector3, errore: float, corregge: float) -> void:
	if a.carico_rimasto <= 0:
		return
	var r: float = errore * sqrt(caso.numero()) * (BOMBE_NEMICHE[difficolta] if a.squadra != giocatore.squadra else 1.0)
	var ang: float = caso.tra(-Numeri.PIG, Numeri.PIG)
	# l'errore si aggiunge dopo la correzione: dentro, chi doveva sbagliare di 900 metri finiva comunque sulla nave
	var sbaglia: Vector3 = Vector3(Numeri.sen(ang), 0.0, Numeri.coseno(ang)) * r / maxf(Ordigno.tempo_di_caduta(a.pos.y - punto.y, a.vel.y), 0.1)
	_molla(a, gruppo, bersaglio_scelto, Ordigno.mira(a.pos, a.vel, punto, corregge) + sbaglia)


## comincia una fila di bombe frenate, una ogni pochi passi finché l'aereo tira dritto. Un altro tocco la allunga
func semina(a: Aereo, gruppo: StringName, quante: int, bersaglio_scelto: Mezzo = null, errore: float = 0.0) -> void:
	if _in_fila.has(a.id):
		_in_fila[a.id][0] += quante
	else:
		_in_fila[a.id] = [quante, passo_n, gruppo, bersaglio_scelto, errore]


func _file() -> void:
	for id: int in _in_fila.keys():
		var f: Array = _in_fila[id]
		var a: Aereo = _per_id[id]
		if not a.vivo or a.a_terra or a.carico_rimasto <= 0 or f[0] <= 0:
			_in_fila.erase(id)
		elif passo_n >= f[1]:
			_molla(a, f[2], f[3], a.vel)
			var o: Ordigno = ordigni[-1]
			o.deriva = _deriva(a, o.pos, o.vel, AIUTO_BOMBA[difficolta] if a == giocatore else CORREGGE_FRENATE)
			if f[4] > 0.0:
				var ang: float = caso.tra(-Numeri.PIG, Numeri.PIG)
				o.deriva += Vector3(Numeri.sen(ang), 0.0, Numeri.coseno(ang)) * (float(f[4]) * sqrt(caso.numero()) * Ordigno.SCENDE / maxf(o.pos.y, 20.0))
			f[0] -= 1
			f[1] = passo_n + Ordigno.OGNI


## l'aria porta di lato una bomba sotto la calotta: il vento, e quel poco che serve per il bersaglio nemico più vicino alla strada.
## Solo di lato: la fila resta una fila, e di traverso a una linea di aerei ne prende uno
func _deriva(a: Aereo, da: Vector3, v: Vector3, quanto: float) -> Vector3:
	var aria: Vector3 = Vector3(mondo.vento.x, 0.0, mondo.vento.z)
	var h: Vector3 = Vector3(v.x, 0.0, v.z).normalized()
	var li: Vector3 = Ordigno.dove_frenata(da, v, aria, mondo.quota_suolo(da.x, da.z))
	var meglio: float = FILA_DI_LATO
	var lato: Vector3 = Vector3.ZERO
	for x: Installazione in installazioni.values():
		var d: Vector3 = Vector3(x.pos.x - li.x, 0.0, x.pos.z - li.z)
		if absf(d.x) + absf(d.z) > FILA_DI_LATO + FILA_AVANTI or x.squadra == a.squadra or not x.vivo or x is Batteria:
			continue
		var avanti: float = d.dot(h)
		var via: Vector3 = d - h * avanti
		if absf(avanti) < FILA_AVANTI and via.length() < meglio:
			meglio = via.length()
			lato = via
	var scende: float = maxf((da.y - li.y) / Ordigno.SCENDE, 0.5)
	return aria + (lato / scende).limit_length(quanto)


func deriva_di_sgancio(da: Vector3, v: Vector3) -> Vector3:
	return _deriva(giocatore, da, v, AIUTO_BOMBA[difficolta])


## un siluro parte dove punta l'aereo, con l'errore di chi mira (rad, al massimo)
func lancia_siluro(a: Aereo, gruppo: StringName, bersaglio_scelto: Mezzo, errore: float) -> void:
	if a.carico_rimasto <= 0:
		return
	var e: float = caso.tra(-errore, errore)
	var c: float = Numeri.coseno(e)
	var s: float = Numeri.sen(e)
	_molla(a, gruppo, bersaglio_scelto, Vector3(a.vel.x * c - a.vel.z * s, a.vel.y, a.vel.x * s + a.vel.z * c))


func _molla(a: Aereo, gruppo: StringName, bersaglio_scelto: Mezzo, v: Vector3) -> void:
	var o: Ordigno = Ordigno.new()
	o.id = _prossimo_id
	_prossimo_id += 1
	o.tipo = StringName(_carichi[a.id].pop_front())
	a.vano_s = 3.0
	a.carico_rimasto = _carichi[a.id].size()
	a.appeso = StringName(_carichi[a.id][0]) if a.carico_rimasto > 0 else &""
	o.squadra = a.squadra
	o.padrone = a.id
	o.potenza = a.potenza_razzi if Ordigno.RAZZI.has(o.tipo) else a.potenza_bombe
	o.gruppo = gruppo
	o.mirato = bersaglio_scelto
	# nel 1942 i siluri americani scoppiavano di rado: la missione dice quando nemmeno uno buono lo fa
	o.ritardata = a.ritardate
	o.frenata = a.frenate
	o.guasto = o.siluro() and o.squadra == Mezzo.USA and regole["siluri_difettosi"]
	o.pos = a.pos - a.sopra() * 1.6
	o.assetto = a.assetto
	if o.razzo():
		o.pos = a.pos - a.sopra() * 0.7 + a.destra() * (Ordigno.SOTTO_L_ALA * (1.0 if a.carico_rimasto % 2 == 0 else -1.0))
		o.spinta = Ordigno.RAZZI[o.tipo][1]
		o.punta(v)
	o.vel = v
	ordigni.append(o)
	altri.append(o)
	var e: Evento = evento(Evento.Tipo.SGANCIO, o.pos, a.id)
	e.nome = &"siluro" if o.siluro() else &"razzo" if o.razzo() else &"bomba"
	e.vel = v
	e.forza = o.scala()


## un siluro lanciato dal ponte di una nave: è già in acqua, armato dopo i soliti metri (Flotta)
func siluro_di_bordo(n: Nave, bersaglio_scelto: Mezzo, tipo_siluro: StringName, dir: Vector3) -> void:
	var o: Ordigno = Ordigno.new()
	o.id = _prossimo_id
	_prossimo_id += 1
	o.tipo = tipo_siluro
	o.squadra = n.squadra
	o.padrone = n.id
	o.gruppo = n.nome
	o.mirato = bersaglio_scelto
	o.pos = Vector3(n.pos.x, 0.0, n.pos.z) + dir * (n.lunga() * 0.5 + 8.0)
	o.vel = dir
	o.entra_in_acqua()
	ordigni.append(o)
	altri.append(o)
	evento(Evento.Tipo.SILURO_IN_ACQUA, Vector3(o.pos.x, 0.0, o.pos.z), o.id, n.id).vel = o.vel


# ---- fra un'ondata e l'altra ----

## chi entra può comparire dove serve adesso e non in un punto fisso: a `m` metri da `a`, a `gradi` dal suo muso (+ = a destra), `su`
## metri più in alto, già rivolto verso di lui. Se di là si uscirebbe dall'area, viene dalla parte del centro
func _arriva(g: GruppoMissione, d: Dictionary) -> void:
	var chi: Array[Mezzo] = mezzi_di(StringName(d["a"]))
	if chi.is_empty():
		return
	var da: Vector3 = chi[0].pos
	var f: Vector3 = Compiti._verso(chi[0].avanti(), verso_iniziale)
	var ang: float = float(d.get("gradi", 0.0)) * Numeri.GRADI
	var dir: Vector3 = f * Numeri.coseno(ang) + f.cross(Vector3.UP) * Numeri.sen(ang)
	var m: float = d["m"]
	if Compiti.piano(da + dir * m, _centro) > _raggio * 0.9:
		dir = Compiti._verso(_centro - da, dir)
	var p: Vector3 = da + dir * m
	p.y = clampf(da.y + float(d.get("su", 0.0)), mondo.quota_suolo(p.x, p.z) + 350.0, _centro.y - 250.0)
	g.inizio = p
	g.sq.capo.metti(p, -dir, g.velocita)
	g.sq.schiera()
	for a: Aereo in g.membri:
		(a.pilota as PilotaIA).casa = p


## l'aereo torna com'era alla partenza; una nave perde i segni delle bombe già prese. Chi sta cadendo o affonda non si ripara più
func ripara(chi: StringName) -> void:
	for m: Mezzo in mezzi_di(chi):
		if m is Nave:
			(m as Nave).riparata()
			evento(Evento.Tipo.INCENDIO, m.pos, m.id).forza = 0.0
		elif m is Aereo and m.vivo and not ((m as Aereo).danni as Danni).fuori_combattimento():
			var a: Aereo = m as Aereo
			var prima: Danni = a.danni as Danni
			var dopo: Danni = Danni.prepara(a, sagome, armi)
			dopo.sconto = prima.sconto
			dopo.pilota_tenace = prima.pilota_tenace
			dopo.cede_sotto = prima.cede_sotto
			dopo.intoccabile = prima.intoccabile
			dopo.armamento.presa = prima.armamento.presa
			if a.giocatore:
				var sconto: float = dopo.sconto
				Dotazione.monta((_dati.get("giocatore", {}) as Dictionary).get("dotazione", {}), a, armi)
				dopo.sconto = sconto          # la corazza era già contata
			a.menomazioni = Menomazioni.new()
			if prima.fuoco > 0.0:
				evento(Evento.Tipo.INCENDIO, a.pos, a.id).forza = 0.0


func _bombe() -> void:
	var i: int = 0
	while i < ordigni.size():
		var o: Ordigno = ordigni[i]
		if (_in_acqua(o) if o.in_acqua else _in_aria(o)):
			i += 1
			continue
		o.vivo = false
		ordigni.remove_at(i)
		altri.erase(o)


## un passo di caduta. Falso quando la bomba è finita
func _in_aria(o: Ordigno) -> bool:
	if o.contro != null:
		return _contro_la_nave(o)
	var prima: Vector3 = o.pos
	o.cade(DT)
	for n: Nave in navi:
		if n.allagamento > 0.8 or n.immersa() or prima.y > n.pos.y + n.alta() + 60.0:
			continue
		# dall'alto conta la pianta della nave alla quota del ponte; di lato, a volo basso, la fiancata
		var t: float = n.taglia(prima, o.pos)
		if t < 0.0 or not n.sulla_pianta(n.dentro(prima.lerp(o.pos, t)), 1.0):
			continue
		o.pos = prima.lerp(o.pos, t)
		if o.siluro():
			_scoppio(o, &"nave", 0.0).chi = n.id        # un siluro caduto sul ponte non scoppia
		elif o.ritardata:
			o.contro = n
			o.attesa = Ordigno.RITARDO
			_rimbalzo(o, &"nave" if o.tocchi > 0 else &"diretta", n.id)
			return true
		else:
			_scoppio(o, &"nave", o.scala()).chi = n.id
			if o.razzo():
				n.razzi += 1
			if not o.razzo() or n.razzi % RAZZI_PER_BOMBA == 0:
				_nave_presa(n, _quante(n, 1, o.potenza), o.pos, o.padrone, minf(o.potenza, 1.5))
		return false
	var suolo: float = mondo.quota_suolo(o.pos.x, o.pos.z)
	if o.pos.y > suolo:
		return true
	o.pos.y = suolo
	if o.siluro():
		if suolo <= 0.3 and o.entra_in_acqua():
			evento(Evento.Tipo.SILURO_IN_ACQUA, Vector3(o.pos.x, 0.0, o.pos.z), o.id, o.padrone).vel = o.vel
			return true
		_scoppio(o, &"mare" if suolo <= 0.3 else &"terra", 0.0)
		return false
	if suolo <= 0.3 and o.rimbalza():
		_rimbalzo(o, &"mare", -1)
		return true
	var e: Evento = _scoppio(o, &"mare" if suolo <= 0.3 else &"terra", o.scala())
	if e.nome == &"mare":
		schiera.sommergibili.bomba_in_acqua(self, o)
	for x: Installazione in installazioni.values():
		if Compiti.piano(x.pos, o.pos) <= o.arriva_a(x.raggio * o.potenza):
			e.chi = x.id
			if x.colpita(o.padrone == giocatore.id or bot_puo_finire(x)):
				_cade(x, o.padrone)
	return false


## una bomba ritardata sta contro la nave, o sul suo ponte, finché non scoppia. Arrivata rimbalzando è alla linea d'acqua, e lì una bomba
## vale per due [scelta di gioco]
func _contro_la_nave(o: Ordigno) -> bool:
	o.vel = o.contro.vel
	o.pos += o.vel * DT
	if o.tocchi > 0:
		o.pos.y = maxf(o.pos.y - 4.0 * DT, -2.5)
	o.attesa -= DT
	if o.attesa > 0.0:
		return true
	_scoppio(o, &"nave", o.scala()).chi = o.contro.id
	var volte: int = 2 if o.tocchi > 0 else 1
	_nave_presa(o.contro, _quante(o.contro, volte, o.potenza), o.pos, o.padrone, minf(o.potenza, 1.5) * volte)
	return false


func _rimbalzo(o: Ordigno, dove: StringName, chi: int) -> void:
	var e: Evento = evento(Evento.Tipo.RIMBALZO, o.pos, chi, o.padrone)
	e.nome = dove
	e.vel = o.vel
	e.verso = Vector3.UP


## un passo di corsa in acqua. Un siluro che non prende niente affonda in silenzio: SCOPPIO_BOMBA con forza 0
func _in_acqua(o: Ordigno) -> bool:
	var corre: bool = o.corre(DT)
	for n: Nave in navi:
		if n.allagamento > 0.4 or n.immersa() or not n.sulla_pianta(n.dentro(o.pos)):
			continue
		var scoppia: bool = not o.guasto and o.corsa > Ordigno.ARMA
		var e: Evento = evento(Evento.Tipo.SILURO_A_SEGNO, Vector3(o.pos.x, 0.0, o.pos.z), n.id, o.padrone)
		e.verso = -o.vel.normalized()
		e.forza = 1.0 if scoppia else 0.0
		if scoppia:
			# vale quanto tre bombe [scelta di gioco]; nella Battaglia aperta, per chi gioca, quante dice tiro.json
			_nave_presa(n, _quante(n, 3, o.potenza), o.pos, o.padrone, float(armi.aperta["siluro_vale"]))
		return false
	if corre and mondo.quota_suolo(o.pos.x, o.pos.z) <= 0.3:
		return true
	o.pos.y = 0.0
	_scoppio(o, &"mare", 0.0).arma = &"fine_corsa"      # non ha toccato niente: in scena non deve succedere niente
	return false


func _scoppio(o: Ordigno, dove: StringName, forza: float) -> Evento:
	var e: Evento = evento(Evento.Tipo.SCOPPIO_BOMBA, o.pos, -1, o.padrone)
	e.nome = dove
	e.forza = forza
	e.verso = Vector3.UP
	e.arma = o.tipo
	return e


## ordigni migliori: ogni tanto un colpo a segno vale uno di più (potenza 1,3 = uno ogni tre circa)
func _quante(n: Nave, quante: int, potenza: float) -> int:
	n.avanzo += (potenza - 1.0) * quante
	var piu: int = int(n.avanzo + 0.000001)
	n.avanzo -= piu
	return quante + piu


## ogni nave nemica si affonda (Davide, 23/12): quelle che la missione tiene a galla le manda giù solo chi gioca [scelta di gioco]
const RESISTE_AL_GIOCATORE: Dictionary[StringName, int] = {&"cacciatorpediniere": 3, &"incrociatore": 6, &"corazzata": 12,
	&"portaerei": 8, &"petroliera": 4, &"trasporto": 2}


func _apri_al_giocatore(n: Nave) -> void:
	if n.resiste <= 0:
		n.resiste = n.bombe + RESISTE_AL_GIOCATORE.get(n.classe, 6)


## una nave ha preso `quante` bombe in un punto: colpita, in fiamme, forse affonda. `vale`: quante ne conta invece la Battaglia aperta per un
## colpo di chi gioca, su un totale per classe (Davide, 29/12: almeno due, il siluro due, tiro.json «battaglia_aperta»)
func _nave_presa(n: Nave, quante: int, dove: Vector3, chi: int, vale: float = 1.0) -> void:
	var mio: bool = chi == giocatore.id and n.squadra != giocatore.squadra
	if mio:
		_apri_al_giocatore(n)
	var bombe: float = quante
	if mio and resistenza_nuova and not n.come_prima:
		bombe = vale / float(armi.aperta["bombe_per_affondare"].get(String(n.classe), 3)) * n.resiste
		if n.integrita <= float(armi.aperta["raffiche_fondo"]) + 0.001:
			bombe = n.resiste                 # ridotta fin dove arrivano le raffiche, ne basta una
	elif chi == giocatore.id:                # nelle missioni una bomba di chi gioca può valerne più d'una [scelta di gioco]
		bombe *= int(regole["bombe_giocatore"])
	if chi != giocatore.id and chi >= 0 and n.resiste > 0 and not bot_puo_finire(n):      # -1: lo ordina la missione (azione «colpisci»)
		bombe = minf(bombe, maxf(n.resiste - 0.5 - n.bombe - n.mezze, 0.0))     # ferita quanto si vuole, ma a galla
	var giu: bool = n.colpita(bombe, passo_n)
	evento(Evento.Tipo.NAVE_COLPITA, dove, n.id, chi).forza = n.integrita
	var e: Evento = evento(Evento.Tipo.INCENDIO, dove, n.id, chi)
	e.nome = &"ponte"
	e.forza = clampf(0.35 + 0.65 * (1.0 - n.integrita), 0.0, 1.0)
	if giu:
		evento(Evento.Tipo.NAVE_AFFONDA, n.pos, n.id, chi).nome = n.affonda_come
		if chi != giocatore.id:
			bot_ha_finito(n)


## 29/12: chi non è chi gioca distrugge al massimo uno su tre di ogni gruppo (flotta, base, cannoni,
## colonna), e da lì in poi i suoi colpi non finiscono nessuno. Ciò che distrugge chi gioca non conta
func bot_puo_finire(m: Mezzo) -> bool:
	if not limite_bot or _da_difendere(m):
		return true
	if regole["limite_bot_ovunque"] and m is Veicolo and (m as Veicolo).cosa == &"sbarco":       # i mezzi da sbarco hanno il loro conto, su quanti ne sono scesi
		return schiera.sbarchi.puo_affondare()
	var g: Array = _gruppo_scenario(m)
	return g.is_empty() or (_giu_dai_bot.get(g[0], 0) + 1) * 3 <= g[1]


## ciò che la partita chiede di difendere il nemico lo può prendere: è la sfida, se no si vince stando fermi
func _da_difendere(m: Mezzo) -> bool:
	return m.squadra == giocatore.squadra and (not regole["limite_bot_ovunque"] or gruppo_di(m.id) in _difesi)


func bot_ha_finito(m: Mezzo) -> void:
	if not limite_bot or _da_difendere(m):
		return
	if regole["limite_bot_ovunque"] and m is Veicolo and (m as Veicolo).cosa == &"sbarco":
		schiera.sbarchi.affondati += 1
		return
	var g: Array = _gruppo_scenario(m)
	if not g.is_empty():
		_giu_dai_bot[g[0]] = _giu_dai_bot.get(g[0], 0) + 1


## [il nome del gruppo, quanti sono] secondo lo scenario; vuoto = di nessun gruppo
func _gruppo_scenario(m: Mezzo) -> Array:
	if m is Nave and infinita == null:                   # nelle missioni le navi di una parte sono un gruppo solo
		var parte: String = ""
		for d: Dictionary in _dati.get("navi", []):
			if d["id"] == String((m as Nave).nome):
				parte = str(d.get("parte", ""))
		return [StringName("navi_" + parte), _dati.get("navi", []).filter(func(d: Dictionary) -> bool: return str(d.get("parte", "")) == parte).size()]
	if m is Nave or m is Veicolo:
		var chi: String = String((m as Nave).nome) if m is Nave else String((m as Veicolo).squadra_agenti)
		for v: Dictionary in _dati.get("agenti", []):
			if m is Veicolo and v["id"] == chi:
				return [StringName(chi), int(v["quanti"])]
			if m is Nave and v.get("cosa", "") == "nave" and (v["navi"] as Array).has(chi):
				return [StringName(v["id"]), (v["navi"] as Array).size()]
		return []
	var nome: String = String((m as Installazione).nome)
	for voce: String in ["bersagli", "contraerea"]:
		var elenco_voci: Array = _dati.get(voce, []).filter(func(d: Dictionary) -> bool: return not d.has("nave"))
		for d: Dictionary in elenco_voci:
			if d["id"] != nome:
				continue
			var g: String = d.get("gruppo", "cannoni_" + str(d.get("parte", "")))
			return [StringName(g), elenco_voci.filter(func(x: Dictionary) -> bool: return x.get("gruppo", "cannoni_" + str(x.get("parte", ""))) == g).size()]
	return []


const PASSI_RAFFICA: int = 15    ## colpi più vicini di così (un quarto di secondo) sono lo stesso tratto «sotto tiro»

## le raffiche di chi gioca, con la resistenza nuova (Davide, 29/12): conta quanto a lungo la nave resta sotto i colpi, così vale per ogni
## aereo. Mezza nave in 5, 10 o 15 minuti di passaggi normali (3 s a segno ogni 30); accendono fuochi, zittiscono pezzi, non affondano
func _raffica_su_nave(n: Nave, dove: Vector3) -> void:
	var passi: int = mini(passo_n - n.sotto_tiro, PASSI_RAFFICA)
	if passi <= 0 or n.squadra == giocatore.squadra:
		return
	n.sotto_tiro = passo_n
	_apri_al_giocatore(n)
	var prima: float = n.integrita
	var meta_s: float = armi.aperta["raffiche_a_meta_s"].get(String(n.classe), 60)
	n.mitragliata(0.5 * passi * DT / meta_s, armi.aperta["raffiche_fondo"])
	if ceili(n.integrita * 10.0 - 0.001) < ceili(prima * 10.0 - 0.001):        # a ogni decimo di nave perso, un fuoco in più
		var e: Evento = evento(Evento.Tipo.INCENDIO, dove, n.id, giocatore.id)
		e.nome = &"ponte"
		e.forza = clampf(0.35 + 0.65 * (1.0 - n.integrita), 0.0, 1.0)


## chi finisce contro una nave esplode lì
func _contro_le_navi() -> void:
	if navi.is_empty():
		return
	for a: Aereo in aerei:
		if a.pos.y > 60.0 or a.modello is Rullaggio or not (a.danni as Danni).presente():
			continue
		for n: Nave in navi:
			if n.taglia(a.pos - a.vel * DT, a.pos) >= 0.0:
				(a.danni as Danni).esplodi(a, _ev)
				break


func _cade(x: Installazione, chi: int) -> void:
	if chi != giocatore.id:
		bot_ha_finito(x)
	var e: Evento = evento(Evento.Tipo.ESPLOSIONE, x.pos, x.id, chi)
	e.nome = x.tipo
	e.forza = 3.0
	_brucia(x)


## una pallottola nel terreno: se lì c'è qualcosa che si può mitragliare, conta
## sul mare contano solo le raffiche di chi gioca sui mezzi da sbarco nemici: i colpi persi nei duelli non li affondano
func _mitragliata(dove: Vector3, da: int, in_mare: bool = false) -> void:
	for x: Installazione in installazioni.values():
		if in_mare and not (x is Veicolo and x.squadra != giocatore.squadra):
			continue
		if x.raffiche_per_cadere > 0 and x.vivo and Compiti.piano(x.pos, dove) <= x.raggio and x.mitragliata(da, passo_n, da == giocatore.id or bot_puo_finire(x)):
			_cade(x, da)


func _brucia(x: Installazione) -> void:
	var e: Evento = evento(Evento.Tipo.INCENDIO, x.pos, x.id)
	e.nome = x.brucia
	e.forza = 1.0


## lo scoppio di un proiettile contraereo: si vede sempre, fa male solo da vicino
func scoppio_flak(dove: Vector3, raggio: float, di: int, a_tutti: bool) -> void:
	evento(Evento.Tipo.SCOPPIO_FLAK, dove).forza = raggio
	for a: Aereo in aerei:
		if not a.vivo or (a.squadra == di and not a_tutti):
			continue
		var d: float = (a.pos - dove).length()
		if d < raggio:
			if a == giocatore:
				da_terra(true)
			else:
				(a.danni as Danni).schegge(a, 150.0 * (1.0 - d / raggio), _ev, caso)


## un colpo o uno scoppio di navi, terra o aeroporti è arrivato a chi gioca: è l'unica via per cui gli fanno danno
func da_terra(scoppio: bool) -> void:
	esposizione.tira(secondi())
	var d: Danni = giocatore.danni as Danni
	if giocatore.vivo and not d.intoccabile and esposizione.ferisce(scoppio, caso):
		d.schegge(giocatore, esposizione.punti, _ev, caso)


## chi gioca cambia «Danni dei nemici» a partita in corso
func metti_danni(attivi: bool) -> void:
	(giocatore.danni as Danni).intoccabile = not attivi


# ---- eventi ----

## un evento nuovo in questo passo
func evento(tipo: Evento.Tipo, p: Vector3, chi: int = -1, da: int = -1) -> Evento:
	var e: Evento = Evento.new(tipo, p)
	e.chi = chi
	e.da = da
	eventi.append(e)
	return e


## dalla coda interna del combattimento agli Evento che leggono effetti, audio, radio e interfaccia
func _traduci() -> void:
	for n: int in _ev.quanti():
		var k: int = _ev.indice(n)
		var chi: int = _ev.aereo[k]
		var da: int = _ev.altro[k]
		var e: Evento = null
		match _ev.tipo[k]:
			Eventi.Tipo.SPARO:
				e = evento(Evento.Tipo.SPARO, _ev.posizione[k], chi)
				e.nome = armi.elenco[_ev.parte[k]].chiave
				e.forza = 0.0
				# il tracciante arriva subito dopo, dallo stesso colpo
				if n + 1 < _ev.quanti() and _ev.tipo[_ev.indice(n + 1)] == Eventi.Tipo.TRACCIANTE:
					e.forza = 1.0
			Eventi.Tipo.IMPATTO:
				e = evento(Evento.Tipo.COLPO_AEREO, _ev.posizione[k], chi, da)
				e.nome = StringName(Sagome.NOMI_PARTI[_ev.parte[k]])
				e.forza = _ev.intensita[k]
				if da >= 0 and _per_id.has(chi) and _per_id[chi].pilota != null:
					(_per_id[chi].pilota as PilotaIA).colpito(da)
			Eventi.Tipo.PEZZO_STACCATO:
				e = evento(Evento.Tipo.PEZZO_PERSO, _ev.posizione[k], chi, da)
				e.nome = _pezzo(_ev.parte[k], _ev.lato[k])
			Eventi.Tipo.FUMO:
				# uno quando comincia, cambia o finisce
				if _fumo_detto.get(chi, -1) == _ev.parte[k] and _ev.intensita[k] > 0.05:
					continue
				_fumo_detto[chi] = _ev.parte[k]
				e = evento(Evento.Tipo.FUMO, _ev.posizione[k], chi)
				e.nome = [&"bianco", &"vapore", &"olio", &"nero"][_ev.parte[k]]
				e.forza = _ev.intensita[k] if _ev.intensita[k] > 0.05 else 0.0
			Eventi.Tipo.PERDITA:
				e = evento(Evento.Tipo.PERDITA, _ev.posizione[k], chi)
				e.forza = _ev.intensita[k]
			Eventi.Tipo.INCENDIO:
				e = evento(Evento.Tipo.INCENDIO, _ev.posizione[k], chi, da)
				e.nome = &"serbatoio" if _ev.parte[k] == Sagome.Parte.SERBATOIO else &"motore"
				e.forza = maxf(_ev.intensita[k], 0.1)
			Eventi.Tipo.INCENDIO_SPENTO:
				e = evento(Evento.Tipo.INCENDIO, _ev.posizione[k], chi)
				e.nome = &"serbatoio" if _ev.parte[k] == Sagome.Parte.SERBATOIO else &"motore"
				e.forza = 0.0
			Eventi.Tipo.ESPLOSIONE:
				e = evento(Evento.Tipo.ESPLOSIONE, _ev.posizione[k], chi, da)
				e.nome = &"aereo"
				e.forza = COLPI_BOTTO
			Eventi.Tipo.SPLASH, Eventi.Tipo.IMPATTO_TERRA:
				var mare: bool = _ev.tipo[k] == Eventi.Tipo.SPLASH
				if chi >= 0:
					e = evento(Evento.Tipo.SCHIANTO_MARE if mare else Evento.Tipo.SCHIANTO_TERRA, _ev.posizione[k], chi, da)
					e.forza = _ev.intensita[k]
				else:
					e = evento(Evento.Tipo.COLPO_MARE if mare else Evento.Tipo.COLPO_TERRA, _ev.posizione[k], -1, da)
					e.forza = 12.7
					if da >= 0 and (not mare or da == giocatore.id):
						_mitragliata(_ev.posizione[k], da, mare)
			Eventi.Tipo.GRIPPAGGIO:
				e = evento(Evento.Tipo.MOTORE_FERMO, _ev.posizione[k], chi)
			Eventi.Tipo.COLLISIONE:
				e = evento(Evento.Tipo.COLLISIONE, _ev.posizione[k], chi, da)
			Eventi.Tipo.FUORI_COMBATTIMENTO:
				e = evento(Evento.Tipo.ABBATTUTO, _ev.posizione[k], chi, da)
				_e_caduto(chi, da)
			_:
				continue          # SCINTILLE, TRACCIANTE e PILOTA_COLPITO sono già dentro gli altri
		e.verso = _ev.direzione[k]
		e.vel = _ev.velocita[k]
	_ev.svuota()
	for i: int in colpi.nave_quale.size():
		var e: Evento = evento(Evento.Tipo.COLPO_NAVE, colpi.nave_dove[i], navi[colpi.nave_quale[i]].id, colpi.nave_da[i])
		e.verso = colpi.nave_verso[i]
		e.forza = 12.7
		if resistenza_nuova and colpi.nave_da[i] == giocatore.id:
			_raffica_su_nave(navi[colpi.nave_quale[i]], colpi.nave_dove[i])
	for e: Evento in eventi:
		storia.ascolta(e, self)
		conto.ascolta(e, self)


func _pezzo(parte: int, lato: int) -> StringName:
	var fianco: String = "_dx" if lato > 0 else ("_sx" if lato < 0 else "")
	match parte:
		Sagome.Parte.ALA_RADICE, Sagome.Parte.ALA_ESTERNA: return StringName("ala" + fianco)
		Sagome.Parte.ALETTONE: return StringName("alettone" + fianco)
		Sagome.Parte.CODA: return &"coda"
		Sagome.Parte.TIMONE: return &"timone"
		Sagome.Parte.EQUILIBRATORE: return StringName("equilibratore" + fianco)
	return StringName(Sagome.NOMI_PARTI[parte])


func _e_caduto(id: int, da: int) -> void:
	var g: GruppoMissione = gruppi[_gruppo_di[id]]
	g.caduti[id] = gruppo_di(da)
	var d: Danni = _per_id[id].danni as Danni
	if d.presente() and d.piloti_vivi > 0 and id != giocatore.id and caso.numero() < 0.55:
		_lancio[id] = passo_n + int(caso.tra(1.2, 3.5) / DT)


# ---- domande e ordini della missione ----

func aereo_di(id: int) -> Aereo:
	return _per_id.get(id)


## col volo arcade basta lasciare i comandi; col modello a forze un aereo lasciato a sé stesso scende, e un filmato dura 15 secondi
func tieni_dritto(c: ComandiVolo) -> void:
	c.azzera()
	if giocatore.vivo and giocatore.modello is VoloFisico:
		ManoFisica.dritto(giocatore, c, mondo)


func gregari_in_ascolto() -> int:
	return Ordini.gregari(self).size()


func basso_apposta() -> bool:
	return giocatore.comandi.automatico and secondo.basso_apposta()


func velocita_di_sgancio() -> Vector3:
	return _aiuta_la_bomba() if giocatore.carico_rimasto > 0 else giocatore.vel


## il gruppo (o il bersaglio) a cui appartiene un id; «» se nessuno
func gruppo_di(id: int) -> StringName:
	return _gruppo_di.get(id, &"")


func primo_di(gruppo: StringName) -> Aereo:
	var g: GruppoMissione = gruppi.get(gruppo)
	return g.primo() if g != null and g.in_volo else null


## gli aerei di un gruppo che volano adesso
func in_scena(gruppo: StringName) -> Array[Aereo]:
	var t: Array[Aereo] = []
	var g: GruppoMissione = gruppi.get(gruppo)
	if g != null and g.in_volo:
		for a: Aereo in g.membri:
			if a.vivo and not g.tolto.has(a.id):
				t.append(a)
	return t


func nemici_di(squadra: int) -> Array[Aereo]:
	var t: Array[Aereo] = []
	for a: Aereo in aerei:
		if a.vivo and a.squadra != squadra:
			t.append(a)
	return t


func mezzi_di(nome: StringName) -> Array[Mezzo]:
	var t: Array[Mezzo] = []
	t.append_array(in_scena(nome))
	if per_nave.has(nome) and in_piedi(nome):
		t.append(per_nave[nome])
	if schiera.conosce(nome):
		t.append_array(schiera.in_piedi(nome))
	return t


## ciò che serve al copilota: gli obiettivi scritti nella missione e la zona
func obiettivi() -> Array:
	return _dati.get("obiettivi", [])


## se quel nome è un luogo scritto nella missione (per il copilota)
func ha_punto(nome: String) -> bool:
	return _punti.has(nome)


func centro() -> Vector3:
	return _centro


func raggio() -> float:
	return _raggio


## gli eventi di questo passo, ancora da tradurre
func coda_eventi() -> Eventi:
	return _ev


## una nave o una cosa a terra
func bersaglio(nome: StringName) -> Mezzo:
	return per_nave[nome] if per_nave.has(nome) else installazioni.get(nome)


## dove sarà un bersaglio fra tanti secondi: una nave si muove
func anticipo(nome: StringName, secondi_dopo: float) -> Vector3:
	var p: Vector3 = luogo(nome)
	return p + per_nave[nome].vel * secondi_dopo if per_nave.has(nome) else p


## il posto da cui comincia chi gioca, se la missione lo dice (0 = ai comandi): lo chiedono i comandi, così resta scritto nel replay
func posto_iniziale() -> int:
	var nome: StringName = StringName((_dati.get("giocatore", {}) as Dictionary).get("posto", ""))
	for i: int in postazioni.posti.size():
		if postazioni.posti[i].nome == nome:
			return i + 1
	return 0


## dov'è un gruppo, un punto o un bersaglio. (INF, 0, 0) se non c'è più
## vero se è un punto scritto nella missione, non un aereo, una nave o un'installazione
func punto_di_missione(nome: StringName) -> bool:
	return _punti.has(String(nome)) and not (gruppi.has(nome) or per_nave.has(nome) or installazioni.has(nome))


func luogo(nome: StringName) -> Vector3:
	if gruppi.has(nome):
		var a: Aereo = primo_di(nome)
		return a.pos if a != null else Vector3(INF, 0.0, 0.0)
	if installazioni.has(nome):
		return installazioni[nome].pos
	if per_nave.has(nome):
		var n: Nave = per_nave[nome]
		return Vector3(n.pos.x, n.ponte() * 0.5, n.pos.z) if n.vivo else Vector3(INF, 0.0, 0.0)
	if _punti.has(String(nome)):
		return Campagna.punto(_punti[String(nome)])
	if nome == &"partenza":
		return inizio_giocatore
	push_error("luogo sconosciuto: " + nome)
	return Vector3(INF, 0.0, 0.0)


## distanza sul piano fra i due più vicini; NAN se uno dei due non ha più nessuno
func distanza(uno: StringName, altro: StringName) -> float:
	var a: Array[Vector3] = _posti(uno)
	var b: Array[Vector3] = _posti(altro)
	var d: float = INF
	for p: Vector3 in a:
		for q: Vector3 in b:
			d = minf(d, Compiti.piano(p, q))
	return NAN if is_inf(d) else d


func _posti(nome: StringName) -> Array[Vector3]:
	var t: Array[Vector3] = []
	if gruppi.has(nome):
		for a: Aereo in in_scena(nome):
			t.append(a.pos)
	else:
		t.append(luogo(nome))
	return t


func vivi(gruppo: StringName) -> int:
	if per_nave.has(gruppo):
		return int(in_piedi(gruppo))
	if schiera.conosce(gruppo):
		return schiera.vivi(self, gruppo)
	return (gruppi[gruppo] as GruppoMissione).vivi()


func attivi(gruppo: StringName) -> int:
	if per_nave.has(gruppo):
		return int(in_piedi(gruppo))
	return (gruppi[gruppo] as GruppoMissione).attivi()


func abbattuti(gruppo: StringName, da: StringName) -> int:
	return (gruppi[gruppo] as GruppoMissione).abbattuti(da)


func salute(chi: StringName) -> float:
	if per_nave.has(chi):
		return per_nave[chi].integrita
	return (gruppi[chi] as GruppoMissione).salute()


func ordigni_di(gruppo: StringName) -> int:
	var n: int = 0
	for o: Ordigno in ordigni:
		if o.gruppo == gruppo:
			n += 1
	return n


func in_piedi(nome: StringName) -> bool:
	return not per_nave[nome].affonda if per_nave.has(nome) else installazioni[nome].vivo


func ordina(gruppo: StringName, compito: Dictionary) -> void:
	if per_nave.has(gruppo):
		var n: Nave = per_nave[gruppo]
		n.compito = compito
		if compito.has("rotta"):                         # la missione le dà una rotta nuova: ci va con il timone, non di colpo
			n.rotta_ordinata = Navigazione._giro(float(compito["rotta"]) * Numeri.GRADI)
		return
	(gruppi[gruppo] as GruppoMissione).assegna(compito, passo_n)


## `accanto` = { a, scarto }: comincia dove è adesso quell'aereo, sulla sua rotta; `arriva` = { a, m, gradi, su }: a quella distanza da lui,
## rivolto verso di lui (tutt'e due dal formato 11). Senza, dove dice la missione
func entra(gruppo: StringName, accanto: Dictionary = {}, arriva: Dictionary = {}) -> void:
	var g: GruppoMissione = gruppi[gruppo]
	if not g.in_volo:
		if not accanto.is_empty():
			_porta_accanto(g, accanto)
		g.in_volo = true
		g.da = passo_n
		if not arriva.is_empty():
			_arriva(g, arriva)
		_sul_ponte(g)
		aerei.append_array(g.membri)


## tutto il gruppo in formazione, tanti metri avanti, a destra e in su rispetto alla rotta di adesso di quell'aereo, e sulla stessa rotta. Se quello
## non c'è più il gruppo resta alla sua partenza di riserva; i monti non se lo mangiano
func _porta_accanto(g: GruppoMissione, accanto: Dictionary) -> void:
	var chi: Aereo = primo_di(StringName(accanto["a"]))
	if chi == null:
		return
	var f: Vector3 = Vector3(chi.vel.x, 0.0, chi.vel.z)
	f = f.normalized() if f.length_squared() > 1.0 else verso_iniziale
	var s: Vector3 = Campagna.punto(accanto["scarto"])
	var p: Vector3 = chi.pos + f * s.x + f.cross(Vector3.UP) * s.y + Vector3.UP * s.z
	p.y = maxf(p.y, mondo.quota_suolo(p.x, p.z) + ENTRA_SOPRA)
	g.sq.capo.metti(p, f, g.velocita)
	g.sq.schiera()
	g.inizio = p
	for a: Aereo in g.membri:
		(a.pilota as PilotaIA).casa = p


func esce(a: Aereo, g: GruppoMissione) -> void:
	g.togli(a)
	aerei.erase(a)


func proteggi(gruppo: StringName, fino: float, salute_minima: float) -> void:
	var g: GruppoMissione = gruppi[gruppo]
	g.protetto_fino = fino
	g.salute_minima = salute_minima


## la missione dice che cadono: gli ultimi della formazione, come li avesse colpiti chi hanno in coda
func abbatti(gruppo: StringName, quanti: int, paracadute: bool) -> void:
	var g: GruppoMissione = gruppi[gruppo]
	for i: int in range(g.membri.size() - 1, -1, -1):
		var a: Aereo = g.membri[i]
		if quanti <= 0:
			return
		if not a.vivo or g.tolto.has(a.id):
			continue
		quanti -= 1
		_condannati[a.id] = true                             # solo lui: ai compagni la protezione resta (op3-g1, op4-g1: una perdita scritta ne portava dietro altre due)
		var chi: int = -1
		var vicino: float = 1500.0
		for o: Aereo in nemici_di(a.squadra):
			var d: float = (o.pos - a.pos).length()
			if d < vicino:
				vicino = d
				chi = o.id
		(a.danni as Danni).abbatti(a, chi, _ev)
		if paracadute:
			_lancio[a.id] = passo_n + int(2.0 / DT)


## la missione dice che hanno un serbatoio bucato
func perde(gruppo: StringName, al_secondo: float) -> void:
	for a: Aereo in gruppi[gruppo].membri:
		if a.vivo:
			(a.danni as Danni).buca(al_secondo)


## la missione ferma un motore ai bimotori del gruppo: da lì in poi spingono la metà
func pianta(gruppo: StringName) -> void:
	for a: Aereo in gruppi[gruppo].membri:
		if a.vivo:
			(a.danni as Danni).pianta()


## una bomba a segno messa dalla storia
func colpisci(nome: StringName, da: int) -> void:
	if per_nave.has(nome):
		var n: Nave = per_nave[nome]
		if n.immersa():          # la salva partita prima che si immergesse finisce in mare
			return
		var dove: Vector3 = n.pos + n.assetto * Vector3(n.larga() * caso.tra(-0.3, 0.3), n.ponte(), n.lunga() * caso.tra(-0.35, 0.35))
		var b: Evento = evento(Evento.Tipo.SCOPPIO_BOMBA, dove, n.id, da)
		b.nome = &"nave"
		_nave_presa(n, 1, dove, da)
		return
	var x: Installazione = installazioni.get(nome)
	if x == null:
		return
	var e: Evento = evento(Evento.Tipo.SCOPPIO_BOMBA, x.pos, x.id, da)
	e.nome = &"terra"
	if x.colpita(da == giocatore.id or da < 0 or bot_puo_finire(x)):
		_cade(x, da)
