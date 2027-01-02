class_name Effetti
extends Node3D
## Gli effetti del combattimento. Ascolta gli Evento della simulazione e li fa vedere; non decide niente e non chiede niente.
##   evento(e)                              ogni Evento, in ordine (lo chiama ScenaVolo)
##   lancia(tipo, pos, verso, scala) -> id  un effetto a mano, per filmati e prove; i tipi sono in scoppi/ricette.gd
##   spegni(id)                             un incendio smette di bruciare
##   svuota()
##   mostra(cosa, dove)                     prima di volare, in una vista nascosta: disegna una volta ciò che comparirà solo in battaglia
## Posizioni in coordinate vere, sempre. Documento: docs/godot/g1/effetti/LEGGIMI.md

const COLPO_GROSSO: float = 0.45          ## energia del colpo (1 = un 20 mm Hispano) da cui si vede scoppiare come una granata
const PIU_GRANDE: Vector2 = Vector2(4.5, 2.0)      ## quanto può crescere da lontano un centro del giocatore, e quello di un altro
const STRAPPO: float = 0.7                ## secondi: su uno stesso aereo pezzetti, fumo e granate non si vedono più spesso di così
const RIMBALZI: float = 0.1              ## quanti colpi a segno schizzano via dalla lamiera, ancora accesi
const SCIA_PEZZI_S: float = 1.8            ## secondi di fumo dietro i pezzi grossi di un aereo saltato in aria
const SCIA_PEZZI: Vector2i = Vector2i(3, 2)         ## quanti pezzi la lasciano: al computer e sul telefono
const SCIA_PEZZI_VISTA_M: float = 1500.0
const FUOCO_SUL_MARE: float = 28.0        ## secondi di carburante acceso dopo un tuffo
const FUOCO_A_TERRA: float = 90.0
const DEPOSITI: Array[StringName] = [&"deposito_carburante", &"serbatoi_carburante"]    ## saltano con le secondarie a catena
const SPRUZZI: Array[StringName] = [&"bomba_mare", &"siluro", &"tuffo", &"granata_mare"]      ## a volarci attraverso, bagnano il parabrezza
const GRANATE: Array[Color] = [Color(1.0, 0.36, 0.54), Color(0.34, 0.68, 0.40), Color(1.0, 0.74, 0.22), Color(0.88, 0.24, 0.18), Color(0.58, 0.36, 0.90)]   ## il colorante delle granate giapponesi, uno per nave [tinte da tarare a occhio]
const FUORI_DAL_MARE: PackedStringArray = ["punta_sx", "punta_dx", "ala_sx", "deriva", "piano_dx", "alettone_dx"]      ## ciò che un tuffo butta in aria

## ciò che nessuno scoppio, scia o sparo di prova fa vedere. Un materiale disegnato la prima volta va compilato, e nel browser il gioco intanto
## è fermo: un shader nuovo in effetti/ o lo disegna uno di questi nomi o le prove si fermano (prova_browser.gd)
const NON_SI_VEDE: float = -1.0e12
## Colpi che si VEDONO al secondo, per aereo e per arma (Davide, 23/12: «l'aereo spara molto velocemente, non riesco a capire che sta succedendo»).
## La simulazione ne conta di più e i danni restano quelli: si disegna una botta per volta (vampa e tracciante, a coppie se sparano le due ali)
## e il suono tiene lo stesso ritmo. La contraerea si vede tutta.
const COLPI_VISTI: Dictionary[StringName, float] = {&"usa_50": 10.0, &"usa_30": 10.0, &"giappone_77": 10.0, &"giappone_20": 6.0, &"usa_20": 6.0}
## Navi e armi a terra: quanti colpi dello stesso tiratore stanno in cielo insieme, al massimo (Davide, 25/12: «ogni nave ne fa partire tipo 4-5 max
## in base a quanto sono grandi», e meno fitti anche da terra). Il nucleo ne conta di più (colpi a segno, suono): qui se ne disegnano solo questi
const IN_CIELO_NAVE: Dictionary[StringName, int] = {&"portaerei": 5, &"corazzata": 5, &"incrociatore": 4, &"cacciatorpediniere": 3}
const IN_CIELO_ALTRI: int = 2              ## trasporti e petroliere
const IN_CIELO_TERRA: int = 1              ## ogni postazione a terra (Davide, 29/12: «un po' meno i traccianti di ciò che arriva da terra»)
## Davide, 29/12: «vedi i lampi, poi magari solo la linea un po' prima che arrivi verso la tua posizione». Di un colpo di navi e terra il lampo
## si vede sempre; la linea solo nell'ultima metà del volo, e mai per più di questi secondi: così il posto si libera e il ritmo raddoppia
const LINEA_S: float = 1.1
const VOLO_ALTRI_S: float = 2.2            ## durata del volo di un colpo che non viene verso chi gioca (dove arriva qui non si sa)
const PASSA_S: float = 0.12                ## la linea continua un attimo oltre chi gioca: gli passa accanto, non si ferma a mezz'aria
const CORTINA_DA_M: float = 700.0        ## oltre questi metri da chi guarda uno scoppio contraereo è un punto della cortina
const FUMATA_CRESCE: float = 1.7         ## da lontano la fumata di un cannone delle portaerei si disegna più grande, se no non si vede
const SCOPPIO_INTERO_M: float = 260.0    ## più vicino di così lo scoppio è un effetto intero, con schegge e luce
const SCOPPIO_NELLA_CORTINA: float = 0.3 ## le particelle della cortina sono grandi per vedersi a 5 km: qui tornano grandi come nell'effetto intero
## (29/12) la contraerea come nella scena del ponte di «Devotion». Chi vola basso si vede cadere i colpi attorno: file di schizzi
## nell'acqua (sabbia sulla terra) davanti e di lato, mai sul mirino. Solo da vedere: sono i colpi che il nucleo ha già sparato e mancato
const SCHIZZI_FINO_A: Vector2 = Vector2(35.0, 120.0)    ## m di quota: tutti sotto la prima, nessuno sopra la seconda
const SCHIZZI_OGNI: float = 0.07                        ## s fra due schizzi, con quante navi si vuole
const SCHIZZI_AVANTI: Vector2 = Vector2(45.0, 260.0)    ## m davanti a lui
const SCHIZZI_DI_LATO: Vector2 = Vector2(9.0, 70.0)     ## m di lato
const DA_MOSTRARE: Array[StringName] = [&"scie", &"feriti", &"rottami", &"monconi", &"siluri", &"notte", &"rovescio", &"gocce", &"veicoli", &"fari", &"scarichi"]

var armi: ArmiViste = ArmiViste.new()
var scoppi: Scoppi = Scoppi.new()
var traccianti: Traccianti = Traccianti.new()
var nastri: Nastri = Nastri.new()
var aerei: EffettiAerei = EffettiAerei.new()
var luci: LuciLampo = LuciLampo.new()
var chiazze: Chiazze = Chiazze.new()
var scie: ScieMare = ScieMare.new()
var navi: EffettiNavi = EffettiNavi.new()
var sommergibili: EffettiSommergibili = EffettiSommergibili.new()
var terra: EffettiTerra = EffettiTerra.new()
var notte: EffettiNotte = EffettiNotte.new()
var rovesci: Rovesci = Rovesci.new()
var vetro: GocceVetro = GocceVetro.new()
var rottami: Rottami = Rottami.new()
var danni: DanniVisibili = DanniVisibili.new()
var veicoli: VeicoliVisti = VeicoliVisti.new()          ## carri e jeep veri degli agenti (agenti/)
var viste: Dictionary[int, VistaMezzo] = {}        ## i mezzi in scena: lo stesso dizionario di ScenaVolo
var _scena: ScenaVolo
var granate_colorate: bool = false       ## vedi colore_granata
var _leggero: bool = false
var _isole: Node
var _cielo: Node
var _da_spegnere: Dictionary[int, float] = {}      ## id -> ora del mondo
var _tipi: Dictionary[int, Rottami.Tipo] = {}      ## il modello tagliato di ogni aereo visto: resta anche quando l'aereo non c'è più
var _interi: Dictionary[int, int] = {}             ## per chi ha perso qualcosa: i pezzi che ha ancora
var _schizzi: Array[Vector4] = []                  ## colpi di navi e terra che cadono attorno a chi gioca: (ora del mondo, avanti, di lato, grandezza)
var _ultimo_schizzo: float = -1.0e12
var _arrivi: Array[Array] = []                     ## pezzi in volo: [ora del mondo, dove, raggio, è terra]
var _scie_pezzi: Array[Array] = []                 ## pezzi che fumano: [scoppio, pezzo, ora di nascita, chiave del nastro]
var _scie_pezzi_n: int = 0
var _siluri: Dictionary[int, bool] = {}            ## quelli che corrono e di cui si è vista la sagoma in scena
var _fumano: Dictionary[int, bool] = {}       ## i razzi col motore acceso
var _strappi: Dictionary[int, float] = {}             ## chi è colpito -> quando gli si è visto l'ultimo strappo
var _batterie: Array[Batteria] = []                   ## le contraeree della partita: è la loro lista, non si tocca
var _botte: Dictionary[Vector2i, float] = {}        ## per (aereo, mazzo di canne): quando può partire la prossima raffica disegnata
var _in_cielo: Dictionary[int, PackedFloat64Array] = {}   ## per tiratore (nave o postazione a terra): quando sparisce ogni sua linea
var _alza: Dictionary[int, float] = {}                   ## per aereo raso: quando alza il prossimo sbuffo
var _ultima: Dictionary[int, float] = {}                 ## e quando è comparsa l'ultima
var _primo_passo: int = -1                         ## il primo passo di simulazione di questo fotogramma


var registro: RegistroEffetti = RegistroEffetti.new()      ## di ogni scoppio e schizzo, l'evento che l'ha causato


func _init() -> void:
	veicoli.scoppi = scoppi
	scoppi.annota = registro.nato
	registro.a_voce = "--registro-effetti" in OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		registro.a_voce = registro.a_voce or String(JavaScriptBridge.get_interface("location").search).contains("registro=1")
	for n: Node3D in [chiazze, scie, terra, nastri, scoppi, aerei, navi, traccianti, rottami, luci, notte, rovesci, veicoli]:
		add_child(n)
	aerei.scoppi = scoppi
	aerei.nastri = nastri
	navi.scoppi = scoppi
	navi.chiazze = chiazze
	navi.lancia = lancia
	navi.lampi = luci
	terra.metti_scoppi(scoppi)
	terra.chiazze = chiazze
	terra.lancia = lancia
	terra.suolo = _suolo
	rottami.fisica.quota = _quota_vera
	rottami.fisica.navi = _navi_in_scena
	notte.lampi = luci
	notte.fuochi = [terra, navi, aerei]


## la vernice bucata degli aerei colpiti è di `danni`: prima che se ne vada, ognuno riprende la sua. Se no resta addosso a un aereo una vernice
## che non c'è più, e Godot protesta («Parameter "material" is null», 24/12: capitava chiudendo la Battaglia aperta)
func _exit_tree() -> void:
	danni.svuota()


func imposta_profilo(p: ProfiloGrafico) -> void:
	_leggero = p.leggero()
	aerei.imposta_profilo(p)
	scoppi.imposta_profilo(p)
	traccianti.imposta_profilo(p)
	nastri.imposta_profilo(p)
	luci.imposta_profilo(p)
	navi.imposta_profilo(p)
	terra.imposta_profilo(p)
	notte.imposta_profilo(p)
	chiazze.imposta_profilo(p)
	scie.imposta_profilo(p)
	danni.imposta_profilo(p)
	rottami.imposta_profilo(p)
	_tipi.clear()


func imposta_camera(c: Camera3D) -> void:
	scoppi.imposta_camera(c)
	luci.camera = c
	aerei.imposta_camera(c)
	navi.imposta_camera(c)
	terra.imposta_camera(c)
	notte.imposta_camera(c)
	rovesci.camera = c


func imposta_scena(s: ScenaVolo) -> void:
	_scena = s
	metti_viste(s.viste)
	_isole = s.pezzi.get(&"isole")
	chiazze.metti_oceano(s.pezzi.get(&"oceano"))
	_cielo = s.pezzi.get(&"cielo")
	rovesci.nuvole = s.pezzi.get(&"nuvole")
	if not Sessione.partita_iniziata.is_connected(_partita_iniziata):
		Sessione.partita_iniziata.connect(_partita_iniziata)
		Sessione.partita_chiusa.connect(svuota)


func metti_viste(v: Dictionary[int, VistaMezzo]) -> void:
	viste = v
	aerei.viste = v
	navi.viste = v
	terra.viste = v
	notte.viste = v


func _partita_iniziata(p: Partita) -> void:
	svuota()
	aerei.giocatore = p.giocatore.id if p.giocatore != null else -1
	var ambiente: Dictionary = p.ambiente if not p.ambiente.is_empty() else (_scena.missione.get("ambiente", {}) if _scena != null else {})
	terra.sfondo(ambiente.get("fumi", []))
	rovesci.prepara(ambiente)
	granate_colorate = ambiente.get("granate_colorate", false)
	notte.prepara(p)
	DanniVisibili.prepara_maglie(maglie_di(p, rottami.telefono))
	_batterie = (p as Battaglia).batterie if p is Battaglia else ([] as Array[Batteria])


## le maglie tagliate di tutti gli aerei che la partita può far volare: chi c'è già e i gruppi che aspettano. Fatte qui, col sipario
## giù, l'arrivo di un'ondata non ferma più il gioco
static func maglie_di(p: Partita, telefono: bool) -> PackedStringArray:
	var aerei_tutti: Array[Aereo] = []
	if p != null:
		aerei_tutti.append_array(p.aerei)
	if p is Battaglia:
		for g: GruppoMissione in (p as Battaglia).elenco:
			aerei_tutti.append_array(g.membri)
	var vie: PackedStringArray = []
	for a: Aereo in aerei_tutti:
		var s: SchedaMezzo = SchedaMezzo.di(a.tipo)
		if s != null:
			var via: String = Rottami.via_maglia(s.id, telefono, ResourceLoader.exists)
			if ResourceLoader.exists(via) and not via in vie:
				vie.append(via)
	return vie


## il giocatore è altrove: scoppi, scie e pioggia dell'altro posto non lo seguono. I guasti del suo aereo sì
func stacco(p: Partita) -> void:
	for x: Node3D in [scoppi, traccianti, nastri, luci, chiazze, scie]:
		x.call(&"svuota")
	_arrivi.clear()
	_schizzi.clear()
	_botte.clear()
	_in_cielo.clear()
	_ultima.clear()
	_alza.clear()
	_strappi.clear()
	terra.sfondo(p.ambiente.get("fumi", []))
	rovesci.svuota()
	rovesci.prepara(p.ambiente)


func svuota() -> void:
	scoppi.svuota()
	traccianti.svuota()
	nastri.svuota()
	_scie_pezzi.clear()
	aerei.svuota()
	navi.svuota()
	terra.svuota()
	notte.svuota()
	rovesci.svuota()
	vetro.svuota()
	luci.svuota()
	chiazze.svuota()
	scie.svuota()
	_siluri.clear()
	_fumano.clear()
	danni.svuota()
	rottami.svuota()
	_tipi.clear()
	_interi.clear()
	_arrivi.clear()
	_schizzi.clear()
	_botte.clear()
	_in_cielo.clear()
	_ultima.clear()
	_alza.clear()
	_strappi.clear()
	_da_spegnere.clear()
	registro.svuota()


## i nomi sono in DA_MOSTRARE, uno per fotogramma; serve un aereo in `viste`, uno solo: lo shader è lo stesso per tutti. Poi si butta via tutto
func mostra(cosa: StringName, dove: Vector3) -> void:
	var sul_mare := Vector3(dove.x, 0.0, dove.z * 3.0)
	match cosa:
		&"scie": nastri.mostra(dove)
		&"feriti", &"rottami", &"monconi":
			for chi: int in viste:                   # tutti i modelli della partita, dentro la barra di attesa
				danni.conosci(_tipo(chi))
			for chi: int in viste:
				var t: Rottami.Tipo = _tipo(chi)
				if t == null:
					continue
				viste[chi].visible = true          # l'attesa nasconde chi ha già disegnato
				if cosa == &"feriti":
					danni.brucia(viste[chi], t, &"fusoliera", 0.6)
				elif cosa == &"rottami":
					rottami.esplodi(t, Transform3D(Basis.IDENTITY, dove), Vector3.ZERO, chi, t.tutti(), 0.2)
				else:
					danni.perdi(viste[chi], t, pezzi_di(&"ala_sx", Vector3.LEFT, t.apertura))
				break
			rottami.fotogramma()
			danni.fotogramma()
		&"siluri":
			chiazze.prendi_onde(scie.materiale)
			scie.corre(-1, sul_mare, Vector3.RIGHT * 20.0)
			scie.fotogramma()
		&"notte", &"fari":                       # «fari» si prepara sempre: su Safari le luci nascevano in volo anche in una partita di giorno
			notte.luci.comincia()
			notte.luci.alone(dove, 6.0, 1.0, LuciNotte.LAMPADA)
			notte.luci.finisci()
		&"rovescio": rovesci.mostra(sul_mare)
		&"gocce": vetro.mostra(self, dove)
		&"veicoli": veicoli.mostra(dove)
		&"scarichi":
			for chi: int in viste:
				var n: MeshInstance3D = Scarichi.metti(viste[chi])
				if n != null:
					viste[chi].visible = true
					n.visible = true
					break


func fotogramma(_delta: float) -> void:
	_primo_passo = -1
	# ciò che nasce qui non ha un evento in mano: è il seguito di uno, e il registro ne prende nota
	registro.seguito = &"aereo"
	aerei.fotogramma()
	registro.seguito = &"affondamento"
	navi.fotogramma()
	registro.seguito = &"incendio"
	terra.fotogramma()
	registro.seguito = &"raso"
	_raso()
	registro.seguito = &"scia"
	_in_acqua()
	_razzi()
	registro.seguito = &""
	luci.fotogramma()
	notte.giocatore = aerei.giocatore
	notte.fotogramma()
	rovesci.fotogramma()
	_bagna()
	registro.seguito = &"rottami"
	rottami.fotogramma()
	registro.seguito = &""
	for chi: int in viste:
		if not _tipi.has(chi):
			danni.conosci(_tipo(chi))
		Scarichi.aggiorna(viste[chi], not _leggero or chi == aerei.giocatore)      # sul telefono solo il proprio
	danni.fotogramma()
	_cadono()
	_fumano_i_pezzi()
	for a: Array in _arrivi.duplicate():
		if Mondo.tempo >= a[0]:
			_arrivi.erase(a)
			if rottami.preso(a[4], a[5]):
				continue                    # lo fa rimbalzare Jolt: lo spruzzo nasce dove tocca davvero
			scoppi.colpetto(&"terra" if a[3] else &"mare", a[1], clampf(1.2 + a[2], 1.4, 3.2), Vector3.UP, Vector3.ZERO, (a[1] as Vector3).y)
	for a: Array in rottami.fisica.colpi:
		var qui: Vector3 = Vector3(a[0].x, maxf(_suolo(a[0]), 0.0), a[0].z)
		scoppi.colpetto(&"terra" if a[2] else &"mare", qui, clampf(1.2 + a[1], 1.0, 3.2), Vector3.UP, Vector3.ZERO, qui.y)
	rottami.fisica.colpi.clear()
	for id: int in _da_spegnere.keys():
		if Mondo.tempo >= _da_spegnere[id]:
			scoppi.spegni(id)
			_da_spegnere.erase(id)


## l'acqua sul parabrezza: la pioggia che c'è attorno, o la nuvola in cui si è entrati
func _bagna() -> void:
	var vista: VistaMezzo = viste.get(aerei.giocatore)
	var in_cabina: bool = _scena != null and _scena.regia.vista == Regia.Vista.CABINA and vista != null and _scena.regia.soggetto == vista
	if _cielo != null:
		_cielo.set(&"in_cabina", in_cabina)       # lì l'acqua sta sul vetro: le righe del cielo passerebbero davanti al cruscotto
	var piove: float = smoothstep(1.35, 2.0, Mondo.livello_qui())
	if vista != null:
		piove *= 1.0 - smoothstep(Pioggia.FINE_PIOGGIA.x, Pioggia.FINE_PIOGGIA.y, vista.mezzo.pos.y)      # sopra le nuvole non piove
	if in_cabina and piove < 0.6 and rovesci.nuvole != null:
		piove = maxf(piove, 0.6 * smoothstep(0.1, 0.5, rovesci.nuvole.call(&"densita", vista.mezzo.pos)))
	vetro.fotogramma(vista, in_cabina, piove)


func lancia(tipo: StringName, pos: Vector3, verso: Vector3 = Vector3.UP, scala: float = 1.0, vel: Vector3 = Vector3.ZERO, tinta: Color = Color.WHITE) -> int:
	if RicetteScoppi.COLPETTI.has(tipo):
		scoppi.colpetto(tipo, pos, scala, verso, vel, _suolo(pos))
		return -1
	var id: int = scoppi.lancia(tipo, pos, scala, verso, vel, _suolo(pos), 0.0, tinta)
	if id < 0:
		return id
	_lascia(tipo, pos, scala)
	if tipo in SPRUZZI and viste.has(aerei.giocatore):
		vetro.schizza(1.4 - viste[aerei.giocatore].mezzo.pos.distance_to(pos) / (45.0 * maxf(scala, 0.6)))
	var r: Dictionary = RicetteScoppi.TUTTE[tipo]
	var l: Dictionary = r["lampo"] if r.has("lampo") else {}
	if not l.is_empty():
		luci.accendi(pos + Vector3.UP * 3.0 * scala, l["colore"], l["forza"], l["raggio"] * scala, l["secondi"] * pow(scala, 0.25), vel * 0.4)
	if _scena != null and float(r["scossa"]) > 0.0:
		_scena.regia.scuoti(clampf(r["scossa"] * scala, 0.0, 1.0), pos, r["raggio_scossa"] * maxf(scala, 0.6))
	return id


## Davide, 23/12: «quando ricevo i colpi della contraerea devo vibrare un po' lo schermo». Entro il raggio delle schegge la contraerea ha
## colpito (anche coi danni spenti, quando il nucleo non manda eventi); fuori si sente sempre meno fino a VICINO_CONTRAEREA
const VICINO_CONTRAEREA: float = 180.0    ## m

static func tremito(distanza: float, raggio: float) -> float:
	if distanza < raggio:
		return 0.75 + 0.25 * (1.0 - distanza / raggio)
	var f: float = 1.0 - (distanza - raggio) / maxf(VICINO_CONTRAEREA - raggio, 1.0)
	return 0.7 * f * f if f > 0.0 else 0.0


## Davide, 23/12: «quando mi avvicino alle navi devo sentire le vibrazioni chiaramente». Le armi di una nave o di terra puntate su di lui fanno
## tremare lo schermo finché sparano, di più da vicino. Il cono è largo: mirano avanti a chi vola
const SOTTO_TIRO: Vector2 = Vector2(250.0, 1100.0)    ## m: forte entro la prima distanza, niente oltre la seconda
const SOTTO_TIRO_VERSO: float = 0.96                  ## coseno: canne puntate entro 16 gradi da lui

## le canne sono puntate verso di lui
static func puntata_su(da: Vector3, verso: Vector3, lui: Vector3) -> bool:
	return verso.normalized().dot((lui - da).normalized()) >= SOTTO_TIRO_VERSO


static func sotto_tiro(da: Vector3, verso: Vector3, lui: Vector3) -> float:
	var d: float = da.distance_to(lui)
	if d >= SOTTO_TIRO.y or d < 1.0 or not puntata_su(da, verso, lui):
		return 0.0
	return lerpf(0.8, 0.5, clampf((d - SOTTO_TIRO.x) / (SOTTO_TIRO.y - SOTTO_TIRO.x), 0.0, 1.0))


func _sotto_la_contraerea(e: Evento) -> void:
	var v: VistaMezzo = viste.get(aerei.giocatore)
	if _scena != null and v != null and v.mezzo.vivo:
		_scena.regia.colpo_secco(tremito(v.mezzo.pos.distance_to(e.pos), e.forza))


# ciò che resta per terra o sull'acqua
func _lascia(tipo: StringName, pos: Vector3, scala: float) -> void:
	match tipo:
		&"bomba_mare", &"siluro": chiazze.sul_mare(pos, 30.0 * scala, 50.0)
		&"granata_mare": chiazze.sul_mare(pos, 16.0 * scala, 30.0)
		&"tuffo": chiazze.sul_mare(pos, 19.0 * scala, 34.0)
		&"fuoco_mare": chiazze.sul_mare(pos, 24.0 * scala, 150.0, 1.0)
		&"bomba_terra": chiazze.sulla_terra(pos, 15.0 * scala, 1.0, _isole)
		&"incendio":
			if _suolo(pos) > 0.05 and absf(pos.y - _suolo(pos)) < 6.0:
				chiazze.sulla_terra(pos, 9.0 * scala, 0.8, _isole)


func spegni(id: int) -> void:
	scoppi.spegni(id)


func evento(e: Evento) -> void:
	if not e.pos.is_finite():
		registro.scartati += 1
		return
	registro.causa = e
	_disegna_evento(e)
	registro.causa = null


func _disegna_evento(e: Evento) -> void:
	notte.proiettori.evento(e, viste)        # i proiettori si accendono solo ad attacco iniziato
	match e.tipo:
		Evento.Tipo.SPARO: _sparo(e)
		Evento.Tipo.COLPO_AEREO:
			traccianti.a_segno(e.da, e.pos)
			_centro(e, _sul_mezzo(e), 1.0)
			if _aereo(e.chi):
				danni.colpo(_vista(e.chi), _tipo(e.chi), _locale(e), (_vista(e.chi).mezzo.assetto.inverse() * e.verso).normalized(), e.forza >= COLPO_GROSSO)
			if e.chi == aerei.giocatore and _scena != null:
				_scena.regia.scuoti(clampf(0.12 + 0.45 * e.forza, 0.12, 0.6))
				if not _aereo(e.da):
					_scena.regia.colpo_secco(0.9)         # la mitragliera di una nave o di terra: nella missione vera 0,6 erano 2 punti, non si vedeva
		Evento.Tipo.COLPO_NAVE:
			traccianti.a_segno(e.da, e.pos)
			_centro(e, e.pos, 1.3)
		Evento.Tipo.COLPO_MARE:
			traccianti.a_segno(e.da, e.pos)
			scoppi.colpetto(&"mare", Vector3(e.pos.x, 0.0, e.pos.z), clampf(pow(e.forza / 12.7, 0.7), 0.7, 3.0), Vector3.UP, Vector3.ZERO, 0.0)
		Evento.Tipo.COLPO_TERRA:
			traccianti.a_segno(e.da, e.pos)
			scoppi.colpetto(&"terra", e.pos, 4.0 if e.nome == &"granata" else 1.0, Vector3.UP, Vector3.ZERO, e.pos.y)
		Evento.Tipo.SCOPPIO_FLAK:
			# Davide, 24/12: da lontano la cortina si deve vedere tutta. Un effetto intero occupa un posto (14 sul telefono): con dieci scoppi
			# al secondo i lontani sparivano appena nati
			var lontano: float = scoppi.distanza(e.pos)
			if lontano > SCOPPIO_INTERO_M and lontano <= CORTINA_DA_M:
				# sette al secondo per dodici secondi non stanno in 14 posti: sparivano davanti agli occhi. A mezza distanza lo stesso
				# scoppio, grande uguale, sta nel disegno della cortina, che ne tiene centinaia
				scoppi.cortina(e.pos, SCOPPIO_NELLA_CORTINA * clampf(e.forza / 15.0, 0.75, 1.8), 1)
			elif lontano > CORTINA_DA_M:
				scoppi.cortina(e.pos, clampf(e.forza / 26.0, 0.6, 1.2))
			else:
				lancia(&"flak", e.pos, Vector3.UP, clampf(e.forza / 15.0, 0.75, 1.8))
			_sotto_la_contraerea(e)
		Evento.Tipo.PERDITA:
			if _aereo(e.chi):
				aerei.perdita(e.chi, e.forza, _locale(e))
		Evento.Tipo.FUMO:
			aerei.fumo(e.chi, e.nome, e.forza, SulModello.motore(_vista(e.chi), _locale(e)) if _aereo(e.chi) else Vector3.ZERO)
			if _aereo(e.chi) and e.nome == &"olio":
				danni.olio(_vista(e.chi), _tipo(e.chi), _locale(e))
			elif _aereo(e.chi) and e.nome == &"nero":
				danni.brucia(_vista(e.chi), _tipo(e.chi), &"motore", 0.55 * e.forza)
		Evento.Tipo.MOTORE_FERMO: scoppi.colpetto(&"granata", _sul_mezzo(e), 0.8, Vector3.UP, e.vel, -1.0e6, 1.0, _pelle(e.chi))
		Evento.Tipo.INCENDIO: _incendio(e)
		Evento.Tipo.ABBATTUTO: _abbattuto(e)
		Evento.Tipo.PEZZO_PERSO: _pezzo_perso(e)
		Evento.Tipo.ESPLOSIONE:
			# un aereo che esplode esce subito dalla simulazione: la sua vista può non esserci già più
			if e.nome == &"aereo" or _aereo(e.chi):
				lancia(&"aereo", _sul_mezzo(e), Vector3.UP, clampf(e.forza, 0.5, 2.5), e.vel)
				var scoppio: int = _in_pezzi(e, e.vel)
				if scoppi.distanza(e.pos) < SCIA_PEZZI_VISTA_M:
					_scie_ai_pezzi(scoppio, _tipo(e.chi))
			elif not terra.salta(e):
				var m: Mezzo = _vista(e.chi).mezzo if _vista(e.chi) != null else null
				lancia(&"deposito" if m != null and m.tipo in DEPOSITI else &"bomba_nave", e.pos, Vector3.UP, clampf(e.forza, 0.5, 2.5), e.vel)
		Evento.Tipo.COLLISIONE:
			lancia(&"aereo", _sul_mezzo(e), Vector3.UP, 0.45, e.vel)
		Evento.Tipo.SCHIANTO_MARE: _tuffo(e)
		Evento.Tipo.SCHIANTO_TERRA: _schianto(e)
		Evento.Tipo.SCOPPIO_BOMBA: _bomba(e)
		Evento.Tipo.SILURO_IN_ACQUA:
			lancia(&"ribolle" if _sotto_acqua(e.da) else &"tuffo", Vector3(e.pos.x, 0.0, e.pos.z), Vector3.UP, 0.35)
			chiazze.prendi_onde(scie.materiale)
			scie.corre(e.chi, e.pos, e.vel)
		Evento.Tipo.RIMBALZO:
			if e.nome != &"mare":
				scoppi.colpetto(&"lamiera", e.pos, 3.0, Vector3.UP, e.vel)
			else:
				lancia(&"tuffo", Vector3(e.pos.x, 0.0, e.pos.z), Vector3.UP, 0.3)
		Evento.Tipo.SILURO_A_SEGNO: _siluro(e)
		Evento.Tipo.GRANATA: traccianti.granata(e.pos, e.vel, e.forza)
		Evento.Tipo.NAVE_AFFONDA: navi.affonda(_vista(e.chi), e.nome)
		Evento.Tipo.TOCCO: _ruote_a_terra(e)
		Evento.Tipo.SALVA_NAVE:
			var nave: Nave = _vista(e.chi).mezzo as Nave if _vista(e.chi) != null else null
			if nave != null and nave.classe == &"portaerei":
				_cannonata(alla_bocca(e.pos, e.verso, nave), e.verso, e.vel, 0.0)
			else:
				lancia(&"salva", e.pos, e.verso, clampf(e.forza, 0.5, 2.0), e.vel)


const RASO_M: Vector2 = Vector2(4.0, 24.0)       ## m sotto le ruote: fino alla prima la polvere e l'acqua si alzano al massimo, oltre la seconda niente
const RASO_VEL: Vector2 = Vector2(8.0, 75.0)     ## m/s: sotto la prima niente, dalla seconda al massimo
const RASO_LATO_M: float = 3.0                   ## m dal centro dell'aereo: davanti a chi guarda da dietro resta libero
const RASO_ALTRI: int = 3                        ## aerei vicini, oltre a quello di chi gioca, che ne alzano insieme
const RASO_VISTO_M: float = 900.0
const CANNA_TERRA_M: float = 1.5       ## m, quanto sporge la canna di una mitragliera di terra
const CANNA_GROSSA_M: float = 2.6      ## e quella di un cannone
const CARREGGIATA: float = 1.6     ## m: mezza distanza fra le due ruote principali


# le ruote toccano ponte o pista: uno sbuffo dietro ciascuna. In acqua ci pensa lo schianto
func _ruote_a_terra(e: Evento) -> void:
	var v: VistaMezzo = _vista(e.chi)
	if v == null or e.nome == &"mare":
		return
	var sotto: float = -Rullaggio.ruote(v.mezzo.tipo)
	for lato: float in [-CARREGGIATA, CARREGGIATA]:
		var dove: Vector3 = Mondo.in_simulazione(v.global_transform * Vector3(lato, sotto, 0.0))
		scoppi.colpetto(&"gomma", dove, 1.0, Vector3.UP, v.mezzo.vel, dove.y)


## il colpo in mare è di un cannone (di nave o di un carro), non una bomba caduta dal cielo
func di_cannone(e: Evento) -> bool:
	if String(e.arma).begins_with("granata"):
		return true
	var m: Mezzo = viste[e.da].mezzo if viste.has(e.da) else null
	return m is Nave or m is Veicolo


# forza 0 = non è scoppiata: un siluro rotto entrando in acqua fa solo uno spruzzo, uno arrivato a fine corsa niente
func _bomba(e: Evento) -> void:
	if e.arma == &"fine_corsa":
		scie.finisce_vicino(e.pos)      # affonda senza toccare niente: nessuno schizzo dal nulla
		return
	if e.forza <= 0.0:
		match e.nome:
			&"mare":
				if not scie.finisce_vicino(e.pos):
					lancia(&"tuffo", Vector3(e.pos.x, 0.0, e.pos.z), Vector3.UP, 0.4)
			&"terra": scoppi.colpetto(&"terra", e.pos, 3.0, Vector3.UP, Vector3.ZERO, e.pos.y)
			_: scoppi.colpetto(&"lamiera", e.pos, 3.0, Vector3.UP, e.vel)
		return
	var tipo: StringName = {&"mare": &"bomba_mare", &"profondita": &"bomba_mare", &"terra": &"bomba_terra"}.get(e.nome, &"bomba_nave")
	var in_mare: bool = tipo == &"bomba_mare"
	# chi tira è un cannone: la sua è una granata, non una bomba (lo dice l'arma, anche se la nave non è più in scena).
	# Le cariche di profondità restano cariche
	if tipo != &"bomba_terra" and e.nome != &"profondita" and di_cannone(e):
		tipo = &"granata_mare" if in_mare else &"granata_nave"
	lancia(tipo, Vector3(e.pos.x, 0.0, e.pos.z) if in_mare else e.pos, Vector3.UP, clampf(e.forza, 0.35, 2.2),
		Vector3.ZERO, colore_granata(e.da) if in_mare else Color.WHITE)


## L'acqua che si alza è bianca. Solo dove la missione lo chiede (`ambiente.granate_colorate`: Samar, dove la radio lo racconta) vale il colorante
## delle granate giapponesi, uno per nave: rosa, verde, giallo, rosso o viola. Quale nave avesse quale non è documentato: decide il suo numero
func colore_granata(chi: int) -> Color:
	var m: Mezzo = viste[chi].mezzo if viste.has(chi) else null
	return GRANATE[chi % GRANATE.size()] if granate_colorate and m is Nave and m.squadra == Mezzo.GIAPPONE else Color.WHITE


# un siluro è arrivato allo scafo. forza 0 = un tonfo e basta: quelli del 1942 spesso non scoppiavano
func _siluro(e: Evento) -> void:
	scie.finisce_vicino(e.pos)
	var fuori: Vector3 = Vector3(e.pos.x, 0.0, e.pos.z) + Vector3(e.verso.x, 0.0, e.verso.z).normalized() * 3.0     # dalla parte di chi l'ha lanciato
	if e.forza <= 0.0:
		scoppi.colpetto(&"mare", fuori, 2.2, Vector3.UP, Vector3.ZERO, 0.0)
	else:
		lancia(&"siluro", fuori, Vector3.UP, clampf(e.forza, 0.7, 1.4))


# il fumo dei razzi: esce finché il motore spinge, poi resta dov'è e si disfa
func _razzi() -> void:
	for chi: int in _fumano.keys():
		var suo: Ordigno = (viste[chi] as VistaMezzo).mezzo as Ordigno if viste.has(chi) else null
		if suo == null or suo.spinta <= 0.0:
			nastri.stacca(chi * 8 + 5, &"razzo")
			_fumano.erase(chi)
	for chi: int in viste:
		var o: Ordigno = viste[chi].mezzo as Ordigno
		if o != null and o.spinta > 0.0:
			nastri.punto(chi * 8 + 5, &"razzo", o.pos - o.avanti())
			_fumano[chi] = true


## Quanto un aereo muove ciò che ha sotto, 0..1: più è basso e veloce più ne alza. `quota` in m dal suolo o dal mare alle ruote
static func smuove(quota: float, veloce: float) -> float:
	return (1.0 - smoothstep(RASO_M.x, RASO_M.y, quota)) * clampf((veloce - RASO_VEL.x) / (RASO_VEL.y - RASO_VEL.x), 0.0, 1.0)


## Chi corre su una pista o vola raso alza polvere ai lati; sull'acqua alza una nebbiolina e lascia una striscia mossa. Sul ponte di una nave niente
func _raso() -> void:
	var altri: int = 0
	for chi: int in viste:
		var v: VistaAereo = viste[chi] as VistaAereo
		var suo: bool = chi == aerei.giocatore
		if v == null or v.mezzo == null or not v.mezzo.vivo or not suo and (altri >= RASO_ALTRI or scoppi.distanza(v.mezzo.pos) > RASO_VISTO_M):
			continue
		var qui: Vector3 = Mondo.in_simulazione(v.global_position)
		var suolo: float = _suolo(qui)
		var via := Vector3(v.mezzo.vel.x, 0.0, v.mezzo.vel.z)
		var forza: float = smuove(qui.y - suolo - Rullaggio.ruote(v.mezzo.tipo), via.length())
		if forza < 0.06 or _navi_in_scena().any(func(n: Nave) -> bool: return not n.immersa() and n.sulla_pianta(n.dentro(qui), 8.0)):
			continue
		altri += int(not suo)
		var mare: bool = suolo <= 0.05
		if mare:
			if scie.quante() == 0:
				chiazze.prendi_onde(scie.materiale)
			scie.periscopio(chi, qui + via.normalized() * 14.0, via, lerpf(35.0, 95.0, forza), Vector2(5.0, 15.0) * lerpf(0.6, 1.0, forza), lerpf(0.25, 0.62, forza))
		var prossimo: float = _alza.get(chi, 0.0)
		if Mondo.tempo < prossimo and Mondo.tempo > prossimo - 1.0:       # nel replay il tempo torna indietro
			continue
		_alza[chi] = Mondo.tempo + lerpf(0.12, 0.04, forza) * (1.0 if suo else 2.5)
		for lato: float in [-RASO_LATO_M, RASO_LATO_M]:
			var fianco: Vector3 = via.normalized().cross(Vector3.UP) * lato
			scoppi.colpetto(&"nebbia_mare" if mare else &"polverone", Vector3(qui.x, suolo + 0.4, qui.z) + fianco, lerpf(0.55, 1.15, forza), fianco + Vector3.UP * 1.2, via, suolo)


# le scie dei siluri finiscono quando il siluro non c'è più; i periscopi tagliano l'acqua finché la nave è viva e sotto
func _in_acqua() -> void:
	for chi: int in _siluri.keys():
		if not viste.has(chi):
			scie.finisce(chi)
			_siluri.erase(chi)
	for chi: int in viste:
		var m: Mezzo = viste[chi].mezzo
		if m is Nave:
			if Nave.PERISCOPIO_M.has(m.tipo):
				if m.vivo and not (m as Nave).affonda:
					sommergibili.fotogramma(chi, m as Nave, Mondo.in_simulazione(viste[chi].global_position), lancia, chiazze, scie)
			elif (m as Nave).classe == &"sommergibile" and m.vivo and not (m as Nave).affonda:
				if scie.quante() == 0:
					chiazze.prendi_onde(scie.materiale)
				scie.periscopio(chi, Mondo.in_simulazione(viste[chi].global_position), m.vel)
		elif scie.in_corsa(chi):
			_siluri[chi] = true
	scie.fotogramma()


func _sotto_acqua(chi: int) -> bool:
	var v: VistaMezzo = _vista(chi)
	return v != null and v.mezzo is Nave and (v.mezzo as Nave).immersa()


# un colpo a segno. Chi spara deve capire che ha preso: il centro si vede anche a trecento metri, e qualche tracciante schizza via
func _centro(e: Evento, dove: Vector3, scala: float) -> void:
	var suo: bool = e.da == aerei.giocatore
	var cresce: float = PIU_GRANDE.x if suo else PIU_GRANDE.y
	if e.chi == aerei.giocatore:
		scala *= 0.6                     # addosso alla camera: lo schermo resta libero, ci pensa la scossa
		cresce = 1.0
	var grosso: bool = e.forza >= COLPO_GROSSO
	var pieno: bool = absf(Mondo.tempo - _strappi.get(e.chi, -1.0e6)) >= STRAPPO          # absf: nel replay il tempo torna indietro
	if pieno:
		_strappi[e.chi] = Mondo.tempo
	if pieno and not grosso:
		scoppi.colpetto(&"strappo", dove, scala, -e.verso, e.vel, -1.0e6, cresce, _pelle(e.chi))
	scoppi.colpetto(&"granata" if pieno and grosso else &"lamiera", dove, scala * (1.4 if grosso and not pieno else 1.0), -e.verso, e.vel, -1.0e6, cresce, _pelle(e.chi))
	var caso: int = hash([e.passo, e.da, roundi(e.pos.x * 8.0), roundi(e.pos.y * 8.0)])
	if e.da >= 0 and (caso & 1023) < RIMBALZI * 1024.0:
		var v: VistaMezzo = _vista(e.da)
		var a: ArmiViste.Vista = armi.di(&"", v.mezzo.squadra if v != null else Mezzo.USA)
		var via: Vector3 = Vector3(float(caso >> 10 & 255) / 127.5 - 1.0, float(caso >> 18 & 255) / 200.0 - 0.35, float(caso >> 26 & 255) / 127.5 - 1.0)
		traccianti.spara(dove, e.vel + (e.verso.normalized() * 0.6 + via).normalized() * 190.0, 0.55, a.tipo, -2, 0.004)


## Quando parte la raffica di questo colpo, o NON_SI_VEDE: al più COLPI_VISTI raffiche al secondo per mazzo di canne
func _si_vede(chi: int, mazzo: int, arma: StringName, ora: float) -> float:
	var ritmo: float = COLPI_VISTI.get(arma, 0.0)
	if ritmo <= 0.0:
		return ora
	var passo: float = 1.0 / ritmo
	var chiave := Vector2i(chi, mazzo)
	var prossima: float = _botte.get(chiave, -1.0e12)
	if ora < prossima - 0.002 and ora >= prossima - passo - 0.002:      # fuori da questa finestra il tempo è tornato indietro
		return NON_SI_VEDE
	_botte[chiave] = (prossima if ora >= prossima - 0.002 and ora - prossima < passo else ora) + passo
	return ora


## Se di questa nave o postazione a terra si può disegnare un'altra linea, che compare `da` e resta `dura` secondi: se sì, ne tiene il conto.
## Le armi montate su una nave contano per la nave. Fra una linea e la seguente passa un po', mai uguale: non escono a grappolo
func _c_e_posto(pezzo: Mezzo, da: float, dura: float, di: int = -1) -> bool:
	var nave: Nave = (pezzo as Batteria).a_bordo if pezzo is Batteria else pezzo as Nave
	if nave == null and not pezzo is Batteria and di < 0:
		return true
	var chi: int = nave.id if nave != null else (pezzo.id if pezzo is Batteria else di)      # `di`: un carro o una jeep, come una postazione a terra
	var posti: int = IN_CIELO_NAVE.get(nave.classe, IN_CIELO_ALTRI) if nave != null else IN_CIELO_TERRA
	var ultima: float = _ultima.get(chi, -1.0e12)
	var fini: PackedFloat64Array = _in_cielo.get(chi, PackedFloat64Array())
	if ultima > da + 5.0:                      # nel replay il tempo torna indietro
		ultima = -1.0e12
		fini.clear()
	for i: int in range(fini.size() - 1, -1, -1):
		if fini[i] <= da:
			fini.remove_at(i)
	var si: bool = fini.size() < posti and da - ultima >= dura / float(posti) * (0.6 + 0.6 * fposmod(ultima * 7.31, 1.0))
	if si:
		fini.append(da + dura)
		_ultima[chi] = da
	_in_cielo[chi] = fini
	return si


## La linea di un colpo di navi e terra: solo l'ultima metà del volo, se c'è posto. `bersaglio` a INF: il colpo non viene verso chi gioca
func _linea(e: Evento, pezzo: Mezzo, a: ArmiViste.Vista, tipo: StringName, nato: float, bersaglio: Vector3, k: float) -> void:
	var volo: float = minf(a.vita, VOLO_ALTRI_S)
	var oltre: float = 0.0
	if bersaglio.is_finite():
		volo = e.pos.distance_to(bersaglio) / a.velocita
		oltre = PASSA_S
	var dura: float = minf(volo * 0.5, LINEA_S)
	if _c_e_posto(pezzo, nato + volo - dura, dura + oltre, e.chi):
		traccianti.spara(_sul_mezzo(e, &"bocche"), e.vel + e.verso.normalized() * a.velocita, dura + oltre, tipo, e.chi, k, nato, volo - dura)


## Un colpo tirato a chi vola basso cadrà lì attorno all'ora `quando`. I colpi di una raffica cadono in fila: stesso lato, stessa distanza
func _cadra(e: Evento, lui: Mezzo, quando: float) -> void:
	if _ultimo_schizzo > quando + 5.0:          # nel replay il tempo torna indietro
		_ultimo_schizzo = -1.0e12
		_schizzi.clear()
	var quota: float = lui.pos.y - maxf(_suolo(lui.pos), 0.0)
	var fila: float = float(hash([e.chi, roundi(e.pos.x), roundi(e.pos.z), floori(quando / 0.5)]) & 0xffff) / 65536.0   # mai 1: sopra SCHIZZI_FINO_A nemmeno uno
	if quando - _ultimo_schizzo < SCHIZZI_OGNI or fila < smoothstep(SCHIZZI_FINO_A.x, SCHIZZI_FINO_A.y, quota):
		return
	_ultimo_schizzo = quando
	var lato: float = lerpf(SCHIZZI_DI_LATO.x, SCHIZZI_DI_LATO.y, fposmod(fila * 7.13, 1.0) ** 1.5) * (1.0 if fposmod(fila * 31.7, 1.0) < 0.5 else -1.0)
	var trema: float = fposmod(quando * 91.7, 1.0) - 0.5
	_schizzi.append(Vector4(quando, lerpf(SCHIZZI_AVANTI.x, SCHIZZI_AVANTI.y, fposmod(fila * 3.77, 1.0)) + trema * 10.0, lato + trema * 3.0, 1.35 + trema * 0.7))


## i colpi caduti adesso: il posto si conta da dov'è chi gioca in questo momento, così sono sempre dove guarda
func _cadono() -> void:
	var lui: VistaMezzo = viste.get(aerei.giocatore)
	for i: int in range(_schizzi.size() - 1, -1, -1):
		var c: Vector4 = _schizzi[i]
		if Mondo.tempo < c.x:
			continue
		_schizzi.remove_at(i)
		if lui == null or not lui.mezzo.vivo:
			continue
		var avanti := Vector3(lui.mezzo.vel.x, 0.0, lui.mezzo.vel.z).normalized()
		var qui: Vector3 = lui.mezzo.pos + avanti * c.y + avanti.cross(Vector3.UP) * c.z
		var suolo: float = _suolo(qui)
		qui.y = maxf(suolo, 0.0)
		scoppi.colpetto(&"terra" if suolo > 0.05 else &"mare", qui, c.w, Vector3.UP, Vector3.ZERO, qui.y, 1.6)


## Le bocche di tutte le canne di quest'arma, come le ha il nucleo: sparano insieme, ognuna dalla sua (Davide, 24/12).
## Vuoto per torrette, navi e terra, e se il colpo (`locale`) non viene da una di queste bocche
func _canne(v: VistaMezzo, arma: StringName, locale: Vector3) -> PackedVector3Array:
	var tutte := PackedVector3Array()
	if v == null or not v.mezzo is Aereo:
		return tutte
	var d: Danni = (v.mezzo as Aereo).danni as Danni
	if d == null or d.armamento == null:
		return tutte
	var sue: bool = false
	for g: Armi.Gruppo in d.armamento.gruppi:
		if g.arma.chiave != arma:
			continue
		for b: Vector3 in g.bocche:
			var q: Vector3 = SulModello.punto(v, b, &"bocche")
			sue = sue or Vector2(q.x - locale.x, q.y - locale.y).length() < 0.4
			if (d.armamento.lati_fuori & (4 if absf(b.x) < 0.5 else (2 if b.x > 0.0 else 1))) == 0:
				tutte.append(b)
	if not sue:
		tutte.clear()
	return tutte


## Una raffica: ogni canna la sua vampa e il suo colpo, un filo sfalsate, convergenti come quelle vere. Danno e cadenza non cambiano
func _raffica(e: Evento, v: VistaMezzo, a: ArmiViste.Vista, tipo: StringName, canne: PackedVector3Array, k: float, nato: float, lampo: float) -> void:
	var convergenza: float = ((v.mezzo as Aereo).danni as Danni).armamento.convergenza
	var segno: Vector3 = e.pos + e.verso.normalized() * convergenza
	for i: int in canne.size():
		var dopo: float = fposmod(float(e.passo) * 0.37 + float(i) * 0.6180339887, 1.0) * 0.05
		var bocca: Vector3 = SulModello.punto(v, canne[i], &"bocche")
		traccianti.vampa(v, bocca, tipo, lampo + dopo)
		var verso: Vector3 = (segno - (v.mezzo.pos + v.mezzo.assetto * canne[i])).normalized()
		# quando parte, la canna si è spostata con l'aereo
		traccianti.spara(Mondo.in_simulazione(v.global_transform * bocca) + e.vel * dopo, e.vel + verso * a.velocita, a.vita, tipo, e.chi, k, nato + dopo)


func _sparo(e: Evento) -> void:
	traccianti.giocatore = aerei.giocatore
	var v: VistaMezzo = _vista(e.chi)
	var a: ArmiViste.Vista = armi.di(e.nome, v.mezzo.squadra if v != null else Mezzo.USA)
	var locale: Vector3 = _locale(e, &"bocche")
	if v != null and e.chi == aerei.giocatore:
		notte.sparato()
	# le armi di una nave o di terra: la batteria non ha una vista sua
	var pezzo: Mezzo = v.mezzo if v != null else _pezzo(e.chi)
	var di_bordo: bool = not v is VistaAereo      # navi, postazioni e carri sparano tutti allo stesso modo, mai con vampe e scie degli aerei
	var lui: VistaMezzo = viste.get(aerei.giocatore)
	# i colpi di navi e terra diretti a chi gioca nel nucleo sono tesi (senza caduta né resistenza) e partono da molto lontano: qui lo stesso,
	# e con il tracciante delle armi di bordo anche se l'arma è una 12,7, se no si spegnerebbe dopo mezzo chilometro e andrebbe piano
	var su_di_lui: bool = di_bordo and lui != null and lui.mezzo.vivo and (pezzo == null or pezzo.squadra != lui.mezzo.squadra) and puntata_su(e.pos, e.verso, lui.mezzo.pos)
	if su_di_lui and _scena != null:
		_scena.regia.colpo_secco(sotto_tiro(e.pos, e.verso, lui.mezzo.pos))
	var tipo: StringName = a.tipo
	# nei nastri di munizioni uno su quattro o cinque è tracciante: chi ne vale quattro ne ha sempre uno dentro
	var solo_lampo: bool = e.forza <= 0.0 and a.veri < 4
	if solo_lampo and not di_bordo:
		return
	if di_bordo and not String(tipo).begins_with("contraerea"):
		tipo = &"contraerea_40" if solo_lampo else &"contraerea_25"      # i pezzi grossi: solo la vampa, più larga
	if _primo_passo < 0:
		_primo_passo = e.passo
	# due passi di simulazione nello stesso fotogramma: il secondo colpo parte un sessantesimo dopo, non insieme al primo
	var nato: float = Mondo.tempo + float(e.passo - _primo_passo) * Partita.DT
	var lampo: float = nato - Mondo.tempo
	var canne: PackedVector3Array = PackedVector3Array() if di_bordo else _canne(v, e.nome, locale)
	# le canne di un'arma fanno una raffica insieme; una torretta fa la sua, per posto
	var mazzo: int = hash(e.nome) if not canne.is_empty() else hash([e.nome, locale.snappedf(0.5)])
	nato = _si_vede(e.chi, mazzo, tipo, nato)
	if nato == NON_SI_VEDE:
		return
	# il filo va alla velocità del colpo della simulazione: quelli di chi gioca frenano meno
	var k: float = 0.0 if su_di_lui else (a.resistenza_tesa if e.chi == aerei.giocatore else a.resistenza) * MondoSim.densita_relativa(e.pos.y)
	if not canne.is_empty():
		_raffica(e, v, a, tipo, canne, k, nato, lampo)
		return
	if di_bordo:
		var nave: Nave = (pezzo as Batteria).a_bordo if pezzo is Batteria else pezzo as Nave
		if tipo == &"contraerea_40" and nave != null and nave.classe == &"portaerei":
			_cannonata(alla_bocca(e.pos, e.verso, pezzo), e.verso, nave.vel, lampo)
			return
		traccianti.vampa_fissa(alla_bocca(e.pos, e.verso, pezzo), e.verso, tipo, lampo)
		if not solo_lampo:
			_linea(e, pezzo, a, tipo, nato, lui.mezzo.pos if su_di_lui else Vector3.INF, k)
		if su_di_lui:
			_cadra(e, lui.mezzo, nato + e.pos.distance_to(lui.mezzo.pos) / a.velocita)
		return
	if v != null:
		traccianti.vampa(v, locale, tipo, lampo)
	traccianti.spara(_sul_mezzo(e, &"bocche"), e.vel + e.verso.normalized() * a.velocita, a.vita, tipo, e.chi, k, nato)


## Un cannone di una portaerei: lo stesso lampo degli altri pezzi grossi, più la fumata che esce dalla canna (30/12). Sta nel disegno dei colpi
## piccoli: con sette portaerei che sparano di continuo, un effetto intero a colpo toglierebbe il posto alle esplosioni
func _cannonata(bocca: Vector3, verso: Vector3, va: Vector3, fra: float) -> void:
	traccianti.vampa_fissa(bocca, verso, &"contraerea_40", fra)
	scoppi.colpetto(&"fumata", bocca, 1.0, verso, va, -1.0e6, FUMATA_CRESCE)


## Il lampo esce da un'arma che si vede. La simulazione spara da punti spartiti lungo la nave o in cerchio attorno alla postazione: qui vanno sulla
## bocca più vicina del modello, o sulla canna della postazione. Senza, le vampe stanno sospese sopra il ponte o sull'erba
static func alla_bocca(dove: Vector3, verso: Vector3, pezzo: Mezzo) -> Vector3:
	var x: Batteria = pezzo as Batteria
	if x != null and x.a_bordo == null:
		return x.pos + Vector3(0.0, 1.6, 0.0) + verso.normalized() * (CANNA_TERRA_M if Batteria.MITRAGLIERE.has(x.arma) else CANNA_GROSSA_M)
	var n: Nave = x.a_bordo if x != null else pezzo as Nave
	var s: SchedaMezzo = SchedaMezzo.di(n.tipo, &"nave") if n != null else null
	var bocche: int = s.punti.get(&"bocche", []).size() if s != null else 0
	if bocche == 0:
		return dove
	var qui: Vector3 = n.assetto.inverse() * (dove - n.pos)
	var scelta: Vector3 = s.punto(&"bocche", 0)
	for i: int in range(1, bocche):
		var q: Vector3 = s.punto(&"bocche", i)
		if q.distance_squared_to(qui) < scelta.distance_squared_to(qui):
			scelta = q
	return n.pos + n.assetto * scelta


func _pezzo(id: int) -> Mezzo:
	for x: Batteria in _batterie:
		if x.id == id:
			return x
	return null


# un'ala, un piano di coda, il timone: il pezzo vero vola via e l'aereo resta senza
func _pezzo_perso(e: Evento) -> void:
	scoppi.colpetto(&"granata", _sul_mezzo(e), 1.15, e.verso, e.vel, -1.0e6, 1.0, _pelle(e.chi))
	var v: VistaMezzo = _vista(e.chi)
	var t: Rottami.Tipo = _tipo(e.chi)
	if v == null or t == null:
		return
	var via: int = danni.perdi(v, t, pezzi_di(e.nome, _locale(e), t.apertura, t.due_derive()))
	if via == 0:
		return
	_interi[e.chi] = danni.restano(e.chi, t)
	_seguono(rottami.stacca(t, _posa(e), e.vel, hash([e.chi, e.passo, via]), via), e.pos)


## i pezzi del modello che se ne vanno con quello che nomina l'evento. `locale` dice quanto dell'ala, e quale metà della coda.
## Con due derive (B-25, P-38, G3M) ogni timone sta sul suo mezzo piano di coda: se ne va con quello
static func pezzi_di(nome: StringName, locale: Vector3, apertura: float, due_derive: bool = false) -> PackedStringArray:
	var lato: String = "_sx" if String(nome).ends_with("_sx") or (nome in [&"coda", &"timone"] and locale.x < 0.0) else "_dx"
	match String(nome).get_slice("_", 0):
		"ala":
			var suoi: PackedStringArray = ["ala" + lato, "punta" + lato, "alettone" + lato]
			if absf(locale.x) < apertura * 0.27:
				suoi.append_array(["radice" + lato, "motore" + lato])     # nei bimotori il motore se ne va con la radice, non resta per aria
			return suoi
		"coda": return ["deriva", "timone"] if absf(locale.x) < 0.3 else ["piano" + lato, "equilibratore" + lato]
		"timone": return ["piano" + lato, "equilibratore" + lato] if due_derive else ["timone"]
	return [String(nome)]


# tutto l'aereo (o i pezzi scelti) per aria
## l'attimo in cui è perduto si deve vedere: scoppia il motore, volano pezzi di lamiera, poi cade in fiamme. Chi esplode in volo o si schianta
## ha già il suo scoppio
func _abbattuto(e: Evento) -> void:
	aerei.abbattuto(e.chi)
	var v: VistaMezzo = _vista(e.chi)
	if v == null or not _aereo(e.chi) or e.chi == aerei.giocatore:
		return
	var d: Danni = (v.mezzo as Aereo).danni as Danni     # `vivo` qui è già falso anche per chi sta solo cadendo
	if d != null and d.stato in [Danni.Stato.ESPLOSO, Danni.Stato.SCHIANTATO]:
		return
	var grande: float = clampf(_tipo(e.chi).apertura / 11.0, 0.8, 1.8) if _tipo(e.chi) != null else 1.0
	var dove: Vector3 = Mondo.in_simulazione(v.global_transform * SulModello.motore(v, Vector3.ZERO))
	lancia(&"vampata", dove, Vector3.UP, grande, e.vel)
	scoppi.colpetto(&"granata", dove, 1.6 * grande, Vector3.UP, e.vel, -1.0e6, PIU_GRANDE.x if e.da == aerei.giocatore else PIU_GRANDE.y, _pelle(e.chi))


func _in_pezzi(e: Evento, vel: Vector3, quali: PackedStringArray = [], spinta: float = 1.0) -> int:
	var t: Rottami.Tipo = _tipo(e.chi)
	if t == null:
		return -1
	var pezzi: int = t.maschera(quali) if not quali.is_empty() else t.tutti()
	if _interi.has(e.chi):
		pezzi &= _interi[e.chi] | t.maschera(["elica"])
	var id: int = rottami.esplodi(t, _posa(e), vel, hash([e.chi, e.passo]), pezzi, spinta)
	_seguono(id, e.pos)
	return id


# i pezzi più grossi di chi salta in aria si portano dietro il loro fumo, un nastro continuo (nello stesso disegno di tutte le scie)
func _scie_ai_pezzi(id: int, t: Rottami.Tipo) -> void:
	if id < 0 or t == null:
		return
	var grossi: Array = range(t.raggi.size()).filter(func(i: int) -> bool: return t.tutti() >> i & 1)
	grossi.sort_custom(func(a: int, b: int) -> bool: return t.raggi[a] > t.raggi[b])
	# fra i più grossi, quelli che andranno più lontani fra loro: tre scie attaccate sarebbero una riga sola
	grossi.resize(mini(grossi.size(), 8))
	var poi: Dictionary = {}
	for i: int in grossi:
		poi[i] = rottami.dove(id, i, Mondo.tempo + 1.0)
	var scelti: Array = []
	while not grossi.is_empty() and scelti.size() < (SCIA_PEZZI.y if rottami.telefono else SCIA_PEZZI.x):
		var meglio: int = grossi[0]
		var quanto: float = -1.0
		for i: int in grossi if not scelti.is_empty() else []:
			var vicino: float = scelti.reduce(func(m: float, j: int) -> float: return minf(m, (poi[i] as Vector3).distance_to(poi[j])), INF)
			if vicino > quanto:
				quanto = vicino
				meglio = i
		grossi.erase(meglio)
		scelti.append(meglio)
		_scie_pezzi_n += 1
		_scie_pezzi.append([id, meglio, Mondo.tempo, -1000 - _scie_pezzi_n])


func _fumano_i_pezzi() -> void:
	for s: Array in _scie_pezzi.duplicate():
		var eta: float = Mondo.tempo - float(s[2])
		var pos: Vector3 = rottami.dove(s[0], s[1], Mondo.tempo)
		if eta < 0.0 or eta > SCIA_PEZZI_S or not pos.is_finite() or pos.y < 0.0:
			nastri.stacca(s[3], &"detrito")
			_scie_pezzi.erase(s)
		else:
			nastri.punto(s[3], &"detrito", pos, 0.75 - 0.55 * eta / SCIA_PEZZI_S, 1.0)


# dove i pezzi più grossi toccheranno l'acqua o la terra, ognuno alza il suo spruzzo
func _seguono(id: int, pos: Vector3) -> void:
	for a: Array in rottami.arrivi(id, _suolo(pos)):
		_arrivi.append([a[0], a[1], a[2], _suolo(pos) > 0.05, id, a[3]])
	rottami.aspetta(id, _suolo(pos))


# la posa dell'aereo come lo si vede; se è già sparito, quella che gli dava la velocità
func _posa(e: Evento) -> Transform3D:
	var v: VistaMezzo = _vista(e.chi)
	if v != null:
		return Transform3D(v.global_basis, Mondo.in_simulazione(v.global_position))
	var piano: Vector3 = e.vel if absf(e.vel.normalized().y) < 0.98 and e.vel.length() > 1.0 else Vector3.FORWARD
	return Transform3D(Basis.looking_at(piano), e.pos)


func _tipo(chi: int) -> Rottami.Tipo:
	if not _tipi.has(chi) and viste.has(chi) and not viste[chi].sagoma:
		_tipi[chi] = rottami.tipo_di(viste[chi])
	return _tipi.get(chi)


func _incendio(e: Evento) -> void:
	if _aereo(e.chi):
		_annerisce(e)
		aerei.fuoco(e.chi, e.forza, SulModello.motore(_vista(e.chi), _locale(e)) if e.nome == &"motore" else _locale(e, &"serbatoi"))
		return
	if _vista(e.chi) is VistaNave:
		if e.forza > 0.0:
			navi.brucia(_vista(e.chi), _locale(e), e.forza)
		else:
			navi.spegni(e.chi)
		return
	if e.forza <= 0.0:
		terra.spegni(e.chi)
	elif not (_vista(e.chi) is VistaTerra):               # i bersagli in scena li guarda lei
		terra.brucia(e.chi, e.pos, e.nome)


func _annerisce(e: Evento) -> void:
	var v: VistaMezzo = _vista(e.chi)
	var t: Rottami.Tipo = _tipo(e.chi)
	if e.forza <= 0.0:
		danni.non_brucia(v)
		return
	var x: float = _locale(e, &"serbatoi").x
	var dove: StringName = &"motore" if e.nome == &"motore" else (&"fusoliera" if absf(x) < 0.7 else (&"ala_sx" if x < 0.0 else &"ala_dx"))
	danni.brucia(v, t, dove, 0.95)
	danni.brucia(v, t, &"fusoliera", 0.6)


func _tuffo(e: Evento) -> void:
	var dove: Vector3 = Vector3(e.pos.x, 0.0, e.pos.z)
	var bruciava: bool = aerei.brucia(e.chi)
	aerei.via(e.chi)
	var forza: float = clampf(e.vel.length() / 110.0, 0.55, 1.25)
	lancia(&"tuffo", dove, Vector3.UP, forza)
	_in_pezzi(e, Vector3(e.vel.x * 0.4, 11.0 * forza, e.vel.z * 0.4), FUORI_DAL_MARE, 0.8)
	if bruciava:
		lancia(&"aereo", dove + Vector3.UP * 4.0, Vector3.UP, 0.6)
		_da_spegnere[scoppi.lancia(&"fuoco_mare", dove, 0.8)] = Mondo.tempo + FUOCO_SUL_MARE


func _schianto(e: Evento) -> void:
	aerei.via(e.chi)
	lancia(&"bomba_terra", e.pos, Vector3.UP, 0.55)
	_in_pezzi(e, Vector3(e.vel.x * 0.35, 14.0, e.vel.z * 0.35))
	lancia(&"aereo", e.pos + Vector3.UP * 5.0, Vector3.UP, 0.9, Vector3(e.vel.x, 0.0, e.vel.z) * 0.3)
	_da_spegnere[scoppi.lancia(&"incendio", e.pos, 0.75, Vector3.UP, Vector3.ZERO, e.pos.y)] = Mondo.tempo + FUOCO_A_TERRA


func _vista(chi: int) -> VistaMezzo:
	return viste.get(chi)


# di che colore è la vernice di un mezzo, per i pezzetti che ne saltano via
func _pelle(chi: int) -> Color:
	if not _aereo(chi):
		return RicetteScoppi.PELLE_NAVE
	var m: Mezzo = _vista(chi).mezzo
	var parte: Color = RicetteScoppi.PELLE_PARTE[m.squadra]
	return RicetteScoppi.PELLE.get(m.tipo, parte) if m.livrea == &"" else parte


func _aereo(chi: int) -> bool:
	return _vista(chi) is VistaAereo


# il punto dell'evento in metri sul modello, con la posa che la simulazione aveva in quel passo
func _locale(e: Evento, cosa: StringName = &"") -> Vector3:
	var v: VistaMezzo = _vista(e.chi)
	if v == null:
		return Vector3.ZERO
	return SulModello.punto(v, v.mezzo.assetto.inverse() * (e.pos - v.mezzo.pos), cosa)


# lo stesso punto sull'aereo come lo si vede: la scena disegna un attimo indietro rispetto alla simulazione, due metri a 400 km/h
func _sul_mezzo(e: Evento, cosa: StringName = &"") -> Vector3:
	var v: VistaMezzo = _vista(e.chi)
	return Mondo.in_simulazione(v.global_transform * _locale(e, cosa)) if v != null else e.pos


# la quota vera, anche sotto il mare: la fisica dei rottami vuole il fondale e la riva
func _quota_vera(x: float, z: float) -> float:
	return float(_isole.call(&"quota", x, z)) if _isole != null and _isole.has_method(&"quota") else -50.0


func _navi_in_scena() -> Array[Nave]:
	var n: Array[Nave] = []
	for v: VistaMezzo in viste.values():
		if v.mezzo is Nave:
			n.append(v.mezzo)
	return n


func _suolo(pos: Vector3) -> float:
	return maxf(float(_isole.call(&"quota", pos.x, pos.z)), 0.0) if _isole != null and _isole.has_method(&"quota") else 0.0
