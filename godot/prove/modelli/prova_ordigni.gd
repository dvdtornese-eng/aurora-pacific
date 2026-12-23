extends Prova
## Siluri che si vedono: appesi sotto l'aereo, staccati, in corsa. Prima del 22/12 il giocatore sganciava il nulla.


func _aereo(tipo: StringName, appeso: StringName) -> VistaAereo:
	return _con(tipo, [appeso])


func _con(tipo: StringName, portati: Array) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.id = 7
	a.tipo = tipo
	a.portati.assign(portati)
	a.appeso = a.portati[0]
	a.carico_rimasto = a.portati.size()
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/high.tres") as ProfiloGrafico)
	return v


func prova_il_siluro_sta_sotto_la_pancia_finche_non_si_stacca() -> void:
	var v: VistaAereo = _aereo(&"b5n", &"siluro_91")
	var s: Node3D = v.get_node_or_null(^"siluro_91") as Node3D
	verifica(s != null, "il siluro del Kate è appeso")
	if s != null:
		var pancia: float = v.scheda.punto(&"carichi").y
		verifica(absf(s.position.x) < 0.5 and s.position.y < pancia - 0.2, "sotto la pancia, non dentro (%s)" % s.position)
	_stacca(v)
	await fotogrammi(1)
	verifica(v.get_node_or_null(^"siluro_91") == null, "sganciato, sotto non c'è più")
	v.queue_free()


func _stacca(v: VistaAereo) -> void:
	var a: Aereo = v.mezzo as Aereo
	a.carico_rimasto -= 1
	a.appeso = a.portati[a.portati.size() - a.carico_rimasto] if a.carico_rimasto > 0 else &""
	v.passo_fatto()


func _appesi(v: VistaAereo) -> Array:
	return v._appesi.map(func(n: Node3D) -> float: return snappedf(n.position.x, 0.1))


## Prima del 22/12 si vedeva solo il prossimo a staccarsi: un Dauntless con tre bombe ne mostrava una, un Wildcat con due ne aveva una sotto
## la sola ala destra
func prova_ogni_bomba_ha_il_suo_posto() -> void:
	var sbd: VistaAereo = _con(&"sbd", Ordigno.CARICHI[&"bombe_500_100_100"])
	uguale(_appesi(sbd), [0.0, 2.6, -2.6], "Dauntless: la grande sotto la pancia, le piccole sotto le ali")
	var ala: Node3D = sbd._appesi[1]
	_stacca(sbd)
	uguale([_appesi(sbd), sbd._appesi[0] == ala], [[2.6, -2.6], true], "se ne va la grande, le altre non si muovono")
	_stacca(sbd)
	uguale(_appesi(sbd), [-2.6], "poi una per volta")
	_stacca(sbd)
	uguale(_appesi(sbd), [], "e alla fine niente")
	sbd.queue_free()
	for d: Array in [[&"f4f", &"bombe_100_100"], [&"f4u", &"bombe_500_500"]]:
		var v: VistaAereo = _con(d[0], Ordigno.CARICHI[d[1]])
		var x: Array = _appesi(v)
		verifica(x.size() == 2 and x[0] == -x[1] and x[0] != 0.0, "%s con due: una per ala (%s)" % [d[0], x])
		v.queue_free()
	var b25: VistaAereo = _con(&"b25", Ordigno.CARICHI[&"bombe_500_x4"])
	uguale(_appesi(b25), [-0.2, 0.2, -0.2, 0.2], "quattro bombe nel vano, su due file")
	verifica(not b25._appesi[0].visible, "a portelli chiusi non si vedono")
	_stacca(b25)
	uguale(_appesi(b25), [0.2, -0.2, 0.2], "se ne va la prima, le altre restano dov'erano")
	verifica(b25._appesi[0].visible and b25.apertura_vano() >= VistaAereo.VANO_DI_COLPO, "sganciando a portelli chiusi si spalancano")
	b25.queue_free()


## L'Hellcat di op9-m3 e il Claude volavano con le bombe senza che si vedessero (23/12): chi riceve un carico ha dove appenderlo
func prova_chi_porta_un_carico_ha_dove_appenderlo() -> void:
	var dati: Array = []                                   # [aereo, carico, chi glielo dà]
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei"):
		dati.append([id, ModoLibera.CARICHI.get(id, ModoLibera.CARICHI[""]), "volo libero"])
	for f: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if f.ends_with(".json"):
			var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + f))
			for g: Dictionary in [m["giocatore"]] + (m.get("gruppi", []) as Array):
				if g.has("carico"):
					dati.append([g["tipo"], g["carico"], f])
	var visti: Dictionary = {}
	for d: Array in dati:
		var s: SchedaMezzo = SchedaMezzo.di(StringName(d[0]), &"aereo")
		if visti.has(d[0] + d[1]) or s == null or s.id != StringName(d[0]) or s.grezza.get("stiva", false):
			continue
		visti[d[0] + d[1]] = true
		var tipi: Array = Ordigno.CARICHI.get(StringName(d[1]), [])
		if tipi.is_empty() or VistaOrdigno.IN_STIVA.has(tipi[0]):
			continue
		var dove: StringName = &"razzi" if Ordigno.RAZZI.has(tipi[0]) else &"carichi"
		verifica(s.punti.has(dove), "%s porta %s (%s) e non ha «%s»" % [d[0], d[1], d[2], dove])


## il pezzo deve toccare la pancia o l'ala, o starci sotto di un palmo: al Wildcat pendevano a 24 centimetri, nel vuoto
func prova_gli_attacchi_stanno_sull_aereo() -> void:
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei"):
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id), &"aereo")
		if s == null or s.id != StringName(id) or not (s.punti.has(&"carichi") or s.punti.has(&"razzi")) or not ResourceLoader.exists(s.scena):
			continue
		var n: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
		radice.add_child(n)
		var facce: PackedVector3Array = []
		for m: Node in n.get_node(^"Vicino").find_children("*", "MeshInstance3D", true, false):
			if not String(m.name).begins_with("Elica"):
				facce.append_array((n.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform) * (m as MeshInstance3D).mesh.get_faces())
		for p: Vector3 in s.punti.get(&"carichi", []) + s.punti.get(&"razzi", []):
			var sotto: float = INF
			for dz: float in [-0.25, 0.0, 0.25]:
				for i: int in range(0, facce.size(), 3):
					var c: Variant = Geometry3D.ray_intersects_triangle(Vector3(p.x, -5.0, p.z + dz), Vector3.UP, facce[i], facce[i + 1], facce[i + 2])
					if c != null:
						sotto = minf(sotto, (c as Vector3).y)
			verifica(sotto - p.y > -0.12 and sotto - p.y < 0.14, "%s: l'attacco a x %.1f sta a %.2f m dall'aereo" % [id, p.x, sotto - p.y])
		n.queue_free()


## Prima si vedevano partire dal nulla: ogni razzo ha il suo attacco, e quello che se ne va è dalla parte da cui lo lascia la simulazione
func prova_i_razzi_stanno_sotto_le_ali() -> void:
	for id: String in ModoLibera.CARICHI:
		var tipi: Array = Ordigno.CARICHI.get(StringName(ModoLibera.CARICHI[id]), [])
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id), &"aereo")
		if tipi.is_empty() or not Ordigno.RAZZI.has(tipi[0]) or s == null or s.id != StringName(id):
			continue
		var v: VistaAereo = _con(StringName(id), tipi)
		var x: Array = _appesi(v)
		uguale(x.size(), tipi.size(), "%s: tanti razzi quanti ne porta" % id)
		for i: int in x.size():
			# Battaglia._molla: dopo lo sgancio ne restano pari = destra, dispari = sinistra
			verifica(signf(x[i]) == (1.0 if (x.size() - i - 1) % 2 == 0 else -1.0) and absf(x[i]) > 2.0, "%s: il razzo %d è dalla sua parte (%s)" % [id, i, x])
		verifica(absf(absf(x[0]) + absf(x[-1]) - 2.0 * Ordigno.SOTTO_L_ALA) < 0.6, "%s: la scia nasce in mezzo ai suoi razzi, non lontano (%s)" % [id, x])
		_stacca(v)
		_stacca(v)
		uguale(_appesi(v), x.slice(2), "%s: ne partono due, gli altri non si muovono" % id)
		v.queue_free()


func prova_da_lontano_le_bombe_delle_ali_non_costano() -> void:
	var v: VistaAereo = _con(&"sbd", Ordigno.CARICHI[&"bombe_500_100_100"])
	verifica(v._appesi[0].has_node(^"Lontano") and not v._appesi[1].has_node(^"Lontano"), "solo quella grande si disegna anche da lontano")
	v.queue_free()


## la simulazione stacca tutto da sotto la pancia: la vista parte dall'ala e raggiunge la strada vera senza scivolare di lato
func prova_la_bomba_dell_ala_comincia_a_cadere_dall_ala() -> void:
	var o: Ordigno = Ordigno.new()
	o.id = 9
	o.tipo = &"bomba_100"
	var v: VistaOrdigno = VistaOrdigno.new()
	radice.add_child(v)
	v.prepara(o, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.si_stacca_da(Vector3(2.6, 0.9, 0.0))
	v.disegna(1.0, 0.01)
	var corpo: Node3D = v.get_child(0) as Node3D
	verifica(corpo.position.x > 2.5, "nasce sotto l'ala (%s)" % corpo.position)
	for i: int in 30:
		v.disegna(1.0, 1.0 / 60.0)
	verifica(corpo.position.x > 2.0, "mezzo secondo dopo è ancora dalla sua parte (%s)" % corpo.position)
	for i: int in 150:
		v.disegna(1.0, 1.0 / 60.0)
	uguale(corpo.position, Vector3.ZERO, "tre secondi dopo è sulla sua strada")
	v.queue_free()


func prova_l_avenger_lo_porta_nella_stiva() -> void:
	var v: VistaAereo = _aereo(&"tbf", &"siluro_mk13")
	var s: Node3D = v.get_node_or_null(^"siluro_mk13") as Node3D
	verifica(s != null and not s.visible, "a portelli chiusi non si vede")
	(v.mezzo as Aereo).vano_s = 1.0
	v._muovi_vano(v.mezzo as Aereo, 3.0)
	verifica(s != null and s.visible, "a portelli aperti è lì, nel vano")
	v.queue_free()


func prova_una_bomba_senza_modello_non_rompe_niente() -> void:
	var v: VistaAereo = _aereo(&"sbd", &"bomba_che_non_esiste")
	verifica(v.is_inside_tree(), "l'aereo c'è")
	v.queue_free()


func prova_ogni_ordigno_si_vede_e_ha_la_misura_vera() -> void:
	for d: Array in [[&"bomba_100", 0.977, &"sbd"], [&"bomba_500", 1.503, &"sbd"], [&"bomba_1000", 1.765, &"sbd"],
			[&"bomba_250", 1.727, &"a6m"], [&"bomba_800", 2.426, &"b5n"], [&"siluro_91", 5.27, &"b5n"], [&"siluro_mk13", 4.09, &"b5n"],
			[&"razzo_127", 1.715, &"f4u"]]:
		var id: StringName = d[0]
		var s: SchedaMezzo = SchedaMezzo.di(id, &"ordigno")
		verifica(s != null and s.id == id, "%s ha il suo modello" % id)
		if s == null:
			continue
		verifica(absf(s.misure.z / float(d[1]) - 1.0) < 0.02, "%s lunga %s m" % [id, s.misure.z])
		verifica(int(s.grezza["triangoli"]["vicino"]) <= 1500 and int(s.grezza["triangoli"]["lontano"]) <= 160, "%s sta nel conto dei triangoli" % id)
		var v: VistaAereo = _aereo(d[2], id)
		var n: Node3D = v.get_node_or_null(NodePath(String(id))) as Node3D
		var dove: StringName = &"razzi" if Ordigno.RAZZI.has(id) else &"carichi"
		verifica(n != null and n.position.y < v.scheda.punto(dove).y, "%s sta sotto l'aereo (%s)" % [id, d[2]])
		v.queue_free()


## la bombetta col paracadute (missioni di Wewak): bomba, calotta e funi stanno insieme, la calotta è dietro ed è molto più larga della bomba
func prova_la_bomba_frenata_ha_la_sua_calotta() -> void:
	var o: Ordigno = Ordigno.new()
	o.id = 11
	o.tipo = &"bomba_par_23"
	var v: VistaMezzo = ScenaVolo._vista_per(o)
	radice.add_child(v)
	v.prepara(o, load("res://profili/mobile.tres") as ProfiloGrafico)
	verifica(v.scheda != null and v.scheda.id == &"bomba_par_23", "ha il suo modello")
	var bomba: MeshInstance3D = v.find_child("Bomba", true, false) as MeshInstance3D
	var cupola: MeshInstance3D = v.find_child("Cupola", true, false) as MeshInstance3D
	verifica(bomba != null and cupola != null and v.find_child("Funi", true, false) != null, "bomba, calotta e funi")
	# le funi si chiamavano «Funi_001»: la scena non le vestiva, e da lontano restavano tratteggiate
	var funi: MeshInstance3D = v.find_child("Funi", true, false) as MeshInstance3D
	verifica(funi != null and funi.get_active_material(0) is ShaderMaterial, "le funi hanno il loro materiale")
	if bomba != null and cupola != null:
		var b: AABB = bomba.global_transform * bomba.get_aabb()
		var c: AABB = cupola.global_transform * cupola.get_aabb()
		verifica(c.size.x > 5.0 * b.size.x, "la calotta frena davvero: %.2f m contro %.2f" % [c.size.x, b.size.x])
		verifica(c.get_center().z > b.end.z, "e sta dietro alla coda")
	var t: Dictionary = v.scheda.grezza["triangoli"]
	verifica(int(t["vicino"]) <= 1500 and int(t["lontano"]) <= 160, "sta nel conto dei triangoli")
	v.queue_free()


func prova_chi_cade_o_corre_ha_la_sua_vista() -> void:
	var o: Ordigno = Ordigno.new()
	o.id = 9
	o.tipo = &"siluro_mk13"
	var v: VistaMezzo = ScenaVolo._vista_per(o)
	verifica(v is VistaOrdigno, "un ordigno non è un edificio")
	radice.add_child(v)
	v.prepara(o, load("res://profili/mobile.tres") as ProfiloGrafico)
	verifica(v.get_child_count() == 1 and v.scheda.id == &"siluro_mk13", "il Mk 13 ha il suo modello, non più il Tipo 91")
	v.queue_free()


## le bombe a file (22/12): in stiva finché non si lasciano, poi la calotta esce e si gonfia dietro la coda
func prova_le_bombe_frenate_hanno_la_calotta() -> void:
	var a: VistaAereo = _aereo(&"b25", &"bomba_par_23")
	verifica(a.get_node_or_null(^"bomba_par_23") == null, "a portelli chiusi non si vede")
	a.queue_free()
	var o: Ordigno = Ordigno.new()
	o.id = 9
	o.tipo = &"bomba_par_23"
	o.frenata = true
	var v: VistaMezzo = ScenaVolo._vista_per(o)
	radice.add_child(v)
	v.prepara(o, load("res://profili/mobile.tres") as ProfiloGrafico)
	uguale(v.scheda.id, &"bomba_par_23", "col suo modello, non più la 100 libbre")
	uguale(v.get_child_count(), 1, "la calotta è quella del modello, non una seconda")
	var cupola: MeshInstance3D = v.find_child("Cupola", true, false) as MeshInstance3D
	verifica(not cupola.visible, "appena lasciata è ancora chiusa")
	o.eta = 0.4
	v.disegna(1.0, 0.016)
	var mezza: float = (cupola.transform * cupola.mesh.get_aabb()).size.x
	o.eta = 1.0
	v.disegna(1.0, 0.016)
	var b: AABB = cupola.transform * cupola.mesh.get_aabb()
	verifica(cupola.visible and b.size.x > 1.7 and b.size.x < 3.0, "poi è piena (%.1f m)" % b.size.x)
	verifica(mezza > 0.2 and mezza < b.size.x * 0.8, "e si gonfia un po' per volta (%.1f m)" % mezza)
	verifica(b.position.z > 1.5, "dietro la coda, con la bocca verso la bomba (%s)" % b)
	v.queue_free()
