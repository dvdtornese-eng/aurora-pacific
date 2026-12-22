class_name HudVolo
extends Control
## L'HUD di volo: strumenti, contatori, carta, radio, spie, pulsanti a tocco e segni sulla scena. Niente cartelli.
## Legge Sessione.partita e basta. Tutte le misure in punti dello schermo (per `k` = unità per punto); l'area sicura
## tiene tutto lontano da tacca e barra Home. Ridisegna solo ciò che cambia.

const Pezzo := preload("res://interfaccia/hud/pezzo.gd")
const Pulsante := preload("res://interfaccia/hud/pulsante.gd")
const Leva := preload("res://interfaccia/hud/leva.gd")
const Strumento := preload("res://interfaccia/hud/strumento.gd")
const Contatori := preload("res://interfaccia/hud/contatori.gd")
const Danni := preload("res://interfaccia/hud/danni.gd")
const Minimappa := preload("res://interfaccia/hud/minimappa.gd")
const Radio := preload("res://interfaccia/hud/radio.gd")
const Spia := preload("res://interfaccia/hud/spia.gd")
const Stick := preload("res://interfaccia/hud/stick.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")

const QUOTA_CARRELLO: float = 350.0   ## m dal suolo: sotto compaiono carrello e flap, come oggi
## nome -> [chiave, diametro, corpo, colore]
const PULSANTI: Dictionary[StringName, Array] = {
	&"fuoco": ["FIRE", 96.0, 17, Color(1.0, 0.45, 0.3)],
	&"turbo": ["BOOST", 68.0, 13, TemaUI.CREMA],
	&"freno": ["BRAKE", 62.0, 12, TemaUI.CREMA],
	&"schivata": ["EVADE", 68.0, 12, TemaUI.CIELO],
	&"ordine": ["COVER", 56.0, 11, TemaUI.CIELO],
	&"carrello": ["GEAR", 54.0, 11, TemaUI.VERDE],
	&"flap": ["FLAPS", 54.0, 11, TemaUI.VERDE],
	&"sgancio": ["DROP", 62.0, 11, TemaUI.AMBRA],
}

## per le prove e le foto, che non hanno uno schermo vero: unità per punto, margini (alto, destra, basso, sinistra in
## punti) e schermo a tocco (1 sì, 0 no). 0, [] e -1 = si legge il sistema
static var punto_prova: float = 0.0
static var sicura_prova: Array[float] = []
static var tocco_prova: int = -1

var camera: Camera3D
var scena: ScenaVolo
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
var danni: Danni
var carta: Minimappa
var radio: Radio
var spia: Spia
var stick: Stick
var segni: Segni
var _sporco: bool = true
var _giro: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	segni = _nuovo(Segni, "Segni") as Segni
	for nome: StringName in PULSANTI:
		var b: Pulsante = _nuovo(Pulsante, String(nome).capitalize()) as Pulsante
		b.colore = PULSANTI[nome][3]
		b.corpo = PULSANTI[nome][2]
		b.metti_testo(PULSANTI[nome][0])
		if nome == &"fuoco":
			b.icona = &"mirino"
		b.visible = false
		pulsanti[nome] = b
	for nome: StringName in [&"visuale", &"pausa"]:
		var b: Pulsante = _nuovo(Pulsante, String(nome).capitalize()) as Pulsante
		b.icona = nome
		b.colore = TemaUI.CARTA
		pulsanti[nome] = b
	leva = _nuovo(Leva, "Leva") as Leva
	leva.visible = false
	kmh = _nuovo(Strumento, "Velocita") as Strumento
	motore = _nuovo(Strumento, "Motore") as Strumento
	motore.tipo = &"motore"
	quota = _nuovo(Strumento, "Quota") as Strumento
	quota.tipo = &"alt"
	contatori = _nuovo(Contatori, "Contatori") as Contatori
	danni = _nuovo(Danni, "Danni") as Danni
	danni.visible = false
	carta = _nuovo(Minimappa, "Carta") as Minimappa
	radio = _nuovo(Radio, "Radio") as Radio
	spia = _nuovo(Spia, "Spia") as Spia
	stick = _nuovo(Stick, "Stick") as Stick
	get_viewport().size_changed.connect(disponi)
	Impostazioni.cambiata.connect(_impostazione_cambiata)
	disponi()


func _nuovo(tipo: GDScript, nome: String) -> Control:
	var n: Control = tipo.new()
	n.name = nome
	add_child(n)
	return n


## ciò che ha un posto fisso sullo schermo (senza segni e stick), per le prove e per tenere libere le scritte
func elementi() -> Array[Pezzo]:
	var v: Array[Pezzo] = []
	for c: Node in get_children():
		if c != segni and c != stick and (c as Control).visible:
			v.append(c as Pezzo)
	return v


func schermo_a_tocco() -> bool:
	return tocco_prova == 1 if tocco_prova >= 0 else DisplayServer.is_touchscreen_available()


## i pulsanti di pausa e visuale non sono comandi di volo: li cerca qui l'interfaccia. "" se non c'è niente sotto
func pulsante_interfaccia(p: Vector2) -> StringName:
	for nome: StringName in [&"pausa", &"visuale"]:
		var b: Pulsante = pulsanti[nome]
		var r: Rect2 = b.get_global_rect()
		if b.is_visible_in_tree() and p.distance_to(r.get_center()) <= r.size.x / 2.0 + 4.0 * k:
			return nome
	return &""


# ---------------------------------------------------------------- disposizione

## margini dell'area sicura in punti: alto, destra, basso, sinistra
func _margini() -> Array[float]:
	if not sicura_prova.is_empty():
		return sicura_prova
	if not OS.has_feature("mobile"):
		return [0.0, 0.0, 0.0, 0.0]
	var finestra: Vector2 = Vector2(DisplayServer.window_get_size())
	var r: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	var u: float = get_viewport_rect().size.x / maxf(1.0, finestra.x) / k
	return [r.position.y * u, (finestra.x - r.end.x) * u, (finestra.y - r.end.y) * u, r.position.x * u]


func _posto(n: Control, r: Rect2, specchia: bool = false) -> void:
	if specchia:
		r.position.x = area.position.x + area.end.x - r.end.x
	(n as Pezzo).k = k
	n.position = r.position * k
	n.size = r.size * k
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
	var stretto: bool = telefono and dim.y > dim.x
	var mancino: bool = Impostazioni.leggi("comandi/disposizione_tocco") == "sinistra"
	var alto_a: float = area.position.y
	var sx: float = area.position.x
	var dx: float = area.end.x
	var giu: float = area.end.y

	_posto(segni, Rect2(Vector2.ZERO, dim))
	segni.max_scritte = 4 if telefono else 7
	stick.k = k
	stick.size = Vector2(128, 128) * k

	# gli strumenti: raggio secondo lo schermo
	var rq: float = 27.0 if stretto else (34.0 if telefono else 44.0)
	var dq: float = ceilf(rq * 2.2)
	var passo: float = dq + 6.0
	var largo_q: float = dq * 3.0 + 12.0

	# il gruppo del pollice, dall'angolo in basso a destra: [dal bordo destro, dal basso]
	var base: float = dq + 10.0 if stretto else (0.0 if telefono else 24.0)
	var posti: Dictionary[StringName, Vector2] = {
		&"fuoco": Vector2(0, 0), &"turbo": Vector2(104, 4), &"freno": Vector2(108, 80), &"schivata": Vector2(14, 104),
		&"ordine": Vector2(180, 8), &"carrello": Vector2(180, 80), &"flap": Vector2(180, 136) if stretto else Vector2(238, 80),
		&"sgancio": Vector2(96, 150),
	}
	for nome: StringName in posti:
		var d: float = PULSANTI[nome][1]
		_posto(pulsanti[nome], Rect2(dx - posti[nome].x - d, giu - base - posti[nome].y - d, d, d), mancino)
	_posto(leva, Rect2(dx - 44.0, giu - base - 310.0, 44.0, 134.0), mancino)

	# in alto
	_posto(pulsanti[&"pausa"], Rect2(dx - 44.0, alto_a, 44, 44))
	_posto(pulsanti[&"visuale"], Rect2(dx - 96.0, alto_a, 44, 44))
	var largo_c: float = 190.0 if telefono else 230.0
	# da mancini la leva sta a sinistra: col telefono di lato contatori e danni le si mettono accanto
	var da_c: float = sx + (52.0 if mancino and telefono and not stretto else 0.0)
	_posto(contatori, Rect2(da_c, alto_a, largo_c, contatori.altezza()))
	var sotto: float = alto_a + contatori.altezza() + 8.0
	_posto(danni, Rect2(da_c, sotto, 56, 56))
	if stretto:
		_posto(radio, Rect2(sx + 64.0, sotto, area.size.x - 64.0, 56.0))
	else:
		var da: float = da_c + largo_c + 12.0
		var a: float = dx - 96.0 - 12.0
		var w: float = minf(480.0, a - da)
		_posto(radio, Rect2(clampf(dim.x / 2.0 - w / 2.0, da, a - w), alto_a, w, 56.0))

	# la carta in basso dalla parte dello stick
	var rm: float = (52.0 if stretto else 56.0) if telefono else clampf(minf(dim.x, dim.y) * 0.11, 80.0, 105.0)
	var dm: float = rm * 2.0 + 8.0
	var fondo_carta: float = giu - (dq + 10.0 if stretto else 0.0)
	_posto(carta, Rect2(sx, fondo_carta - dm, dm, dm), mancino)

	# gli strumenti in basso al centro, ritirati se il pollice o la carta arrivano fin lì
	var x: float = dim.x / 2.0 - largo_q / 2.0
	if not stretto and schermo_a_tocco():
		var libero_da: float = sx + dm + 8.0
		var libero_a: float = dx - 236.0 - 8.0
		if mancino:
			libero_da = sx + 236.0 + 8.0
			libero_a = dx - dm - 8.0
		x = clampf(x, libero_da, maxf(libero_da, libero_a - largo_q))
	var tre: Array[Strumento] = [kmh, motore, quota]
	for i: int in 3:
		_posto(tre[i], Rect2(x + i * passo, giu - dq, dq, dq))
	var sy: float = giu - base - 240.0 if stretto else giu - dq - 34.0
	_posto(spia, Rect2(x + largo_q / 2.0 - 80.0, sy, 160, 26))
	_sporco = true


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_TRANSLATION_CHANGED:
		_sporco = true


## mancino, colori: cambiati dalle opzioni mentre si è in pausa, valgono subito
func _impostazione_cambiata(gruppo: StringName, _chiave: StringName) -> void:
	if gruppo == &"comandi" or gruppo == &"accesso":
		disponi()


# ---------------------------------------------------------------- la partita

func azzera() -> void:
	radio.zitta()
	segni.azzera()
	_sporco = true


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
	visible = p != null
	if p == null:
		return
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
	_contatori(p, io)
	_strumenti(p, io)
	_pulsanti_di_volo(p, io, vola and con_tocco)
	_giro += 1
	if io != null and (_giro % 4 == 1 or _sporco):
		_carta_nautica(p, io)
	var allarme: String = ""
	if vola and not io.a_terra:
		var sul_suolo: float = io.pos.y - p.mondo.quota_suolo(io.pos.x, io.pos.z)
		if not io.comandi.carrello and io.vel.y < -3.0 and sul_suolo < maxf(60.0, -io.vel.y * 6.0):
			allarme = "PULL UP"
		elif io.stallo > 0.35:
			allarme = "STALL"
	spia.metti(allarme, p.secondi())
	radio.scorri(delta)
	if _sporco:
		_sporco = false
		segni.occupati.clear()
		for e: Pezzo in elementi():
			if e != radio and e != spia:
				segni.occupati.append(Rect2(e.position / k, e.size / k))
	segni.cloche = Vector2(Sessione.comandi.rollio, Sessione.comandi.beccheggio)
	segni.aggiorna(p, camera, scena, area, delta)


func _contatori(p: Partita, io: Aereo) -> void:
	var nemici: int = 0
	var zeri: bool = true
	var squadra: int = io.squadra if io != null else Mezzo.USA
	for a: Aereo in p.aerei:
		if a.vivo and a.squadra != squadra:
			nemici += 1
			zeri = zeri and a.tipo == &"a6m"
	var alto: float = contatori.altezza()
	var salute: float = opzionale(io, &"salute") if io != null else -1.0
	var munizioni: float = opzionale(io, &"munizioni") if io != null else -1.0
	contatori.metti("ZEROS" if zeri and nemici > 0 else "ENEMY", nemici, int(p.secondi()), salute, munizioni)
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


func _strumenti(p: Partita, io: Aereo) -> void:
	if io == null:
		return
	var c: ComandiVolo = Sessione.comandi
	kmh.metti(roundi(io.tas * 3.6))
	quota.metti(maxi(0, roundi(io.pos.y)))
	var manetta: float = comandi.manetta if comandi != null else c.manetta
	motore.metti(roundi(manetta * 100.0), c.emergenza and p.passo_n > 0)


func _pulsanti_di_volo(p: Partita, io: Aereo, si: bool) -> void:
	for nome: StringName in [&"fuoco", &"turbo", &"freno", &"schivata"]:
		_mostra(pulsanti[nome], si)
	_mostra(leva, si)
	if si:
		leva.metti(comandi.manetta, comandi.tenuto(&"turbo"))
	var basso: bool = si and (io.a_terra or io.pos.y - p.mondo.quota_suolo(io.pos.x, io.pos.z) < QUOTA_CARRELLO)
	_mostra(pulsanti[&"carrello"], si and (basso or comandi.carrello))
	_mostra(pulsanti[&"flap"], si and (basso or comandi.flap > 0.0))
	var gregari: bool = false
	if si:
		for a: Aereo in p.aerei:
			gregari = gregari or (a != io and a.vivo and a.squadra == io.squadra and a.ruolo == &"caccia")
	_mostra(pulsanti[&"ordine"], gregari)
	if gregari:
		pulsanti[&"ordine"].metti_testo(ComandiGiocatore.ORDINI[comandi.ordine_n])
	var carico: int = int(opzionale(io, &"carico_rimasto")) if si else 0
	_mostra(pulsanti[&"sgancio"], carico > 0)
	if carico > 0:
		pulsanti[&"sgancio"].metti_testo("DROP", carico)
	if si:
		var c: Color = TemaUI.AMBRA if comandi.carrello else TemaUI.VERDE
		if pulsanti[&"carrello"].colore != c:
			pulsanti[&"carrello"].colore = c
			pulsanti[&"carrello"].queue_redraw()


func _carta_nautica(p: Partita, io: Aereo) -> void:
	var avanti: Vector3 = io.avanti()
	var f: Vector2 = Vector2(avanti.x, avanti.z)
	f = f.normalized() if f.length() > 0.01 else Vector2(0, -1)
	var d: Vector2 = Vector2(-f.y, f.x)   # la destra del pilota
	var contatti: PackedVector3Array = PackedVector3Array()
	for lista: Array in [p.navi, p.aerei]:
		for m: Mezzo in lista:
			if m == io or not m.vivo:
				continue
			var v: Vector2 = Vector2(m.pos.x - io.pos.x, m.pos.z - io.pos.z) / Minimappa.PORTATA
			var specie: int = (0 if m.squadra != io.squadra else 1) + (2 if m is Nave else 0)
			contatti.append(Vector3(v.dot(d), v.dot(f), specie))
	# il nord (-z) rispetto al muso
	carta.metti(contatti, atan2(Vector2(0, -1).dot(d), Vector2(0, -1).dot(f)))


func evento(e: Evento) -> void:
	if e.tipo == Evento.Tipo.RADIO:
		var frase: String = String(e.nome)
		# solo frasi vere: una chiave interna senza testo non si mostra
		if frase.contains(" ") or Traduzioni.intera(frase) != frase:
			radio.di(frase)
