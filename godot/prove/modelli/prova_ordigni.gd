extends Prova
## Siluri che si vedono: appesi sotto l'aereo, staccati, in corsa. Prima del 22/12 il giocatore sganciava il nulla.


func _aereo(tipo: StringName, appeso: StringName) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.id = 7
	a.tipo = tipo
	a.appeso = appeso
	a.carico_rimasto = int(appeso != &"")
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
	(v.mezzo as Aereo).appeso = &""
	v.passo_fatto()
	await fotogrammi(1)
	verifica(v.get_node_or_null(^"siluro_91") == null, "sganciato, sotto non c'è più")
	v.queue_free()


func prova_l_avenger_lo_porta_nella_stiva() -> void:
	var v: VistaAereo = _aereo(&"tbf", &"siluro_mk13")
	verifica(v.get_node_or_null(^"siluro_mk13") == null and v.get_node_or_null(^"siluro_91") == null, "a portelli chiusi non si vede")
	v.queue_free()


func prova_una_bomba_senza_modello_non_rompe_niente() -> void:
	var v: VistaAereo = _aereo(&"sbd", &"bomba_che_non_esiste")
	verifica(v.is_inside_tree(), "l'aereo c'è")
	v.queue_free()


func prova_ogni_ordigno_si_vede_e_ha_la_misura_vera() -> void:
	for d: Array in [[&"bomba_100", 0.977, &"sbd"], [&"bomba_500", 1.503, &"sbd"], [&"bomba_1000", 1.765, &"sbd"],
			[&"bomba_250", 1.727, &"a6m"], [&"bomba_800", 2.426, &"b5n"], [&"siluro_91", 5.27, &"b5n"], [&"siluro_mk13", 4.09, &"b5n"]]:
		var id: StringName = d[0]
		var s: SchedaMezzo = SchedaMezzo.di(id, &"ordigno")
		verifica(s != null and s.id == id, "%s ha il suo modello" % id)
		if s == null:
			continue
		verifica(absf(s.misure.z / float(d[1]) - 1.0) < 0.02, "%s lunga %s m" % [id, s.misure.z])
		verifica(int(s.grezza["triangoli"]["vicino"]) <= 1500 and int(s.grezza["triangoli"]["lontano"]) <= 160, "%s sta nel conto dei triangoli" % id)
		var v: VistaAereo = _aereo(d[2], id)
		var n: Node3D = v.get_node_or_null(NodePath(String(id))) as Node3D
		verifica(n != null and n.position.y < v.scheda.punto(&"carichi").y, "%s sta sotto l'aereo (%s)" % [id, d[2]])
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
