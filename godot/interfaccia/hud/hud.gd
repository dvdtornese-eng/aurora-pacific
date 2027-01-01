class_name HudVolo
extends Control
## L'HUD di volo: strumenti, contatori, la salute di chi gioca, carta, radio, spie, pulsanti a tocco e segni sulla scena. Niente cartelli.
## Legge Sessione.partita e basta. Tutte le misure in punti dello schermo (per `k` = unità per punto); l'area sicura
## tiene tutto lontano da tacca e barra Home. Ridisegna solo ciò che cambia, e prende forme e lettere da un'immagine
## sola (`TelaHud`): così costa poche chiamate di disegno.

const Pezzo := preload("res://interfaccia/hud/pezzo.gd")
const Pulsante := preload("res://interfaccia/hud/pulsante.gd")
const Leva := preload("res://interfaccia/hud/leva.gd")
const Strumento := preload("res://interfaccia/hud/strumento.gd")
const Contatori := preload("res://interfaccia/hud/contatori.gd")
const Vita := preload("res://interfaccia/hud/vita.gd")
const PezzoDanni := preload("res://interfaccia/hud/danni.gd")
const Minimappa := preload("res://interfaccia/hud/minimappa.gd")
const Radio := preload("res://interfaccia/hud/radio.gd")
const Spia := preload("res://interfaccia/hud/spia.gd")
const Stick := preload("res://interfaccia/hud/stick.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const Caduta := preload("res://interfaccia/hud/caduta.gd")
const SegniViste := preload("res://interfaccia/hud/viste.gd")
const VistaBersaglio := preload("res://regia/vista_bersaglio.gd")
const RadioRotta := preload("res://interfaccia/hud/radio_rotta.gd")
const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")
const Guida := preload("res://interfaccia/hud/guida.gd")
const MappaIntera := preload("res://interfaccia/hud/mappa_intera.gd")

const STRUMENTI: Array[StringName] = [&"bussola", &"mappa", &"velocita", &"quota", &"radio"]
const QUOTA_RADENTE: float = 100.0     ## m dal suolo: sotto, velocità e quota col numero grande
## la scritta sul tasto del posto: dove si è adesso (al posto di pilotaggio: che cosa si può fare)
const NOMI_POSTI: Dictionary[StringName, String] = {
	&"dorsale": "TOP GUN", &"dorsale_2": "TOP GUN", &"ventre": "BELLY", &"coda": "TAIL", &"muso": "NOSE",
	&"fianco_sx": "LEFT", &"fianco_dx": "RIGHT", &"puntamento": "BOMB SIGHT",
}
const QUOTA_RADENTE_VIA: float = 130.0
## i raggi di carta e quadranti, in punti: telefono, tablet, computer. Nella Battaglia aperta la carta è due millimetri più larga (Davide, 29/12)
const RAGGI: Array[Vector2] = [Vector2(46, 21), Vector2(62, 28), Vector2(78, 34)]
const RAGGI_APERTA: Array[Vector2] = [Vector2(52, 21), Vector2(67, 28), Vector2(82, 34)]    # con 340 punti di larghezza o più
const COLONNA_FRASE: float = 150.0   ## punti: più stretta di così la frase dell'obiettivo andrebbe a capo dentro le parole
const AVVISO_CONFINE: float = 1000.0  ## m prima del bordo della mappa, andandoci incontro
const AVVISO_TETTO: float = 150.0     ## m sotto la quota massima
const INGRANDITA: float = 1.6         ## quanto cresce la carta toccata, coi suoi quadranti
const INGRANDITA_COMPUTER: float = 1.5
const CRESCE: float = 0.16            ## s
## nome -> [chiave, diametro, corpo, colore]. Col tocco sono pochi (Davide, 22/12: «pochi pulsanti, molto divertimento»): sparo,
## turbo, freno (suo sì del 24/12, come nel gioco web), uno solo per i gregari, e lo sgancio solo se c'è qualcosa da sganciare;
## carrello e flap li muove il volo da sé, la schivata è un doppio tocco
const PULSANTI: Dictionary[StringName, Array] = {
	&"fuoco": ["FIRE", 96.0, 17, Color(1.0, 0.45, 0.3)],
	&"turbo": ["BOOST", 72.0, 13, TemaUI.CREMA],
	&"freno": ["BRAKE", 48.0, 11, TemaUI.CREMA],   ## col tocco il freno; senza, solo la spia dei freni di picchiata (col disegno)
	&"sgancio": ["", 62.0, 11, TemaUI.AMBRA],
	&"posto": ["", 58.0, 11, TemaUI.CREMA],        ## solo sui grandi aerei: pilota, torrette, traguardo
	&"bersaglio": ["", 50.0, 10, TemaUI.CREMA],    ## tenuto, guarda il nemico agganciato; con un gregario il tocco breve dà l'ordine
}

var _telefono: bool = false            ## lato corto sotto i 500 punti
var _senza_fuoco: bool = false         ## il tasto FIRE è nascosto: si spara da sé

## per le prove e le foto, che non hanno uno schermo vero: unità per punto, margini (alto, destra, basso, sinistra in
## punti) e schermo a tocco (1 sì, 0 no). 0, [] e -1 = si legge il sistema
static var punto_prova: float = 0.0
static var sicura_prova: Array[float] = []
static var tocco_prova: int = -1
static var aperta_prova: int = -1     ## la Battaglia aperta: 1 sì, 0 no

var camera: Camera3D
var scena: ScenaVolo
var regia: Regia = null              ## per sapere che cosa si sta guardando
var k: float = 1.0
var comandi: ComandiGiocatore = null
var con_tocco: bool = false
var area: Rect2 = Rect2()           ## l'area sicura coi margini, in punti
var pulsanti: Dictionary[StringName, Pulsante] = {}
var leva: Leva
var kmh: Strumento
var motore: Strumento
var quota: Strumento
var contatori: Contatori
var vita: Vita
var danni: PezzoDanni
var carta: Minimappa
var radio: Radio
var guida: Guida                     ## che cosa fare adesso, sotto l'obiettivo
var spia: Spia
var stick: Stick
var segni: Segni
var caduta: Caduta                   ## dove finirebbe la bomba o il siluro mollato adesso
var segni_viste: SegniViste          ## il punto dove cade la bomba e il nemico che si sta guardando
var radio_rotta: RadioRotta
var obiettivi: Obiettivi = Obiettivi.new()
var tela: TelaHud                    ## l'immagine comune
var radente: bool = false
var aperta: bool = false             ## nodi e piedi, barre grandi, mappa a tutto schermo: nati nella Battaglia aperta, dal 29/12 in ogni volo (Davide: «va trasportata nella campagna»)
var grande: bool = false             ## la carta è stata toccata: lei e i quadranti sono ingranditi
var filmato: bool = false            ## c'è un filmato: l'HUD sparisce (lo scrive InterfacciaVolo)
var coperto: bool = false            ## c'è il taccuino aperto: l'HUD gli lascia il posto (lo scrive InterfacciaVolo)
var picchiata: bool = false
var _partita: Partita = null         ## quella di cui sono i dati qui sotto
var _dati: Dictionary = {}           ## la missione in corso, vuota nel volo libero
var _sagome: PackedByteArray = []    ## il carico di partenza, o l'ultimo appeso a terra
var _scattati: int = 0               ## inneschi già guardati, per accorgersi di un carico nuovo
var _sporco: bool = true
var _giro: int = 0
## sul telefono gli obiettivi si ricontano dieci volte al secondo: cambiano in secondi, e ricontarli a ogni fotogramma nella Battaglia
## aperta costava quanto mezzo cruscotto
var ogni_obiettivi: int = 1
var _quadro: Array = []
var _trattieni: bool = false
var _passo: Dictionary = {}          ## l'ultimo passo della guida (si rifà dieci volte al secondo)
var _sotto: float = 0.0              ## dove comincia la colonna sotto l'obiettivo
var _largo_colonna: float = 200.0
var _largo_radio: float = 0.0       ## come la colonna; più stretta col telefono in piedi e la carta grande
var _colonna_specchiata: bool = false
var _suolo_m: float = 0.0            ## quota del terreno scritta nella missione, per quando il mondo non ha la mappa
var _base_carta: Vector2 = Vector2.ZERO       ## raggi di carta e quadranti, non ingranditi
var _da_dove: Dictionary[Control, Rect2] = {}  ## mentre cresce o si restringe: il posto di partenza
var _cresce: float = 1.0
var _firma: Array = []               ## per che cosa è stata disegnata l'immagine comune


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela = TelaHud.new()
	tela.name = "Tela"
	add_child(tela)
	segni = _nuovo(Segni, "Segni") as Segni
	caduta = _nuovo(Caduta, "Caduta") as Caduta
	caduta.segni = segni
	segni_viste = _nuovo(SegniViste, "SegniViste") as SegniViste
	for nome: StringName in PULSANTI:
		var b: Pulsante = _nuovo(Pulsante, String(nome).capitalize()) as Pulsante
		b.colore = PULSANTI[nome][3]
		b.corpo = PULSANTI[nome][2]
		b.metti_testo(PULSANTI[nome][0])
		if nome == &"fuoco":
			b.icona = &"mirino"
		elif nome == &"freno":
			b.icona = &"freni"
		elif nome == &"posto":
			b.icona = &"torretta"
		elif nome == &"bersaglio":
			b.icona = &"occhio"
		b.visible = false
		pulsanti[nome] = b
	var fermo: Pulsante = _nuovo(Pulsante, "Pausa") as Pulsante
	fermo.icona = &"pausa"
	fermo.colore = TemaUI.CARTA
	pulsanti[&"pausa"] = fermo
	leva = _nuovo(Leva, "Leva") as Leva
	leva.visible = false
	kmh = _nuovo(Strumento, "Velocita") as Strumento
	motore = _nuovo(Strumento, "Motore") as Strumento
	motore.tipo = &"motore"
	quota = _nuovo(Strumento, "Quota") as Strumento
	quota.tipo = &"alt"
	contatori = _nuovo(Contatori, "Contatori") as Contatori
	danni = _nuovo(PezzoDanni, "Danni") as PezzoDanni
	danni.visible = false
	vita = _nuovo(Vita, "Vita") as Vita
	vita.visible = false
	carta = _nuovo(Minimappa, "Carta") as Minimappa
	guida = _nuovo(Guida, "Guida") as Guida
	radio = _nuovo(Radio, "Radio") as Radio
	spia = _nuovo(Spia, "Spia") as Spia
	radio_rotta = _nuovo(RadioRotta, "RadioRotta") as RadioRotta
	radio_rotta.visible = false
	stick = _nuovo(Stick, "Stick") as Stick
	# la radio e la guida scrivono col loro carattere: tengono il loro materiale
	for c: Node in get_children():
		if c is Pezzo and c != radio and c != guida:
			(c as Pezzo).material = tela.materiale
	get_viewport().size_changed.connect(disponi)
	Impostazioni.cambiata.connect(_impostazione_cambiata)
	disponi()


func _nuovo(tipo: GDScript, nome: String) -> Control:
	var n: Control = tipo.new()
	n.name = nome
	(n as Pezzo).tela = tela
	add_child(n)
	return n


## ciò che ha un posto fisso sullo schermo (senza segni e stick), per le prove e per tenere libere le scritte
func elementi() -> Array[Pezzo]:
	var v: Array[Pezzo] = []
	for c: Node in get_children():
		if c is Pezzo and c != segni and c != caduta and c != segni_viste and c != stick and (c as Control).visible:
			v.append(c as Pezzo)
	return v


func schermo_a_tocco() -> bool:
	return tocco_prova == 1 if tocco_prova >= 0 else DisplayServer.is_touchscreen_available()


## pausa e carta non sono comandi di volo: li cerca qui l'interfaccia. "" se non c'è niente sotto
func pulsante_interfaccia(p: Vector2) -> StringName:
	for n: Control in [pulsanti[&"pausa"], carta, kmh, motore, quota]:
		var r: Rect2 = n.get_global_rect()
		if n.is_visible_in_tree() and p.distance_to(r.get_center()) <= r.size.x / 2.0 + 4.0 * k:
			return &"pausa" if n is Pulsante else &"carta"
	for n: Control in [contatori, guida]:      # il riquadro dell'obiettivo riapre il taccuino
		if n.is_visible_in_tree() and n.get_global_rect().grow(4.0 * k).has_point(p):
			return &"taccuino"
	return &""


## i dati della missione che si vola (vuoti nei voli liberi e senza partita)
func dati_missione() -> Dictionary:
	return _dati


# ---------------------------------------------------------------- disposizione

## margini dell'area sicura in punti: alto, destra, basso, sinistra
func _margini() -> Array[float]:
	if not sicura_prova.is_empty():
		return sicura_prova
	var u: float = get_viewport_rect().size.x / maxf(1.0, get_window().size.x) / k     # da pixel della finestra a punti
	var m: Vector4 = Schermo.margini(get_window()) * u
	return [m.y, m.z, m.w, m.x]


func _posto(n: Control, r: Rect2, specchia: bool = false) -> void:
	if specchia:
		r.position.x = area.position.x + area.end.x - r.end.x
	(n as Pezzo).k = k
	# sui pixel veri: le figure dell'immagine comune restano nitide
	var u: float = _pixel_per_unita()
	n.position = (r.position * k * u).round() / u
	n.size = r.size * k
	n.scale = Vector2.ONE
	n.set_meta(&"posto", Rect2(n.position, n.size))
	n.queue_redraw()


func disponi() -> void:
	k = punto_prova if punto_prova > 0.0 else TemaUI.punto(get_viewport())
	var unita: Vector2 = get_viewport_rect().size
	position = Vector2.ZERO
	size = unita
	var dim: Vector2 = unita / k
	var m: Array[float] = _margini()
	var sinistra: float = maxf(14.0, m[3])
	var alto: float = maxf(10.0, m[0])
	area = Rect2(sinistra, alto, dim.x - sinistra - maxf(14.0, m[1]), dim.y - alto - maxf(12.0, m[2]))
	var telefono: bool = minf(dim.x, dim.y) < 500.0
	_telefono = telefono
	var stretto: bool = telefono and dim.y > dim.x
	var a_tocco: bool = schermo_a_tocco()
	# da mancini, col tocco, tutto sta allo specchio
	var mancino: bool = a_tocco and Impostazioni.leggi("comandi/disposizione_tocco") == "sinistra"
	var alto_a: float = area.position.y
	var sx: float = area.position.x
	var dx: float = area.end.x
	var giu: float = area.end.y

	_posto(segni, Rect2(Vector2.ZERO, dim))
	_posto(caduta, Rect2(Vector2.ZERO, dim))
	_posto(segni_viste, Rect2(Vector2.ZERO, dim))
	segni.pochi = a_tocco
	var taglia: int = 0 if telefono else (1 if a_tocco else 2)     # telefono, tablet, computer
	segni.taglia = taglia
	stick.k = k
	stick.size = Vector2(128, 128) * k

	# il gruppo del pollice, dall'angolo in basso a destra: [dal bordo destro, dal basso]. Senza pulsanti a tocco freni e carico
	# restano come spie nell'angolo
	var base: float = 0.0 if telefono else 24.0
	var posti: Dictionary[StringName, Vector2] = {
		&"fuoco": Vector2(0, 0), &"turbo": Vector2(108, 0), &"freno": Vector2(182, 4) if con_tocco else Vector2(78, 0),
		&"sgancio": Vector2(104, 84) if con_tocco else Vector2(0, 0), &"posto": Vector2(19, 116),
		&"bersaglio": Vector2(38, 100),     # appena sopra FIRE: lì il pollice arriva senza coprire l'aereo
	}
	# sul telefono di lato fra FIRE e la carta ingrandita c'è poco: ci sta solo un poco più in là
	if telefono and not stretto:
		posti[&"bersaglio"] = Vector2(50, 93)
	if _senza_fuoco:                                # senza FIRE il pollice trova BOOST nell'angolo, il freno di fianco e l'occhio sopra
		posti[&"turbo"] = Vector2(0, 0)
		posti[&"freno"] = Vector2(92, 4)
		posti[&"bersaglio"] = Vector2(11, 90)
	if (pulsanti[&"posto"] as Control).visible:     # grandi aerei: il tasto del posto sta lì, quello del bersaglio si scosta
		posti[&"bersaglio"] = Vector2(85, 141)
	for nome: StringName in posti:
		var d: float = PULSANTI[nome][1]
		if nome == &"bersaglio" and (pulsanti[&"posto"] as Control).visible:
			d = 46.0                        # lì fra il posto e gli strumenti c'è meno posto
		_posto(pulsanti[nome], Rect2(dx - posti[nome].x - d, giu - base - posti[nome].y - d, d, d), mancino)
	_posto(leva, Rect2(dx - 44.0, giu - 310.0, 44.0, 134.0) if stretto else Rect2(dx - 236.0, giu - base - 134.0, 44.0, 134.0), mancino)

	# la carta coi tre quadranti attaccati. Col tocco sta in alto, dalla parte dove il pollice che vola non arriva: sotto la leva
	# virtuale sparirebbe (22/12: anche sui tablet). Senza tocco, in basso a sinistra come sul cruscotto
	var raggi: Vector2 = (RAGGI_APERTA if aperta and dim.x >= 340.0 else RAGGI)[taglia]
	_base_carta = raggi
	var pausa_sopra: bool = stretto or not a_tocco
	if grande:
		raggi *= INGRANDITA if a_tocco else INGRANDITA_COMPUTER
	var lato: float = _lato_strumento(raggi)
	var angolo: Vector2 = Vector2(dx - lato, alto_a + (52.0 if pausa_sopra else 0.0)) if a_tocco else Vector2(sx, giu - lato)
	_posa_strumento(angolo, raggi, not a_tocco, mancino)
	# di lato, con la carta ingrandita, il quadrante della quota scende fin sul tasto del posto: finché è grande il tasto sta sopra la leva
	var del_posto: Control = pulsanti[&"posto"]
	var occupato: Rect2 = del_posto.get_meta(&"posto")
	if [kmh, motore, quota, carta].any(func(s: Control) -> bool: return (s.get_meta(&"posto") as Rect2).intersects(occupato.grow(2.0))):
		var d: float = PULSANTI[&"posto"][1]
		_posto(del_posto, Rect2(dx - 192.0 - d, giu - base - 134.0 - d - 4.0, d, d), mancino)
	_posto(pulsanti[&"pausa"], Rect2(dx - 44.0 if pausa_sopra else dx - lato - 52.0, alto_a, 44, 44), mancino)
	# se con la carta grande un tasto resta lo stesso sotto i quadranti, va in colonna sotto la pausa: lì non c'è niente
	if not pausa_sopra:
		var alto_t: float = alto_a + 52.0
		for nome: StringName in [&"posto", &"bersaglio"]:
			if _sotto_gli_strumenti(pulsanti[nome]):
				var d: float = PULSANTI[nome][1]
				_posto(pulsanti[nome], Rect2(dx - lato - 30.0 - d / 2.0, alto_t, d, d), mancino)
				alto_t += d + 8.0

	# nell'altro angolo in alto l'obiettivo, e i danni quando ce ne sono
	contatori.solo_uno = a_tocco
	var largo_c: float = 124.0 if a_tocco else 230.0
	_posto(contatori, Rect2(sx, alto_a, largo_c, contatori.altezza()), mancino)
	_posto(danni, Rect2(sx + largo_c + 8.0, alto_a, 56, 56), mancino)
	# sotto l'obiettivo, di lato, quello che si dice alla radio. In piedi lo spazio è quello accanto alla carta: ingrandita ne lascia
	# poco, e tutto resta comunque lì in alto (scheda senza frase, radio stretta): sotto la carta finiva in mezzo allo schermo
	var sotto: float = alto_a + maxf(contatori.altezza(), 56.0) + 6.0
	var largo_r: float = 200.0 if telefono else (230.0 if a_tocco else 270.0)
	if stretto:
		largo_r = area.size.x - lato - 10.0
	guida.senza_frase = stretto and (grande or largo_r < COLONNA_FRASE)
	_largo_radio = minf(largo_r, dim.x / 3.0 - sx) if stretto and grande else largo_r
	# la salute di chi gioca: in basso al centro, sotto l'aereo; sul telefono in piedi lì ci sono i pollici: sotto l'obiettivo
	if stretto:
		_posto(vita, Rect2(sx, alto_a + contatori.altezza() + 4.0, largo_c, Vita.ALTA), mancino)
		sotto = maxf(sotto, alto_a + contatori.altezza() + Vita.ALTA + 10.0)
	else:
		var largo_v: float = 180.0 if telefono else 230.0
		_posto(vita, Rect2(dim.x / 2.0 - largo_v / 2.0, giu - Vita.ALTA, largo_v, Vita.ALTA))
	_sotto = sotto
	_largo_colonna = largo_r
	_colonna_specchiata = mancino
	_posto(radio_rotta, Rect2(sx, sotto, 44, 44), mancino)

	# gli allarmi stanno in basso, lontani dall'aereo; in piedi lì c'è il pollice: vanno nella colonna di lato, sotto la radio
	_posto(spia, Rect2(dim.x / 2.0 - 80.0, giu - (37.0 if a_tocco else 60.0), 160, 22.0 if a_tocco else 26.0))
	_colonna()
	_sporco = true
	_disegna_tela()


## tasti e quadranti sono tondi: coperto vuol dire che i due cerchi si toccano
func _sotto_gli_strumenti(c: Control) -> bool:
	var suo: Rect2 = c.get_meta(&"posto")
	return [kmh, motore, quota, carta].any(func(s: Control) -> bool:
			var r: Rect2 = s.get_meta(&"posto")
			return r.get_center().distance_to(suo.get_center()) < (r.size.x + suo.size.x) / 2.0)


## il tasto con l'occhio c'è quando c'è qualcuno da guardare
func _tasto_del_bersaglio(p: Partita, si: bool) -> void:
	if _giro % 15 == 0 or not si:
		var chi: bool = VistaBersaglio.scegli(p) >= 0 or (p is Battaglia and Ordini.attacca_per_me(p as Battaglia))
		_mostra(pulsanti[&"bersaglio"], si and chi)


## sotto l'obiettivo: che cosa fare adesso, poi la radio; in piedi, sotto ancora, gli allarmi
func _colonna() -> void:
	var sx: float = area.position.x
	var y: float = _sotto
	# due giri: la sua altezza dipende da quanto è larga
	for i: int in 2:
		_posto(guida, Rect2(sx, y, _largo_colonna, guida.altezza()), _colonna_specchiata)
	if guida.visible:
		y += guida.altezza() + 6.0
	# stretta, le serve qualche riga in più per la stessa frase
	var alta_radio: float = Radio.ALTA * (1.5 if _largo_radio < _largo_colonna else 1.0)
	_posto(radio, Rect2(sx, y, _largo_radio + Radio.BORDO * 2.0, alta_radio), _colonna_specchiata)
	var dim: Vector2 = size / k
	if minf(dim.x, dim.y) < 500.0 and dim.y > dim.x:
		_posto(spia, Rect2(sx, y + alta_radio + 6.0, minf(160.0, _largo_radio), 26), _colonna_specchiata)


## quanto è largo (e alto) lo strumento intero: la carta di raggio `r.x` coi quadranti di raggio `r.y` attaccati
static func _lato_strumento(r: Vector2) -> float:
	return r.x + 4.0 + _distanza_quadranti(r) * cos(PI / 12.0) + r.y * 1.1


## dal centro della carta a quello di un quadrante: la ghiera di uno entra appena sotto quella dell'altra
static func _distanza_quadranti(r: Vector2) -> float:
	return r.x + r.y * 1.1 - 2.0


## la carta nell'angolo e i quadranti a semicerchio dalla parte dello schermo: velocità, motore, quota. `angolo` è l'angolo in
## alto a sinistra di tutto lo strumento; `in_basso` = sta nell'angolo in basso a sinistra, altrimenti in alto a destra
func _posa_strumento(angolo: Vector2, r: Vector2, in_basso: bool, specchia: bool) -> void:
	var lato: float = _lato_strumento(r)
	var rm: float = r.x + 4.0
	var c: Vector2 = angolo + (Vector2(rm, lato - rm) if in_basso else Vector2(lato - rm, rm))
	_posto(carta, Rect2(c - Vector2(rm, rm), Vector2(rm, rm) * 2.0), specchia)
	var tre: Array[Strumento] = [kmh, motore, quota]
	var rq: Vector2 = Vector2(r.y, r.y) * 1.1
	for i: int in 3:
		# in senso antiorario da ore nove e mezza alle cinque e mezza (o, in basso, da mezzogiorno meno mezza alle tre e mezza)
		var a: float = deg_to_rad((345.0 + 60.0 * i) if in_basso else (285.0 - 60.0 * i))
		var q: Vector2 = c + Vector2(sin(a), -cos(a)) * _distanza_quadranti(r)
		_posto(tre[i], Rect2(q - rq, rq * 2.0), specchia)


## toccando la carta (o col tasto M) cresce insieme ai suoi quadranti; un altro tocco la rimette piccola
func ingrandisci() -> void:
	var pezzi: Array[Control] = [carta, kmh, motore, quota]
	_da_dove.clear()
	for n: Control in pezzi:
		_da_dove[n] = Rect2(n.position, n.size)
	grande = not grande
	disponi()
	for n: Control in pezzi:
		(n as Pezzo).cataloga()       # a questa misura non erano ancora nell'immagine: si aggiungono una volta sola
	_cresce = 0.0
	_muovi_strumento(0.0)


## dal posto di prima a quello nuovo, in un soffio
func _muovi_strumento(delta: float) -> void:
	if _da_dove.is_empty():
		return
	_cresce = minf(1.0, _cresce + delta / CRESCE)
	var t: float = ease(_cresce, 0.35)
	for n: Control in _da_dove:
		var prima: Rect2 = _da_dove[n]
		var dopo: Rect2 = n.get_meta(&"posto")
		n.position = prima.position.lerp(dopo.position, t)
		n.scale = (prima.size / n.size).lerp(Vector2.ONE, t)
	if _cresce >= 1.0:
		_da_dove.clear()


func _pixel_per_unita() -> float:
	return maxf(0.25, get_viewport().get_final_transform().get_scale().x)


## l'immagine comune si rifà solo se è cambiato qualcosa di ciò per cui è disegnata
func _disegna_tela() -> void:
	var u: float = _pixel_per_unita()
	var firma: Array = [k * u, u, Traduzioni.lingua, Impostazioni.leggi("accesso/colori"), _base_carta, con_tocco, aperta]
	if firma == _firma:
		return
	_firma = firma
	tela.svuota(k * u, u)
	for c: Node in get_children():
		if c is Pezzo:
			(c as Pezzo).cataloga()
			(c as Pezzo).queue_redraw()


func _notification(cosa: int) -> void:
	if not is_node_ready():
		return
	if cosa == NOTIFICATION_TRANSLATION_CHANGED:
		_sporco = true
		_disegna_tela()
	elif cosa in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		tela.rifai()    # tornati davanti: nel web il contesto grafico può essersi perso


## mancino, colori: cambiati dalle opzioni mentre si è in pausa, valgono subito
func _impostazione_cambiata(gruppo: StringName, _chiave: StringName) -> void:
	if gruppo == &"comandi" or gruppo == &"accesso":
		disponi()


# ---------------------------------------------------------------- la partita

func azzera() -> void:
	radio.zitta()
	guida.azzera()
	_passo = {}
	segni.azzera()
	caduta.azzera()
	obiettivi.azzera()
	for nome: StringName in STRUMENTI:
		_strumento(nome, false)
	_partita = null
	if grande:
		ingrandisci()
	picchiata = false
	radente = false
	quota.metti_picchiata(false, false)
	quota.metti_radente(false)
	kmh.metti_radente(false)
	_sporco = true


## STRUMENTO: rotto resta rotto, fermo e muto, finché non si riaccende o la missione ricomincia
func _strumento(nome: StringName, rotto: bool) -> void:
	match nome:
		&"bussola": carta.rompi_bussola(rotto)
		&"mappa": carta.rompi(rotto)
		&"velocita": kmh.rompi(rotto)
		&"quota": quota.rompi(rotto)
		&"radio":
			radio_rotta.rompi(rotto)
			_mostra(radio_rotta, rotto)
			if rotto:
				radio.zitta()


func _collega(c: ComandiGiocatore) -> void:
	if comandi != null:
		comandi.stick_cambiato.disconnect(_su_stick)
		comandi.premuto_cambiato.disconnect(_su_premuto)
	comandi = c
	stick.visible = false
	if c == null:
		return
	c.stick_cambiato.connect(_su_stick)
	c.premuto_cambiato.connect(_su_premuto)
	var mappa: Dictionary[StringName, Control] = {}
	for nome: StringName in PULSANTI:
		mappa[nome] = pulsanti[nome]
	c.registra_pulsanti(mappa, leva)


func _su_stick(visibile: bool, origine: Vector2, pomello: Vector2) -> void:
	stick.visible = visibile
	stick.position = origine - stick.size / 2.0
	stick.pomello = pomello / k
	stick.queue_redraw()


func _su_premuto(nome: StringName, premuto: bool) -> void:
	pulsanti[nome].premuto = premuto


func _mostra(n: Control, si: bool) -> void:
	if n.visible != si:
		n.visible = si
		_sporco = true
		if n == pulsanti[&"posto"]:
			disponi()


## un valore che il nucleo può non avere (salute, munizioni, carico): -1 se non c'è
static func opzionale(io: Aereo, nome: StringName) -> float:
	var v: Variant = io.get(nome)
	if v == null and io.danni != null:
		v = io.danni.get(nome)
	return float(v) if v is float or v is int else -1.0


func aggiorna(delta: float) -> void:
	var sorgente: ComandiGiocatore = Sessione.sorgente as ComandiGiocatore
	if sorgente != comandi:
		_collega(sorgente)
	var p: Partita = Sessione.partita
	visible = p != null and not filmato and not coperto
	if p == null:
		return
	if p != _partita:
		_partita = p
		carta.metti_mappa(null, {})
		_carta_terra(p)
		_dati = Campagna.missione(p.missione) if p.missione != &"" else {}
		_suolo_m = float((_dati.get("ambiente", {}) as Dictionary).get("suolo_m", 0.0))
		_sagome = sagome_del_carico(carico_adesso(_dati, {}))
		_scattati = 0
		_apri(battaglia_vera(p))
		ogni_obiettivi = 6 if Pacchetti.sul_telefono else 1
		_quadro = []
	if comandi != null:
		comandi.schermo = size
		comandi.punto = k
		comandi.tocco_presente = schermo_a_tocco()
	var io: Aereo = p.giocatore
	var tocco: bool = comandi != null and (comandi.dispositivo == &"tocco" or (comandi.dispositivo == &"" and schermo_a_tocco()))
	if tocco != con_tocco:
		con_tocco = tocco
		disponi()
		if not tocco:
			stick.visible = false
	var vola: bool = io != null and io.vivo and not p.finita
	var rimasto: int = int(opzionale(io, &"carico_rimasto")) if io != null else -1
	var alla_torretta: bool = p is Battaglia and (p as Battaglia).postazioni.attivo > 0 and not (p as Battaglia).postazioni.al_traguardo()
	var sulla_bomba: bool = regia != null and regia.bomba.attiva
	if _giro % Ritmo.ogni(ogni_obiettivi) == 0 or _quadro.is_empty():
		_obiettivi(p, rimasto == 0)
	caduta.trattieni = _trattieni or alla_torretta or sulla_bomba      # dalla torretta il cerchio di caduta non c'entra, e guardando cadere quella sganciata nemmeno
	segni.rifornimento = {}
	var casa: Ponte = (p as Battaglia).benzina.casa(p as Battaglia) if p is Battaglia and io != null and (p as Battaglia).benzina.in_riserva() else null
	if casa != null and not io.a_terra:
		segni.rifornimento = {"id": Segni.RISERVA - 1, "pos": casa.punto(0.0, 0.0)}
	segni.suolo_m = _suolo_m
	segni.senza_frecce = carta.guasto >= 0.0 and carta.ago >= 0.0
	var quadro: Array = _quadro
	_guida(p, rimasto == 0, str(quadro[1]) if quadro.size() > 1 else "", delta)
	_contatori(p, io, rimasto, quadro)
	_salute(p, io, delta)
	_strumenti(p, io)
	_pulsanti_di_volo(io, vola, rimasto)
	_muovi_strumento(delta)
	for n: Pezzo in [carta, kmh, quota, radio_rotta]:
		n.invecchia(delta)
	_giro += 1
	if not carta.con_mappa() and _giro % 30 == 1:
		_carta_terra(p)
	carta.metti_portata(Minimappa.PORTATA_GRANDE if grande else Minimappa.PORTATA)
	if io != null:
		var verso: Vector2 = Vector2(io.avanti().x, io.avanti().z)
		if verso.length() > 0.01:
			carta.metti_posizione(Vector2(io.pos.x, io.pos.z), verso.normalized())
	if io != null and (_giro % 4 == 1 or _sporco):
		_carta_nautica(p, io)
	var allarme: String = ""
	var basso: bool = false
	var sul_suolo: float = INF if io == null else io.pos.y - Segni.suolo_sotto(p, io.pos, _suolo_m)
	radente = vola and sul_suolo < (QUOTA_RADENTE_VIA if radente else QUOTA_RADENTE)
	kmh.metti_radente(radente and kmh.guasto < 0.0)
	quota.metti_radente(radente and quota.guasto < 0.0)
	if vola and not io.a_terra:
		basso = not p.basso_apposta() and (pericolo(sul_suolo, io.vel.y, io.comandi.carrello) or (not io.comandi.carrello and muro_davanti(p, io.pos, io.vel)))
		if basso:
			allarme = "PULL UP"
		elif io.danni is Danni and (io.danni as Danni).fuoco > 0.0:
			allarme = "FIRE"
		elif io.stallo > 0.35:
			allarme = "STALL"
		elif aperta:
			allarme = limite_vicino(p, io)
		picchiata = io.vel.y < -15.0 and io.avanti().y < -0.45 if picchiata else io.vel.y < -25.0 and io.avanti().y < -0.6
	else:
		picchiata = false
	quota.metti_picchiata(picchiata and quota.guasto < 0.0, basso)
	spia.metti(allarme, p.secondi())
	radio.scorri(delta)
	if _sporco:
		_sporco = false
		segni.occupati.clear()
		segni.occupati_tondi.clear()
		for e: Pezzo in elementi():
			if e != radio and e != spia:
				segni.occupati.append(Rect2(e.position / k, e.size / k))
				segni.occupati_tondi.append(e.tondo)
	segni.striscia = Rect2(radio.position / k + radio.riquadro.position, radio.riquadro.size) if radio.visible else Rect2()
	segni.pollice = Rect2(stick.position / k, stick.size / k) if stick.visible else Rect2()
	segni.cloche = Vector2.ZERO if alla_torretta else Vector2(Sessione.comandi.rollio, Sessione.comandi.beccheggio)
	segni.scelto = regia.bersaglio.chi if regia != null and regia.bersaglio.scelto else -1
	segni.asso = AssiNemici.id_in(p)
	segni.asso_nome = str(AssiNemici.di(p.missione).get("nome", ""))
	segni.aggiorna(p, camera, scena, area, delta)
	caduta.aggiorna(p, camera, area)
	segni_viste.regia = regia
	segni_viste.aggiorna(camera)
	pulsanti[&"sgancio"].metti_a_segno(caduta.a_segno)


## ciò che il cruscotto e i segni sanno degli obiettivi
func _obiettivi(p: Partita, senza_carico: bool) -> void:
	obiettivi.aggiorna(p)
	obiettivi.guarda_fronti(p, _dati, senza_carico)
	segni.fronti = obiettivi.fronti
	segni.fronte = obiettivi.scelto
	segni.obiettivi = obiettivi.segnati(p, _dati, senza_carico)
	segni.luoghi = obiettivi.luoghi(p, _dati, senza_carico)
	segni.difesi = obiettivi.difesi(p, _dati)
	_trattieni = obiettivi.trattieni(p, _dati)
	segni.riserva = obiettivi.riserva(p, _dati) if segni.muto > Segni.MUTO_S else {}
	_quadro = obiettivi.quadro(p, _dati, senza_carico)


func _guida(p: Partita, senza_carico: bool, in_alto: String, delta: float) -> void:
	guida.in_alto = in_alto
	if _giro % 6 == 0 or _passo.is_empty():
		_passo = PassoVolo.ora(p, _dati, obiettivi, segni.obiettivi, senza_carico, _passo)
	var senza_fine: Infinita = (p as Battaglia).infinita if p is Battaglia else null
	var altrui: Callable = Callable() if senza_fine == null else func(id: String) -> bool: return not senza_fine.tuo(id, p.secondi())
	var passo: Dictionary = _atterraggio(p as Battaglia)
	if guida.metti(_passo if passo.is_empty() else passo, obiettivi.stati, delta, _dati, altrui):
		_colonna()
		_sporco = true


## l'atterraggio lo sta facendo il secondo pilota: la riga in alto lo dice, e come riprendersi l'aereo
static func _atterraggio(b: Battaglia) -> Dictionary:
	if b == null or not b.comandi_facili or b.secondo.pista == null or b.secondo.fase not in [Secondo.Fase.GIRO, Secondo.Fase.FINALE]:
		return {}
	return {"id": "atterraggio", "azione": &"atterra", "quanti": 0, "lettera": "",
		"distanza": Compiti.piano(b.giocatore.pos, b.secondo.pista.punto(0.0, 0.0)), "testo": Traduzioni.t("Hands off the stick, I'm landing you. BOOST takes over.")}


func _contatori(p: Partita, io: Aereo, rimasto: int, quadro: Array) -> void:
	var alto: float = contatori.altezza()
	var munizioni: float = opzionale(io, &"munizioni") if io != null else -1.0
	contatori.metti(quadro, int(p.secondi()), munizioni)
	var benza: Benzina = (p as Battaglia).benzina if p is Battaglia else null
	contatori.metti_benzina(benza.da_mostrare() if benza != null and io != null else -1.0, benza != null and benza.in_servizio())
	var senza_fine: Infinita = (p as Battaglia).infinita if p is Battaglia else null
	if senza_fine != null:                 # gli obiettivi si riaprono sempre: al posto dei rombi ci sono i punti
		contatori.metti_punti(senza_fine.punti, senza_fine.molt, senza_fine.appena_fatti(p.secondi(), Contatori.NUOVI_S))
	else:
		contatori.metti_punti(-1, 1, 0)
		contatori.metti_obiettivi(PackedInt32Array(obiettivi.stati.values()))
	if contatori.altezza() != alto:
		disponi()
	var parti: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0, 1.0]
	if io != null:
		var m: Menomazioni = io.menomazioni
		parti = [m.portanza_sx, m.portanza_dx, m.spinta, minf(m.beccheggio, m.imbardata), m.pilota]
		parti[0] = minf(parti[0], m.rollio)
		parti[1] = minf(parti[1], m.rollio)
	danni.metti(parti)
	var rotto: bool = false
	for v: float in parti:
		rotto = rotto or v < 0.999
	_mostra(danni, rotto)


func _salute(p: Partita, io: Aereo, delta: float) -> void:
	var salute: float = opzionale(io, &"salute") if io != null else -1.0
	var presi: int = (io.danni as Danni).colpi_presi if io != null and io.danni is Danni else 0
	vita.metti(salute, presi, p.secondi(), delta)
	_mostra(vita, salute >= 0.0)


func _strumenti(p: Partita, io: Aereo) -> void:
	if io == null:
		return
	var c: ComandiVolo = Sessione.comandi
	kmh.metti(roundi(io.tas * (Strumento.NODI if aperta else 3.6)))
	# sopra terra si legge l'altezza dal suolo, sul mare quella sul mare
	quota.metti(maxi(0, roundi((io.pos.y - Segni.suolo_sotto(p, io.pos, _suolo_m)) * (Strumento.PIEDI if aperta else 1.0))))
	# col volo arcade la manetta non c'è: il quadrante dice quanto spinge il motore, che si regola da sé
	var manetta: float = io.giri if not io.modello is VoloFisico else (comandi.manetta if comandi != null else c.manetta)
	motore.metti(roundi(manetta * 100.0), c.emergenza and p.passo_n > 0)


## ha qualcosa con cui sparare: chi non ha ancora un `Danni` (le prove con un nucleo finto) si considera armato
static func armato(io: Aereo) -> bool:
	var d: Danni = io.danni as Danni
	return d == null or d.armamento == null or not d.armamento.gruppi.is_empty()


func _pulsanti_di_volo(io: Aereo, vola: bool, rimasto: int) -> void:
	var p: Partita = _partita
	var b: Battaglia = p as Battaglia
	var posto: Postazioni.Posto = b.postazioni.posto() if b != null else null
	var si: bool = vola and con_tocco
	_tasto_del_bersaglio(p, si and posto == null)
	var gregari: bool = si and b != null and not Ordini.gregari(b).is_empty()
	if comandi != null:
		comandi.con_gregario = gregari
	# sotto l'occhio c'è scritto che cosa farà il gregario se si tocca il tasto
	pulsanti[&"bersaglio"].metti_testo(("COVER" if Ordini.attacca_per_me(b) else "ATTACK") if gregari else "")
	var cambiabile: bool = si and b != null and b.postazioni.quanti() > 0 and b.postazioni.si_puo_alzare(b, io)
	_mostra(pulsanti[&"posto"], cambiabile)
	if cambiabile:
		pulsanti[&"posto"].metti_testo(NOMI_POSTI.get(posto.nome, "GUNS") if posto != null else "GUNS")
	_mostra(pulsanti[&"turbo"], si and posto == null)
	# un aereo da ricognizione senza armi non ha niente da premere (op5-s2)
	# sul telefono, se si spara da sé, il tasto FIRE non serve: al suo posto va BOOST
	var solo_auto: bool = si and posto == null and b != null and b.comandi_facili and _telefono and comandi != null and comandi.a_dito() \
			and bool(Impostazioni.leggi("comandi/fuoco_automatico"))
	if solo_auto != _senza_fuoco:
		_senza_fuoco = solo_auto
		disponi()
	_mostra(pulsanti[&"fuoco"], si and not solo_auto and (armato(io) if posto == null else posto.torretta >= 0))
	if si:
		# si accende anche quando spara da sé
		pulsanti[&"fuoco"].metti_a_segno(io.comandi.fuoco if posto == null else b.postazioni.sparando)
	# col tocco il freno c'è sempre (nel volo realistico si rallenta con la leva del motore, che sta al suo posto); senza tocco
	# serve solo la spia dei freni di picchiata, che hanno uno stato
	var picchiatori: bool = comandi != null and ComandiGiocatore.ha_freni_picchiata(io)
	var freni: bool = vola and posto == null and (not io.modello is VoloFisico if con_tocco else picchiatori)
	_mostra(pulsanti[&"freno"], freni)
	if freni:
		pulsanti[&"freno"].metti_testo("BRAKE" if con_tocco else "")
		pulsanti[&"freno"].metti_icona(&"" if con_tocco else &"freni", not con_tocco and comandi.freni_aperti)
	# la manetta la sente solo il volo realistico: nell'arcade era un comando che non faceva niente (22/12)
	var fisico: bool = si and posto == null and io.modello is VoloFisico
	_mostra(leva, fisico)
	if fisico:
		leva.metti(comandi.manetta, comandi.tenuto(&"turbo"))
	# il carico: quello scritto nella missione; nel volo libero quanto ne dice il nucleo
	if p is Battaglia and (p as Battaglia).storia.scattati.size() != _scattati:
		_scattati = (p as Battaglia).storia.scattati.size()
		_sagome = sagome_del_carico(carico_adesso(_dati, (p as Battaglia).storia.scattati))
	var sagome: PackedByteArray = _sagome
	if _dati.is_empty() and rimasto > 0 and _sagome.size() < rimasto:
		_sagome.resize(rimasto)   # tutte bombe grandi: non c'è scritto di più
		sagome = _sagome
	var appeso: bool = vola and comandi != null and not sagome.is_empty() and rimasto >= 0 and (posto == null or posto.torretta < 0)
	_mostra(pulsanti[&"sgancio"], appeso)
	if appeso:
		pulsanti[&"sgancio"].metti_carico(sagome, ceili(float(rimasto) / Ordigno.A_FILA) if io.frenate else (ceili(rimasto / 2.0) if sagome.has(Pulsante.RAZZO) else rimasto))


## il carico del giocatore: quello con cui parte, o l'ultimo che gli hanno appeso a terra o sul ponte (azione «carica»)
static func carico_adesso(dati: Dictionary, scattati: Dictionary) -> String:
	var carico: String = String((dati.get("giocatore", {}) as Dictionary).get("carico", ""))
	var quando: float = -1.0
	for i: Dictionary in dati.get("inneschi", []):
		if float(scattati.get(i["id"], -1.0)) <= quando:
			continue
		for a: Dictionary in i["allora"]:
			if a["tipo"] == "carica" and a["gruppo"] == "giocatore":
				carico = String(a["carico"])
				quando = float(scattati[i["id"]])
	return carico


## dal carico della missione («siluro_mk13», «bombe_500_x4») alle sagome del tasto, nell'ordine in cui partono. I razzi partono a coppie:
## una sagoma ogni due
static func sagome_del_carico(carico: String) -> PackedByteArray:
	var v: PackedByteArray = []
	if Ordigno.FRENATE.has(StringName(carico)):       # una sagoma per fila: un tocco, una fila
		v.resize(ceili(float(Ordigno.TANTE[StringName(carico)]) / Ordigno.A_FILA))
		v.fill(Pulsante.PICCOLA)
		return v
	var razzi: int = 0
	for t: StringName in Ordigno.CARICHI.get(StringName(carico), []):
		if Ordigno.RAZZI.has(t):
			razzi += 1
			if razzi % 2 == 1:
				v.append(Pulsante.RAZZO)
		elif Ordigno.SILURI.has(t):
			v.append(Pulsante.SILURO)
		else:
			v.append(Pulsante.GRANDE if float(Ordigno.PESI.get(t, 0.0)) >= 200.0 else Pulsante.PICCOLA)
	return v



## si sta andando giù in fretta e il suolo è vicino. Col carrello giù e una discesa dolce si atterra: non si grida
static func pericolo(sul_suolo: float, salita: float, carrello: bool) -> bool:
	if carrello and salita > -Portaerei.DISCESA_MAX + 1.0:
		return false
	# solo quando l'urto è vicino: scendendo piano due secondi prima, in picchiata (bombardieri) cinque, che tanto serve a uscirne
	return salita < -3.0 and sul_suolo < -salita * clampf(remap(-salita, 30.0, 70.0, 2.0, 5.0), 2.0, 5.0)


## una collina, una scogliera o una nave sulla strada dei prossimi due secondi e mezzo: anche volando in piano
static func muro_davanti(p: Partita, pos: Vector3, vel: Vector3) -> bool:
	# le navi a pezzi di un quarto di secondo: `taglia` guarda dove finisce il tratto, uno lungo salterebbe lo scafo
	var sotto: Vector3 = pos - Vector3(0.0, 3.0, 0.0)
	for n: Nave in p.navi:
		if Compiti.piano(n.pos, pos) > 600.0:
			continue
		for k: int in 10:
			if n.taglia(sotto + vel * (k * 0.25), sotto + vel * ((k + 1) * 0.25)) >= 0.0:
				return true
	for s: float in [0.8, 1.6, 2.5]:
		var q: Vector3 = pos + vel * s
		var suolo: float = p.mondo.quota_suolo(q.x, q.z)
		if suolo > 1.0 and suolo > q.y - 3.0:
			return true
	return false


## le isole sotto la carta. Nel browser le quote arrivano col pacchetto della mappa: finché non ci sono si riprova
func _carta_terra(p: Partita) -> void:
	if p.mondo == null or p.mondo.mappa.is_empty():
		return
	var g: GrigliaQuote = GrigliaQuote.di_mappa(p.mondo.mappa)
	if g != null:
		var attorno: GrigliaQuote = null
		if p.mondo.mappa.has("contorno"):
			attorno = GrigliaQuote.di_mappa(MondoSim.leggi_mappa(p.mondo.mappa["contorno"]))
			if attorno == null:
				return                        # nel browser il pacchetto delle isole attorno non è ancora arrivato
		carta.metti_mappa(g, p.mondo.mappa)
		carta.metti_contorno(attorno)


func _di_chi(m: Mezzo, io: Aereo) -> int:
	if m.visto_come == &"ignoto":
		return Minimappa.IGNOTO
	return Minimappa.AMICO if not m.pare_nemico(io) else (Minimappa.BERSAGLIO if segni.obiettivi.has(m.id) else Minimappa.NEMICO)


# ---------------------------------------------------------------- Battaglia aperta (Davide, 29/12)

static func battaglia_vera(p: Partita) -> bool:
	return aperta_prova == 1 if aperta_prova >= 0 else p is Battaglia


func _apri(si: bool) -> void:
	if si == aperta:
		return
	aperta = si
	segni.aperta = si
	kmh.metti_anglo(si)
	quota.metti_anglo(si)
	disponi()


## fin dove si vola: { centro (x, z), raggio, tetto } in metri; vuoto se la partita non ha confini
static func confini(p: Partita) -> Dictionary:
	if not p is Battaglia or (p as Battaglia).raggio() <= 0.0:
		return {}
	var c: Vector3 = (p as Battaglia).centro()
	return {"centro": Vector2(c.x, c.z), "raggio": (p as Battaglia).raggio() + Battaglia.RAGGIO_GUARDIA, "tetto": c.y}


## la spia prima che l'aereo giri da sé: il bordo della mappa, se ci si va incontro, o la quota massima
static func limite_vicino(p: Partita, io: Aereo) -> String:
	var c: Dictionary = confini(p)
	if c.is_empty():
		return ""
	if io.pos.y > c["tetto"] - AVVISO_TETTO:
		return "MAX ALTITUDE"
	var v: Vector2 = Vector2(io.pos.x, io.pos.z) - (c["centro"] as Vector2)
	return "MAP LIMIT" if v.length() > c["raggio"] - AVVISO_CONFINE and v.dot(Vector2(io.vel.x, io.vel.z)) > 0.0 else ""


## la mappa a tutto schermo, com'è la battaglia in questo momento
func mappa_intera() -> MappaIntera:
	var p: Partita = Sessione.partita
	var io: Aereo = p.giocatore
	var m: MappaIntera = MappaIntera.new()
	m.k = k
	m.area = area
	m.col_dito = schermo_a_tocco()
	m.metti_terra(carta)
	var c: Dictionary = confini(p)
	if not c.is_empty():
		m.centro = c["centro"]
		m.raggio = c["raggio"]
		m.tetto = c["tetto"]
	m.qui = Vector2(io.pos.x, io.pos.z)
	var verso: Vector2 = Vector2(io.avanti().x, io.avanti().z)
	if verso.length() > 0.01:
		m.avanti = verso.normalized()
	for lista: Array in [p.altri, p.navi, p.aerei]:
		for x: Mezzo in lista:
			if x == io or not x.vivo or x.visto_come == &"niente" or x is Ordigno or (x is Batteria and (x as Batteria).a_bordo != null):
				continue
			m.contatti.append({"pos": Vector2(x.pos.x, x.pos.z), "chi": _di_chi(x, io), "genere": Segni.genere(x)})
			if not x is Aereo and segni.obiettivi.has(x.id) and obiettivi.fronti.is_empty():
				m.mete.append(Vector2(x.pos.x, x.pos.z))
	for l: Vector3 in segni.luoghi:
		m.mete.append(Vector2(l.x, l.z))
	if p is Battaglia:
		m.luoghi = (p as Battaglia)._dati.get("luoghi", [])
	m.fronti = obiettivi.fronti
	m.fronte = segni.fronte
	return m


func _carta_nautica(p: Partita, io: Aereo) -> void:
	var avanti: Vector3 = io.avanti()
	var f: Vector2 = Vector2(avanti.x, avanti.z)
	f = f.normalized() if f.length() > 0.01 else Vector2(0, -1)
	var d: Vector2 = Vector2(-f.y, f.x)   # la destra del pilota
	var contatti: PackedVector3Array = PackedVector3Array()
	# a terra solo ciò che in volo ha un segno: quello che la missione dice di colpire o di difendere
	for lista: Array in [p.altri, p.navi, p.aerei]:
		for m: Mezzo in lista:
			if m == io or not m.vivo or m.visto_come == &"niente" or (lista == p.altri and not segni.segnabile(m)):
				continue
			var v: Vector2 = Vector2(m.pos.x - io.pos.x, m.pos.z - io.pos.z) / carta.portata
			contatti.append(Vector3(v.dot(d), v.dot(f), _di_chi(m, io) + Minimappa.DI_CHI * Segni.genere(m)))
	var lettere: PackedVector3Array = PackedVector3Array()
	for o: Dictionary in obiettivi.fronti:
		var q: Vector2 = Vector2(o["pos"].x - io.pos.x, o["pos"].z - io.pos.z) / carta.portata
		var come: int = (o["lettera"] as String).unicode_at(0) - 65 + (8 if o["nemico"] else 0) + (16 if o["id"] == segni.fronte else 0)
		lettere.append(Vector3(q.dot(d), q.dot(f), come))
	carta.metti_lettere(lettere)
	# il nord (-z) rispetto al muso
	carta.metti(contatti, atan2(Vector2(0, -1).dot(d), Vector2(0, -1).dot(f)))


func evento(e: Evento) -> void:
	var io: Aereo = Sessione.partita.giocatore if Sessione.partita != null else null
	obiettivi.evento(e, io.id if io != null else -1)
	if e.tipo == Evento.Tipo.SPARO and io != null and e.chi != io.id:
		segni.ha_sparato(e.chi)
	if io != null and e.da == io.id and e.chi != io.id:
		if e.tipo in [Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_NAVE, Evento.Tipo.NAVE_COLPITA, Evento.Tipo.SILURO_A_SEGNO]:
			segni.a_segno(false)
		elif e.tipo in [Evento.Tipo.ABBATTUTO, Evento.Tipo.NAVE_AFFONDA]:
			segni.a_segno(true)
	if e.tipo == Evento.Tipo.STRUMENTO:
		_strumento(e.nome, e.forza < 0.5)
	elif e.tipo == Evento.Tipo.RADIO and radio_rotta.guasto < 0.0:
		var frase: String = String(e.nome)
		# solo frasi vere: una chiave interna senza testo non si mostra
		if frase.contains(" ") or Traduzioni.intera(frase) != frase:
			radio.di(frase)
