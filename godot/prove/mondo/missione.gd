extends Node
## Foto della missione vera, giocata da nessuno: apre il gioco come fa il giocatore e scatta a secondi stabiliti di partita.
## È il controllo che conta di più: qui mare, cielo, nuvole e isole stanno insieme ad aerei, camera, effetti e strumenti.
##   SCENA=res://prove/mondo/missione.tscn strumenti/mondo/scatta.sh --res 844x390 --passo 10 --profilo=mobile \
##       --missione=op3-m1 --secondi=1,6 --foto=/tmp/missione [--seme=7] [--nudo]     (--nudo: senza strumenti a schermo)

var _secondi: PackedStringArray = ["1", "6"]
var _cartella: String = ""
var _nudo: bool = false
var _nome: String = "missione"
var _cabina: bool = false      ## la foto si fa dal posto di guida


func _ready() -> void:
	var profilo: String = "high"
	for a: String in OS.get_cmdline_user_args():
		var valore: String = a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--secondi": _secondi = valore.split(",")
			"--foto": _cartella = valore
			"--nudo": _nudo = true
			"--cabina": _cabina = true
			"--profilo": profilo = valore
			"--missione": _nome = valore
	_nome += "-" + profilo
	var gioco: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	add_child(gioco)
	if gioco.scena != &"volo":
		await gioco.scena_cambiata
	if Sessione.partita == null:
		push_error("nessuna partita: manca il nucleo della battaglia, la foto non varrebbe niente")
		get_tree().quit(2)
		return
	# il sipario si alza da solo dopo i primi fotogrammi
	var fps: float = maxf(float(Engine.get_physics_ticks_per_second()), 1.0)
	var inizio: int = Engine.get_physics_frames()
	for s: String in _secondi:
		while float(Engine.get_physics_frames() - inizio) / fps < s.to_float():
			await get_tree().process_frame
		_spoglia(gioco)
		if _cabina and gioco.attuale is ScenaVolo:
			(gioco.attuale as ScenaVolo).regia.metti_vista(Regia.Vista.CABINA)
			for i: int in 3:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_scatta(s)
	get_tree().quit()


func _spoglia(gioco: Principale) -> void:
	var volo: ScenaVolo = gioco.attuale as ScenaVolo
	if _nudo and volo != null and volo.pezzi.has(&"interfaccia"):
		volo.pezzi[&"interfaccia"].set(&"visible", false)


func _scatta(s: String) -> void:
	var foto: Image = get_viewport().get_texture().get_image()
	var via: String = "%s/%s-%ss.png" % [_cartella, _nome, s]
	print("FOTO ", via, " " if foto.save_png(via) == OK else " NON SCRITTA")
