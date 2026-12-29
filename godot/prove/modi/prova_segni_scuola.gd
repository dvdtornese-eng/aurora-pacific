extends Prova
## I segni della scuola in una scena di volo vera: davanti all'aereo e mai fra lui e la camera, rossi e poi verdi, dentro lo schermo, e la
## targa con le scritte non copre mai il mirino. Con un gesto alla volta: la fila dei passi, la barra che sale facendolo, il pollice (o il
## tasto) che lo fa vedere e i coriandoli quando riesce.

var _scena: ScenaVolo = null


func prova_davanti_rossi_poi_verdi() -> void:
	var m: Dictionary = Modi.missione(&"scuola", {"aereo": "f6f", "seme": 1})
	_scena = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	_scena.missione = m
	radice.add_child(_scena)
	var b: Battaglia = Battaglia.new()
	var mano: Mano = Mano.new()
	Sessione.inizia(b, m, 1, mano)
	Sessione.set_physics_process(false)      # i passi li dà solo la prova: se no mentre si aspettano i fotogrammi la partita va avanti
	var segni: SegniScuola = SegniScuola.new(_scena)          # quanto vuole il carico della macchina, e a volte il bersaglio è già caduto
	_scena.add_child(segni)
	var pilota: PilotaScuola = PilotaScuola.new()
	var visti: Dictionary = {}
	var barre: Dictionary = {}
	var festeggiati: int = 0
	for i: int in ModoScuola.PASSI.size() - 1:
		var id: String = ModoScuola.PASSI[i]["id"]
		while not b.storia.scattati.has("p_" + id) and b.secondi() < 400.0:
			mano.metti(pilota.decidi(b))
			Sessione.un_passo()
		for giro: int in 2:                       # prima senza toccare niente, poi facendo la cosa
			for x: int in 40 if giro == 0 else 240:
				if giro == 1 and x > 0 and SegniScuola.fa(id, b.giocatore, Vector3.INF):
					break
				mano.metti(ComandiVolo.new() if giro == 0 else pilota.decidi(b))
				Sessione.un_passo()
			var fatti: int = 0                    # dopo un abbattimento gli strumenti tornano con una dissolvenza: si aspettano secondi,
			var aspettato: float = 0.0            # non fotogrammi, se no su una macchina veloce finiscono prima della dissolvenza
			while fatti < 3 or (not segni.visible and aspettato < 4.0):
				await radice.get_tree().process_frame
				aspettato += radice.get_process_delta_time()
				fatti += 1
			if segni.visible:                    # aspettando la dissolvenza la missione può essere già passata oltre: vale anche il suo passo di ora
				var ora: int = int(ModoScuola.a_che_punto(b.storia.scattati)["passo"])
				verifica(segni.pallini.passo in [i, ora], "la fila dei passi segna il passo di adesso: %d, non %d o %d" % [segni.pallini.passo, i, ora])
			if b.storia.scattati.has("fatto_" + id) or _scena.pezzi[&"interfaccia"].hud.filmato:       # la camera è su chi è appena caduto
				continue
			_guarda(segni, id, giro)
			visti["%s%d" % [id, int(segni.ok)]] = true
		# poi lo si fa fino in fondo: la barra sale e alla fine si festeggia
		var limite: float = b.secondi() + 30.0
		while not b.storia.scattati.has("fatto_" + id) and b.secondi() < limite:
			for x: int in 6:
				mano.metti(pilota.decidi(b))
				Sessione.un_passo()
			await radice.get_tree().process_frame
			if segni.visible:
				barre[id] = maxf(float(barre.get(id, 0.0)), segni.barra.quanto)
				if id in ["sinistra", "destra", "su", "giu"] and not b.storia.scattati.has("fatto_" + id):
					uguale(segni.aiuto.gesto, id, "il gesto mostrato è quello del passo")
		await radice.get_tree().process_frame
		if segni.visible and segni.pallini.passo == i and b.storia.scattati.has("fatto_" + id):
			festeggiati += 1
			uguale(segni.barra.quanto, 1.0, "«%s» fatto: la barra è piena" % id)
			uguale(segni.aiuto.gesto, "", "«%s» fatto: il gesto non si mostra più" % id)
			verifica(segni.aiuto.coriandoli() > 0, "«%s» fatto: coriandoli" % id)
			var sopra: int = 0
			for x: int in 8:
				sopra = maxi(sopra, segni.aiuto.coriandoli_sopra(segni.riquadro()))
				await radice.get_tree().process_frame
			uguale(sopra, 0, "«%s» fatto: i coriandoli non coprono «BRAVO!»" % id)
	for id: String in ["sinistra", "destra", "su", "giu", "turbo", "schivata"]:
		verifica(visti.has(id + "0") and visti.has(id + "1"), "«%s»: rosso se non si fa niente, verde mentre lo si fa" % id)
		verifica(float(barre.get(id, 0.0)) > 0.2, "«%s»: facendolo la barra sale (%.2f)" % [id, float(barre.get(id, 0.0))])
	verifica(festeggiati > 0, "quando un passo riesce si vede")
	Sessione.set_physics_process(true)
	Sessione.chiudi()
	_scena.queue_free()
	await radice.get_tree().process_frame


func _guarda(segni: SegniScuola, id: String, giro: int) -> void:
	var camera: Camera3D = _scena.regia.camera
	var chi: String = "«%s», %s" % [id, "fermo" if giro == 0 else "facendolo"]
	verifica(segni.visible, chi + ": il segno c'è")
	var aereo: float = camera.global_position.distance_to(Mondo.in_scena(Sessione.partita.giocatore.pos))
	var vista: Rect2 = segni.get_viewport().get_visible_rect()
	var quante: int = 0
	for f: MeshInstance3D in segni._frecce:
		if f.visible:
			quante += 1
			verifica(camera.global_position.distance_to(f.global_position) > aereo + 40.0, chi + ": la freccia sta oltre l'aereo")
			verifica(vista.has_point(camera.unproject_position(f.global_position)), chi + ": la freccia è nello schermo")
	verifica(quante >= 3, chi + ": almeno tre frecce (%d)" % quante)
	verifica(segni.titolo.text != "" and not segni.titolo.text.begins_with("scuola."), chi + ": la scritta c'è")
	var targa: Rect2 = Rect2(segni._targa.position, segni._targa.size)
	verifica(not targa.grow(0.03 * vista.size.y).has_point(segni._mirino), chi + ": la targa non copre il mirino")


## il tasto disegnato è quello vero: sulla PlayStation «X» è lo sparo, non la schivata
func prova_col_controller_la_scuola_disegna_il_tasto_giusto() -> void:
	var aiuto: Control = (load("res://modi/aiuto_scuola.gd") as GDScript).new()
	radice.add_child(aiuto)
	aiuto.set(&"in_mano", "pad")
	for coppia: Array in [["schivata", &"sinistra"], ["mira", &"giu"], ["turbo", &"r2"]]:
		aiuto.set(&"gesto", coppia[0])
		await radice.get_tree().process_frame
		await radice.get_tree().process_frame
		var tasti: Array = aiuto.get_children().filter(func(n: Node) -> bool: return n is TastoPad)
		uguale(tasti.size(), 1, coppia[0] + ": un tasto disegnato")
		if tasti.size() == 1:
			uguale((tasti[0] as TastoPad).quale, coppia[1], coppia[0] + ": quello che fa la cosa")
	aiuto.set(&"gesto", "")
	await radice.get_tree().process_frame
	await radice.get_tree().process_frame
	uguale(aiuto.get_children().filter(func(n: Node) -> bool: return n is TastoPad).size(), 0, "finito il passo, sparisce")
	aiuto.queue_free()
	await radice.get_tree().process_frame


class Mano:
	extends SorgenteComandi
	var dati: ComandiVolo = ComandiVolo.new()

	func metti(c: ComandiVolo) -> void:
		dati = c

	func leggi(c: ComandiVolo, _passo: int) -> void:
		for p: Dictionary in dati.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				c.set(p["name"], dati.get(p["name"]))
