extends Node3D
## Che cosa vede chi gioca da ogni torretta, aereo per aereo, senza la partita: un colpo d'occhio dopo aver cambiato un modello.
##   SCENA=res://prove/modelli/foto_postazioni.tscn strumenti/mondo/scatta.sh --res 422x195 --profilo=web --tipo=pb4y,b25 --foto=CARTELLA
##   --versi=x,y,z;x,y,z   invece della direzione di sempre, una foto per ognuna (foto numerate)
##   --vesti   l'aereo vestito da dentro attorno all'occhio e l'arma in mano, come nel gioco quando ci si siede

## dove si guarda di solito da quel posto (assi dell'aereo): x destra, y alto, -z avanti
const GUARDA: Dictionary[String, Vector3] = {"dorsale": Vector3(0.3, 0.22, 0.93), "dorsale_2": Vector3(0.3, 0.3, 0.9), "muso": Vector3(0.12, 0.05, -1.0),
	"coda": Vector3(0.15, 0.06, 1.0), "fianco_sx": Vector3(-1.0, 0.05, 0.35), "fianco_dx": Vector3(1.0, 0.05, 0.35), "ventre": Vector3(0.25, -0.35, 0.9)}

var _opzioni: Dictionary[String, String] = {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo: ProfiloGrafico = load("res://profili/%s.tres" % _opzioni.get("profilo", "web")) as ProfiloGrafico
	var ambiente: Environment = Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.55, 0.68, 0.82)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.75, 0.78, 0.85)
	ambiente.ambient_light_energy = 0.7
	var mondo: WorldEnvironment = WorldEnvironment.new()
	mondo.environment = ambiente
	add_child(mondo)
	var sole: DirectionalLight3D = DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-50.0, 40.0, 0.0)
	add_child(sole)
	var camera: Camera3D = Camera3D.new()
	camera.near = 0.04
	camera.fov = Regia.FOV_TORRETTA
	add_child(camera)
	camera.current = true
	var armi: Armi = Armi.new()
	var sagome: Sagome = Sagome.new()
	var cartella: String = _opzioni.get("foto", "user://postazioni")
	DirAccess.make_dir_recursive_absolute(cartella)
	for tipo: String in _opzioni.get("tipo", "pb4y").split(",", false):
		for x: Dictionary in DatiAerei.di(StringName(tipo)).get("postazioni", []):
			if not x.has("torretta"):
				continue
			var a: Aereo = Aereo.new()
			a.tipo = StringName(tipo)
			a.metti(Vector3.ZERO, Vector3(0.0, 0.0, -85.0), 85.0)
			for versione: StringName in [&"", &"doolittle"]:       # il muso del B-25 c'è solo in una versione
				a.versione = versione
				a.danni = Danni.prepara(a, sagome, armi)
				if (a.danni as Danni).armamento.torrette.any(func(t: Armi.Torretta) -> bool: return t.nome == String(x["torretta"])):
					break
			var v: VistaAereo = VistaAereo.new()
			add_child(v)
			v.prepara(a, profilo)
			var versi: PackedStringArray = _opzioni.get("versi", "").split(";", false)
			for n: int in maxi(1, versi.size()):
				var dove: Vector3 = (GUARDA.get(String(x["nome"]), Vector3.BACK) as Vector3).normalized()
				var coda: String = ""
				if not versi.is_empty():
					var q: PackedStringArray = versi[n].split(",")
					dove = Vector3(float(q[0]), float(q[1]), float(q[2])).normalized()
					coda = "-%d" % n
				for t: Armi.Torretta in (a.danni as Danni).armamento.torrette:
					if t.nome == String(x["torretta"]):
						t.verso = dove
				for i: int in 3:
					v.disegna(1.0, 1.0)
				var occhio: Vector3 = v.occhio_alle_canne(String(x["torretta"]), dove)
				if not occhio.is_finite():
					occhio = v.global_transform * Sagome._v(x["occhi"])
				camera.look_at_from_position(occhio, occhio + dove * 100.0, Vector3.UP)
				if _opzioni.has("vesti"):
					v.abitacolo(true, v.global_transform.affine_inverse() * occhio)
					v.arma_in_mano(String(x["torretta"]), occhio)
				for i: int in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(cartella.path_join("%s-%s%s.png" % [tipo, x["nome"], coda]))
			v.queue_free()
			await get_tree().process_frame
	get_tree().quit()
