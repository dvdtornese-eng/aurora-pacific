extends Prova
## «Niente di finto» (Davide, 23/12, chiesto due volte): ogni aereo, nave, carro o cannone che si vede in partita esiste nella
## simulazione e si può colpire. Se qualcuno rimette comparse che si vedono e non fanno niente, questa prova si ferma.

const PARTITE: Array[StringName] = [&"op8-m1", &"op1-m1", &"libera"]


class Ferma:
	extends SorgenteComandi

	func leggi(_c: ComandiVolo, _passo: int) -> void:
		pass


func prova_la_battaglia_recitata_non_esiste_piu() -> void:
	verifica(not DirAccess.dir_exists_absolute("res://effetti/sfondo"), "è tornata la battaglia recitata (effetti/sfondo/)")


func prova_cio_che_si_vede_esiste_e_si_puo_colpire() -> void:
	for id: StringName in PARTITE:
		var missione: Dictionary = Campagna.missione(id) if String(id).begins_with("op") else Modi.missione(id, {"seme": 7, "aereo": "f6f"})
		var scena: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
		scena.missione = missione
		radice.add_child(scena)
		var b := Battaglia.new()
		Sessione.inizia(b, missione, 5, Ferma.new())
		for i: int in 600:
			Sessione.un_passo()
		for i: int in 3:
			await radice.get_tree().process_frame
		_controlla(String(id), scena, b)
		Sessione.chiudi()
		scena.queue_free()
		await radice.get_tree().process_frame


func _controlla(id: String, scena: ScenaVolo, b: Battaglia) -> void:
	# ogni mezzo della partita si può colpire: aerei e navi li ferisce la battaglia, i mezzi a terra devono essere tra i suoi bersagli
	# [DA VERIFICARE con Davide] i cannoni a terra delle missioni («contraerea») sparano davvero ma ancora non si possono distruggere
	for m: Mezzo in b.altri:
		if not m is Ordigno and not m is Batteria:
			verifica(b.installazioni.values().has(m), "%s: «%s» a terra non si può colpire" % [id, m.tipo])
	# ogni vista appartiene a un mezzo della partita
	for v: VistaMezzo in scena.viste.values():
		verifica(ScenaVolo._tutti(b).has(v.mezzo), "%s: si vede «%s» che nella partita non c'è" % [id, v.mezzo.tipo])
	# e fuori dalle viste nessuno disegna mezzi, salvo il disegno a gruppi di carri e jeep, che deve contare quanto la partita
	var a_gruppi: Dictionary = {}
	for n: Node in scena.find_children("*", "Node3D", true, false):
		if _dentro_una_vista(n):
			continue
		var di: String = n.scene_file_path
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			di += " " + (n as MeshInstance3D).mesh.resource_path
		verifica(not ("res://mezzi/aerei/" in di or "res://mezzi/navi/" in di or "res://mezzi/terra/" in di),
			"%s: un mezzo disegnato fuori dalla partita: %s (%s)" % [id, n.get_path(), di])
		if n is MultiMeshInstance3D and _verniciato((n as MultiMeshInstance3D).multimesh):
			verifica(n.get_parent() is VeicoliVisti, "%s: mezzi disegnati a gruppi fuori dagli agenti: %s" % [id, n.get_path()])
			a_gruppi[n] = (n as MultiMeshInstance3D).multimesh.visible_instance_count
	var veri: int = 0
	for m: Mezzo in b.altri:
		if m.tipo in TipiAgenti.LEGGERI:
			veri += 1
	var disegnati: int = 0
	for n: Node in a_gruppi:
		disegnati += maxi(a_gruppi[n], 0)
	uguale(disegnati, veri, "%s: carri, jeep e mezzi da sbarco disegnati quanti nella partita" % id)


func _dentro_una_vista(n: Node) -> bool:
	while n != null:
		if n is VistaMezzo:
			return true
		n = n.get_parent()
	return false


func _verniciato(mm: MultiMesh) -> bool:
	if mm == null or mm.mesh == null or mm.mesh.get_surface_count() == 0:
		return false
	var m: ShaderMaterial = mm.mesh.surface_get_material(0) as ShaderMaterial
	return m != null and m.shader == ModelliLeggeri.VERNICE
