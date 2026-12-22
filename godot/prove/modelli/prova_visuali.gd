extends Prova
## 22/12, Davide: «quando facevo cambio visuale si vedevano mesh fatte male». Cinque aerei avevano una visuale dentro la lamiera e
## otto una cabina che non c'era. Qui si guarda da ogni camera attaccata all'aereo, con la maglia vera. Le foto: foto_visuali.gd

const CARTELLA: String = "res://mezzi/aerei/"
const DA_FUORI: Array[Regia.Vista] = [Regia.Vista.DORSO, Regia.Vista.ALA, Regia.Vista.MUSO, Regia.Vista.CODA]


func prova_camere_fuori_dalla_lamiera() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v)
		for vista: Regia.Vista in DA_FUORI:
			var nome: String = Regia.PUNTO[vista]
			var p: Vector3 = v.punto(Regia.PUNTO[vista])
			var q: Dictionary[StringName, float] = campo.schermo(p, vista)
			var aria: float = campo.libero(p)
			nota("%s %s %s aria %.2f addosso %.2f sopra %.2f mezzo %.2f pieno %.2f" % [id, nome, p, aria, q[&"addosso"], q[&"sopra"], q[&"mezzo"], q[&"pieno"]])
			verifica(aria >= 0.3, "%s, visuale %s: la camera tocca la lamiera (%.2f m)" % [id, nome, aria])
			verifica(q[&"addosso"] <= 0.06, "%s, visuale %s: il %d%% dello schermo è coperto da qualcosa a meno di 70 cm" % [id, nome, roundi(q[&"addosso"] * 100)])
			verifica(q[&"sopra"] <= 0.06, "%s, visuale %s: davanti c'è l'aereo, non il cielo (%d%%)" % [id, nome, roundi(q[&"sopra"] * 100)])
			verifica(q[&"mezzo"] <= 0.5, "%s, visuale %s: il centro dello schermo è coperto (%d%%)" % [id, nome, roundi(q[&"mezzo"] * 100)])
			verifica(vista == Regia.Vista.MUSO or q[&"pieno"] >= 0.04, "%s, visuale %s: non si vede di essere sull'aereo" % [id, nome])
		v.free()


## Dagli occhi del pilota: guardando avanti in basso, di lato e dietro in basso c'è sempre l'abitacolo, mai il mare attraverso il pavimento;
## e la testa ha posto. Il vetro non conta come parete
func prova_cabina_chiusa() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		if not SchedaMezzo.di(StringName(id)).punti.has(&"occhi"):
			continue
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var p: Vector3 = v.punto(&"occhi")
		var buchi: int = 0
		var raggi: int = 0
		for giu: int in [-40, -55, -70, -85]:
			for giro: int in 24:
				var dir: Vector3 = Basis(Vector3.UP, giro * TAU / 24.0) * (Basis(Vector3.RIGHT, deg_to_rad(giu)) * Vector3.FORWARD)
				raggi += 1
				buchi += int(campo.distanza(p, dir, 2.5) == INF)
		var aria: float = campo.libero(p)
		var q: Dictionary[StringName, float] = campo.schermo(p, Regia.Vista.CABINA)
		nota("%s cabina %s buchi %d/%d aria %.2f sopra %.2f pieno %.2f" % [id, p, buchi, raggi, aria, q[&"sopra"], q[&"pieno"]])
		verifica(buchi <= raggi * 0.04, "%s, cabina: in basso si vede fuori attraverso l'aereo (%d raggi su %d)" % [id, buchi, raggi])
		verifica(aria >= 0.12, "%s, cabina: qualcosa a %.2f m dagli occhi" % [id, aria])
		verifica(q[&"sopra"] <= 0.6, "%s, cabina: davanti non si vede fuori (%d%% coperto)" % [id, roundi(q[&"sopra"] * 100)])
		v.free()


func _monta(id: String) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(id)
	a.giri = 0.8
	a.comandi.carrello = false
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	return v
