extends SceneTree
## Foto: -s res://foto.gd -- <prefisso> [solo=LxH]
const FORMATI: Array[Vector2i] = [Vector2i(844, 390), Vector2i(390, 844), Vector2i(1180, 820), Vector2i(1440, 900)]
const INSETS: Array[Vector4] = [Vector4(47, 0, 47, 21), Vector4(0, 47, 0, 34), Vector4(0, 24, 0, 20), Vector4(0, 0, 0, 0)]

func _initialize() -> void:
	_scatta()

func _scatta() -> void:
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	var prefisso: String = argomenti[0] if argomenti.size() > 0 else "compat"
	var h: Node = (load("res://hangar.tscn") as PackedScene).instantiate()
	root.add_child(h)
	await process_frame
	h.set("gira", false)
	var casi: Array = [[0, 0, "f4u", "dogfight", 0], [1, 1, "f6f", "dogfight", 1], [2, 2, "a6m", "open", 0], [3, 0, "f4u", "open", 2]]
	for c: Array in casi:
		var i: int = c[0]
		root.size = FORMATI[i]
		var ui: Interfaccia = h.get("ui")
		ui.margini_forzati = INSETS[i]
		h.call("imposta_modalita", c[3])
		if h.get("indice") != c[1]:
			h.call("cambia", (c[1] as int) - (h.get("indice") as int))
			for k: int in 4:
				h.call("avanza", 0.4)
		h.call("scegli_livrea", c[4])
		for k: int in 8:
			await process_frame
		h.call("ridisponi")
		for k: int in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var nome: String = "res://foto/%s-%dx%d-%s.png" % [prefisso, FORMATI[i].x, FORMATI[i].y, c[2]]
		root.get_texture().get_image().save_png(nome)
		print(nome)
	quit()
