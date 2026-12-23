extends Node3D
## Un aereo visto come lo vede chi gioca: la camera è quella vera (Regia), una foto per ogni visuale che si può scegliere, più gli
## sguardi in giro dalla cabina, la camera libera tutt'intorno. Serve a cercare i difetti dei modelli, non è una prova.
##   SCENA=res://prove/modelli/foto_visuali.tscn strumenti/mondo/scatta.sh --res 1300x600 --profilo=web --tipi=sbd,a6m --foto=CARTELLA
##   --libere=nome:giro:alzata:distanza;…   altre foto girando attorno all'aereo
##   --sguardi=nome:destra:alto;…   altre foto dalla cabina, guardando in quella direzione (gradi)
##   --vano   portelli delle bombe aperti    --carico=bombe_500_x4   il carico appeso (Ordigno.CARICHI)
##   --solo=cabina,ala   solo le foto con quei nomi    --livrea=…   --carrello   ruote fuori   --flap=1    --mare=no   solo il cielo: dal cloud cinque volte più svelto

## nome, vista, sguardo (gradi: destra, alto), distanza della camera libera
const FOTO: Array[Array] = [
	["insegui", Regia.Vista.INSEGUI, 0, 0, 0], ["cabina", Regia.Vista.CABINA, 0, 0, 0], ["cabina-giu", Regia.Vista.CABINA, 0, -32, 0], ["cabina-piedi", Regia.Vista.CABINA, 0, -62, 0],
	["cabina-sx", Regia.Vista.CABINA, -75, -12, 0], ["cabina-dx", Regia.Vista.CABINA, 75, -12, 0], ["cabina-coda", Regia.Vista.CABINA, 160, -5, 0],
	["dorso", Regia.Vista.DORSO, 0, 0, 0], ["ala", Regia.Vista.ALA, 0, 0, 0], ["ala-dentro", Regia.Vista.ALA, 60, 0, 0],
	["muso", Regia.Vista.MUSO, 0, 0, 0], ["coda", Regia.Vista.CODA, 0, 0, 0], ["indietro", Regia.Vista.INDIETRO, 0, 0, 0],
	["trq-davanti", Regia.Vista.LIBERA, 145, -14, 0.95], ["trq-dietro", Regia.Vista.LIBERA, 35, -16, 0.95], ["fianco", Regia.Vista.LIBERA, 90, -3, 0.9],
	["sopra", Regia.Vista.LIBERA, 20, -70, 1.0], ["sotto", Regia.Vista.LIBERA, 145, 40, 0.95], ["vicino-muso", Regia.Vista.LIBERA, 150, -12, 0.5],
	["vicino-coda", Regia.Vista.LIBERA, 25, -20, 0.62], ["pancia", Regia.Vista.LIBERA, 155, 48, 0.5],
]

var _opzioni: Dictionary[String, String] = {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo: ProfiloGrafico = load("res://profili/%s.tres" % _opzioni.get("profilo", "web")) as ProfiloGrafico
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("grafica/profilo", String(profilo.nome))
	Mondo.scorre = false
	Risoluzione.viva = false
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	get_viewport().scaling_3d_scale = 1.0                                    # si cercano i difetti del modello, non quelli dello schermo
	var regia: Regia = (load("res://regia/regia.tscn") as PackedScene).instantiate() as Regia
	add_child(regia)
	regia.set_process(false)
	for nome: StringName in ([&"cielo"] if _opzioni.get("mare", "si") == "no" else [&"cielo", &"oceano"]):
		var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
		add_child(n)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", regia.camera)
	Mondo.tempo = 30.0
	Mondo.imposta(9.5, 0.0, 0.0)
	var solo: PackedStringArray = _opzioni.get("solo", "").split(",", false)
	for tipo: String in _opzioni.get("tipi", "f6f").split(",", false):
		await _un_aereo(StringName(tipo), profilo, regia, solo)
	get_tree().quit()


func _un_aereo(tipo: StringName, profilo: ProfiloGrafico, regia: Regia, solo: PackedStringArray) -> void:
	var a: Aereo = Aereo.new()
	a.id = 1
	a.tipo = tipo
	a.livrea = StringName(_opzioni.get("livrea", ""))
	a.squadra = Mezzo.GIAPPONE if _opzioni.has("giappone") else Mezzo.USA
	a.metti(Vector3(4000.0, 420.0, -3000.0), Vector3(0.35, 0.0, -1.0), 110.0)
	a.giri = 0.8
	a.comandi.carrello = _opzioni.has("carrello")
	a.comandi.flap = float(_opzioni.get("flap", "0"))
	if _opzioni.has("carico"):
		a.portati.assign(Ordigno.CARICHI[StringName(_opzioni["carico"])])
		a.appeso = a.portati[0]
		a.carico_rimasto = a.portati.size()
	if _opzioni.has("vano"):
		a.vano_s = 999.0
	Mondo.metti_origine(a.pos)
	var palco: Node3D = Node3D.new()
	add_child(palco)
	palco.position = -Mondo.origine
	var v: VistaAereo = VistaAereo.new()
	palco.add_child(v)
	v.prepara(a, profilo)
	for i: int in 60:
		v.disegna(1.0, 1.0 / 30.0)
	regia.viste = {1: v}
	regia.inquadra(v)
	var foto: Array = FOTO.duplicate()
	for x: String in _opzioni.get("libere", "").split(";", false):
		var q: PackedStringArray = x.split(":")
		foto.append([q[0], Regia.Vista.LIBERA, q[1], q[2], q[3]])
	for x: String in _opzioni.get("sguardi", "").split(";", false):
		var q: PackedStringArray = x.split(":")
		foto.append([q[0], Regia.Vista.CABINA, q[1], q[2], 0])
	for f: Array in foto:
		if not solo.is_empty() and not solo.has(String(f[0])):
			continue
		regia.metti_vista(f[1] as Regia.Vista)
		regia.sguardo = Vector2(deg_to_rad(float(f[2])), deg_to_rad(float(f[3])))
		regia.libera_distanza = maxf(v.misure().x, v.misure().z) * float(f[4])
		for i: int in 3:
			regia.camera_di_gioco(1.0)
			await get_tree().process_frame
		await _scatta("%s-%s" % [tipo, f[0]])
	palco.queue_free()
	await get_tree().process_frame


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var via: String = _opzioni.get("foto", "user://").path_join(nome + ".png")
	get_viewport().get_texture().get_image().save_png(via)
	print("FOTO ", via)
