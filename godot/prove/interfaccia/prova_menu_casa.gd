extends AiutoMenu
## La prima schermata a carte (29/12, terzo giro di Davide sul menu): all'apertura la carta grande è la battaglia aperta e VOLA la fa partire;
## scegliendo altro la carta lo mostra; in nessun formato e in nessuna lingua targa, nome, carte e icone si toccano; con «meno movimento» tutto
## sta fermo.

const FORMATI_CASA: Array[String] = ["375x667", "667x375", "390x844", "844x390", "820x1180", "1180x820", "1440x900"]


## come quando si accende il gioco: niente ancora scelto
static func _appena_acceso() -> Dictionary:
	var v: Dictionary = prima()
	SceltaVolo.modalita = &"atollo"
	SceltaVolo._aperto = false
	SceltaVolo._proposto = false
	SceltaVolo.scegli(&"atollo")
	return v


func prova_all_apertura_la_carta_e_la_battaglia_aperta_e_vola_la_fa_partire() -> void:
	var v: Dictionary = _appena_acceso()
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	uguale(m.casa.tasto_volo.arte(), "atollo", "la figura della battaglia aperta")
	uguale(m.casa._riga_volo.text, "OPEN BATTLE", "il suo nome")
	uguale(SceltaVolo.carico, &"bombe", "col suo carico, senza doverla scegliere")
	verifica(m.casa.tasto_vola.get_parent() == m.casa.tasto_volo, "VOLA sta dentro la carta")
	uguale(m.get_viewport().gui_get_focus_owner(), m.casa.tasto_vola, "si parte col fuoco su VOLA")
	m.casa.tasto_vola.pressed.emit()
	uguale((m.get_parent() as Padre).chiamate, [&"gioca"] as Array[StringName], "un tocco e si è in volo")
	uguale(SceltaVolo.missione, &"atollo", "nella battaglia aperta")
	uguale(String(SceltaVolo.richiesta()["missione"]), "atollo", "e la richiesta lo dice")
	dopo(v)


func prova_toccare_la_carta_apre_la_scelta_e_la_carta_mostra_il_volo_scelto() -> void:
	var v: Dictionary = _appena_acceso()
	var m: MenuPrincipale = await menu_in(schermo("844x390"))
	for modo: StringName in [&"dogfight", &"giorno", &"campagna"]:
		m.casa.tasto_volo.pressed.emit()
		await fotogrammi(2)
		verifica(m.sopra is SchermoBattaglie, "toccare la carta apre la scelta del volo")
		for c: CartaVolo in (m.sopra as SchermoBattaglie).carte:
			if c.modalita == modo:
				c.pressed.emit()
				break
		await fotogrammi(2)
		if modo == &"campagna":                      # manca la missione: si passa dalla carta nautica
			m.indietro()
			await fotogrammi(2)
		uguale(m.casa.tasto_volo.arte(), String(modo), "la figura segue la scelta")
		var atteso: String = str(SceltaVolo.dati_missione(SceltaVolo.missione_campagna)["nome"]) if modo == &"campagna" else Traduzioni.t(SceltaVolo.NOMI_MODALITA[modo])
		uguale(m.casa._riga_volo.text, atteso, "e il nome pure")
		uguale(m.casa._stelle != null, modo == &"campagna", "le stelle solo in campagna")
	# il menu riaperto dopo un volo ritrova la scelta, senza tornare alla battaglia aperta
	var di_nuovo: MenuPrincipale = await menu_in(schermo("844x390"))
	uguale(di_nuovo.casa.tasto_volo.arte(), "campagna", "la scelta resta")
	dopo(v)


## i rettangoli dei pezzi della prima schermata, col loro nome
static func _pezzi(m: MenuPrincipale) -> Dictionary:
	var r: Dictionary = {"targa": m.casa.targa.get_global_rect(), "nome del gioco": m.casa._titolo.get_global_rect(), "carta grande": m.casa.tasto_volo.get_global_rect()}
	for v: Array in PaginaCasa.GRANDI:
		r[String(v[0])] = m.casa.tasti[v[0]].get_global_rect()
	for b: Button in m.casa._in_alto():
		r[String(b.name)] = b.get_global_rect()
	return r


## le scritte di una carta, una sotto l'altra: nessuna sull'altra. Del titolo si conta la parte disegnata (sopra le maiuscole resta aria)
static func _scritte_di(carta: Control) -> Array:
	var r: Array = []
	for n: Node in carta.get_children():
		var c: Control = n as Control
		if c == null or not c.visible or not (c is Label or c is Button or c is HBoxContainer) or (c is Label and (c as Label).text.is_empty()):
			continue
		var q: Rect2 = c.get_global_rect()
		if c is HBoxContainer:
			q.size = (c as HBoxContainer).get_combined_minimum_size()
		elif c is Label:
			q = q.grow_individual(0.0, -q.size.y * 0.18, 0.0, -q.size.y * 0.12)
		r.append([c, q])
	return r


func prova_carte_targa_e_nome_non_si_toccano_in_nessun_formato_e_lingua() -> void:
	var v: Dictionary = prima()
	for lingua: String in Traduzioni.LINGUE:
		Impostazioni.scrivi("gioco/lingua", lingua)
		for formato: String in FORMATI_CASA:
			for modo: StringName in ([&"atollo", &"campagna"] if lingua in ["it", "de", "ja"] else [&"atollo"]):
				SceltaVolo.scegli(modo)
				var m: MenuPrincipale = await menu_in(schermo(formato))
				# nel browser dell'amministratore, con tutte le icone
				for quale: StringName in [&"intero", &"esci"]:
					m.casa.angoli[quale] = m.casa._tasto(quale, "tondo", String(quale))
				m.casa.mostra_studio()
				m.impagina()
				await fotogrammi(2)
				var chi: String = "%s %s %s" % [formato, lingua, modo]
				var area: Rect2 = KitMenu.area(m.get_viewport()).grow(1.0)
				var pezzi: Dictionary = _pezzi(m)
				var nomi: Array = pezzi.keys()
				for i: int in nomi.size():
					var a: Rect2 = pezzi[nomi[i]]
					verifica(area.encloses(a), "%s: %s nell'area sicura (%s)" % [chi, nomi[i], a])
					for j: int in i:
						verifica(not a.grow(-0.5).intersects(pezzi[nomi[j]] as Rect2), "%s: %s e %s si toccano" % [chi, nomi[i], nomi[j]])
				verifica((pezzi["carta grande"] as Rect2).encloses(m.casa.tasto_vola.get_global_rect()), chi + ": VOLA dentro la carta")
				verifica(m.casa.tasto_vola.size.y >= 44.0, chi + ": VOLA si tocca bene")
				for carta: Control in [m.casa.tasto_volo] + PaginaCasa.GRANDI.map(func(g: Array) -> Control: return m.casa.tasti[g[0]]):
					var scritte: Array = _scritte_di(carta)
					for i: int in scritte.size():
						var sopra: Rect2 = scritte[i][1]
						verifica(carta.get_global_rect().grow(1.0).encloses(sopra), "%s: %s esce dalla carta %s (%s)" % [chi, scritte[i][0].name, carta.name, sopra])
						for j: int in i:
							var coppia: Array = [scritte[i][0], scritte[j][0]]
							if coppia.any(func(c: Control) -> bool: return c is Panel):
								continue
							verifica(not sopra.grow(-0.5).intersects(scritte[j][1] as Rect2), "%s: nella carta %s si toccano «%s» e «%s»" % [chi, carta.name, str(scritte[i][0].get("text")), str(scritte[j][0].get("text"))])
				# all'aereo resta una finestra vera
				var alto: float = m.casa.riquadro.size.y * m.get_viewport().get_visible_rect().size.y
				verifica(alto > 130.0, "%s: all'aereo restano %.0f punti d'altezza" % [chi, alto])
				m.get_viewport().queue_free()
				await fotogrammi(1)
	dopo(v)


func prova_la_missione_da_fare_si_legge_intera() -> void:
	var v: Dictionary = prima()
	Impostazioni.scrivi("gioco/lingua", "it")
	for formato: String in FORMATI_CASA:
		var m: MenuPrincipale = await menu_in(schermo(formato))
		var l: Label = m.casa._missione
		if l.visible:
			uguale(l.get_visible_line_count(), l.get_line_count(), "%s: «%s» si vede intera" % [formato, l.text])
		m.get_viewport().queue_free()
		await fotogrammi(1)
	dopo(v)


func prova_con_meno_movimento_tutto_sta_fermo() -> void:
	var v: Dictionary = prima()
	MosseUI.attive = true
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	await fotogrammi(3)
	verifica(m.casa.scintille.visible and m.casa.scintille.emitting and m.casa._sveglia, "di solito la schermata si muove")
	m.hangar.set_process(false)
	await fotogrammi(2)
	verifica(not m.casa._sveglia and m.casa.scintille.process_mode == Node.PROCESS_MODE_DISABLED and not m.casa.tasto_volo.viva, "quando la sala dorme, dormono anche figure e scintille")
	Impostazioni.scrivi("accesso/scossa_camera", 0.0)
	m.hangar.set_process(true)
	await fotogrammi(2)
	verifica(not m.casa.scintille.visible and not m.casa._sveglia, "con meno movimento niente scintille")
	var passate: int = m.lampo.passate
	m.apri_voce(&"pilota")
	uguale(m.lampo.passate, passate, "niente lama")
	m.chiudi_sopra()
	m.vola()
	verifica(not m.bagliore.visible, "e VOLA parte senza lampo")
	uguale((m.get_parent() as Padre).chiamate, [&"gioca"] as Array[StringName], "subito")
	dopo(v)


func prova_vola_fa_il_lampo_pieno() -> void:
	var v: Dictionary = prima()
	MosseUI.attive = true
	var m: MenuPrincipale = await menu_in(schermo("844x390"))
	await fotogrammi(3)
	verifica(m.lampo is Lama, "fra le schermate passa la lama")
	m.casa.tasto_vola.pressed.emit()
	verifica(m.bagliore.visible, "VOLA risponde con un lampo su tutto lo schermo")
	var limite: int = Time.get_ticks_msec() + 3000
	while m.bagliore.visible and Time.get_ticks_msec() < limite:
		await fotogrammi(1)
	verifica(not m.bagliore.visible, "poi passa")
	dopo(v)
