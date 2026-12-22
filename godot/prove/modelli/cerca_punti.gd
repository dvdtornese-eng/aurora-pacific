extends Node3D
## Trova da solo i punti delle camere attaccate all'aereo (scheda.json → punti: dorso, ala, muso, coda) misurando con CampoVisivo che
## cosa si vede: camera staccata dalla lamiera, cielo libero davanti, un pezzo d'aereo in basso per sapere dove si è.
##   godot --headless --path . res://prove/modelli/cerca_punti.tscn -- --tipi=p40,g3m [--viste=dorso,ala] [--scrivi]
## Senza --scrivi stampa e basta. Con --scrivi cambia scheda.json e la ricetta dello stesso aereo. Poi: prova_visuali e le foto.

const CARTELLA: String = "res://mezzi/aerei/"
const RICETTE: String = "res://strumenti/modelli/ricette/"
const VISTE: Dictionary[String, Regia.Vista] = { "dorso": Regia.Vista.DORSO, "ala": Regia.Vista.ALA, "muso": Regia.Vista.MUSO, "coda": Regia.Vista.CODA }
## dove si cerca, in quote della lunghezza (z dal muso alla coda) e della mezza apertura (x), con le altezze in metri sopra la pelle;
## `pieno`: quanto schermo deve occupare l'aereo, preso dalle inquadrature riuscite di F6F, F4U e SBD
const DOVE: Dictionary[String, Dictionary] = {
	"dorso": { "x": [0.05, 0.08, 0.0, 0.12], "z": [0.6, 0.65, 0.7, 0.55, 0.75, 0.48, 0.42], "su": [0.5, 0.7, 0.9, 1.2, 1.6], "pieno": 0.22 },
	"ala": { "x": [0.55, 0.45, 0.65, 0.35], "z": [0.45, 0.5, 0.4, 0.55], "su": [0.6, 0.8, 1.0, 1.3], "pieno": 0.3 },
	"muso": { "x": [0.0, 0.05], "z": [0.24, 0.2, 0.28, 0.16, 0.12, 0.32], "su": [0.35, 0.5, 0.7, 0.9], "pieno": 0.07 },
	"coda": { "x": [0.0, 0.05, 0.1], "z": [0.98, 0.92, 1.04, 0.86], "su": [0.5, 0.8, 1.2, 1.6, 2.0], "pieno": 0.12 },
}


func _ready() -> void:
	var o: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for id: String in (o["tipi"].split(",") if o.has("tipi") else DirAccess.get_directories_at(CARTELLA)):
		var a: Aereo = Aereo.new()
		a.tipo = StringName(id)
		a.giri = 0.8
		a.comandi.carrello = false
		var v: VistaAereo = VistaAereo.new()
		add_child(v)
		v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
		var campo: CampoVisivo = CampoVisivo.new(v)
		var punti: Dictionary[String, Vector3] = {}
		for nome: String in (o["viste"].split(",") if o.has("viste") else PackedStringArray(VISTE.keys())):
			punti[nome] = _cerca(id, nome, v, campo)
		v.free()
		if o.has("scrivi"):
			_scrivi(CARTELLA + id + "/scheda.json", punti)
			_scrivi(RICETTE + id + ".json", punti)
	get_tree().quit()


func _cerca(id: String, nome: String, v: VistaAereo, campo: CampoVisivo) -> Vector3:
	var dove: Dictionary = DOVE[nome]
	var m: Vector3 = v.misure()
	var c: Vector3 = v.centro()
	var meglio: Vector3 = Vector3.ZERO
	var costo: float = INF
	for ix: int in (dove["x"] as Array).size():
		for iz: int in (dove["z"] as Array).size():
			var x: float = c.x + float(dove["x"][ix]) * m.x * 0.5
			var z: float = c.z + (float(dove["z"][iz]) - 0.5) * m.z
			var pelle: float = _tetto(campo, x, z, c, m)
			if pelle == -INF:
				continue
			for su: float in dove["su"]:
				var p: Vector3 = Vector3(snappedf(x, 0.01), snappedf(pelle + su, 0.01), snappedf(z, 0.01))
				var quanto: float = _costo(campo, p, nome, float(dove["pieno"])) + 0.012 * (ix + iz) + 0.03 * su
				if quanto < costo:
					costo = quanto
					meglio = p
	print("%s %s %s -> %s costo %.2f (prima %.2f)" % [id, nome, v.punto(StringName(nome)), meglio, costo, _costo(campo, v.punto(StringName(nome)), nome, float(dove["pieno"]))])
	return meglio


## la pelle più alta nei dintorni: la camera non deve finire accanto alla deriva o alla torretta
func _tetto(campo: CampoVisivo, x: float, z: float, c: Vector3, m: Vector3) -> float:
	var alto: float = -INF
	var cima: float = c.y + m.y * 0.5 + 0.5
	for dx: float in [-0.25, 0.0, 0.25]:
		for dz: float in [-0.5, -0.25, 0.0, 0.25]:
			var d: float = campo.distanza(Vector3(x + dx, cima, z + dz), Vector3.DOWN, m.y + 1.0)
			if d != INF:
				alto = maxf(alto, cima - d)
	return alto


func _costo(campo: CampoVisivo, p: Vector3, nome: String, pieno: float) -> float:
	var aria: float = campo.libero(p)
	if aria < 0.2:
		return 9.0
	var q: Dictionary[StringName, float] = campo.schermo(p, VISTE[nome])
	return maxf(0.0, 0.5 - aria) + 3.0 * q[&"addosso"] + 4.0 * q[&"sopra"] + 2.0 * maxf(0.0, q[&"mezzo"] - 0.25) + absf(q[&"pieno"] - pieno)


## cambia solo quelle righe, il resto del file resta com'è scritto
func _scrivi(file: String, punti: Dictionary[String, Vector3]) -> void:
	if not FileAccess.file_exists(file):
		return
	var testo: String = FileAccess.get_file_as_string(file)
	var qui: RegExMatch = RegEx.create_from_string("\"punti\"\\s*:\\s*\\{").search(testo)
	if qui == null:
		push_error("%s: non c'è «punti»" % file)
		return
	for nome: String in punti:
		var p: Vector3 = punti[nome]
		var riga: String = "\"%s\": [[%s, %s, %s]]" % [nome, snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
		var c_era: RegExMatch = RegEx.create_from_string("\"%s\"\\s*:\\s*\\[\\s*\\[[^\\]]*\\]\\s*\\]" % nome).search(testo, qui.get_end())
		if c_era != null:
			testo = testo.substr(0, c_era.get_start()) + riga + testo.substr(c_era.get_end())
		else:
			testo = testo.insert(qui.get_end(), "\n  " + riga + ",")
	var f: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	f.store_string(testo)
	f.close()
	if JSON.parse_string(testo) == null:
		push_error("%s: non è più un JSON valido" % file)
