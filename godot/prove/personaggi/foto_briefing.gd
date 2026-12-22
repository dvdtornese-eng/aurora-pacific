extends "res://prove/interfaccia/foto_percorso.gd"
## Le schermate vere dove qualcuno parla (briefing e debriefing) nei cinque formati, coi testi sopra e l'area sicura dell'iPhone.
##   godot --path godot --rendering-method gl_compatibility res://prove/personaggi/foto_briefing.tscn -- --profilo=web
##       [--missioni=op3-m1,op3-g1] [--formati=390x844,844x390] [--lingua=it] [--cartella=/tmp/foto-briefing]
## Un filmato con la voce: --film=7 (secondi per missione) e, prima del «--», --resolution 780x1688 --fixed-fps 30 --write-movie /tmp/film.avi

var _missioni: PackedStringArray = ["op3-m1", "op3-g1"]
var _parla: String = "it"
var _film: float = 0.0


func _ready() -> void:
	Impostazioni.salva_su_disco = false
	_cartella = "/tmp/foto-briefing"
	for a: String in OS.get_cmdline_user_args():
		var valore: String = a.get_slice("=", 1)
		if a.begins_with("--profilo="):
			Impostazioni.scrivi("grafica/profilo", valore)
		elif a.begins_with("--missioni="):
			_missioni = valore.split(",")
		elif a.begins_with("--lingua="):
			_parla = valore
		elif a.begins_with("--film="):
			_film = valore.to_float()
	if _film > 0.0:
		_gira()
	else:
		super()


func _gira() -> void:
	KitMenu.punto_finto = 2.0
	KitMenu.sicura_finta = AiutoMenu.FORMATI["390x844" if get_window().size.x < get_window().size.y else "844x390"]
	_lingua(_parla)
	for m: String in _missioni:
		var b: Node = (load("res://interfaccia/briefing.tscn") as PackedScene).instantiate()
		add_child(b)
		b.call(&"imposta_missione", Campagna.missione(StringName(m)))
		await get_tree().create_timer(_film).timeout
		_chiudi(b)
	get_tree().quit()


func _formato(f: String) -> void:
	var k: float = SCALE[f]
	var v: SubViewport = SubViewport.new()
	v.size = Vector2i(Vector2(f.get_slice("x", 0).to_int(), f.get_slice("x", 1).to_int()) * k)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(v)
	KitMenu.punto_finto = k
	KitMenu.sicura_finta = AiutoMenu.FORMATI[f]
	_lingua(_parla)
	for m: String in _missioni:
		var b: Node = await _apri(v, "briefing", 0.1, StringName(m))
		await _scatta(v, f, "%s-briefing" % m, 3.2)
		_chiudi(b)
		var d: Node = await _debriefing(v, &"vittoria", StringName(m))
		await _scatta(v, f, "%s-debriefing" % m, 3.2)
		_chiudi(d)
	v.queue_free()
