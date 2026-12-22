extends Node
## Il briefing come lo vedrà chi gioca, per foto e filmati. Il testo qui è letto da battute.json; nel gioco lo mette l'interfaccia.
##   godot --path godot res://prove/personaggi/scena_briefing.tscn -- --battuta=op3-m1_briefing --voce=en --testo=it [--foto=3.2,uscita.png]

@onready var _palco: PalcoBriefing = $Palco
@onready var _testo: Label = $Testi/Sottotitolo


func _ready() -> void:
	var opzioni: Dictionary[String, String] = {"battuta": "op3-m1_briefing", "voce": "en", "testo": "it"}
	for a: String in OS.get_cmdline_user_args():
		opzioni[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	if opzioni.has("profilo"):
		Impostazioni.salva_su_disco = false
		Impostazioni.scrivi("grafica/profilo", opzioni["profilo"])
	var elenco: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(Battuta.CARTELLA + "/battute.json")) as Dictionary)["battute"]
	var frasi: Array = (elenco[opzioni["battuta"]] as Dictionary)["frasi"]
	_disponi()
	_palco.frase.connect(func(chiave: StringName) -> void:
		_testo.text = (frasi[String(chiave).get_slice("_", String(chiave).get_slice_count("_") - 1).to_int() - 1] as Dictionary)[opzioni["testo"]])
	_palco.finito.connect(func() -> void: get_tree().quit())
	_palco.presenta(StringName(opzioni["battuta"]), opzioni["voce"])
	if opzioni.has("foto"):
		await get_tree().create_timer(opzioni["foto"].get_slice(",", 0).to_float()).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(opzioni["foto"].get_slice(",", 1))
		get_tree().quit()


func _disponi() -> void:
	var misura: Vector2 = get_viewport().get_visible_rect().size
	var in_piedi: bool = misura.x < misura.y
	var margine: float = misura.x * 0.05
	_testo.label_settings.font_size = int(minf(misura.x, misura.y) * (0.05 if in_piedi else 0.047))
	_testo.position = Vector2(margine, misura.y * (0.8 if in_piedi else 0.66))
	_testo.size = Vector2(misura.x * (0.9 if in_piedi else 0.47), misura.y * (0.14 if in_piedi else 0.26))
	_testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if in_piedi else HORIZONTAL_ALIGNMENT_LEFT
	_testo.vertical_alignment = VERTICAL_ALIGNMENT_TOP if in_piedi else VERTICAL_ALIGNMENT_BOTTOM
