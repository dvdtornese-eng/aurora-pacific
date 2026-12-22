extends "res://interfaccia/hud/pezzo.gd"
## In alto a sinistra: nemici rimasti e tempo; sotto, salute e munizioni solo se il nucleo le dice.

var chiave_nemici: String = "ENEMY"
var nemici: int = 0
var secondi: int = 0
var salute: float = -1.0       ## -1 = il nucleo non la dice: niente barra
var munizioni: float = -1.0
var obiettivi: PackedInt32Array = []   ## uno per obiettivo detto finora: 0 aperto, 1 riuscito, -1 fallito


func metti(chiave: String, n: int, s: int, sal: float, mun: float) -> void:
	if chiave != chiave_nemici or n != nemici or s != secondi or sal != salute or mun != munizioni:
		chiave_nemici = chiave
		nemici = n
		secondi = s
		salute = sal
		munizioni = mun
		queue_redraw()


func metti_obiettivi(stati: PackedInt32Array) -> void:
	if stati != obiettivi:
		obiettivi = stati.duplicate()
		queue_redraw()


func altezza() -> float:
	return 40.0 + (10.0 if salute >= 0.0 else 0.0) + (17.0 if munizioni >= 0.0 else 0.0) + (16.0 if not obiettivi.is_empty() else 0.0)


func testi_stretti() -> PackedStringArray:
	var male: PackedStringArray = PackedStringArray()
	for k_: String in [chiave_nemici, "TIME", "AMMO"]:
		if corpo_per(Traduzioni.t(k_), TemaUI.titoli(), 11, dim().x / 2.0 - 16.0) < 0:
			male.append("«%s» non sta nella cella" % Traduzioni.t(k_))
	return male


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
	for chiave: String in ["ENEMY", "ZEROS", "TIME"]:
		parola_pronta(chiave, dim().x / 2.0 - 14.0)
	parola_pronta("AMMO", 10000.0)
	for stato: int in [-1, 0, 1]:
		_rombo(stato)


func parola_pronta(chiave: String, massimo: float) -> void:
	var t: String = Traduzioni.t(chiave)
	var c: int = corpo_per(t, TemaUI.titoli(), 11, massimo)
	tela.parola(t, c if c > 0 else int(TemaUI.CORPO_MINIMO), TemaUI.titoli(), true)


func _draw() -> void:
	var d: Vector2 = dim()
	lastra(Rect2(Vector2.ZERO, d), 6.0, 0.5)
	var cella: float = d.x / 2.0
	var valori: Array[String] = [str(nemici), "%d:%02d" % [secondi / 60, secondi % 60]]
	var nomi: Array[String] = [Traduzioni.t(chiave_nemici), Traduzioni.t("TIME")]
	for i: int in 2:
		var x: float = cella * i
		barra(Rect2(x + 6, 7, 2, 26), TemaUI.nemico() if i == 0 else Color(AMBRA, 0.85))
		var cx: float = x + 8.0 + (cella - 8.0) / 2.0
		numero(valori[i], Vector2(cx, 14), 18, CREMA)
		parola(nomi[i], Vector2(cx, 30), 11, SPENTO, cella - 14.0)
	var y: float = 41.0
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
	# gli obiettivi
	for i: int in obiettivi.size():
		timbro(_rombo(obiettivi[i]), Vector2(16.0 + i * 18.0, y + 6.0))
