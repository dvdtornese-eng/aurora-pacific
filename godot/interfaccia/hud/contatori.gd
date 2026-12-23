extends "res://interfaccia/hud/pezzo.gd"
## In alto a sinistra: di che cosa si occupa l'obiettivo (vedi `Obiettivi.quadro`) e il tempo; sotto, salute e munizioni solo se
## il nucleo le dice.

const CORPO_DISTANZA: int = 15
const CORPO_PUNTI: int = 16
const NUOVI_S: float = 1.6     ## per quanto i punti appena fatti prendono il posto del moltiplicatore

var chiave: String = ""        ## «BOMBERS», «KAGA»…; vuota = resta solo il tempo
var valore: String = ""        ## quanti, o a che distanza
var amico: bool = false        ## è dei nostri: da coprire, o la base a cui tornare
var secondi: int = 0
var salute: float = -1.0       ## -1 = il nucleo non la dice: niente barra
var munizioni: float = -1.0
var solo_uno: bool = false     ## sul telefono e sul tablet: l'obiettivo, o il tempo se obiettivo non c'è. Mai tutti e due
var punti: int = -1            ## battaglia infinita: i punti, da quanto si moltiplicano e gli ultimi fatti. -1 = non si contano
var molt: int = 1
var nuovi: int = 0
var benzina: float = -1.0      ## -1 = non si mostra: c'è solo sotto metà serbatoio o mentre si rifornisce
var sosta: bool = false        ## si sta rifornendo
var obiettivi: PackedInt32Array = []   ## uno per obiettivo detto finora: 0 aperto, 1 riuscito, -1 fallito


## `quadro` = [chiave, valore, amico], vuoto se non c'è niente da dire
func metti(quadro: Array, s: int, sal: float, mun: float) -> void:
	var c: String = quadro[0] if not quadro.is_empty() else ""
	var v: String = quadro[1] if not quadro.is_empty() else ""
	if c != chiave or v != valore or s != secondi or sal != salute or mun != munizioni:
		chiave = c
		valore = v
		amico = quadro[2] if not quadro.is_empty() else false
		secondi = s
		salute = sal
		munizioni = mun
		queue_redraw()


func metti_benzina(l: float, s: bool) -> void:
	l = snappedf(l, 0.01) if l >= 0.0 else -1.0
	if l != benzina or s != sosta:
		benzina = l
		sosta = s
		queue_redraw()


func metti_obiettivi(stati: PackedInt32Array) -> void:
	if stati != obiettivi:
		obiettivi = stati.duplicate()
		queue_redraw()


func metti_punti(p: int, m: int, n: int) -> void:
	if p != punti or m != molt or n != nuovi:
		punti = p
		molt = m
		nuovi = n
		queue_redraw()


func altezza() -> float:
	return 40.0 + (22.0 if punti >= 0 else 0.0) + (10.0 if salute >= 0.0 else 0.0) + (17.0 if munizioni >= 0.0 else 0.0) + (17.0 if benzina >= 0.0 else 0.0) + (16.0 if not obiettivi.is_empty() else 0.0)


func testi_stretti() -> PackedStringArray:
	var male: PackedStringArray = PackedStringArray()
	for k_: String in [chiave, "TIME", "AMMO"]:
		if corpo_per(Traduzioni.t(k_), TemaUI.titoli(), 11, _massimo()) < 0:
			male.append("«%s» non sta nella cella" % Traduzioni.t(k_))
	return male


## quanto può essere larga la parola sotto un numero
func _massimo() -> float:
	return dim().x / (1.0 if solo_uno else 2.0) - 16.0


## un rombo per obiettivo: vuoto se aperto, verde con la spunta se riuscito, rosso con la croce se fallito
func _rombo(stato: int) -> TelaHud.Figura:
	return figura("rombo|%d" % stato, Rect2(-8, -8, 16, 16), func(p: Control) -> void: _disegna_rombo(p, stato))


static func _disegna_rombo(p: Control, stato: int) -> void:
	var rombo: PackedVector2Array = PackedVector2Array([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)])
	match stato:
		0:
			rombo.append(rombo[0])
			p.call(&"spezzata", rombo, AMBRA, 1.8)
			p.call(&"disco", Vector2.ZERO, 1.6, AMBRA)
		1:
			p.call(&"poli", rombo, TemaUI.VERDE, Color(0, 0, 0, 0.6))
			p.call(&"spezzata", PackedVector2Array([Vector2(-3, 0), Vector2(-0.8, 2.4), Vector2(3, -2.4)]), NOTTE, 1.6)
		_:
			p.call(&"poli", rombo, TemaUI.ROSSO, Color(0, 0, 0, 0.6))
			p.call(&"linea", Vector2(-2.4, -2.4), Vector2(2.4, 2.4), NOTTE, 1.6)
			p.call(&"linea", Vector2(2.4, -2.4), Vector2(-2.4, 2.4), NOTTE, 1.6)


func cataloga() -> void:
	targa_figura(6.0, 0.5)
	cifre(18, "0123456789:")
	cifre(CORPO_DISTANZA, "0123456789 .KM")
	cifre(CORPO_PUNTI, "0123456789 ×+")
	for c: String in ["ENEMY", "ZEROS", "BOMBERS", "TRANSPORTS", "TARGET", "BASE", "KAGA", "HIRYU", "TIME"]:
		parola_pronta(c, _massimo() + 2.0)
	for c: String in ["AMMO", "FUEL", "SERVICE"]:
		parola_pronta(c, 10000.0)
	for stato: int in [-1, 0, 1]:
		_rombo(stato)


func parola_pronta(che: String, massimo: float) -> void:
	var t: String = Traduzioni.t(che)
	var c: int = corpo_per(t, TemaUI.titoli(), 11, massimo)
	tela.parola(t, c if c > 0 else int(TemaUI.CORPO_MINIMO), TemaUI.titoli(), true)


func _draw() -> void:
	var d: Vector2 = dim()
	lastra(Rect2(Vector2.ZERO, d), 6.0, 0.5)
	var solo_tempo: bool = chiave.is_empty()
	var cella: float = d.x if solo_tempo or solo_uno else d.x / 2.0
	if not solo_tempo:
		_cella(0.0, cella, Traduzioni.t(chiave), valore, CORPO_DISTANZA if valore.ends_with("M") else 18, TemaUI.amico() if amico else TemaUI.nemico())
	if solo_tempo or not solo_uno:
		_cella(d.x - cella, cella, Traduzioni.t("TIME"), "%d:%02d" % [secondi / 60, secondi % 60], 18, Color(AMBRA, 0.85))
	var y: float = 41.0
	if punti >= 0:
		var scritti: String = TemaUI.migliaia(punti)
		numero(scritti, Vector2(10.0 + largo(scritti, CORPO_PUNTI, TemaUI.titoli()) / 2.0, y + 7.0), CORPO_PUNTI, CREMA)
		var accanto: String = "+%d" % nuovi if nuovi > 0 else ("×%d" % molt if molt > 1 else "")
		if accanto != "":
			numero(accanto, Vector2(d.x - 8.0 - largo(accanto, CORPO_PUNTI, TemaUI.titoli()) / 2.0, y + 7.0), CORPO_PUNTI, TemaUI.VERDE if nuovi > 0 else AMBRA)
		y += 22.0
	if salute >= 0.0:
		var col: Color = TemaUI.VERDE if salute > 0.5 else (AMBRA if salute > 0.25 else TemaUI.ROSSO)
		var passo: float = (d.x - 16.0) / 20.0
		for i: int in 20:
			barra(Rect2(8.0 + i * passo, y, passo - 2.0, 5.0), col if (i + 0.5) / 20.0 < salute else Color(CARTA, 0.14))
		y += 10.0
	if munizioni >= 0.0:
		var nome: String = Traduzioni.t("AMMO")
		var l: float = largo(nome, 11, TemaUI.titoli())
		parola(nome, Vector2(8.0 + l / 2.0, y + 5.0), 11, SPENTO)
		var barretta: Rect2 = Rect2(14.0 + l, y + 2.0, d.x - l - 22.0, 6.0)
		barra(barretta, Color(0, 0, 0, 0.45))
		if munizioni > 0.0:
			barra(Rect2(barretta.position, Vector2(barretta.size.x * clampf(munizioni, 0.0, 1.0), 6.0)), TemaUI.ROSSO if munizioni <= 0.1 else (AMBRA if munizioni <= 0.25 else CREMA))
		y += 17.0
	if benzina >= 0.0:
		var che: String = Traduzioni.t("SERVICE" if sosta else "FUEL")
		var w: float = largo(che, 11, TemaUI.titoli())
		parola(che, Vector2(8.0 + w / 2.0, y + 5.0), 11, SPENTO)
		var serbatoio: Rect2 = Rect2(14.0 + w, y + 2.0, d.x - w - 22.0, 6.0)
		barra(serbatoio, Color(0, 0, 0, 0.45))
		if benzina > 0.0:
			barra(Rect2(serbatoio.position, Vector2(serbatoio.size.x * benzina, 6.0)), TemaUI.VERDE if sosta else (TemaUI.ROSSO if benzina <= 0.1 else (AMBRA if benzina <= Benzina.RISERVA else CREMA)))
		y += 17.0
	# gli obiettivi
	for i: int in obiettivi.size():
		timbro(_rombo(obiettivi[i]), Vector2(16.0 + i * 18.0, y + 6.0))


func _cella(x: float, larga: float, nome: String, testo: String, corpo: int, colore: Color) -> void:
	barra(Rect2(x + 6, 7, 2, 26), colore)
	var cx: float = x + 8.0 + (larga - 8.0) / 2.0
	numero(testo, Vector2(cx, 14), corpo, CREMA)
	parola(nome, Vector2(cx, 30), 11, SPENTO, larga - 14.0)
