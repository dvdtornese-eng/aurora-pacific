extends Prova
## I materiali che il gioco mette ai modelli: nessuna superficie resta senza vernice e nessuna copia da lontano diventa di metallo.


func _tutti() -> Array[SchedaMezzo]:
	var tutti: Array[SchedaMezzo] = []
	for cat: StringName in SchedaMezzo.CARTELLE:
		var cartella: String = SchedaMezzo.CARTELLE[cat]
		if DirAccess.dir_exists_absolute(cartella):
			for d: String in DirAccess.get_directories_at(cartella):
				if FileAccess.file_exists(cartella + d + "/scheda.json"):
					tutti.append(SchedaMezzo.di(StringName(d), cat))
	return tutti


## quanto è metallo e quanto è ruvida, in media, una superficie già vestita
static func _media(orm: Texture2D) -> Color:
	var i: Image = orm.get_image()
	if i.is_compressed():
		i.decompress()
	i.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	return i.get_pixel(0, 0)


## Le navi e gli aerei lontani erano quasi neri: senza la mappa «orm» lo shader leggeva bianco, cioè metallo pieno senza niente da riflettere
func prova_lontano_non_e_metallo() -> void:
	var viste: int = 0
	for profilo: String in ["mobile", "high"]:
		var p: ProfiloGrafico = load("res://profili/%s.tres" % profilo) as ProfiloGrafico
		for s: SchedaMezzo in _tutti():
			var n: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
			radice.add_child(n)
			Vestito.metti(n, s, p)
			var dette: PackedStringArray = Vestito.immagini(s, p)
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				for i: int in m.mesh.get_surface_count():
					var v: ShaderMaterial = m.get_surface_override_material(i) as ShaderMaterial
					if v == null or v.shader == Vestito.VETRO:
						continue
					verifica(v.get_shader_parameter(&"colore") is Texture2D, "%s (%s): %s senza colore" % [s.id, profilo, m.name])
					for quale: StringName in [&"colore", &"orm", &"normali"]:
						var t: Texture2D = v.get_shader_parameter(quale) as Texture2D
						if t != null and t.resource_path != "":
							verifica(t.resource_path in dette, "%s (%s): %s non è nell'elenco di ciò che si carica prima" % [s.id, profilo, t.resource_path])
					var orm: Texture2D = v.get_shader_parameter(&"orm") as Texture2D
					if orm == null:
						errori.append("%s (%s): %s senza «orm», lo shader la prende per metallo" % [s.id, profilo, m.name])
						continue
					if m.mesh.surface_get_material(i).resource_name == "lontano":
						viste += 1
						var c: Color = _media(orm)
						verifica(c.b < 0.1 and c.g > 0.5, "%s (%s): da lontano è metallo %.2f, ruvido %.2f" % [s.id, profilo, c.b, c.g])
			n.free()
	verifica(viste > 0, "nessuna copia da lontano guardata")


## le due eliche del P-38 girano in versi contrari, quelle del B-25 nello stesso
func prova_verso_delle_eliche() -> void:
	for prova: Array in [[&"p38", 1, -1], [&"b25", 1, 1], [&"f6f", 1, 1]]:
		var v: VistaAereo = VistaAereo.new()
		v.scheda = SchedaMezzo.di(prova[0], &"aereo")
		var elica: Node3D = Node3D.new()
		elica.position.x = 2.4
		uguale(v.verso_di(elica), prova[1], "%s, elica di destra" % prova[0])
		elica.position.x = -2.4
		uguale(v.verso_di(elica), prova[2], "%s, elica di sinistra" % prova[0])
		elica.free()
		v.free()


## Le pale si sciolgono nel disco e basta: a qualunque regime, tenuto fermo, si vedono o le pale o il disco (22/12, F6F e F4U delle
## scene d'apertura con le pale bucherellate, perché al minimo restavano sciolte a metà).
func prova_elica_mai_a_meta() -> void:
	for regime: int in 31:
		var giri: float = regime * 5.0
		for prima: float in [0.0, VistaAereo.GIRI_MAX]:
			var v: VistaAereo = VistaAereo.new()
			v._quanto_mossa(prima, 0.016)
			var m: float = 0.5
			for _i: int in 60:
				m = v._quanto_mossa(giri, 0.016)
			verifica(m == 0.0 or m == 1.0, "a %.0f rad/s, venendo da %.0f, le pale restano sciolte a metà (%.2f)" % [giri, prima, m])
			v.free()
	var fermo: VistaAereo = VistaAereo.new()
	uguale(fermo._quanto_mossa(0.0, 0.016), 0.0, "a motore spento si vedono le pale")
	fermo.free()
	# 0,20 è il meno che dà volo_lontano, 0,25 quello di volo_fisico e del rullaggio
	for minimo: float in [0.20, 0.25]:
		var v: VistaAereo = VistaAereo.new()
		uguale(v._quanto_mossa(minimo * VistaAereo.GIRI_MAX, 0.016), 1.0, "al minimo (%.2f) si vede già il disco, dal primo fotogramma" % minimo)
		v.free()
