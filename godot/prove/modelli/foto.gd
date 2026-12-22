extends Node3D
## Le foto dei modelli: il mezzo montato con la sua vista vera (VistaAereo, VistaNave), nel mondo vero, con comandi e carrello in
## una posizione scelta. Le pose stanno in prove/modelli/pose.json. Si usa con
##   SCENA=res://prove/modelli/foto.tscn strumenti/mondo/scatta.sh --res 1440x900 --profilo=high --tipo=f6f --pose=a,b --foto=CARTELLA
## Con --gioco si fotografa il gioco vero (ScenaVolo e la camera della Regia) dietro a quell'aereo.
## Altre opzioni: --livrea=… --solo=cielo (senza mare) --attesa=N fotogrammi.

const PEZZI: Array[StringName] = [&"cielo", &"oceano", &"nuvole"]

var _opzioni: Dictionary[String, String] = {}

@onready var _camera: Camera3D = $Camera
@onready var _palco: Node3D = $Palcoscenico


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo: ProfiloGrafico = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	Mondo.scorre = false
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	if _opzioni.has("gioco"):
		await _in_gioco(profilo)
		get_tree().quit()
		return
	var solo: PackedStringArray = _opzioni.get("solo", "").split(",", false)
	for nome: StringName in PEZZI:
		if not solo.is_empty() and not solo.has(String(nome)):
			continue
		var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
		add_child(n)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", _camera)
	var pose: Array = JSON.parse_string(FileAccess.get_file_as_string("res://prove/modelli/pose.json"))
	var scelte: PackedStringArray = _opzioni.get("pose", "").split(",", false)
	for p: Dictionary in pose:
		if scelte.is_empty() or scelte.has(p["nome"]):
			await _posa(p, profilo)
	get_tree().quit()


func _in_gioco(profilo: ProfiloGrafico) -> void:
	_camera.queue_free()
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("grafica/profilo", String(profilo.nome))
	var scena: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	add_child(scena)
	var partita: PartitaFinta = PartitaFinta.new()
	partita.tipo_aerei = StringName(_opzioni.get("tipo", "f6f"))
	partita.partenza.y = float(_opzioni.get("quota", "900"))
	Mondo.imposta(float(_opzioni.get("ora", "9.5")), 0.0, 0.0)
	Sessione.inizia(partita, {}, 7, ComandiFinti.new())
	for i: int in int(_opzioni.get("attesa", "40")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var via: String = _opzioni.get("foto", "user://").path_join("%s-gioco-%s.png" % [partita.tipo_aerei, profilo.nome])
	get_viewport().get_texture().get_image().save_png(via)
	print("FOTO ", via)


func _posa(p: Dictionary, profilo: ProfiloGrafico) -> void:
	var tipo: StringName = StringName(_opzioni.get("tipo", "f6f"))
	var a: Aereo = Aereo.new()
	a.id = 1
	a.tipo = tipo
	a.livrea = StringName(_opzioni.get("livrea", ""))
	a.squadra = Mezzo.GIAPPONE if _opzioni.has("giappone") else Mezzo.USA
	a.metti(Vector3(4000.0, p.get("quota", 900.0), -3000.0), Vector3(0.35, 0.0, -1.0), p.get("vel", 110.0))
	a.assetto = a.assetto * Quaternion.from_euler(_v(p.get("assetto", [0, 0, 0])) * (PI / 180.0))
	a.giri = p.get("giri", 0.8)
	var c: Array = p.get("comandi", [0, 0, 0, 0, 0])      # rollio, beccheggio, imbardata, flap, carrello
	a.comandi.rollio = c[0]
	a.comandi.beccheggio = c[1]
	a.comandi.imbardata = c[2]
	a.comandi.flap = c[3]
	a.comandi.carrello = c[4] > 0.5
	Mondo.metti_origine(a.pos)
	Mondo.tempo = p.get("tempo", 30.0)
	Mondo.imposta(p.get("ora", 9.5), p.get("livello", 0.0), p.get("foschia", 0.0))
	_palco.position = -Mondo.origine
	var v: VistaAereo = VistaAereo.new()
	_palco.add_child(v)
	v.prepara(a, profilo)
	for i: int in 90:                                      # superfici e pilota arrivano dove devono
		v.disegna(1.0, 1.0 / 30.0)
	var riferimento: Transform3D = Transform3D(Basis(a.assetto) if p.get("con_aereo", true) else Basis.IDENTITY, Mondo.in_scena(a.pos))
	_camera.fov = p.get("fov", 45.0)
	_camera.look_at_from_position(riferimento * _v(p["da"]), riferimento * _v(p["guarda"]), riferimento.basis.y if p.get("con_aereo", true) else Vector3.UP)
	for i: int in int(_opzioni.get("attesa", "6")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var via: String = _opzioni.get("foto", "user://").path_join("%s-%s-%s.png" % [tipo, p["nome"], profilo.nome])
	get_viewport().get_texture().get_image().save_png(via)
	print("FOTO ", via)
	v.queue_free()
	await get_tree().process_frame


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
