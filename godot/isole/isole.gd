class_name Isole
extends Node3D
## Le isole del teatro di guerra. Legge `dati/mappe/<id>.json` e `.bin` (le stesse quote della simulazione) e il dettaglio
## cotto in `isole/dati/<id>/` (isole a 2 m, fondale per il mare, piante); monta terreno e vegetazione in coordinate vere,
## sotto un nodo che segue l'origine della scena; pubblica la `fondale_mappa` per il mare. `quota(x, z)` in coordinate vere.

const MAPPE := "res://dati/mappe/"
const DATI := "res://isole/dati/"
## quote fra cui stanno i valori R della mappa del fondale (le stesse del cuocitore)
const FONDALE_QUOTE := Vector2(-60.0, 20.0)

## il json della mappa: piste, punti notevoli, strade…
var mappa: Dictionary = {}
## come il mare deve leggere la `fondale_mappa`: x0, z0, largo, lungo e quota di R = 0 e R = 1
var fondale_rettangolo: Vector4
var fondale_quote: Vector2 = FONDALE_QUOTE

var _suolo: Node3D                        ## tutto ciò che sta in coordinate vere
var _globale: GrigliaQuote                ## la mappa del contratto (tutto l'atollo, 8 m)
var _isole: Array[GrigliaQuote] = []      ## il dettaglio delle isole (2 m)
var _materiali: Array[ShaderMaterial] = []
var _terreno: TerrenoIsole
var _piante: PianteIsole
var _camera: Camera3D
var _profilo: ProfiloGrafico


func _ready() -> void:
	Mondo.origine_spostata.connect(_segui_origine)
	if mappa.is_empty():
		imposta_mappa("midway")


## cambia teatro: legge i dati, pubblica il fondale e rifà terreno e piante
func imposta_mappa(id: String) -> void:
	var via: String = MAPPE + id + ".json"
	if not FileAccess.file_exists(via):
		push_error("Isole: manca " + via)
		return
	mappa = JSON.parse_string(FileAccess.get_file_as_string(via))
	var r: Array = mappa["rettangolo"]
	var lati: Array = mappa["lati"]
	_globale = GrigliaQuote.new(r[0], r[1], mappa["passo"], int(lati[0]), int(lati[1]), mappa["quota_min"], mappa["quota_max"],
			FileAccess.get_file_as_bytes(MAPPE + String(mappa["file"])))
	var cartella: String = DATI + id + "/"
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(cartella + "isole.json"))
	_pubblica_fondale(cartella, info["fondale"]["lati"])
	if _suolo != null:
		_suolo.queue_free()
	_suolo = Node3D.new()
	add_child(_suolo)
	_suolo.position = -Mondo.origine
	_isole.clear()
	_materiali.clear()
	_terreno = TerrenoIsole.new()
	_suolo.add_child(_terreno)
	var shader: Shader = load("res://isole/terreno.gdshader")
	var tagli: Array[Vector4] = []
	for nome: String in info["isole"]:
		var a: Dictionary = info["isole"][nome]
		var g := GrigliaQuote.new(a["x0"], a["z0"], a["passo"], int(a["lati"][0]), int(a["lati"][1]), mappa["quota_min"],
				mappa["quota_max"], GrigliaQuote.apri_gz(cartella + nome + "_quote.bin"))
		_isole.append(g)
		var m: ShaderMaterial = _materiale(shader, g, _immagine_maschere(cartella + nome + "_maschere.bin", g))
		tagli.append(g.rettangolo())
		_materiali.append(m)
		_terreno.aggiungi_isola(g, m)
	# la corona che affiora, fuori dalle isole: stesso shader, senza maschere e con le isole ritagliate via
	var corona: ShaderMaterial = _materiale(shader, _globale, null)
	corona.set_shader_parameter(&"corona", true)
	for i: int in tagli.size():
		corona.set_shader_parameter("taglio%d" % i, tagli[i])
	_materiali.append(corona)
	_terreno.aggiungi_corona(_globale, corona, info["affiora"])
	_piante = PianteIsole.new()
	_suolo.add_child(_piante)
	_piante.leggi(cartella + "piante.bin", info["piante"]["cella"])
	if _profilo != null:
		imposta_profilo(_profilo)


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func imposta_profilo(p: ProfiloGrafico) -> void:
	_profilo = p
	if _terreno == null:
		return
	_terreno.imposta_profilo(p)
	_piante.imposta_profilo(p)
	for m: ShaderMaterial in _materiali:
		m.set_shader_parameter(&"rilievo_fine", p.renderer != &"mobile")
		m.set_shader_parameter(&"chiome_da", p.piante_raggio * PianteIsole.FINE_CESPUGLI)


## quota del suolo (e del fondale) in metri, com'è disegnato; il mare è a 0
func quota(x: float, z: float) -> float:
	for g: GrigliaQuote in _isole:
		if g.contiene(x, z):
			return g.quota(x, z)
	return _globale.quota(x, z) if _globale != null else FONDALE_QUOTE.x


func _process(_delta: float) -> void:
	var c: Camera3D = _camera if _camera != null else get_viewport().get_camera_3d()
	if c != null and _terreno != null:
		var vero: Vector3 = Mondo.in_simulazione(c.global_position)
		_terreno.aggiorna(vero)


func _segui_origine(_salto: Vector3) -> void:
	if _suolo != null:
		_suolo.position = -Mondo.origine


## R quota fra le due `fondale_quote`, G distanza dalla costa / 1024 + 0,5 (> 0,5 = in mare), B corallo
func _pubblica_fondale(cartella: String, lati: Array) -> void:
	var img: Image = Image.create_from_data(int(lati[0]), int(lati[1]), false, Image.FORMAT_RGBAH,
			GrigliaQuote.apri_gz(cartella + "fondale.bin"))
	var r: Array = mappa["rettangolo"]
	fondale_rettangolo = Vector4(r[0], r[1], r[2], r[3])
	Mondo.mappa(&"fondale_mappa", ImageTexture.create_from_image(img))
	RenderingServer.global_shader_parameter_set(&"fondale_rettangolo", fondale_rettangolo)
	RenderingServer.global_shader_parameter_set(&"fondale_quote", fondale_quote)


## R distanza dalla costa, G macchia, B strade e spiazzi, A erba secca (vedi cuoci_midway.py)
func _immagine_maschere(via: String, g: GrigliaQuote) -> ImageTexture:
	var i: Image = Image.create_from_data(g.nx, g.nz, false, Image.FORMAT_RGBA8, GrigliaQuote.apri_gz(via))
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _materiale(shader: Shader, g: GrigliaQuote, maschere: ImageTexture) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"quote", g.texture())
	m.set_shader_parameter(&"area", g.rettangolo())
	m.set_shader_parameter(&"scala_quote", Vector2(g.quota_min, g.quota_max - g.quota_min))
	m.set_shader_parameter(&"passo_quote", g.passo)
	if maschere != null:
		m.set_shader_parameter(&"maschere", maschere)
	for t: String in ["sabbia", "detriti", "erba", "macchia"]:
		m.set_shader_parameter("t_" + t, load("res://isole/texture/%s.png" % t))
	m.set_shader_parameter(&"n_sabbia", load("res://isole/texture/sabbia_n.png"))
	m.set_shader_parameter(&"t_rumore", load("res://isole/texture/rumore.png"))
	_asfalto_e_cemento(m)
	return m


## le piste d'asfalto e il cemento dell'idroscalo sono rettangoli netti, disegnati dallo shader
func _asfalto_e_cemento(m: ShaderMaterial) -> void:
	var piste := PackedVector4Array()
	var misure := PackedVector2Array()
	for p: Dictionary in mappa["piste"]:
		piste.append(Vector4(p["centro"][0], p["centro"][1], p["direzione"][0], p["direzione"][1]))
		misure.append(Vector2(p["lunghezza"], p["larghezza"]) / 2.0)
	piste.resize(3)
	misure.resize(3)
	m.set_shader_parameter(&"piste", piste)
	m.set_shader_parameter(&"piste_misure", misure)
	var z: Dictionary = mappa["piazzale"]
	m.set_shader_parameter(&"piazzale", Vector4(z["centro"][0], z["centro"][1], z["direzione"][0], z["direzione"][1]))
	m.set_shader_parameter(&"piazzale_misure", Vector2(z["lunghezza"], z["larghezza"]) / 2.0)
	var a: Array = mappa["punti"]["piazzale"]
	var b: Array = mappa["punti"]["scivolo_acqua"]
	m.set_shader_parameter(&"scivolo", Vector4(a[0], a[2], b[0], b[2]))
