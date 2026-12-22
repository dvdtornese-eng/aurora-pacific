extends SceneTree
## Fotografa dall'alto ogni aereo di mezzi/aerei/ e scrive dati/ombre_aerei.webp (solo la copertura, bianco su nero) e
## dati/ombre_aerei.json (dove sta ognuno e quanti metri copre il suo riquadro): sono le sagome di OmbreAerei.
## Senza eliche (in volo la loro ombra non si vede) e con il carrello dentro. Da rifare se cambia o arriva un aereo:
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --script res://cielo/cuoci/ombre_aerei.gd

const LATO: int = 256              ## punti del riquadro di un aereo nell'immagine finale
const FINEZZA: int = 4             ## si scatta più grande e si rimpicciolisce
const COLONNE: int = 4
## vuoto lasciato attorno alla sagoma, per parte, sul lato del riquadro: ci sta la penombra e le sagome vicine non si mescolano
const MARGINE: float = 0.14
const AEREI: String = "res://mezzi/aerei/"
const USCITA: String = "res://cielo/dati/ombre_aerei.webp"
const SCHEDA: String = "res://cielo/dati/ombre_aerei.json"


func _initialize() -> void:
	_scatta.call_deferred()


func _scatta() -> void:
	var vista := SubViewport.new()
	vista.size = Vector2i.ONE * LATO * FINEZZA
	vista.own_world_3d = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var nero := Environment.new()
	nero.background_mode = Environment.BG_COLOR
	nero.background_color = Color.BLACK
	var mondo := WorldEnvironment.new()
	mondo.environment = nero
	vista.add_child(mondo)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	vista.add_child(camera)
	var bianco := StandardMaterial3D.new()
	bianco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bianco.cull_mode = BaseMaterial3D.CULL_DISABLED

	var tipi: PackedStringArray = DirAccess.get_directories_at(AEREI)
	tipi.sort()
	var righe: int = ceili(tipi.size() / float(COLONNE))
	var tutto := Image.create(LATO * COLONNE, LATO * righe, false, Image.FORMAT_L8)
	var aerei: Dictionary = {}
	for i: int in tipi.size():
		var tipo: String = tipi[i]
		var intero: Node3D = (load(AEREI + tipo + "/" + tipo + ".tscn") as PackedScene).instantiate() as Node3D
		var modello: Node3D = intero.get_node(^"Vicino") as Node3D
		intero.remove_child(modello)
		intero.free()
		vista.add_child(modello)
		for n: Node in modello.find_children("*", "AnimationPlayer", true, false):
			var anim := n as AnimationPlayer
			if anim.has_animation(&"carrello"):
				anim.play(&"carrello")
				anim.seek(0.0, true)
				anim.pause()
		var scatola := AABB()
		var prima: bool = true
		for n: Node in modello.find_children("*", "MeshInstance3D", true, false):
			var m := n as MeshInstance3D
			if _elica(m, modello):
				m.visible = false
				continue
			m.material_override = bianco
			m.visibility_range_end = 0.0
			var sua: AABB = m.global_transform * m.get_aabb()
			scatola = sua if prima else scatola.merge(sua)
			prima = false
		var centro: Vector3 = scatola.get_center()
		var lato: float = maxf(scatola.size.x, scatola.size.z) / (1.0 - 2.0 * MARGINE)
		camera.size = lato
		camera.look_at_from_position(centro + Vector3(0.0, 40.0, 0.0), centro, Vector3.FORWARD)     # muso in su, ala destra a destra
		for k: int in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		tutto.blit_rect(_piccola(vista.get_texture().get_image()), Rect2i(0, 0, LATO, LATO), Vector2i(i % COLONNE, i / COLONNE) * LATO)
		aerei[tipo] = {"cella": i, "lato": snappedf(lato, 0.001),
				"centro": [snappedf(centro.x, 0.001), snappedf(centro.y, 0.001), snappedf(centro.z, 0.001)]}
		modello.free()
		print("  ", tipo, "  riquadro di ", snappedf(lato, 0.01), " m")
	tutto.save_webp(ProjectSettings.globalize_path(USCITA))
	var f := FileAccess.open(SCHEDA, FileAccess.WRITE)
	f.store_string(JSON.stringify({"colonne": COLONNE, "righe": righe, "punti": LATO, "margine": MARGINE, "aerei": aerei}, " ") + "\n")
	f.close()
	print("SCRITTE ", USCITA, " e ", SCHEDA)
	quit()


static func _elica(n: Node, fino_a: Node) -> bool:
	while n != null and n != fino_a:
		if String(n.name).begins_with("Elica"):
			return true
		n = n.get_parent()
	return false


## media dei punti: il grigio del bordo è la parte coperta
static func _piccola(foto: Image) -> Image:
	foto.convert(Image.FORMAT_L8)
	var grandi: PackedByteArray = foto.get_data()
	var o := PackedByteArray()
	o.resize(LATO * LATO)
	var largo: int = LATO * FINEZZA
	for y: int in LATO:
		for x: int in LATO:
			var somma: int = 0
			for j: int in FINEZZA:
				for i: int in FINEZZA:
					somma += grandi[(y * FINEZZA + j) * largo + x * FINEZZA + i]
			o[y * LATO + x] = roundi(somma / float(FINEZZA * FINEZZA))
	return Image.create_from_data(LATO, LATO, false, Image.FORMAT_L8, o)
