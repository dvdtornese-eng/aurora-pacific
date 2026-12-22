extends Node3D
## Gli aerei come si vedono nell'hangar e dietro al menu: ruote in terra, luce della sala, da lontano, da vicino e girati. Serve a
## cercare i difetti dei modelli, non è una prova.
##   SCENA=res://prove/modelli/foto_hangar.tscn strumenti/mondo/scatta.sh --res 1300x600 --profilo=web --tipi=sbd,a6m --foto=CARTELLA

## nome, vicino, giro in più, beccheggio
const FOTO: Array[Array] = [["largo", false, 0.0, 0.13], ["vicino", true, 0.0, 0.13], ["dietro", true, 2.6, 0.2], ["alto", true, 0.9, 0.55]]

var _opzioni: Dictionary[String, String] = {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo: ProfiloGrafico = load("res://profili/%s.tres" % _opzioni.get("profilo", "web")) as ProfiloGrafico
	Risoluzione.viva = false
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	var h: HangarScena = (load("res://interfaccia/hangar/hangar.tscn") as PackedScene).instantiate() as HangarScena
	add_child(h)
	h.imposta_profilo(profilo)
	h.imposta_riquadri(Rect2(0.05, 0.05, 0.9, 0.9), Rect2(0.02, 0.02, 0.96, 0.96), true)
	var cartella: String = _opzioni.get("foto", "/tmp/foto-hangar")
	DirAccess.make_dir_recursive_absolute(cartella)
	for id: String in _opzioni.get("tipi", "f6f").split(","):
		h.mostra(StringName(id))
		if h.id_aereo() != StringName(id):
			print("%s non è nell'hangar" % id)
			continue
		for f: Array in FOTO:
			h.vai_vicino(f[1] as bool, true)
			h.giro += float(f[2])
			h.beccheggio = float(f[3])
			h.inquadra()
			for k: int in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(cartella.path_join("%s-%s.png" % [id, f[0]]))
	get_tree().quit()
