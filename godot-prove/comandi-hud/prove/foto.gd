extends SceneTree
## (d) Foto PNG dei cinque formati in foto/, a 2 pixel per punto. Serve un display (xvfb).

const Formati := preload("res://prove/formati.gd")
const Hud := preload("res://hud.gd")
const Sfondo := preload("res://sfondo.gd")


func _initialize() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://foto")
	var scatti: Array = []
	for f: Dictionary in Formati.ELENCO:
		scatti.append([f, "it", false, f["nome"]])
	scatti.append([Formati.ELENCO[0], "ja", false, "extra-iphone-in-piedi-giapponese"])
	scatti.append([Formati.ELENCO[1], "de", true, "extra-iphone-di-lato-tedesco-mancino"])
	for s: Array in scatti:
		await _scatta(s[0], s[1], s[2], s[3])
	quit(0)


func _scatta(f: Dictionary, lingua: String, mancino: bool, nome: String) -> void:
	var dim: Vector2 = f["dim"]
	var vista: SubViewport = SubViewport.new()
	vista.size = Vector2i(dim * 2.0)
	vista.size_2d_override = Vector2i(dim)
	vista.size_2d_override_stretch = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var sfondo: Sfondo = Sfondo.new()
	sfondo.size = dim
	vista.add_child(sfondo)
	var hud: Hud = (load("res://hud.tscn") as PackedScene).instantiate()
	hud.dimensioni = dim
	hud.sicura = f["sicura"]
	hud.con_tocco = f["tocco"]
	hud.lingua = lingua
	hud.mancino = mancino
	vista.add_child(hud)
	hud.disponi()
	if f["tocco"]:
		# un pollice appoggiato e spinto in alto a destra, così si vede lo stick
		var dito: Vector2 = Vector2(dim.x * (0.76 if mancino else 0.22), dim.y * 0.46)
		if dim.y < 500.0:
			dito = Vector2(dim.x * (0.66 if mancino else 0.34), dim.y * 0.54)
		hud.stick.visible = true
		hud.stick.position = dito - hud.stick.size / 2.0
		hud.stick.pomello = Vector2(30, -34)
		hud.stick.queue_redraw()
	for i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	vista.get_texture().get_image().save_png("res://foto/%s.png" % nome)
	print("foto %s" % nome)
	vista.queue_free()
