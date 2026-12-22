extends Node
## Chi parla, fotografato a istanti precisi della sua battuta: sempre uguali, anche dove il disegno è lento. Senza testi sopra.
##   godot --path godot --resolution 1688x780 res://prove/personaggi/foto_volto.tscn -- --profilo=web --battuta=op3-m1_briefing --istanti=1.2,3.2 --foto=/tmp/volto

const PASSO: float = 1.0 / 30.0


func _ready() -> void:
	var opzioni: Dictionary[String, String] = {"battuta": "op3-m1_briefing", "istanti": "3.2", "foto": "/tmp/volto"}
	for a: String in OS.get_cmdline_user_args():
		opzioni[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	if opzioni.has("profilo"):
		Impostazioni.salva_su_disco = false
		Impostazioni.scrivi("grafica/profilo", opzioni["profilo"])
	var palco: PalcoBriefing = (load("res://personaggi/palco/palco.tscn") as PackedScene).instantiate() as PalcoBriefing
	add_child(palco)
	palco.presenta(StringName(opzioni["battuta"]))
	var chi: Personaggio = palco.personaggio
	chi.set_process(false)
	palco.set_process(false)
	(chi.get_node(^"Voce") as AudioStreamPlayer).stop()   # senza la voce il tempo lo dà solo questa scena
	var tempo: float = 0.0
	for quando: String in opzioni["istanti"].split(","):
		while tempo < quando.to_float():
			chi._process(PASSO)
			palco._process(PASSO)
			tempo += PASSO
		for i: int in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [opzioni["foto"], quando])
	get_tree().quit()
