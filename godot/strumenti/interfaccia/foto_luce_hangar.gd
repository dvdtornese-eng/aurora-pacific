extends Node
## Gli aerei chiari nell'hangar non devono bruciare a bianco: ogni aereo si guarda dall'alto da quattro lati, e si conta quanta
## parte di lui è quasi bianca. Esce con 1 sopra il tetto. Serve uno schermo vero o xvfb, col disegno del browser:
##   xvfb-run -a godot --rendering-method gl_compatibility --path godot res://strumenti/interfaccia/foto_luce_hangar.tscn
##       -- [--uscita=/tmp/luce-hangar] [--aerei=p51,a6m,b29,f6f] [--profilo=web] [--misura=480x270]

const TETTO: float = 0.08      ## parte dell'aereo che può essere quasi bianca (restano i riflessi sottili; prima della correzione 15-40%)
const BIANCO: float = 0.86     ## sopra questo, in tutti e tre i colori, il disegno della pelle quasi non si vede

var _viola: StandardMaterial3D = StandardMaterial3D.new()
var _o: Dictionary = {"uscita": "/tmp/luce-hangar", "aerei": "p51,a6m,b29,f6f", "profilo": "web", "misura": "480x270"}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	_viola.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_viola.albedo_color = Color(1.0, 0.0, 1.0)
	Impostazioni.salva_su_disco = false
	MosseUI.attive = false
	Impostazioni.scrivi("grafica/profilo", _o["profilo"])
	Impostazioni.scrivi("accesso/scossa_camera", 0.0)
	DirAccess.make_dir_recursive_absolute(_o["uscita"])
	get_window().size = Vector2i(int(String(_o["misura"]).get_slice("x", 0)), int(String(_o["misura"]).get_slice("x", 1)))
	await _attendi(3)
	var menu: MenuPrincipale = (load("res://interfaccia/menu.tscn") as PackedScene).instantiate() as MenuPrincipale
	add_child(menu)
	await _attendi(2)
	menu.apri_hangar()
	menu.hangar.vai_vicino(true, true)
	(menu.vista as CanvasItem).modulate.a = 0.0      # solo la scena: le scritte non si contano
	var peggio: float = 0.0
	for id: String in String(_o["aerei"]).split(","):
		menu.hangar.mostra(StringName(id))
		if menu.hangar.aereo == null or menu.hangar.aereo.id != StringName(id):
			print("NO  %s: nell'hangar non c'è" % id)
			peggio = 1.0
			continue
		for lato: int in 4:
			menu.hangar.giro = lato * PI * 0.5
			menu.hangar.beccheggio = 0.62
			var con: Image = await _scatta()
			_tinta(menu.hangar.aereo, true)
			var sagoma: Image = await _scatta()
			_tinta(menu.hangar.aereo, false)
			con.save_png("%s/%s-%d.png" % [_o["uscita"], id, lato])
			var m: Vector3 = _misura(con, sagoma)
			peggio = maxf(peggio, m.x)
			print("%s %s lato %d: quasi bianco %.1f%%, luce %.2f, sala %.3f" % ["ok " if m.x <= TETTO else "NO ", id, lato, m.x * 100.0, m.y, m.z])
	print("peggiore %.1f%% (tetto %.0f%%)" % [peggio * 100.0, TETTO * 100.0])
	get_tree().quit(0 if peggio <= TETTO else 1)


## parte bianca piena e luce media dell'aereo: i suoi punti sono quelli che diventano viola tingendolo (né ombra né riflesso)
func _misura(con: Image, sagoma: Image) -> Vector3:
	var suoi: int = 0
	var bianchi: int = 0
	var luce: float = 0.0
	var sala: float = 0.0
	var altri: int = 0
	for y: int in con.get_height():
		for x: int in con.get_width():
			var v: Color = sagoma.get_pixel(x, y)
			if v.r < 0.7 or v.b < 0.7 or v.g > 0.3:
				sala += con.get_pixel(x, y).get_luminance()
				altri += 1
				continue
			var a: Color = con.get_pixel(x, y)
			suoi += 1
			luce += a.get_luminance()
			if minf(a.r, minf(a.g, a.b)) > BIANCO:
				bianchi += 1
	return Vector3(float(bianchi) / maxi(suoi, 1), luce / maxi(suoi, 1), sala / maxi(altri, 1))


## tinge tutto l'aereo di un viola piatto, o gli ridà la sua pelle
func _tinta(nodo: Node, si: bool) -> void:
	if nodo is GeometryInstance3D:
		var g: GeometryInstance3D = nodo as GeometryInstance3D
		if si:
			g.set_meta(&"prima", g.material_override)
			g.material_override = _viola
		else:
			g.material_override = g.get_meta(&"prima")
	for f: Node in nodo.get_children():
		_tinta(f, si)


func _scatta() -> Image:
	await _attendi(2)
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _attendi(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
