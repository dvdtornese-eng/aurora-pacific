extends Prova
## La musica fuori dal volo (Davide, 23/12: «non c'è musica nel menu»). Il gioco vero parte da Principale e si misura il suono che
## esce davvero dal bus «Musica», non solo che il lettore dica di suonare: un lettore acceso a -40 dB, o nessun lettore, qui non passa.

## sotto questo picco, col cursore al suo valore di fabbrica, la musica non si sente
const SI_SENTE_DB: float = -30.0
## e il volume voluto: il video di apertura sta a -14 LUFS, il menu non deve crollare (il brano è a -17,7)
const MENU_DB: float = 0.0


func _attendi(secondi: float) -> void:
	await radice.get_tree().create_timer(secondi, true, false, true).timeout


## il picco più alto uscito dal bus «Musica» negli ultimi `secondi`
func _picco(secondi: float) -> float:
	var i: int = AudioServer.get_bus_index(&"Musica")
	var alto: float = -200.0
	var fine: int = Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < fine:
		await radice.get_tree().process_frame
		alto = maxf(alto, maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0)))
	return alto


## il clic dura 50 ms: il misuratore del bus può saltarlo, qui si prende ogni campione che esce da «Interfaccia»
func _ciocco() -> float:
	var i: int = AudioServer.get_bus_index(&"Interfaccia")
	var presa: AudioEffectCapture = AudioEffectCapture.new()
	presa.buffer_length = 2.0
	AudioServer.add_bus_effect(i, presa)
	KitMenu.suono(&"clic")
	await _attendi(0.6)
	var alto: float = 0.0
	for v: Vector2 in presa.get_buffer(presa.get_frames_available()):
		alto = maxf(alto, maxf(absf(v.x), absf(v.y)))
	AudioServer.remove_bus_effect(i, AudioServer.get_bus_effect_count(i) - 1)
	return linear_to_db(maxf(alto, 1e-9))


func _musiche(p: Principale) -> Array[Node]:
	return p.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is MusicaMenu)


func prova_la_musica_si_sente_nel_menu_e_passa_fra_le_schermate() -> void:
	var p: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	radice.add_child(p)
	await _attendi(2.0)
	uguale(p.scena, &"menu", "il gioco si apre sul menu")
	uguale(_musiche(p).size(), 1, "nel menu c'è la musica, una sola")
	if _musiche(p).is_empty():
		return
	var m: MusicaMenu = _musiche(p)[0] as MusicaMenu
	var nel_menu: float = await _picco(2.0)
	verifica(m.lettore.volume_db >= MENU_DB, "a volume pieno, vicino a quello del video: %.1f dB" % m.lettore.volume_db)
	verifica(nel_menu > SI_SENTE_DB, "nel menu la musica si sente: picco %.1f dB sul bus Musica" % nel_menu)
	await p.vai(&"hangar")
	await _attendi(0.3)
	verifica(_musiche(p).size() == 1 and _musiche(p)[0] == m and m.lettore.playing, "nell'hangar continua la stessa, senza ripartire")
	var in_hangar: float = await _picco(1.0)
	verifica(in_hangar > SI_SENTE_DB, "e si sente: %.1f dB" % in_hangar)
	# i pulsanti dei menu fanno il loro clic, e si sente (bus «Interfaccia»)
	var col_clic: Array[Node] = p.find_children("*", "Button", true, false).filter(func(b: Node) -> bool:
		return b.get_signal_connection_list(&"pressed").any(func(c: Dictionary) -> bool: return (c["callable"] as Callable).get_method() == &"suono"))
	verifica(col_clic.size() > 0, "i pulsanti a schermo hanno il loro clic (%d)" % col_clic.size())
	var clic: float = await _ciocco()
	verifica(clic > SI_SENTE_DB, "il clic dei pulsanti si sente: %.1f dB" % clic)
	# chi ha la sua musica (il cinegiornale) la fa tacere, poi torna
	p.get_tree().call_group(MusicaMenu.GRUPPO, "zitta", true)
	await _attendi(1.0)
	var zitta: float = await _picco(0.5)
	verifica(zitta < -45.0, "col cinegiornale tace: %.1f dB" % zitta)
	p.get_tree().call_group(MusicaMenu.GRUPPO, "zitta", false)
	# in volo lascia il posto alla regia del direttore
	p._musica_di(&"volo")
	await _attendi(1.6)
	verifica(not is_instance_valid(m) and _musiche(p).is_empty(), "andando in volo la musica delle schermate sfuma e se ne va")
	p._musica_di(&"debriefing")
	await _attendi(1.6)
	uguale(_musiche(p).size(), 1, "tornando dal volo c'è di nuovo")
	var al_ritorno: float = await _picco(1.0)
	verifica(al_ritorno > SI_SENTE_DB, "e si sente: %.1f dB" % al_ritorno)
	nota("menu %.1f dB, hangar %.1f, al ritorno %.1f, clic %.1f" % [nel_menu, in_hangar, al_ritorno, clic])
