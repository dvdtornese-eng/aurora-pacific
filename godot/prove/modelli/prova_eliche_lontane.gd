extends Prova
## Davide, 29/12: «quando l'aereo è un po' più lontano non si vede l'elica». Il modello da lontano non ne ha: la fanno i dischi, che
## non devono avere un limite di distanza, su tutti i motori di tutti gli aerei. I tre più vicini restano interi fino a 350 m.

const TELEFONO: String = "res://profili/mobile.tres"


func _tipi() -> PackedStringArray:
	return DirAccess.get_directories_at("res://mezzi/aerei")


func _vista(tipo: StringName) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.tipo = tipo
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load(TELEFONO) as ProfiloGrafico)
	return v


func prova_ogni_aereo_ha_un_elica_che_si_vede_da_lontano() -> void:
	verifica(_tipi().size() >= 28, "ci sono gli aerei (%d)" % _tipi().size())
	for tipo: String in _tipi():
		var v: VistaAereo = _vista(StringName(tipo))
		var eliche: int = v.find_children("Elica*", "Node3D", true, false).size()
		var dischi: Array[MeshInstance3D] = v._dischi
		verifica(eliche > 0 and dischi.size() == eliche, "%s: un disco per elica (%d eliche, %d dischi)" % [tipo, eliche, dischi.size()])
		for d: MeshInstance3D in dischi:
			verifica(d.visibility_range_end == 0.0, "%s: il disco si vede a ogni distanza" % tipo)
		verifica(VistaAereo.motori_di(StringName(tipo)).size() == eliche, "%s: la sagoma provvisoria ha %d eliche, il modello %d" %
			[tipo, VistaAereo.motori_di(StringName(tipo)).size(), eliche])
		v.free()


func prova_i_tre_piu_vicini_restano_interi() -> void:
	var telefono: ProfiloGrafico = load(TELEFONO) as ProfiloGrafico
	var aerei: Array[VistaAereo] = []
	for d: float in [120.0, 200.0, 280.0, 340.0, 600.0]:
		var v: VistaAereo = _vista(&"a6m")
		v.position = Vector3(0.0, 0.0, -d)
		v.animata = true
		aerei.append(v)
	var suo: float = Vestito.stacco_di(aerei[0].scheda, telefono)
	verifica(suo < 200.0, "su telefono lo scambio di serie è vicino (%.0f m)" % suo)
	VistaAereo.scegli_interi(aerei, Vector3.ZERO)
	for i: int in aerei.size():
		var maglia: MeshInstance3D = aerei[i].get_child(0).get_node(^"Vicino").find_children("*", "MeshInstance3D", true, false)[0]
		var vuole: float = VistaAereo.INTERO_FINO + VistaAereo.INTERO_MARGINE if i < VistaAereo.INTERI else suo
		vicino(maglia.visibility_range_end, vuole, 0.01, "l'aereo %d si vede intero fino a %.0f m" % [i, vuole])
	aerei[0].animata = false
	VistaAereo.scegli_interi(aerei, Vector3.ZERO)
	verifica(aerei[0].intero_fino == 0.0 and aerei[3].intero_fino > 0.0, "chi esce dall'inquadratura lascia il posto al quarto")
	for v: VistaAereo in aerei:
		v.free()
