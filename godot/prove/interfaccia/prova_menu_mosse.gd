extends AiutoMenu
## Il menu in movimento: riprese della camera, comandi che entrano ed escono, VOLA che mette in moto, riflesso, carte dei voli.


func _con_le_mosse(formato: String) -> MenuPrincipale:
	MosseUI.attive = true
	var m: MenuPrincipale = await menu_in(schermo(formato))
	m.hangar.set_process(false)          # il tempo della camera lo diamo noi
	return m


static func _passa(h: HangarScena, secondi: float) -> void:
	for i: int in int(secondi * 20.0):
		h.avanza(0.05)


## ogni schermata ha la sua ripresa, e tornando indietro la camera torna dov'era
func prova_ogni_schermata_ha_la_sua_ripresa() -> void:
	for formato: String in ["390x844", "844x390"]:
		var v: Dictionary = prima()
		var m: MenuPrincipale = await _con_le_mosse(formato)
		_passa(m.hangar, 6.0)
		var di_casa: Transform3D = m.hangar.camera.global_transform
		for quale: StringName in [&"volo", &"pilota", &"impostazioni"]:
			m.apri_voce(quale)
			var partenza: Vector3 = m.hangar.camera.global_position
			m.hangar.avanza(0.05)
			verifica(m.hangar.camera.global_position.distance_to(partenza) < 0.6, "%s %s: la camera parte piano, non salta" % [formato, quale])
			_passa(m.hangar, 4.0)
			var spostata: float = m.hangar.camera.global_position.distance_to(di_casa.origin) + m.hangar.camera.global_basis.z.angle_to(di_casa.basis.z) * 3.0
			verifica(spostata > 0.5, "%s %s: la camera va da un'altra parte (%.2f)" % [formato, quale, spostata])
			verifica(m.hangar._dentro(m.hangar.camera.global_position), "%s %s: resta nella sala" % [formato, quale])
			m.chiudi_sopra()
			_passa(m.hangar, 4.0)
			# la camera dondola sempre un poco: si confronta la posa, non il punto. In piedi la prima schermata guarda più di fianco
			vicino(m.hangar._ora.distance_to(m.hangar._presa(&"casa")), 0.0, 0.001, "%s %s: e poi torna" % [formato, quale])
			verifica((m.hangar._ora.x < -0.1) == (formato == "390x844"), "%s: di fianco solo col telefono in piedi" % formato)
			vicino(m.hangar._riq_largo.position.distance_to(m.casa.riquadro.position), 0.0, 0.01, "%s %s: con l'aereo nel suo riquadro" % [formato, quale])
		dopo(v)


## i comandi che arrivano dopo le mosse stanno dove li ha messi la pagina: niente resta spostato o trasparente
func prova_alla_fine_tutto_e_al_suo_posto() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await _con_le_mosse("390x844")
	m.apri_voce(&"volo")
	await fotogrammi(4)
	m.chiudi_sopra()
	var limite: int = Time.get_ticks_msec() + 4000
	var tutti: Array[Control] = [m.casa.tasto_vola, m.casa.tasto_volo]
	for t: Variant in m.casa.tasti.values():
		tutti.append(t as Control)
	while tutti.any(func(c: Control) -> bool: return MosseUI.in_corso(c)) and Time.get_ticks_msec() < limite:
		await fotogrammi(1)
	for c: Control in tutti:
		vicino(c.modulate.a, 1.0, 0.01, "%s: del tutto visibile" % c.name)
		verifica(c.offset_transform_position.length() < 0.5, "%s: al suo posto (%s)" % [c.name, c.offset_transform_position])
	dopo(v)


## VOLA: prima il motore, poi la richiesta; una sola, anche toccando più volte. E se si resta nel menu la sala torna com'era
func prova_vola_mette_in_moto() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await _con_le_mosse("844x390")
	var padre: Padre = m.get_parent() as Padre
	await fotogrammi(3)
	m.casa.tasto_vola.pressed.emit()
	m.vola()
	uguale(padre.chiamate.size(), 0, "la richiesta aspetta il motore")
	verifica(m.hangar.avviamento >= 0.0, "il motore parte")
	var limite: int = Time.get_ticks_msec() + 5000
	while padre.chiamate.is_empty() and Time.get_ticks_msec() < limite:
		await fotogrammi(1)
	uguale(padre.chiamate, [&"gioca"] as Array[StringName], "poi si parte, una volta sola")
	while m.hangar.avviamento >= 0.0 and Time.get_ticks_msec() < limite:
		await fotogrammi(1)
	verifica(m.hangar.avviamento < 0.0, "chi rinuncia a scaricare ritrova l'hangar col motore spento")
	verifica(m.casa.visible, "e la prima schermata")
	m.vola()
	verifica(m._in_partenza, "da cui si può ripartire")
	dopo(v)


## con le animazioni ridotte (accessibilità) si parte subito e niente si muove
func prova_senza_mosse_si_parte_subito() -> void:
	var v: Dictionary = prima()
	MosseUI.attive = true
	Impostazioni.scrivi("accesso/scossa_camera", 0.0)
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	verifica(not MosseUI.vive(), "chi ha tolto i movimenti non li vede nemmeno nel menu")
	m.vola()
	uguale((m.get_parent() as Padre).chiamate, [&"gioca"] as Array[StringName], "VOLA parte subito")
	dopo(v)


## il riflesso guarda da sotto il pavimento e ripete la camera vera
func prova_il_riflesso_segue_la_camera() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await _con_le_mosse("844x390")
	_passa(m.hangar, 5.0)
	var specchi: Array[Node] = m.hangar.find_children("*", "SubViewport", true, false).filter(func(n: Node) -> bool: return n is SpecchioHangar)
	uguale(specchi.size(), 1, "uno specchio solo")
	if not specchi.is_empty():
		var sotto: Camera3D = (specchi[0] as SpecchioHangar).get_camera_3d()
		var vera: Vector3 = m.hangar.camera.global_position
		vicino(sotto.global_position.y, -vera.y, 0.05, "sta sotto il pavimento quanto l'altra sta sopra")
		vicino(Vector2(sotto.global_position.x, sotto.global_position.z).distance_to(Vector2(vera.x, vera.z)), 0.0, 0.05, "e nello stesso punto")
	dopo(v)


## ogni volo ha la sua figura, e sulle carte ogni parola si vede: in tutte le lingue
func prova_le_carte_dei_voli_si_leggono() -> void:
	var v: Dictionary = prima()
	for modo: StringName in SceltaVolo.MODALITA:
		verifica(ResourceLoader.exists("res://interfaccia/hangar/ui/carte/%s.webp" % modo), "%s ha la sua figura" % modo)
		verifica(CartaVolo.FUOCO.has(modo), "%s dice che parte della figura tenere" % modo)
	for formato: String in ["375x667", "667x375", "390x844", "844x390"]:
		for lingua: String in Traduzioni.LINGUE:
			Impostazioni.scrivi("gioco/lingua", lingua)
			var m: MenuPrincipale = await menu_in(schermo(formato))
			m.apri_voce(&"volo")
			await fotogrammi(2)
			for c: CartaVolo in (m.sopra as SchermoBattaglie).carte:
				uguale(c._riga.get_visible_line_count(), c._riga.get_line_count(), "%s %s %s: si vedono tutte le righe" % [formato, lingua, c.modalita])
				verifica(c._riga.get_line_count() <= 3, "%s %s %s: al massimo tre righe" % [formato, lingua, c.modalita])
			m.get_viewport().queue_free()
	# il posto per la scuola di volo: sei carte stanno come cinque
	for r: Rect2 in [Rect2(10, 60, 370, 700), Rect2(57, 60, 730, 300)]:
		for quante: int in [5, 6]:
			var posti: Array[Rect2] = SchermoBattaglie._posti(quante, r, 8.0, 1.0)
			uguale(posti.size(), quante, "%d carte, %d posti" % [quante, posti.size()])
			for i: int in posti.size():
				verifica(r.grow(0.5).encloses(posti[i]) and posti[i].size.x >= 100.0, "%d carte in %s: la %d ci sta (%s)" % [quante, r, i, posti[i]])
				for j: int in i:
					verifica(not posti[i].intersects(posti[j]), "%d carte: %d e %d non si toccano" % [quante, i, j])
	dopo(v)


## in ogni schermata un solo tasto è pieno d'ambra, quello per partire (e la prova nel browser lo cerca dal colore)
func prova_l_ambra_e_solo_di_vola() -> void:
	for genere: String in ["targa", "voce", "piena", "tessera", "tondo", "riga", "via"]:
		var b: Button = KitMenu.pulsante(genere)
		KitMenu.vesti(b, 1.0)
		var pieni: Array[Color] = []
		for stato: String in ["normal", "hover"] + (["pressed"] if genere == "piena" else []):      # «piena» resta premuta: è la scelta fatta
			pieni.append((b.get_theme_stylebox(stato) as StyleBoxFlat).bg_color)
		var ambra: bool = pieni.any(func(c: Color) -> bool: return c.a > 0.5 and absf(c.h - TemaUI.AMBRA.h) < 0.05 and c.s > 0.5)
		uguale(ambra, genere == "via", "%s: ambra piena" % genere)
		b.free()


## su tablet e computer crescono anche le scritte della prima schermata, non solo i tasti (restavano minute)
func prova_le_scritte_della_casa_crescono_coi_tasti() -> void:
	for formato: String in ["820x1180", "1440x900"]:
		var v: Dictionary = prima()
		var m: MenuPrincipale = await _con_le_mosse(formato)
		var p: float = KitMenu.punto_scena(m.get_viewport())
		verifica(p > KitMenu.punto(m.get_viewport()) * 1.2, "%s: lo schermo è grande, i comandi crescono" % formato)
		verifica(float(m.casa._riga_volo.get_theme_font_size("font_size")) > 28.0 * p, "%s: il nome del volo sulla carta grande cresce" % formato)
		verifica(float(m.casa.tasto_vola.get_theme_font_size("font_size")) > 33.0 * p, "%s: la scritta di VOLA cresce" % formato)
		dopo(v)


## col telefono in piedi e la fila in alto piena (studio, schermo intero, esci) il titolo va sotto i tasti: restava minuscolo
func prova_il_titolo_non_resta_schiacciato_dai_tasti() -> void:
	for formato: String in ["390x844", "375x667"]:
		var v: Dictionary = prima()
		var m: MenuPrincipale = await _con_le_mosse(formato)
		MosseUI.attive = false
		for quale: StringName in [&"intero", &"esci"]:
			m.casa.angoli[quale] = m.casa._tasto(quale, "tondo", String(quale))
		m.casa.mostra_studio()
		m.impagina()
		await fotogrammi(2)
		var p: float = KitMenu.punto(m.get_viewport())
		var titolo: Rect2 = m.casa._titolo.get_global_rect()
		verifica(float(m.casa._titolo.get_theme_font_size("font_size")) >= 30.0 * p, "%s: il titolo resta grande" % formato)
		for b: Button in m.casa._in_alto():
			verifica(not titolo.intersects(b.get_global_rect()), "%s: il titolo non tocca %s" % [formato, b.name])
		verifica(m.casa.riquadro.size.y * m.get_viewport().get_visible_rect().size.y > 180.0 * p, "%s: all'aereo resta posto" % formato)
		dopo(v)


## la matita della Regia: sul sito la vede chiunque sia entrato, non solo l'amministratore (dal 29/12).
## Sul link pubblico no: lì la pagina non si apre
func prova_sul_sito_la_matita_della_regia_c_e_per_tutti() -> void:
	const Finto: GDScript = preload("res://prove/interfaccia/server_finto.gd")
	const Comune: GDScript = preload("res://prove/interfaccia/comune_conto.gd")
	for pubblico: bool in [false, true]:
		var sito: RefCounted = Finto.new()
		var cartella: String = Comune.cartella("regia")
		var t: ServizioTornil = ServizioTornil.new(cartella, sito.apri())
		t.chiamate.scadenza_s = 5.0
		t.chiamate.web = true
		t.chiamate.pubblico = pubblico
		Archivio.apri(t)
		var m: MenuPrincipale = await menu_in(schermo("390x844"))
		uguale(m.casa.angoli.has(&"studio"), not pubblico, "la matita, link pubblico %s" % pubblico)
		m.get_viewport().queue_free()
		await fotogrammi(2)
		Archivio.chiudi()
		Comune.svuota(cartella)
		sito.chiudi()
