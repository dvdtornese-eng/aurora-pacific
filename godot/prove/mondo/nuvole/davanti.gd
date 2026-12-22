extends Node3D
## Prova con la scheda grafica: un aereo (e una nave) davanti, dentro e dietro una nuvola illuminata. La sagoma, dipinta di
## un magenta che nel cielo non esiste, deve coprire gli stessi punti con e senza nuvole (tolleranza 5%); dentro la nuvola
## deve sparire per gradi; dietro non si deve vedere.
##   SCENA=res://prove/mondo/nuvole/davanti.tscn SCADE=500 strumenti/mondo/scatta.sh --res 480x270 --profilo=high \
##     --modelli=CARTELLA [--foto=CARTELLA]
## Si aggiunge --profilo=mobile per i telefoni; a pezzi, per fare prima: --solo-aerei (senza la nave), --solo-dentro (senza gli aerei
## davanti), --a=600 (una distanza sola). Finisce con «DAVANTI: PASS» o «DAVANTI: FAIL».

const PEZZI: Array[String] = ["cielo", "oceano", "nuvole"]
const ORA := 10.0
const TOLLERANZA := 0.05
## da quanto lontano si guarda la nuvola in cui si entra
const VICINA := 2200.0
## quanto può ancora trasparire un aereo dietro (i cartelli in basso nella massa non sono del tutto opachi)
const DIETRO := 0.15
const MappaNuvole := preload("res://nuvole/meteo.gd")
const DISTANZE: Array[float] = [600.0, 1500.0, 3000.0]
## dove sta la nave, e quanto è aperto l'obiettivo: a 20 gradi e 270 righe un punto è grande come sullo schermo di un iPhone
const NAVE_A := 5000.0
const CAMPO := 20.0
## il verde che resta, dopo la resa, in un punto tutto coperto dalla sagoma magenta
const VERDE_MAGENTA := 42.0

var _opzioni: Dictionary[String, String] = {}
var _profilo: ProfiloGrafico
var _nuvole: Nuvole
var _falliti: int = 0
var _magenta := StandardMaterial3D.new()

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	Mondo.scorre = false
	ScenaVolo.applica_profilo(get_viewport(), _profilo)
	# di norma senza antialias temporale: si misura la composizione, punto per punto, senza il ricordo dei fotogrammi prima.
	# Con --con-taa (e --attesa=36) si misura l'immagine del gioco: stessi risultati entro pochi punti percentuali.
	if not _opzioni.has("con-taa"):
		get_viewport().use_taa = false
		# e senza punti a metà (antialias, scala ridotta): ogni punto è sagoma o non lo è
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().scaling_3d_scale = 1.0
	_magenta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_magenta.albedo_color = Color(1.0, 0.0, 1.0)
	_magenta.disable_fog = true
	for nome: String in PEZZI:
		var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
		add_child(n)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", _profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", _camera)
		if n is Nuvole:
			_nuvole = n as Nuvole
	_camera.fov = CAMPO
	Mondo.tempo = 30.0
	Mondo.imposta(ORA, 0.0)
	await _davanti_dentro_dietro()
	if not _opzioni.has("solo-aerei"):
		await _nave_all_orizzonte()
	print("DAVANTI: %s" % ("FAIL" if _falliti > 0 else "PASS"))
	get_tree().quit(1 if _falliti > 0 else 0)


## la nuvola grande da guardare col sole alle spalle, con la strada libera davanti: [centro, raggio della massa]
func _nuvola_al_sole(occhio_a: float) -> Array:
	var sole: Vector3 = Mondo.direzione_sole()
	var avanti := Vector3(-sole.x, 0.0, -sole.z).normalized()
	var spinta: Vector2 = _nuvole.spostamento()
	for n: Dictionary in _nuvole.meteo.nuvole:
		if float(n["raggio"]) < 1000.0 or float(n["densa"]) < 0.99:
			continue
		var c: Vector2 = (n["centro"] as Vector2) + spinta
		# in basso nella massa: lì la nuvola c'è sia nella marcia sia sul cartello dei telefoni
		var centro := Vector3(c.x, MappaNuvole.BASE + float(n["alta"]) * 0.3, c.y)
		if _nuvole.densita(centro) < 0.5:
			continue
		var occhio: Vector3 = centro - avanti * occhio_a
		var libera: bool = true
		var d: float = 0.0
		# niente nuvole fra l'occhio e la faccia di quella scelta
		while d < occhio_a - float(n["raggio"]) - 200.0:
			if _nuvole.densita(occhio.lerp(centro, d / occhio_a)) > 0.0:
				libera = false
				break
			d += 60.0
		# e nemmeno un'altra nuvola attorno all'occhio o alla strada, neanche con i suoi veli (i telefoni disegnano la nuvola intera, piatta, al suo centro)
		var dritta: Vector3 = (centro - occhio).normalized()
		for m: Dictionary in _nuvole.meteo.nuvole:
			if m["centro"] == n["centro"]:
				continue
			var rel: Vector2 = MappaNuvole.giro((m["centro"] as Vector2) + spinta - Vector2(occhio.x, occhio.z))
			var verso_m := Vector3(rel.x, MappaNuvole.BASE + float(m["alta"]) * 0.5 - occhio.y, rel.y)
			var lungo: float = verso_m.dot(dritta)
			if lungo > -1.1 * float(m["raggio"]) and lungo < occhio_a - float(n["raggio"]) and (verso_m - dritta * lungo).length() < float(m["raggio"]) * 1.1:
				libera = false
				break
		if libera:
			return [centro, float(n["raggio"])]
	return []


func _davanti_dentro_dietro() -> void:
	const LONTANA := 5000.0
	var scelta: Array = _nuvola_al_sole(LONTANA)
	if scelta.is_empty():
		_falliti += 1
		print("NO    nessuna nuvola adatta")
		return
	var centro: Vector3 = scelta[0]
	var raggio: float = scelta[1]
	var sole: Vector3 = Mondo.direzione_sole()
	var occhio: Vector3 = centro - Vector3(-sole.x, 0.0, -sole.z).normalized() * LONTANA
	Mondo.metti_origine(occhio)
	_camera.look_at_from_position(Mondo.in_scena(occhio), Mondo.in_scena(centro), Vector3.UP)
	var aereo: Node3D = _modello("f4u", 1.0)
	if aereo == null:
		return
	for d: float in DISTANZE:
		if _opzioni.has("solo-dentro") or (_opzioni.has("a") and float(_opzioni["a"]) != d):
			continue
		_posa_aereo(aereo, d)
		var libera: float = await _conta(aereo, false, "libero-%d" % int(d))
		var coperta: float = await _conta(aereo, true, "aereo-%d" % int(d))
		_giudica("aereo a %d m davanti alla nuvola" % int(d), libera, coperta)
	if _opzioni.has("a"):
		aereo.queue_free()
		return
	# dentro e dietro: dalla faccia davanti (la trova densita() lungo lo sguardo) fin oltre il centro
	# più vicini alla nuvola: entro tre chilometri anche i cartelli dei telefoni si dividono in due fogli
	occhio = centro + (occhio - centro) * (VICINA / LONTANA)
	Mondo.metti_origine(occhio)
	_camera.look_at_from_position(Mondo.in_scena(occhio), Mondo.in_scena(centro), Vector3.UP)
	var faccia: float = VICINA - raggio * 1.6
	var verso: Vector3 = (centro - occhio).normalized()
	while faccia < VICINA and _nuvole.densita(occhio + verso * faccia) < 0.05:
		faccia += 10.0
	var prima: float = 2.0
	var quote := PackedFloat32Array()
	var posti: Array[float] = [VICINA - raggio, faccia - 20.0, faccia, faccia + 20.0, faccia + 40.0, faccia + 60.0, faccia + 90.0, faccia + 100.0, faccia + 110.0, faccia + 125.0, VICINA - raggio * 0.3, VICINA + raggio * 1.2]
	posti.sort()
	for d: float in posti:
		_posa_aereo(aereo, d)
		var libera: float = await _conta(aereo, false, "")
		var coperta: float = await _conta(aereo, true, "dentro-%d" % int(d))
		var q: float = coperta / maxf(libera, 1.0)
		quote.append(snappedf(q, 0.01))
		if q > prima + 0.1:
			_falliti += 1
			print("NO    dentro la nuvola la sagoma torna a vedersi più di prima (%.2f dopo %.2f)" % [q, prima])
		prima = q
	print("      davanti, dentro e dietro, parte della sagoma ancora visibile: ", quote)
	var mezze: int = 0
	for q: float in quote:
		mezze += 1 if q > 0.1 and q < 0.9 else 0
	if quote[0] < 1.0 - TOLLERANZA or mezze == 0:
		_falliti += 1
		print("NO    entrando nella nuvola la sagoma non sparisce per gradi")
	else:
		print("ok    entrando nella nuvola la sagoma sparisce per gradi")
	if quote[quote.size() - 1] > DIETRO:
		_falliti += 1
		print("NO    dietro la nuvola l'aereo si vede ancora (%.2f)" % quote[quote.size() - 1])
	else:
		print("ok    dietro la nuvola l'aereo non si vede (%.2f)" % quote[quote.size() - 1])
	aereo.queue_free()


## la nave a 5 km vista da bassa quota, con le nuvole lontane dietro gli alberi
func _nave_all_orizzonte() -> void:
	var sole: Vector3 = Mondo.direzione_sole()
	var avanti := Vector3(-sole.x, 0.0, -sole.z).normalized()
	var occhio := Vector3(-14000.0, 9.0, 12000.0)
	Mondo.metti_origine(occhio)
	var posto := Vector3(occhio.x + avanti.x * NAVE_A, 0.0, occhio.z + avanti.z * NAVE_A)
	_camera.fov = 11.0
	_camera.look_at_from_position(Mondo.in_scena(occhio), Mondo.in_scena(posto + Vector3.UP * 30.0), Vector3.UP)
	var nave: Node3D = _modello("fletcher", 114.7)
	if nave == null:
		return
	nave.global_position = Mondo.in_scena(posto)
	nave.rotation_degrees.y = rad_to_deg(atan2(-avanti.x, -avanti.z)) + 90.0
	var libera: float = await _conta(nave, false, "")
	var coperta: float = await _conta(nave, true, "nave")
	_giudica("nave a %d m sull'orizzonte" % int(NAVE_A), libera, coperta)
	nave.queue_free()


func _giudica(cosa: String, libera: float, coperta: float) -> void:
	var scarto: float = absf(coperta - libera) / maxf(libera, 1.0)
	var bene: bool = libera >= 2.0 and scarto <= TOLLERANZA
	_falliti += 0 if bene else 1
	print("%s  %s: %.1f punti senza nuvole, %.1f con (scarto %.1f%%)" % ["ok  " if bene else "NO  ", cosa, libera, coperta, scarto * 100.0])


func _posa_aereo(aereo: Node3D, d: float) -> void:
	var t: Transform3D = _camera.global_transform
	aereo.global_position = t.origin - t.basis.z * d
	# visto da dietro e un poco inclinato
	aereo.global_basis = t.basis * Basis(Vector3.BACK, 0.5) * Basis(Vector3.RIGHT, 0.9)


## quanta sagoma si vede (in punti interi), con o senza nuvole. Il magenta non ha verde: ogni punto conta per quanto il
## verde dello sfondo (fotografato prima, col modello spento) è sparito, misurato in luce lineare perché lo sfondo chiaro
## di una nuvola e quello del cielo pesino allo stesso modo
func _conta(oggetto: Node3D, con_nuvole: bool, foto: String) -> float:
	_nuvole.visible = con_nuvole
	oggetto.visible = false
	var sfondo: PackedByteArray = await _immagine("")
	oggetto.visible = true
	var p: PackedByteArray = await _immagine(foto)
	var quanti: float = 0.0
	var pieno: float = pow(VERDE_MAGENTA / 255.0, 2.2)
	for i: int in range(0, p.size(), 3):
		# solo dove il punto è diventato più magenta di prima
		if (mini(p[i], p[i + 2]) - p[i + 1]) - (mini(sfondo[i], sfondo[i + 2]) - sfondo[i + 1]) <= 12:
			continue
		var prima: float = pow(sfondo[i + 1] / 255.0, 2.2)
		var dopo: float = pow(p[i + 1] / 255.0, 2.2)
		quanti += clampf((prima - dopo) / maxf(prima - pieno, 0.01), 0.0, 1.0)
	return quanti


func _immagine(foto: String) -> PackedByteArray:
	for i: int in int(_opzioni.get("attesa", "36" if _opzioni.has("con-taa") else ("24" if _profilo.nuvole_volumetriche else "4"))):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if foto != "" and _opzioni.has("foto"):
		img.save_png(_opzioni["foto"].path_join("%s-%s.png" % [foto, _profilo.nome]))
	return img.get_data()


## il modello di prova, tutto dipinto di magenta
func _modello(nome: String, misura: float) -> Node3D:
	var via: String = _opzioni.get("modelli", "").path_join(nome + ".glb")
	var letto := GLTFDocument.new()
	var stato := GLTFState.new()
	if not FileAccess.file_exists(via) or letto.append_from_file(via, stato) != OK:
		_falliti += 1
		print("NO    manca il modello %s (--modelli=CARTELLA)" % via)
		return null
	var perno := Node3D.new()
	add_child(perno)
	var n := letto.generate_scene(stato) as Node3D
	perno.add_child(n)
	var lungo: float = 0.0
	for f: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m := f as MeshInstance3D
		m.material_override = _magenta
		lungo = maxf(lungo, maxf(m.get_aabb().size.x, m.get_aabb().size.z))
	if misura > 1.0 and lungo > 0.0:
		n.scale = Vector3.ONE * (misura / lungo)
		n.rotation_degrees.y = -90.0
		n.position.y = 4.0
	return perno
