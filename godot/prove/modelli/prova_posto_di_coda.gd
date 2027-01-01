extends Prova
## Il mitragliere di coda del TBD e del D4Y, a tutte le mire che gli lascia il suo settore: niente lamiera addosso, l'occhio fuori dalla
## struttura e la bocca della mitragliatrice in vista. Nel D4Y l'occhio stava sotto il tettuccio, coi telai neri a pochi centimetri.

const ADDOSSO: float = 0.35          ## m: più vicina di così, una superficie è un pezzo nero in faccia
const DENTRO: float = 0.06           ## m: poco più del taglio vicino della camera


func prova_tbd_e_d4y_dal_posto_di_coda_niente_addosso() -> void:
	for id: StringName in [&"tbd", &"d4y"]:
		var a: Aereo = Aereo.new()
		a.tipo = id
		a.metti(Vector3.ZERO, Vector3(0.0, 0.0, -85.0), 85.0)
		a.danni = Danni.prepara(a, Sagome.new(), Armi.new())
		var posto: Dictionary = (DatiAerei.di(id)["postazioni"] as Array)[0]
		var asse: Vector3 = Sagome._v(posto["asse"]).normalized()
		var t: Armi.Torretta = (a.danni as Danni).armamento.torrette[0]
		var v: VistaAereo = VistaAereo.new()
		radice.add_child(v)
		v.prepara(a, load("res://profili/web.tres") as ProfiloGrafico)
		v.disegna(1.0, 1.0)
		var canne: MeshInstance3D = v.find_child("Canne_1", true, false) as MeshInstance3D
		var maglia: Mesh = canne.mesh
		var bocca: Vector3 = Vector3.ZERO
		for p: Vector3 in maglia.get_faces():
			if p.length_squared() > bocca.length_squared():
				bocca = p
		canne.mesh = null                    # girano con la mira: non fanno parte di ciò che sta fermo intorno
		var pieno: CampoVisivo = CampoVisivo.new(v, false)
		var tutto: CampoVisivo = CampoVisivo.new(v)
		canne.mesh = maglia
		var peggio: Array[String] = []
		var provate: int = 0
		for alzo: float in [-60.0, -30.0, 0.0, 30.0, 60.0, rad_to_deg(Postazioni.ALZO_MAX)]:
			for lato: int in range(-180, 180, 15):
				var dove: Vector3 = Vector3(sin(deg_to_rad(lato)) * cos(deg_to_rad(alzo)), sin(deg_to_rad(alzo)), cos(deg_to_rad(lato)) * cos(deg_to_rad(alzo)))
				if dove.dot(asse) < float(posto["cos"]):
					continue
				provate += 1
				t.verso = dove
				for i: int in 3:
					v.disegna(1.0, 1.0)
				var occhio: Vector3 = v.global_transform.affine_inverse() * v.occhio_alle_canne(t.nome, dove)
				var destra: Vector3 = dove.cross(Vector3.UP).normalized()
				var su: Vector3 = destra.cross(dove).normalized()
				var h: float = tan(deg_to_rad(Regia.FOV_TORRETTA / 2.0))
				var addosso: int = 0
				for i: int in 99:
					var raggio: Vector3 = (dove + destra * ((i % 11 - 5) / 5.5) * h * CampoVisivo.FORMATO + su * ((i / 11 - 4) / 4.5) * h).normalized()
					addosso += 0 if pieno.nel_vuoto(occhio, raggio, ADDOSSO) else 1
				var dentro: bool = false
				for i: int in 80:
					var y: float = 1.0 - 2.0 * (i + 0.5) / 80.0
					var r: Vector3 = Vector3(cos(i * 2.39996) * sqrt(1.0 - y * y), y, sin(i * 2.39996) * sqrt(1.0 - y * y))
					dentro = dentro or tutto.distanza(occhio, r, DENTRO) < INF
				var punta: Vector3 = v.global_transform.affine_inverse() * canne.global_transform * bocca - occhio
				var in_basso: float = punta.dot(su) / punta.dot(dove) / h      # −1 = bordo basso dello schermo, 0 = sul mirino
				if addosso > 5 or dentro or in_basso < -0.95 or in_basso > -0.1:
					peggio.append("lato %d alzo %d: %d raggi su 99 addosso%s, bocca a %.2f" % [lato, roundi(alzo), addosso, ", occhio nella struttura" if dentro else "", in_basso])
		verifica(provate > 40, "%s: provate solo %d mire" % [id, provate])
		verifica(peggio.is_empty(), "%s, posto di coda: %d mire coperte, per esempio %s" % [id, peggio.size(), "; ".join(peggio.slice(0, 3))])
		v.queue_free()


## Dietro il mitragliere del D4Y la fusoliera non aveva l'interno: guardando giù e indietro si vedeva il cielo dentro il cono di coda.
## Dall'occhio si tira verso punti che stanno dentro la coda, sotto il ponte: qualcosa di pieno ci deve essere sempre.
func prova_d4y_dietro_il_mitragliere_non_si_vede_il_cielo() -> void:
	var a: Aereo = Aereo.new()
	a.tipo = &"d4y"
	a.metti(Vector3.ZERO, Vector3(0.0, 0.0, -85.0), 85.0)
	a.danni = Danni.prepara(a, Sagome.new(), Armi.new())
	var t: Armi.Torretta = (a.danni as Danni).armamento.torrette[0]
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/web.tres") as ProfiloGrafico)
	var canne: MeshInstance3D = v.find_child("Canne_1", true, false) as MeshInstance3D
	var maglia: Mesh = canne.mesh
	for mira: Vector3 in [Vector3(0.15, 0.06, 1.0), Vector3(0.0, -0.6, 0.8), Vector3(0.0, -0.85, 0.5), Vector3(0.5, -0.6, 0.6), Vector3(-0.5, -0.6, 0.6)]:
		t.verso = mira.normalized()
		canne.mesh = maglia
		for i: int in 3:
			v.disegna(1.0, 1.0)
		var occhio: Vector3 = v.global_transform.affine_inverse() * v.occhio_alle_canne(t.nome, t.verso)
		canne.mesh = null
		var pieno: CampoVisivo = CampoVisivo.new(v, false)
		var cielo: int = 0
		for x: float in [-0.14, -0.07, 0.0, 0.07, 0.14]:
			for y: float in [-0.2, 0.0, 0.2, 0.35]:
				for z: float in [3.5, 3.9, 4.3, 4.8]:
					cielo += int(pieno.nel_vuoto(occhio, (Vector3(x, y, z) - occhio).normalized(), 9.0))
		verifica(cielo == 0, "d4y, mira %s: %d raggi su 80 vedono il cielo dentro la coda" % [mira, cielo])
	v.queue_free()
