class_name Isole
extends Node3D
## Le isole del teatro di guerra. Legge `dati/mappe/<id>.json` e `.bin` (le stesse quote della simulazione) e il dettaglio
## cotto in `isole/dati/<id>/` (isole a 2 m, fondale per il mare, piante); monta terreno e vegetazione in coordinate vere,
## sotto un nodo che segue l'origine della scena; pubblica la `fondale_mappa` per il mare. `quota(x, z)` in coordinate vere.

const MAPPE := "res://dati/mappe/"
const DATI := "res://isole/dati/"
## quote fra cui stanno i valori R della mappa del fondale (le stesse del cuocitore, cuoci/rumore.py)
const FONDALE_QUOTE := Vector2(-48.0, 8.0)
## sul telefono le quote del disegno sono a metà misura (la maglia più fitta ha celle di 5 m), e a metà anche le maschere
## delle isole già grossolane, da questo passo in su (Wake a 3 m, gli isolotti di Roi a 4 m): quasi metà della memoria delle isole
const MASCHERE_GROSSE := 3.0
## quante piste e piazzali tiene lo shader delle isole alte (PISTE in oahu.gdshader)
const PISTE_ALTE := 10

## il json della mappa: piste, punti notevoli, strade…
var mappa: Dictionary = {}
## come il mare deve leggere la `fondale_mappa`: x0, z0, largo, lungo e quota di R = 0 e R = 1
var fondale_rettangolo: Vector4
var fondale_quote: Vector2 = FONDALE_QUOTE

var _suolo: Node3D                        ## tutto ciò che sta in coordinate vere
var _globale: GrigliaQuote                ## la mappa del contratto (tutto l'atollo, 8 m)
var _isole: Array[GrigliaQuote] = []      ## il dettaglio delle isole (2 m)
var _materiali: Array[ShaderMaterial] = []
var _pelli: Array[Array] = []             ## [materiale, griglia, file delle maschere ("" = la corona)]
var _ridotte: bool = false                ## le texture del terreno in uso sono quelle del telefono
var _terreno: TerrenoIsole
var _piante: PianteIsole
var _alto: TerrenoAlto                    ## solo per le mappe di tipo «alta» (isole grandi e montuose, come Oahu)
var _vegetazione: VegetazioneAlta         ## idem: canna e alberi attorno alla camera
var _case: CaseAlte                       ## idem: le case vere, nelle mappe che ne hanno (Giappone)
var _camera: Camera3D
var _profilo: ProfiloGrafico
## le isole attorno al teatro: un altro `Isole`, figlio di questo, che non tocca il fondale del mare di questo
var _attorno: Isole = null
var secondaria: bool = false
## il fondale delle isole attorno: il mare lo legge fuori dal rettangolo della mappa principale (onde.gdshaderinc)
var fondale_largo: Texture2D = null
var fondale_largo_rettangolo: Vector4 = Vector4.ZERO
## dove stanno i quattro riquadri del fondale fitto, presso le isole dove si vola basso: in fondo a `fondale_largo`
var fondale_vicino_rettangoli: PackedVector4Array = []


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
	_globale = GrigliaQuote.di_mappa(mappa)
	if _globale == null:
		push_error("Isole: mancano le quote di " + id)
		return
	var cartella: String = DATI + id + "/"
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(cartella + "isole.json"))
	var alta: bool = mappa.get("tipo", "") == "alta"
	if secondaria:
		_fondale_suo(cartella, info["fondale"]["lati"], info.get("fondale_vicino", {}))
	else:
		_pubblica_fondale(cartella, info["fondale"]["lati"])
	if _suolo != null:
		_suolo.queue_free()
	_suolo = Node3D.new()
	add_child(_suolo)
	_suolo.position = -Mondo.origine
	_isole.clear()
	_materiali.clear()
	_pelli.clear()
	_terreno = null
	_piante = null
	_alto = null
	_vegetazione = null
	_case = null
	if alta:
		_monta_alta(cartella, info)
		if _profilo != null:
			imposta_profilo(_profilo)
		return
	_terreno = TerrenoIsole.new()
	_suolo.add_child(_terreno)
	var shader: Shader = load("res://isole/terreno.gdshader")
	var tagli: Array[Vector4] = []
	for nome: String in info["isole"]:
		var a: Dictionary = info["isole"][nome]
		var g := GrigliaQuote.new(a["x0"], a["z0"], a["passo"], int(a["lati"][0]), int(a["lati"][1]), mappa["quota_min"],
				mappa["quota_max"], GrigliaQuote.apri_gz(cartella + nome + "_quote.bin"))
		_isole.append(g)
		var m: ShaderMaterial = _materiale(shader, g)
		_pelli.append([m, g, cartella + nome + "_maschere.bin"])
		tagli.append(g.rettangolo())
		_materiali.append(m)
		_terreno.aggiungi_isola(g, m)
	# la corona che affiora, fuori dalle isole: stesso shader, senza maschere e con le isole ritagliate via
	var corona: ShaderMaterial = _materiale(shader, _globale)
	_pelli.append([corona, _globale, ""])
	corona.set_shader_parameter(&"corona", true)
	for i: int in tagli.size():
		corona.set_shader_parameter("taglio%d" % i, tagli[i])
	_materiali.append(corona)
	_terreno.aggiungi_corona(_globale, corona, info["affiora"])
	_piante = PianteIsole.new()
	_suolo.add_child(_piante)
	_piante.leggi(cartella + "piante.bin", info["piante"]["cella"])
	_vesti(_ridotte)
	if _profilo != null:
		imposta_profilo(_profilo)


## posa le isole di `dati/mappe/<id>` attorno a questo teatro (dopo `imposta_mappa`); con "" le toglie
func imposta_contorno(id: String) -> void:
	if _attorno != null:
		_attorno.queue_free()
		_attorno = null
	fondale_largo = null
	fondale_largo_rettangolo = Vector4.ZERO
	fondale_vicino_rettangoli = []
	if id == "" or not FileAccess.file_exists(MAPPE + id + ".json"):
		return
	var a := Isole.new()
	a.name = "Attorno"
	a.secondaria = true
	a.imposta_mappa(id)
	if a.mappa.is_empty() or a._globale == null:
		a.free()
		return
	_attorno = a
	fondale_largo = a.fondale_largo
	fondale_largo_rettangolo = a.fondale_largo_rettangolo
	fondale_vicino_rettangoli = a.fondale_vicino_rettangoli
	add_child(a)
	if _profilo != null:
		a.imposta_profilo(_profilo)
	if _camera != null:
		a.imposta_camera(_camera)
	for f: Array in a.mappa.get("fumi", []):
		a._suolo.add_child(FumoVulcano.di(Vector3(f[0], f[1], f[2])))
	if a.mappa.has("scogli"):
		a._suolo.add_child(ScogliIsole.di(a.mappa["scogli"]))


## un'isola alta e grande: quote e normali di tutta la mappa, colori larghi e, dove si vola basso, fitti
func _monta_alta(cartella: String, info: Dictionary) -> void:
	var shader: Shader = load("res://isole/oahu.gdshader")
	var quote: ImageTexture = _globale.texture()
	var largo: ShaderMaterial = _materiale_alto(shader, quote, cartella, "largo", _globale.rettangolo(), info["orizzonte"])
	_materiali.append(largo)
	_alto = TerrenoAlto.new()
	_alto.prepara(_globale.x0, _globale.z0, _globale.nx * _globale.passo, int(info["albero"]["livelli"]),
			GrigliaQuote.apri_gz(cartella + "albero.bin"), largo)
	_alto.unita = info["albero"].get("unita", 0.1)
	for nome: String in info["aree"]:
		var a: Dictionary = info["aree"][nome]
		var r := Rect2(a["x0"], a["z0"], float(a["lati"][0]) * float(a["passo"]), float(a["lati"][1]) * float(a["passo"]))
		var m: ShaderMaterial = _materiale_alto(shader, quote, cartella, nome, Vector4(r.position.x, r.position.y, r.size.x, r.size.y),
				info["orizzonte"])
		_materiali.append(m)
		_alto.aggiungi_area(r, m)
		if a.get("quote", false):
			var fine := GrigliaQuote.new(a["x0"], a["z0"], a["passo"], int(a["lati"][0]), int(a["lati"][1]), _globale.quota_min,
					_globale.quota_max, GrigliaQuote.apri_gz(cartella + "quote_" + nome + ".bin"))
			m.set_shader_parameter(&"quote_fine", fine.texture())
			m.set_shader_parameter(&"area_fine", fine.rettangolo())
			_alto.aggiungi_riva_fine(r)
	# il colore della terra smossa cambia da isola a isola (senza, resta il rosso di Oahu)
	if info.has("terra"):
		var t: Array = info["terra"]
		for m: ShaderMaterial in _materiali:
			m.set_shader_parameter(&"terra_strade", Vector3(t[0], t[1], t[2]))
			m.set_shader_parameter(&"tinta_monti", Vector3.ONE)
	_suolo.add_child(_alto)
	_vegetazione = VegetazioneAlta.new()
	_vegetazione.prepara(quota)
	if info.has("foresta"):
		_vegetazione.almeno_lontano = float(info.get("alberi_almeno", 0.0))
		_vegetazione.tono_foresta = Color(info["foresta"][0], info["foresta"][1], info["foresta"][2])
	if OmbreTerra.servono():
		_vegetazione.fai_ombre(largo)
	for nome: String in info["aree"]:
		var a: Dictionary = info["aree"][nome]
		if not a.get("piante", true):           # le aree larghe portano solo i colori
			continue
		var r := Rect2(a["x0"], a["z0"], float(a["lati"][0]) * float(a["passo"]), float(a["lati"][1]) * float(a["passo"]))
		_vegetazione.aggiungi_area(r, a["passo"], GrigliaQuote.apri_gz(cartella + "piante_" + nome + ".bin"))
	if info.has("piante_largo"):
		var tutta: Vector4 = _globale.rettangolo()
		_vegetazione.aggiungi_mappa(Rect2(tutta.x, tutta.y, tutta.z, tutta.w), tutta.z / float(info["piante_largo"]),
				GrigliaQuote.apri_gz(cartella + "piante_largo.bin"))
	_suolo.add_child(_vegetazione)
	_vegetazione.evita_le_strade(mappa.get("strade", {}) as Dictionary)
	if info.has("case"):
		var modelli: PackedScene = load(info["case"]["modelli"]) as PackedScene if ResourceLoader.exists(info["case"]["modelli"]) else null
		if modelli != null:
			_case = CaseAlte.new()
			_case.prepara(quota, modelli, GrigliaQuote.apri_gz(cartella + String(info["case"]["file"])),
					CaseAlte.Piccole[String(info["case"].get("piccole", "VICINO"))])
			if ResourceLoader.exists(info["case"].get("centro", "")):
				_case.aggiungi_modelli(load(info["case"]["centro"]) as PackedScene)
			if OmbreTerra.servono():
				_case.fai_ombre(largo)
			_suolo.add_child(_case)
			_vegetazione.evita_le_case(_case)
		else:
			push_warning("Isole: mancano le case di " + String(mappa["id"]))


func _materiale_alto(shader: Shader, quote: ImageTexture, cartella: String, nome: String, area: Vector4, sole: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"quote", quote)
	m.set_shader_parameter(&"area_quote", _globale.rettangolo())
	m.set_shader_parameter(&"area", area)
	m.set_shader_parameter(&"scala_quote", Vector2(_globale.quota_min, _globale.quota_max - _globale.quota_min))
	m.set_shader_parameter(&"normali", load(cartella + "normali_largo.webp"))
	m.set_shader_parameter(&"albedo", load(cartella + "albedo_%s.webp" % nome))
	m.set_shader_parameter(&"maschere", load(cartella + "maschera_%s.webp" % nome))
	m.set_shader_parameter(&"dettagli", load("res://isole/texture/oahu_dettagli.png"))
	m.set_shader_parameter(&"t_rumore", load("res://isole/texture/rumore.png"))
	var a: float = deg_to_rad(sole["azimut"])
	m.set_shader_parameter(&"orizzonte", Vector3(sin(a), -cos(a), sole["massimo"]))
	# piste e piazzali: rettangoli netti, disegnati dallo shader
	var piste := PackedVector4Array()
	var misure := PackedVector3Array()
	var attorno := Rect2()
	var da: int = PISTE_ALTE
	var fino: int = 0
	for p: Dictionary in mappa["piste"]:
		var c := Vector2(p["centro"][0], p["centro"][1])
		piste.append(Vector4(c.x, c.y, p["direzione"][0], p["direzione"][1]))
		var tipo: int = ["erba", "cemento", "asfalto", "corallo"].find(p.get("tipo", "erba"))
		misure.append(Vector3(float(p["lunghezza"]) / 2.0, float(p["larghezza"]) / 2.0, tipo + clampf(p.get("usura", 0.0), 0.0, 0.95)))
		var giro := Rect2(c, Vector2.ZERO).grow(float(p["lunghezza"]) / 2.0 + float(p["larghezza"]) / 2.0 + 20.0)
		# solo le piste che cadono in quest'area: nelle altre piastrelle il conto si salta
		if Rect2(area.x, area.y, area.z, area.w).intersects(giro):
			attorno = giro if attorno.size == Vector2.ZERO else attorno.merge(giro)
			da = mini(da, piste.size() - 1)
			fino = piste.size()
	# e il giro sulle piste si ferma a quelle: nell'elenco le piste di un campo stanno vicine
	m.set_shader_parameter(&"piste_da", mini(da, fino))
	m.set_shader_parameter(&"piste_a", fino)
	# i posti vuoti vanno lontano: con direzione e misure a zero lo shader vedrebbe una pista dappertutto
	while piste.size() < PISTE_ALTE:
		piste.append(Vector4(1e7, 1e7, 1.0, 0.0))
		misure.append(Vector3.ZERO)
	m.set_shader_parameter(&"piste", piste)
	m.set_shader_parameter(&"piste_misure", misure)
	m.set_shader_parameter(&"attorno_piste", Vector4(attorno.position.x, attorno.position.y, attorno.end.x, attorno.end.y)
			if attorno.size != Vector2.ZERO else Vector4(1e9, 1e9, 1e9, 1e9))
	return m


## dove non crescono alberi: un cerchio (x, z, raggio) attorno a ogni cosa che la missione posa a terra
func lascia_liberi(cerchi: Array[Vector3]) -> void:
	if _vegetazione != null:
		_vegetazione.lascia_liberi(cerchi)
	if _attorno != null:
		_attorno.lascia_liberi(cerchi)


## al prossimo fotogramma piante e case attorno alla camera si costruiscono tutte insieme: per le foto e dove si può aspettare
func tutto_subito() -> void:
	for n: Node in [_vegetazione, _case]:
		if n != null:
			n.set(&"_primo_giro", true)
	if _attorno != null:
		_attorno.tutto_subito()


func imposta_camera(c: Camera3D) -> void:
	_camera = c
	if _attorno != null:
		_attorno.imposta_camera(c)


func imposta_profilo(p: ProfiloGrafico) -> void:
	_profilo = p
	if _attorno != null:
		_attorno.imposta_profilo(p)
	if _alto != null:
		_alto.imposta_profilo(p)
		_vegetazione.imposta_profilo(p)
		if _case != null:
			_case.imposta_profilo(p)
		return
	if _terreno == null:
		return
	_terreno.imposta_profilo(p)
	_piante.imposta_profilo(p)
	if p.leggero() != _ridotte:
		_vesti(p.leggero())
	for m: ShaderMaterial in _materiali:
		m.set_shader_parameter(&"rilievo_fine", not p.leggero())
		m.set_shader_parameter(&"chiome_da", p.piante_raggio * PianteIsole.FINE_CESPUGLI)


## quota del suolo (e del fondale) in metri, com'è disegnato; il mare è a 0
func quota(x: float, z: float) -> float:
	var q: float = _globale.quota(x, z) if _globale != null else FONDALE_QUOTE.x
	for g: GrigliaQuote in _isole:
		if g.contiene(x, z):
			q = g.quota(x, z)
			break
	return maxf(q, _attorno.quota(x, z)) if _attorno != null else q


func _process(_delta: float) -> void:
	var c: Camera3D = _camera if _camera != null else get_viewport().get_camera_3d()
	if c == null:
		return
	var vero: Vector3 = Mondo.in_simulazione(c.global_position)
	if _terreno != null:
		_terreno.aggiorna(vero)
	elif _alto != null:
		_alto.aggiorna(vero)
		_vegetazione.aggiorna(vero)
		if _case != null:
			_case.aggiorna(vero)


func _segui_origine(_salto: Vector3) -> void:
	if _suolo != null:
		_suolo.position = -Mondo.origine


## R quota fra le due `fondale_quote`, G distanza dalla riva / 256 + 0,5 (> 0,5 = in mare), B corallo
func _pubblica_fondale(cartella: String, lati: Array) -> void:
	var img: Image = Image.create_from_data(int(lati[0]), int(lati[1]), false, Image.FORMAT_RGBA8,
			GrigliaQuote.apri_gz(cartella + "fondale.bin"))
	var r: Array = mappa["rettangolo"]
	fondale_rettangolo = Vector4(r[0], r[1], r[2], r[3])
	Mondo.mappa(&"fondale_mappa", ImageTexture.create_from_image(img))
	RenderingServer.global_shader_parameter_set(&"fondale_rettangolo", fondale_rettangolo)
	RenderingServer.global_shader_parameter_set(&"fondale_quote", fondale_quote)


## come `_pubblica_fondale`, ma resta in mano a queste isole: il globale è della mappa principale
## Il fondale fitto, se c'è, va sotto a quello largo nella stessa immagine: al mare le immagini sono contate (onde.gdshaderinc)
func _fondale_suo(cartella: String, lati: Array, fitto: Dictionary) -> void:
	var img: Image = Image.create_from_data(int(lati[0]), int(lati[1]), false, Image.FORMAT_RGBA8,
			GrigliaQuote.apri_gz(cartella + "fondale.bin"))
	var r: Array = mappa["rettangolo"]
	fondale_largo_rettangolo = Vector4(r[0], r[1], r[2], r[3])
	var vicino := Image.new()
	if not fitto.is_empty() and vicino.load_webp_from_buffer(FileAccess.get_file_as_bytes(cartella + "fondale_vicino.bin")) == OK:
		vicino.convert(Image.FORMAT_RGBA8)
		var largo: Image = img
		img = Image.create_empty(largo.get_width(), largo.get_height() + vicino.get_height(), false, Image.FORMAT_RGBA8)
		img.blit_rect(largo, Rect2i(Vector2i.ZERO, largo.get_size()), Vector2i.ZERO)
		img.blit_rect(vicino, Rect2i(Vector2i.ZERO, vicino.get_size()), Vector2i(0, largo.get_height()))
		for q: Array in fitto["rettangoli"]:
			fondale_vicino_rettangoli.append(Vector4(q[0], q[1], q[2], q[3]))
	elif not fitto.is_empty():
		push_error("Isole: fondale fitto illeggibile in " + cartella)
	fondale_largo = ImageTexture.create_from_image(img)


## R distanza dalla costa, G macchia, B strade e spiazzi, A erba secca (vedi cuoci_midway.py)
func _immagine_maschere(via: String, g: GrigliaQuote, dimezzata: bool) -> ImageTexture:
	var i: Image = Image.create_from_data(g.nx, g.nz, false, Image.FORMAT_RGBA8, GrigliaQuote.apri_gz(via))
	if dimezzata:
		i.resize(g.nx / 2, g.nz / 2, Image.INTERPOLATE_BILINEAR)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


## le quote e le maschere di ogni isola, a misura piena o ridotta per il telefono
func _vesti(ridotte: bool) -> void:
	_ridotte = ridotte
	for pelle: Array in _pelli:
		var m: ShaderMaterial = pelle[0]
		var g: GrigliaQuote = pelle[1]
		var via: String = pelle[2]
		m.set_shader_parameter(&"quote", g.texture(ridotte))
		m.set_shader_parameter(&"passo_quote", g.passo * (2.0 if ridotte else 1.0))
		if via != "":
			m.set_shader_parameter(&"maschere", _immagine_maschere(via, g, ridotte and g.passo >= MASCHERE_GROSSE))


func _materiale(shader: Shader, g: GrigliaQuote) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"area", g.rettangolo())
	m.set_shader_parameter(&"scala_quote", Vector2(g.quota_min, g.quota_max - g.quota_min))
	for t: String in ["sabbia", "detriti", "erba", "macchia"]:
		m.set_shader_parameter("t_" + t, load("res://isole/texture/%s.png" % t))
	m.set_shader_parameter(&"n_sabbia", load("res://isole/texture/sabbia_n.png"))
	m.set_shader_parameter(&"t_rumore", load("res://isole/texture/rumore.png"))
	_asfalto_e_cemento(m)
	return m


## le piste e il cemento dell'idroscalo sono rettangoli netti, disegnati dallo shader: asfalto, o corallo rullato se
## la mappa non ha piste d'asfalto
func _asfalto_e_cemento(m: ShaderMaterial) -> void:
	var corallo: bool = mappa["piste"].all(func(p: Dictionary) -> bool: return p.get("tipo", "asfalto") == "corallo")
	m.set_shader_parameter(&"piste_di_corallo", corallo)
	_rettangoli_piste(m, "asfalto", &"piste", &"piste_misure")
	_rettangoli_piste(m, "corallo", &"righe", &"righe_misure")
	var z: Dictionary = mappa["piazzale"]
	m.set_shader_parameter(&"piazzale", Vector4(z["centro"][0], z["centro"][1], z["direzione"][0], z["direzione"][1]))
	m.set_shader_parameter(&"piazzale_misure", Vector2(z["lunghezza"], z["larghezza"]) / 2.0)
	var a: Array = mappa["punti"]["piazzale"]
	var b: Array = mappa["punti"]["scivolo_acqua"]
	m.set_shader_parameter(&"scivolo", Vector4(a[0], a[2], b[0], b[2]))


## le prime tre piste di un tipo, come le vuole lo shader
func _rettangoli_piste(m: ShaderMaterial, tipo: String, dove: StringName, misure_in: StringName) -> void:
	var piste := PackedVector4Array()
	var misure := PackedVector2Array()
	for p: Dictionary in mappa["piste"]:
		if String(p.get("tipo", "asfalto")) != tipo:
			continue
		piste.append(Vector4(p["centro"][0], p["centro"][1], p["direzione"][0], p["direzione"][1]))
		misure.append(Vector2(p["lunghezza"], p["larghezza"]) / 2.0)
	# i posti vuoti vanno lontano: con direzione e misure a zero lo shader vedrebbe una pista dappertutto
	while piste.size() < 3:
		piste.append(Vector4(1e7, 1e7, 1.0, 0.0))
		misure.append(Vector2.ZERO)
	piste.resize(3)
	misure.resize(3)
	m.set_shader_parameter(dove, piste)
	m.set_shader_parameter(misure_in, misure)
