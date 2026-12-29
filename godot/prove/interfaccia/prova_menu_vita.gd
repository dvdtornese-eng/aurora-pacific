extends AiutoMenu
## La vita del menu (Davide, 29/12: «il menu va reso molto più entertainment»): riprese di regia quando nessuno tocca, aerei che
## passano fuori dal portone, motore che si accende toccando l'aereo, lampo fra le schermate, inviti a rigiocare. Con «meno
## movimento» niente di tutto questo.


func _vivo(formato: String) -> MenuPrincipale:
	MosseUI.attive = true
	var m: MenuPrincipale = await menu_in(schermo(formato))
	m.hangar.set_process(false)          # il tempo della scena lo diamo noi
	return m


static func _passa(h: HangarScena, secondi: float) -> void:
	for i: int in int(secondi * 20.0):
		h.avanza(0.05)


static func _punta(m: MenuPrincipale, dove: Vector2, cammina: float = 0.0) -> void:
	for giu: bool in [true, false]:
		var b: InputEventMouseButton = InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = giu
		b.position = dove
		m.casa._gesto(b)
		if giu and cammina > 0.0:
			var passo: InputEventMouseMotion = InputEventMouseMotion.new()
			passo.relative = Vector2(cammina, 0.0)
			passo.button_mask = MOUSE_BUTTON_MASK_LEFT
			m.casa._gesto(passo)


func prova_se_nessuno_tocca_la_camera_gira_l_aereo_e_torna() -> void:
	for formato: String in ["390x844", "844x390"]:
		var v: Dictionary = prima()
		var m: MenuPrincipale = await _vivo(formato)
		var h: HangarScena = m.hangar
		h.sveglia()
		_passa(h, VitaHangar.ATTESA - 1.0)
		uguale(h.vita.passo, -1, "%s: prima dell'attesa la camera sta ferma" % formato)
		var viste: Array[StringName] = []
		for i: int in 700:                       # 35 secondi
			h.avanza(0.05)
			if not viste.has(h.ripresa):
				viste.append(h.ripresa)
			verifica(h._dentro(h.camera.global_position), "%s: la camera resta nella sala (%s)" % [formato, h.ripresa])
		uguale(viste, [&"casa", &"regia1", &"regia2", &"regia3", &"regia4", &"regia5", &"regia6"] as Array[StringName], "%s: elica, fianco, cabina" % formato)
		uguale(h.ripresa, &"casa", "%s: e poi torna a casa" % formato)
		uguale(h.vita.passo, -1, "%s: una volta sola, finché non si tocca" % formato)
		dopo(v)


func prova_un_tocco_ferma_la_regia() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await _vivo("390x844")
	var h: HangarScena = m.hangar
	h.sveglia()
	_passa(h, VitaHangar.ATTESA + 2.5)
	verifica(String(h.ripresa).begins_with("regia"), "la regia è partita (%s)" % h.ripresa)
	h.sveglia()
	h.avanza(0.05)
	uguale(h.ripresa, &"casa", "un tocco: si torna subito")
	uguale(h.vita.passo, -1, "e la regia si ferma")
	_passa(h, VitaHangar.ATTESA + 1.0)
	verifica(String(h.ripresa).begins_with("regia"), "dopo un altro silenzio riparte")
	m.apri_voce(&"pilota")
	h.avanza(0.05)
	uguale(h.ripresa, &"pilota", "aprendo una schermata comanda lei")
	_passa(h, VitaHangar.ATTESA + 1.0)
	uguale(h.ripresa, &"pilota", "con un pannello aperto niente regia")
	m.chiudi_sopra()
	m.apri_hangar()
	_passa(h, VitaHangar.ATTESA + 4.0)
	verifica(not String(h.ripresa).begins_with("regia"), "nell'hangar niente regia")
	dopo(v)


func prova_fuori_dal_portone_passano_gli_aerei() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await _vivo("844x390")
	var h: HangarScena = m.hangar
	_passa(h, VitaHangar.PRIMO_PASSAGGIO + 0.5)
	uguale(h.vita.passaggi, 1, "il primo passaggio all'apertura")
	uguale(h.vita.stormo.size(), 2 if h.leggera else 3, "uno stormo")
	for n: Node3D in h.vita.stormo:
		verifica(n.visible, "in cielo")
		verifica(n.global_position.z > h.sala.porta_z() + 10.0, "fuori dal portone (%.0f contro %.0f)" % [n.global_position.z, h.sala.porta_z()])
		for g: Node in n.find_children("*", "GeometryInstance3D", true, false):
			uguale((g as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "niente ombre da lassù")
		for an: Node in n.find_children("*", "AnimationPlayer", true, false):
			vicino((an as AnimationPlayer).current_animation_position, 0.0, 0.01, "col carrello dentro")
	var prima_dove: Vector3 = h.vita.stormo[0].global_position
	_passa(h, 1.0)
	verifica(h.vita.stormo[0].global_position.distance_to(prima_dove) > 10.0, "volano")
	_passa(h, VitaHangar.DURATA_PASSAGGIO)
	verifica(h.vita.stormo.all(func(n: Node3D) -> bool: return not n.visible), "passati, spariscono")
	h.sveglia()
	_passa(h, VitaHangar.OGNI.y + 1.0)
	uguale(h.vita.passaggi, 2, "poi ne passa un altro")
	dopo(v)


func prova_toccando_l_aereo_il_motore_si_accende_e_si_spegne() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await _vivo("390x844")
	var h: HangarScena = m.hangar
	_passa(h, 8.0)                          # il motore dell'apertura si è spento
	uguale(h.avviamento, -1.0, "spento")
	var dentro: Vector2 = (m.casa.riquadro.position + m.casa.riquadro.size * 0.5) * m.casa.size
	_punta(m, dentro, 80.0)
	uguale(h.avviamento, -1.0, "trascinare gira l'aereo, non accende")
	_punta(m, Vector2(dentro.x, m.casa.size.y - 4.0))
	uguale(h.avviamento, -1.0, "un tocco lontano dall'aereo non accende")
	_punta(m, dentro)
	verifica(h.avviamento >= 0.0 and h.motore_fino > 2.0, "il motore parte")
	verifica(m.get_node_or_null("Rombo") != null, "e si sente")
	var ferma: Vector3 = h.camera.global_position
	var mossa: float = 0.0
	for i: int in 20:
		h.avanza(0.05)
		mossa = maxf(mossa, h.camera.global_position.distance_to(ferma))
	verifica(mossa > 0.01, "la camera trema un poco (%.3f)" % mossa)
	_passa(h, h.motore_fino + HangarScena.FRENATA)
	uguale(h.avviamento, -1.0, "poi si spegne da solo")
	_punta(m, dentro)
	h.metti_in_moto()
	uguale(h.motore_fino, -1.0, "con VOLA resta acceso")
	dopo(v)


func prova_il_lampo_passa_cambiando_schermata_e_su_vola() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await _vivo("390x844")
	var prima_volta: int = m.lampo.passate
	m.apri_voce(&"volo")
	m.chiudi_sopra()
	m.apri_hangar()
	m.torna_casa()
	uguale(m.lampo.passate - prima_volta, 4, "a ogni cambio di schermata")
	m.casa._richiamo.timeout.emit()
	uguale(m.casa.lampo_vola.passate, 1, "ogni tanto su VOLA")
	for i: int in PaginaCasa.RICHIAMI + 2:
		m.casa._richiamo.timeout.emit()
	uguale(m.casa.lampo_vola.passate, PaginaCasa.RICHIAMI, "poi basta, finché non si torna")
	verifica(m.casa._richiamo.is_stopped(), "e l'orologio si ferma")
	MosseUI.attive = false
	m.apri_hangar()
	uguale(m.lampo.passate - prima_volta, 4, "con meno movimento niente lampo")
	verifica(not m.hangar.prova_motore(), "e niente motore")
	dopo(v)


func prova_il_tasto_si_schiaccia_sotto_il_dito() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await _vivo("390x844")
	var b: Button = m.casa.tasti[&"hangar"]
	await fotogrammi(40)                                   # l'entrata è finita
	b.button_down.emit()
	await radice.get_tree().create_timer(0.2).timeout
	verifica(b.offset_transform_scale.x < 0.97, "giù (%.2f)" % b.offset_transform_scale.x)
	b.button_up.emit()
	await radice.get_tree().create_timer(0.5).timeout
	vicino(b.offset_transform_scale.x, 1.0, 0.01, "e torna")
	dopo(v)


func prova_inviti_a_rigiocare() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	var totale: int = SceltaVolo.campagna().size() * 3
	uguale(m.casa.conto_stelle.text, "0/%d" % totale, "nessuna stella all'inizio")
	verifica(m.casa._da_prendere().is_empty(), "senza stelle la riga dice dove si va")
	verifica(m.casa.segno_oggi.visible, "la sfida di oggi aspetta")
	Archivio.fine_missione({"missione": "op3-m1", "vinta": true, "stelle": [true, false, false], "secondi": 200})
	m.casa.aggiorna("")
	uguale(m.casa.conto_stelle.text, "1/%d" % totale, "la stella presa si conta")
	uguale(m.casa._sotto.text, TestiMissione.testo("op3-m1.stella.2"), "la riga dice la stella che manca")
	verifica(not m.casa._sotto.text.is_empty(), "che è scritta")
	Archivio.fine_missione({"missione": "op3-m1", "vinta": true, "stelle": [true, true, true], "secondi": 200})
	m.casa.aggiorna("")
	verifica(m.casa._da_prendere().is_empty(), "prese tutte, si torna al luogo")
	dopo(v)


func prova_i_suoni_del_menu_ci_sono_prima_del_volo() -> void:
	for nome: String in ["ui_passa", "ui_passaggio", "ui_motore"]:
		var via: String = "res://audio/suoni/%s.ogg" % nome
		verifica(ResourceLoader.exists(via), "%s c'è" % nome)
		uguale(Taglio.di(via), Taglio.PARTENZA, "%s: nel browser arriva subito" % nome)
		verifica(TabellaSuoni.unica().scheda(StringName(nome)) != null, "%s: in tabella" % nome)
