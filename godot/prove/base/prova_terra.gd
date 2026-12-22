extends Prova
## Ciò che sta a terra in scena: l'edificio intero finché regge, la rovina quando la simulazione lo dà per perso.


class Casa extends Mezzo:
	pass


class VistaCasa extends VistaTerra:
	## il modello di prova al posto di quello vero: tre nodi con i nomi del contratto
	func _montato() -> void:
		var modello: Node3D = Node3D.new()
		for nome: String in ["Vicino", "Lontano", "Rovina"]:
			var n: Node3D = Node3D.new()
			n.name = nome
			modello.add_child(n)
		add_child(modello)
		super._montato()

	func si_vede() -> Array[String]:
		var nomi: Array[String] = []
		for n: Node in get_child(0).get_children():
			if (n as Node3D).visible:
				nomi.append(String(n.name))
		return nomi


func _casa(in_piedi: bool) -> Array:
	var c: Casa = Casa.new()
	c.tipo = &"casa_di_prova"
	c.vivo = in_piedi
	var v: VistaCasa = VistaCasa.new()
	radice.add_child(v)
	v.prepara(c, load("res://profili/mobile.tres") as ProfiloGrafico)
	return [c, v]


func prova_cade() -> void:
	var cv: Array = _casa(true)
	var c: Casa = cv[0]
	var v: VistaCasa = cv[1]
	uguale(v.si_vede(), ["Vicino", "Lontano"] as Array[String], "in piedi")
	v.passo_fatto()
	uguale(v.si_vede(), ["Vicino", "Lontano"] as Array[String], "in piedi anche dopo")
	c.vivo = false
	v.passo_fatto()
	uguale(v.si_vede(), ["Rovina"] as Array[String], "caduto")


func prova_gia_caduta() -> void:
	uguale((_casa(false)[1] as VistaCasa).si_vede(), ["Rovina"] as Array[String], "nasce già in rovina")


func prova_i_modelli_veri() -> void:
	for cat: StringName in [&"edificio", &"terra"]:
		var cartella: String = SchedaMezzo.CARTELLE.get(cat, "")
		verifica(cartella != "", "«%s» ha la sua cartella" % cat)
		if not DirAccess.dir_exists_absolute(cartella):
			continue
		for id: String in DirAccess.get_directories_at(cartella):
			var s: SchedaMezzo = SchedaMezzo.di(StringName(id), cat)
			verifica(s != null and s.categoria == cat, "%s ha la scheda della sua cartella" % id)
			var m: Node = (load(s.scena) as PackedScene).instantiate()
			verifica(m.has_node(^"Vicino") and m.has_node(^"Lontano"), "%s: Vicino e Lontano" % id)
			verifica(cat != &"edificio" or m.has_node(VistaTerra.ROVINA), "%s: un edificio ha la sua Rovina" % id)
			m.free()
