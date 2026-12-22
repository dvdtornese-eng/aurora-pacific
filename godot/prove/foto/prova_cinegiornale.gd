extends Prova
## Il cinegiornale di fine operazione: quali foto tiene, quando è pronto, e il giro completo dal primo titolo alla fine.

const Conto: GDScript = preload("res://prove/interfaccia/comune_conto.gd")


func _pulisci() -> void:
	for f: String in DirAccess.get_files_at(Cinegiornale.CARTELLA) if DirAccess.dir_exists_absolute(Cinegiornale.CARTELLA) else PackedStringArray():
		DirAccess.remove_absolute(Cinegiornale.CARTELLA + f)


func _immagine(c: Color, largo: int = 1600, alto: int = 900) -> Image:
	var i: Image = Image.create(largo, alto, false, Image.FORMAT_RGBA8)
	i.fill(c)
	return i


func prova_resta_la_foto_piu_bella() -> void:
	_pulisci()
	verifica(Cinegiornale.ricorda(&"op3-m1", 3.0, "aereo", _immagine(Color.RED)), "la prima foto si tiene")
	verifica(not Cinegiornale.ricorda(&"op3-m1", 2.0, "nave", _immagine(Color.GREEN)), "una meno bella no")
	verifica(Cinegiornale.ricorda(&"op3-m1", 5.0, "nave", _immagine(Color.BLUE)), "una più bella sì")
	verifica(not Cinegiornale.ricorda(&"dogfight", 9.0, "aereo", _immagine(Color.RED)), "i voli liberi non sono di nessuna operazione")
	var i: Image = Image.load_from_file(Cinegiornale.CARTELLA + "op3-m1.jpg")
	uguale(maxi(i.get_width(), i.get_height()), Cinegiornale.LATO, "la foto è rimpicciolita")
	verifica(i.get_pixel(5, 5).b > 0.8, "ed è quella giusta")
	verifica(FileAccess.get_file_as_bytes(Cinegiornale.CARTELLA + "op3-m1.jpg").size() < 250000, "e pesa poco")
	uguale(Cinegiornale.con_foto(3), [&"op3-m1"] as Array[StringName], "l'operazione la trova")
	uguale(Cinegiornale.con_foto(4).size(), 0, "le altre no")
	_pulisci()


func prova_non_piu_di_cinque() -> void:
	_pulisci()
	var tutte: Array[StringName] = StatoCampagna.missioni(2)
	for i: int in tutte.size():
		Cinegiornale.ricorda(tutte[i], float(10 - i), "aereo", _immagine(Color.GRAY, 64, 36))
	var r: Array[StringName] = Cinegiornale.con_foto(2)
	uguale(r.size(), Cinegiornale.AL_MASSIMO, "ne restano cinque")
	uguale(r, tutte.slice(0, Cinegiornale.AL_MASSIMO), "le più belle, nell'ordine della campagna")
	_pulisci()


func prova_ogni_scritta_in_ogni_lingua() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cinegiornale.TESTI))
	for k: String in ["testata", "fine", "salta", "chiusa", "aereo", "nave", "portaerei", "terra"]:
		for x: Dictionary in (d[k] if d[k] is Array else [d[k]]):
			for l: String in Traduzioni.LINGUE:
				verifica(x.get(l, "") != "", "%s in %s" % [k, l])


func prova_dal_titolo_alla_fine() -> void:
	_pulisci()
	Cinegiornale.ricorda(&"op3-m1", 3.0, "aereo", _immagine(Color.RED))
	Cinegiornale.ricorda(&"op3-m2", 6.0, "portaerei", _immagine(Color.BLUE, 585, 1266))
	verifica(not Cinegiornale.visto(3), "non ancora visto")
	var c: Cinegiornale = Cinegiornale.new(3)
	radice.add_child(c)
	uguale(c.scene.map(func(s: Dictionary) -> String: return s["specie"]), ["titolo", "foto", "foto", "titolo"], "titolo, due foto, fine")
	verifica(c.durata() < 32.0, "non annoia (%.0f s)" % c.durata())
	var finito: Array[bool] = [false]
	c.finito.connect(func() -> void: finito[0] = true)
	var passate: Dictionary = {}
	for i: int in int(c.durata() * 10.0) + 4:
		if finito[0]:
			break
		c._process(0.1)
		passate[c.quale] = true
	verifica(finito[0], "arriva in fondo da solo")
	uguale(passate.size(), 4, "passando per ogni scena")
	verifica(Cinegiornale.visto(3), "e non torna da solo la volta dopo")
	await radice.get_tree().process_frame
	_pulisci()


func prova_un_tocco_lo_salta() -> void:
	_pulisci()
	Cinegiornale.ricorda(&"op3-m1", 3.0, "aereo", _immagine(Color.RED, 64, 36))
	var c: Cinegiornale = Cinegiornale.new(3)
	radice.add_child(c)
	var finito: Array[bool] = [false]
	c.finito.connect(func() -> void: finito[0] = true)
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.pressed = true
	c._input(e)
	verifica(not finito[0], "il tocco che ha aperto il cinegiornale non lo chiude")
	c._process(0.8)
	c._input(e)
	verifica(finito[0], "il tocco dopo sì")
	await radice.get_tree().process_frame
	_pulisci()


## finita l'ultima missione di un'operazione si guarda il suo cinegiornale, poi si va dove si era chiesto; la volta dopo ci si va e basta
func prova_parte_dopo_l_ultima_missione() -> void:
	_pulisci()
	const CASA: String = "user://prova_cinegiornale_carriera"
	Conto.svuota(CASA)
	var conto: ServizioLocale = ServizioLocale.new(CASA)
	Archivio.apri(conto)
	var ultima: StringName = &""
	for id: StringName in StatoCampagna.missioni(2):
		if StatoCampagna.missione(id)["ruolo"] in ["principale", "finale"]:
			if ultima != &"":
				Conto.vola(conto, ultima)
			ultima = id
	Cinegiornale.ricorda(ultima, 3.0, "aereo", _immagine(Color.RED, 64, 36))
	verifica(not Cinegiornale.pronto(2), "manca ancora %s" % ultima)
	for volta: int in 2:
		var p: Battaglia = Battaglia.new()
		p.prepara(Campagna.missione(ultima), 7)
		p.finita = true
		p.esito = &"vittoria"
		var d: SchermataDebriefing = (load("res://interfaccia/debriefing.tscn") as PackedScene).instantiate() as SchermataDebriefing
		var chieste: Array[StringName] = []
		d.chiede.connect(func(azione: StringName, _dati: Dictionary) -> void: chieste.append(azione))
		radice.add_child(d)
		d.imposta_missione(Campagna.missione(ultima))
		d.imposta_esito(p)
		await radice.get_tree().process_frame
		verifica(StatoCampagna.finita(2), "l'operazione è finita")
		d.indietro()
		var film: Array[Node] = d.get_children().filter(func(n: Node) -> bool: return n is Cinegiornale)
		uguale(film.size(), 1 - volta, "il cinegiornale parte la prima volta e non la seconda")
		if volta == 0:
			uguale(chieste.size(), 0, "e intanto non si cambia schermata")
			d.indietro()
			uguale(chieste.size(), 0, "nemmeno toccando di nuovo")
			(film[0] as Cinegiornale).chiudi()
			await radice.get_tree().process_frame
		uguale(chieste.size(), 1, "poi si va, una volta sola (%s)" % [chieste])
		d.queue_free()
		await radice.get_tree().process_frame
	Archivio.chiudi()
	Conto.svuota(CASA)
	_pulisci()
