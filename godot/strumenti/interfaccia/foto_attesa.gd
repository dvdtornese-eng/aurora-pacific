extends Node
## Le foto della schermata d'attesa nei cinque formati, con l'area sicura dell'iPhone.
##   godot --path godot res://strumenti/interfaccia/foto_attesa.tscn -- [--cartella=/tmp/foto-attesa] [--formati=390x844,844x390]

const SCALE: Dictionary = {"390x844": 2.0, "844x390": 2.0, "820x1180": 1.0, "1180x820": 1.0, "1440x900": 1.0}
## nome, lingua, barra, gruppo, prima volta
const SCATTI: Array = [["1-avvio", "it", 0.03, &"carica", true], ["2-meta", "de", 0.58, &"volo", true],
	["3-quasi", "ja", 0.92, &"armi", false]]

var _cartella: String = "/tmp/foto-attesa"


func _ready() -> void:
	var formati: PackedStringArray = PackedStringArray(SCALE.keys())
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--formati="):
			formati = a.get_slice("=", 1).split(",")
		elif a.begins_with("--cartella="):
			_cartella = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_cartella)
	Impostazioni.salva_su_disco = false
	for f: String in formati:
		var k: float = SCALE[f]
		var v: SubViewport = SubViewport.new()
		v.size = Vector2i(Vector2(f.get_slice("x", 0).to_int(), f.get_slice("x", 1).to_int()) * k)
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		KitMenu.punto_finto = k
		KitMenu.sicura_finta = AiutoMenu.FORMATI[f]
		for s: Array in SCATTI:
			Impostazioni.scrivi("gioco/lingua", s[1])
			var a: Attesa = (load("res://interfaccia/attesa/attesa.tscn") as PackedScene).instantiate() as Attesa
			a.parte_da_sola = false
			a.file = "user://nessuno.cfg"
			v.add_child(a)
			a.prima_volta = s[4]
			a.impagina()
			a.call(&"_avanzata", s[2], s[3])
			await get_tree().create_timer(2.5).timeout
			await RenderingServer.frame_post_draw
			v.get_texture().get_image().save_png("%s/%s_%s.png" % [_cartella, s[0], f])
			print("foto ", s[0], " ", f)
			v.remove_child(a)
			a.queue_free()
		v.queue_free()
	Impostazioni.scrivi("gioco/lingua", "it")
	get_tree().quit()
