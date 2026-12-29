extends Prova
## Davide, 24/12: «io devo vedere l'aereo avversario». Da lontano il modello si disegna un po' più grande, ma la mezza apertura
## disegnata non supera quella vera più `VistaAereo.GRANDE_PIU_M` (`VistaAereo.quanto_grande`)


func prova_vicino_sono_veri_e_lontano_un_po_piu_grandi() -> void:
	for tipo: StringName in [&"a6m", &"f4f", &"g4m"]:
		var apertura: float = SchedaMezzo.di(tipo).misure.x
		var prima: float = 1.0
		for d: float in [20.0, 200.0, 300.0, 600.0, 900.0, 1200.0, 3000.0]:
			var q: float = VistaAereo.quanto_grande(d, apertura)
			verifica(q >= prima, "%s: a %.0f m non rimpicciolisce" % [tipo, d])
			verifica(apertura / 2.0 * q <= apertura / 2.0 + VistaAereo.GRANDE_PIU_M + 0.001, "%s: a %.0f m disegnato troppo grande" % [tipo, d])
			if d <= VistaAereo.GRANDE_DA:
				vicino(q, 1.0, 0.001, "%s: a %.0f m è vero" % [tipo, d])
			prima = q
		verifica(prima > 1.2, "%s: lontano è ingrandito (%.2f)" % [tipo, prima])


func prova_si_ingrandisce_solo_il_modello_da_lontano() -> void:
	var a: Aereo = Aereo.new()
	a.tipo = &"a6m"
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	var lontano: Node3D = v.find_child("Lontano", true, false) as Node3D
	var scritte: StandardMaterial3D = StandardMaterial3D.new()    # come quelle di ScritteAereo, sopra il modello
	if lontano != null:
		(lontano.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_overlay = scritte
	verifica(lontano != null, "c'è il modello da lontano")
	if lontano != null:
		v.da_lontano(2000.0)
		verifica(lontano.scale.x > 1.5, "a 2 km è ingrandito")
		verifica(v.scale == Vector3.ONE, "il nodo dell'aereo no: fumo, scie e camera restano veri")
		var pezzo: MeshInstance3D = lontano.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		verifica(pezzo.material_overlay == VistaAereo.scuro(VistaAereo.SCURO_PASSI), "a 2 km è una sagoma scura contro il cielo")
		v.da_lontano(100.0)
		vicino(lontano.scale.x, 1.0, 0.001, "tornato vicino è di nuovo vero")
		verifica(pezzo.material_overlay == scritte, "e coi suoi colori e le sue scritte")
	v.free()
