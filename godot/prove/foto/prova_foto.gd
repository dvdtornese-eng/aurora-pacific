extends AiutoMenu
## Il modo foto: si apre dalla pausa, gira e avvicina col dito, non muove la partita e rimette tutto com'era.

func _in_volo() -> ScenaVolo:
	var m: Dictionary = Modi.missione(&"dogfight", {"aereo": "f4u", "seme": 3})
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	s.missione = m
	radice.add_child(s)
	Sessione.inizia(Battaglia.new(), m, 3, null)
	return s


func prova_dalla_pausa_alla_foto_e_ritorno() -> void:
	var v: Dictionary = prima()
	var s: ScenaVolo = _in_volo()
	await fotogrammi(3)
	var i: InterfacciaVolo = s.pezzi[&"interfaccia"]
	i.apri_pausa()
	await fotogrammi(2)
	var passo: int = Sessione.partita.passo_n
	verifica(i.pausa.bottoni.has(&"foto"), "in pausa c'è il modo foto")
	i.pausa.bottoni[&"foto"].pressed.emit()
	await fotogrammi(2)
	var f: ModoFoto = i.pausa._foto
	verifica(f != null and not i.hud.visible and not i.pausa.targa.visible, "restano solo i tasti della foto")
	uguale(s.regia.vista, Regia.Vista.LIBERA, "la camera è libera")
	uguale((s.pezzi[&"cielo"] as Node).process_mode, Node.PROCESS_MODE_ALWAYS, "il cielo segue la camera anche in pausa")
	var qui: Vector3 = s.regia.camera.global_position
	var muso: Vector3 = -s.regia.soggetto.global_basis.z
	verifica((qui - s.regia.soggetto.global_position).normalized().dot(muso) > 0.4, "si comincia davanti all'aereo, di tre quarti")
	_trascina(f, 0, Vector2(400, 200), Vector2(520, 200))
	await fotogrammi(8)
	verifica(s.regia.camera.global_position.distance_to(qui) > 2.0, "un dito gira attorno all'aereo")
	f.avvicina(3.0)
	var lontana: float = f._distanza
	_tocca(f, 0, Vector2(400, 200), true)
	_tocca(f, 1, Vector2(440, 200), true)
	_muovi(f, 1, Vector2(440, 200), Vector2(480, 200))
	verifica(is_equal_approx(f._distanza, lontana * 0.5), "due dita che si aprono del doppio avvicinano del doppio (%.1f -> %.1f)" % [lontana, f._distanza])
	for n: int in 30:
		f.avvicina(0.5)
	verifica(f._distanza >= f._lungo * ModoFoto.VICINO - 0.01, "guasto voluto: non si entra nell'aereo")
	var vicino_da: float = f._distanza
	_tasto_pad(f, JOY_BUTTON_LEFT_SHOULDER)
	verifica(f._distanza > vicino_da, "L1 allontana")
	_tasto_pad(f, JOY_BUTTON_RIGHT_SHOULDER)
	verifica(is_equal_approx(f._distanza, vicino_da), "R1 riavvicina")
	var meno: InputEventKey = InputEventKey.new()
	meno.physical_keycode = KEY_MINUS
	meno.keycode = KEY_MINUS
	meno.pressed = true
	f._unhandled_input(meno)
	verifica(f._distanza > vicino_da, "anche col - della tastiera")
	uguale(Sessione.partita.passo_n, passo, "la partita non è andata avanti di un passo")
	f.bottoni[&"chiudi"].pressed.emit()
	await fotogrammi(2)
	verifica(i.hud.visible and i.pausa.targa.visible, "chiudendo si torna alla pausa")
	uguale(s.regia.vista, Regia.Vista.INSEGUI, "e la camera torna dietro l'aereo")
	verifica((s.pezzi[&"cielo"] as Node).process_mode != Node.PROCESS_MODE_ALWAYS, "e il mondo torna a fermarsi con la pausa")
	i.chiudi_pausa()
	Sessione.chiudi()
	s.queue_free()
	await fotogrammi(2)
	dopo(v)


## dovunque vada l'aereo e dovunque sia il sole si parte davanti al muso, dalla parte illuminata
func prova_si_comincia_di_tre_quarti() -> void:
	for n: int in 12:
		var avanti: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, n * 0.52)
		var sole: Vector3 = Vector3(0.7, 0.5, 0.2).normalized()
		var s: Vector2 = ModoFoto.tre_quarti(avanti, sole)
		var dove: Vector3 = Basis(Vector3.UP, -s.x) * Vector3(0.0, 0.0, 1.0)       # come la mette Regia._libera
		verifica(dove.dot(avanti) > 0.7, "rotta %d: davanti" % n)
		var altra: Vector3 = avanti * 2.0 * dove.dot(avanti) - dove
		verifica(dove.dot(sole) >= altra.dot(sole) - 0.001, "rotta %d: dalla parte del sole" % n)
	verifica(ModoFoto.tre_quarti(Vector3.UP, Vector3.UP).is_finite(), "anche in verticale")


## i tasti stanno nello schermo, sono grandi quanto un dito e non si coprono, in ogni formato e in ogni lingua
func prova_i_tasti_stanno_nello_schermo() -> void:
	var v: Dictionary = prima()
	for lingua: String in Traduzioni.LINGUE:
		Traduzioni.imposta(lingua)
		for formato: String in ["390x844", "844x390", "667x375", "820x1180", "1180x820"]:
			var vista: SubViewport = schermo(formato)
			var f: ModoFoto = ModoFoto.new()
			vista.add_child(f)
			f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			for n: int in ModoFoto.FILTRI.size():
				f.metti_filtro(n)
				f.ridisponi(KitMenu.punto(vista), KitMenu.area(vista))
				_controlla(f, [&"chiudi", &"filtro", &"scatta"], vista, "%s %s %s" % [lingua, formato, ModoFoto.FILTRI[n]])
			f.mostra(Image.create(320, 180, false, Image.FORMAT_RGB8))
			_controlla(f, [&"torna", &"salva"], vista, "%s %s anteprima" % [lingua, formato])
			verifica(not Rect2(f._foto.position, f._foto.size).intersects(f.bottoni[&"salva"].get_rect()), "%s %s: la foto non sta sotto il tasto" % [lingua, formato])
			verifica(f.foto.size() > 100 and f.foto[0] == 0xFF and f.foto[1] == 0xD8, "la foto è un JPEG")
			f.queue_free()
	dopo(v)


func _controlla(f: ModoFoto, nomi: Array, vista: SubViewport, chi: String) -> void:
	var tutto: Rect2 = Rect2(Vector2.ZERO, vista.size)
	for n: StringName in nomi:
		var r: Rect2 = f.bottoni[n].get_rect()
		verifica(tutto.encloses(r), "%s: %s sta nello schermo (%s)" % [chi, n, r])
		verifica(minf(r.size.x, r.size.y) / f.k >= 44.0, "%s: %s è grande quanto un dito" % [chi, n])
		for altro: StringName in nomi:
			if altro > n:
				verifica(not r.intersects(f.bottoni[altro].get_rect()), "%s: %s e %s non si coprono" % [chi, n, altro])


## la pagina riceve la foto come testo e un nome di file; una pagina vecchia che non sa salvarla non fa danni
class Pagina:
	extends RefCounted
	var avute: Array = []

	func foto(dati: String, nome: String) -> void:
		avute.append([dati, nome])


func prova_la_foto_arriva_alla_pagina() -> void:
	var era: Array = [PaginaWeb.web, PaginaWeb.pagina]
	var p: Pagina = Pagina.new()
	PaginaWeb.web = true
	PaginaWeb.pagina = p
	verifica(PaginaWeb.salva_foto(PackedByteArray([0xFF, 0xD8, 1]), "a.jpg"), "la pagina la prende")
	uguale(p.avute, [["/9gB", "a.jpg"]], "come testo base64, col suo nome")
	PaginaWeb.pagina = RefCounted.new()
	verifica(not PaginaWeb.salva_foto(PackedByteArray([1]), "a.jpg"), "guasto voluto: una pagina senza «foto» dice di no")
	PaginaWeb.web = era[0]
	PaginaWeb.pagina = era[1]


func _tasto_pad(f: ModoFoto, quale: JoyButton) -> void:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = quale
	e.pressed = true
	f._unhandled_input(e)


func _tocca(f: ModoFoto, dito: int, dove: Vector2, giu: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = dito
	e.position = dove * f.k
	e.pressed = giu
	f._unhandled_input(e)


func _muovi(f: ModoFoto, dito: int, da: Vector2, a: Vector2) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = dito
	e.position = a * f.k
	e.relative = (a - da) * f.k
	f._unhandled_input(e)


func _trascina(f: ModoFoto, dito: int, da: Vector2, a: Vector2) -> void:
	_tocca(f, dito, da, true)
	_muovi(f, dito, da, a)
	_tocca(f, dito, a, false)
