extends Control
## Foto del cinegiornale, una a metà di ogni scena:
##   SCENA=res://prove/foto/vedi_cinegiornale.tscn strumenti/mondo/scatta.sh --renderer gl_compatibility --profilo=web --res 1266x585 --passo 30 \
##     --tocco=1.5 --foto=CARTELLA --da=op3-m1:aereo:FILE.jpg,op3-m2:portaerei:FILE.jpg [--lingua=it]


func _ready() -> void:
	var o: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("gioco/lingua", o.get("lingua", "it"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var punti: Vector2 = Vector2(DisplayServer.window_get_size()) / float(o.get("tocco", "1.5"))
	KitMenu.punto_finto = 1.0 / minf(punti.x / 1280.0, punti.y / 720.0)
	var n: int = 0
	for x: String in o["da"].split(","):
		var p: PackedStringArray = x.split(":")
		n = StatoCampagna.operazione_di(StringName(p[0]))
		Cinegiornale.ricorda(StringName(p[0]), 99.0, p[1], Image.load_from_file(p[2]))
	var c: Cinegiornale = Cinegiornale.new(n)
	add_child(c)
	var ultima: int = -1
	while is_instance_valid(c) and not c.is_queued_for_deletion():
		await get_tree().process_frame
		if is_instance_valid(c) and c.quale != ultima and c._t > c.scene[c.quale]["secondi"] * 0.5:
			ultima = c.quale
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(o["foto"].path_join("cine-%d.jpg" % ultima), 0.9)
			print("FOTO ", ultima)
	get_tree().quit()
