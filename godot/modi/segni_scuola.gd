class_name SegniScuola
extends Node3D
## I segni della scuola di volo (Davide, 16/12: «segnali a schermo chiarissimi, 3D, da rosso a verde»; 18/12: «davanti all'aereo, non fra
## l'aereo e la telecamera»). Frecce vere nel mondo, più lontane dell'aereo di chi gioca, attorno a dove punta il muso: rosse finché non si
## fa quella cosa, verdi mentre la si fa. Sopra, due parole e come si fa con ciò che si ha in mano: dito, tasti o controller.
## Guarda la partita e basta: chi decide quando un passo è fatto è la missione (ModoScuola).

const ROSSO: Color = Color("ff3b30")
const VERDE: Color = Color("30d158")
const OLTRE: float = 60.0            ## m oltre l'aereo di chi gioca: lui resta sempre davanti ai segni
const MUSO: float = 250.0            ## m: il punto che il muso guarda
const FRECCE: int = 6
const GRANDE: float = 0.05           ## mezza freccia, in parti del lato corto dello schermo
const DA: float = 0.21               ## la prima freccia, dal mirino
const OGNI: float = 0.085
const ALLINEATO: float = 0.9965      ## coseno: il bersaglio è nel mirino
const VERSO_CASA: float = 0.96
const STRETTO: float = 0.145         ## raggio del cerchio di frecce attorno al bersaglio
const SVELTO: float = 9.0            ## quanto in fretta cambia colore
const MARGINE: float = 0.1
const TARGA_IN_PIEDI: float = 0.295  ## dove comincia la targa, in parti dell'altezza: sotto le due righe della radio, sopra il mirino
const TARGA_DI_LATO: float = 0.125
const RETICOLO: float = 0.09         ## il mirino dell'HUD col suo spazio attorno, in parti del lato corto

var scena: ScenaVolo = null
var ok: bool = false                 ## chi gioca sta facendo la cosa giusta, adesso
var titolo: Label = null
var come: Label = null

var _frecce: Array[MeshInstance3D] = []
var _colore: StandardMaterial3D = null
var _verde: float = 0.0
var _passo: int = -1
var _fatto: bool = false
var _t: float = 0.0
var _mirino: Vector2 = Vector2.ZERO
var _tela: CanvasLayer = null
var _k: float = 0.0
var _targa: PanelContainer = null


func _init(s: ScenaVolo) -> void:
	scena = s


func _ready() -> void:
	process_priority = 50                  # dopo la camera
	_colore = StandardMaterial3D.new()
	_colore.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_colore.vertex_color_use_as_albedo = true
	_colore.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_colore.disable_fog = true
	_colore.render_priority = 100          # sopra alle nuvole
	var forma: ArrayMesh = _freccia()
	for i: int in FRECCE:
		var f: MeshInstance3D = MeshInstance3D.new()
		f.mesh = forma
		f.material_override = _colore
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visible = false
		add_child(f)
		_frecce.append(f)
	_tela = CanvasLayer.new()
	add_child(_tela)
	_targa = PanelContainer.new()
	_targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_targa)
	var righe: VBoxContainer = VBoxContainer.new()
	righe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	righe.add_theme_constant_override(&"separation", 0)
	_targa.add_child(righe)
	titolo = _scritta(TemaUI.titoli(), righe)
	come = _scritta(TemaUI.testo(), righe)


func _scritta(font: Font, dove: Container) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_override(&"font", font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dove.add_child(l)
	return l


## una punta di freccia che guarda in su, con lo spessore e un'ombra dietro che la stacca dal cielo chiaro
static func _freccia() -> ArrayMesh:
	var giro: PackedVector2Array = [Vector2(0, 0.72), Vector2(0.9, -0.14), Vector2(0.9, -0.72), Vector2(0, 0.14), Vector2(-0.9, -0.72), Vector2(-0.9, -0.14)]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_faccia(st, giro, 1.2, -0.2, Color(0, 0, 0, 0.4))
	for i: int in giro.size():
		var a: Vector2 = giro[i]
		var b: Vector2 = giro[(i + 1) % giro.size()]
		var luce: float = 0.5 + 0.2 * (b - a).orthogonal().normalized().dot(Vector2(-0.4, 0.9))
		st.set_color(Color(luce, luce, luce))
		for v: Vector3 in [Vector3(a.x, a.y, 0.16), Vector3(a.x, a.y, -0.16), Vector3(b.x, b.y, 0.16), Vector3(b.x, b.y, 0.16), Vector3(a.x, a.y, -0.16), Vector3(b.x, b.y, -0.16)]:
			st.add_vertex(v)
	_faccia(st, giro, 1.0, 0.16, Color.WHITE)
	return st.commit()


static func _faccia(st: SurfaceTool, g: PackedVector2Array, grande: float, z: float, c: Color) -> void:
	st.set_color(c)
	for i: int in [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5]:
		st.add_vertex(Vector3(g[i].x * grande, g[i].y * grande, z))


func _process(delta: float) -> void:
	var p: Battaglia = Sessione.partita as Battaglia
	var camera: Camera3D = scena.regia.camera
	var hud: Control = scena.pezzi[&"interfaccia"].get(&"hud")
	var ora: Dictionary = ModoScuola.a_che_punto(p.storia.scattati) if p != null and not Sessione.in_ripresa() else {"passo": -1, "fatto": false}
	var n: int = ora["passo"]
	visible = n >= 0 and p.giocatore.vivo and hud.visible and hud.modulate.a > 0.5 and not (ora["fatto"] and n == ModoScuola.PASSI.size() - 1)
	_tela.visible = visible
	if not visible:
		return
	_t += delta
	if n != _passo:
		_passo = n
		_verde = 0.0
	if ora["fatto"] and not _fatto:
		SuoniUI.suona(&"conferma")
	_fatto = ora["fatto"]
	var segno: String = ModoScuola.PASSI[n]["segno"]
	var dove: Vector3 = _meta(p, ModoScuola.PASSI[n])
	ok = _fatto or fa(segno, p.giocatore, dove)
	_verde = move_toward(_verde, 1.0 if ok else 0.0, delta * SVELTO)
	_colore.albedo_color = ROSSO.lerp(VERDE, _verde)
	_disegna(segno, dove, camera, p.giocatore)
	_scrivi(segno)


## sta facendo quello che il segno chiede?
static func fa(segno: String, io: Aereo, dove: Vector3) -> bool:
	var c: ComandiVolo = io.comandi
	match segno:
		"sinistra": return c.rollio < -0.15
		"destra": return c.rollio > 0.15
		"su": return io.avanti().y > MotoreMissione.MUSO
		"giu": return io.avanti().y < -MotoreMissione.MUSO
		"turbo": return c.emergenza
		"schivata": return c.emergenza and absf(c.rollio) > 0.9
	if dove == Vector3.INF:
		return false
	var d: Vector3 = dove - io.pos
	if segno == "casa":
		d.y = 0.0
		return d.normalized().dot((io.vel * Vector3(1, 0, 1)).normalized()) > VERSO_CASA
	return d.normalized().dot(io.avanti()) > ALLINEATO


## dove sta ciò che il passo indica, in coordinate della simulazione: il bersaglio più vicino, o la pista
func _meta(p: Battaglia, passo: Dictionary) -> Vector3:
	if passo["segno"] == "casa":
		return p.luogo(&"pista")
	var meglio: Vector3 = Vector3.INF
	for g: String in passo.get("chi", []):
		for a: Aereo in p.in_scena(StringName(g)):
			if a.vivo and (a.pos - p.giocatore.pos).length() < (meglio - p.giocatore.pos).length():
				meglio = a.pos
	return meglio


func _disegna(segno: String, dove: Vector3, camera: Camera3D, io: Aereo) -> void:
	var vista: Vector2 = get_viewport().get_visible_rect().size
	var lato: float = minf(vista.x, vista.y)
	var qui: Vector3 = Mondo.in_scena(io.pos)
	var punta: Vector3 = qui + io.avanti() * MUSO
	if not camera.is_position_behind(punta):
		_mirino = camera.unproject_position(punta)
	_mirino = _mirino.clamp(vista * 0.3, vista * 0.7)
	var lontano: float = camera.global_position.distance_to(qui) + OLTRE
	var m: float = (camera.project_position(_mirino + Vector2(0, 100), lontano) - camera.project_position(_mirino, lontano)).length() / 100.0    # m per unità di schermo
	var usate: int = 0
	var scoppio: float = 1.25 if _fatto else 1.0
	for i: int in FRECCE:
		var f: MeshInstance3D = _frecce[i]
		var q: Dictionary = {}
		if segno in ["mira", "casa"]:
			q = _bersaglio(i, dove, camera, vista, lato)
		elif i < 3 or segno in ["su", "giu", "turbo"]:
			q = _posa(segno, i, lato)
		f.visible = not q.is_empty()
		if not f.visible:
			continue
		usate += 1
		var onda: float = 1.0 + 0.16 * sin(_t * 7.0 - float(q["n"]) * 1.1)      # corrono nel verso della freccia
		var grande: float = GRANDE * lato * m * onda * scoppio * float(q.get("scala", 1.0))
		f.global_position = camera.project_position(q["p"], lontano)
		f.global_basis = (camera.global_basis * (q["giro"] as Basis)).scaled_local(Vector3.ONE * grande)


## la freccia `i` di un gesto: dove sullo schermo e come girata. A sinistra e a destra tre in fila che vanno verso il fondo; su, giù e
## potenza due file ai lati dell'aereo, che così non copre niente
func _posa(segno: String, i: int, lato: float) -> Dictionary:
	var n: int = i % 3
	var fianco: float = -1.0 if i < 3 else 1.0
	var a: float = DA + OGNI * n
	var mezzo: float = get_viewport().get_visible_rect().size.x / 2.0      # il mirino ondeggia: in piedi le frecce uscirebbero dallo schermo
	match segno:
		"sinistra", "destra":
			var s: float = -1.0 if segno == "sinistra" else 1.0
			return {"n": n, "p": Vector2(mezzo, _mirino.y) + Vector2(s * a, 0.0) * lato, "giro": Basis(Vector3.UP, -s * (0.25 + 0.2 * n)) * Basis(Vector3.BACK, -s * PI / 2.0)}
		"schivata":
			return {"n": n, "p": Vector2(mezzo, _mirino.y) + Vector2(a, 0.05 - 0.07 * n) * lato, "giro": Basis(Vector3.BACK, -PI / 2.0 + 0.35 + 0.3 * n) * Basis(Vector3.UP, 0.5)}
		"turbo":
			return {"n": n, "p": _mirino + Vector2(fianco * (0.3 - 0.05 * n), 0.16 - 0.07 * n) * lato, "scala": 1.25 - 0.25 * n,
				"giro": Basis(Vector3.BACK, fianco * 0.25) * Basis(Vector3.RIGHT, -0.95)}
	var su: float = 1.0 if segno == "su" else -1.0
	return {"n": n, "p": _mirino + Vector2(fianco * 0.32, (0.08 - 0.08 * n) * su) * lato, "giro": Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, 0.0 if su > 0.0 else PI)}


## attorno a un bersaglio che si vede quattro frecce che lo stringono; se è fuori dallo schermo, tre in fila dicono da che parte girare
func _bersaglio(i: int, dove: Vector3, camera: Camera3D, vista: Vector2, lato: float) -> Dictionary:
	if dove == Vector3.INF:
		return {}
	var w: Vector3 = Mondo.in_scena(dove)
	var l: Vector3 = camera.global_transform.affine_inverse() * w
	var s: Vector2 = camera.unproject_position(w) if l.z < 0.0 else Vector2.INF
	if l.z < 0.0 and Rect2(vista * MARGINE, vista * (1.0 - 2.0 * MARGINE)).has_point(s):
		if i >= 4:
			return {}
		var a: float = TAU * i / 4.0 + PI / 4.0
		var r: float = STRETTO * (0.75 if ok else 1.0)
		return {"n": 0, "p": s + Vector2(sin(a), -cos(a)) * r * lato, "scala": 0.6, "giro": Basis(Vector3.BACK, PI - a)}
	if i >= 3:
		return {}
	var d: Vector2 = Vector2(l.x, -l.y)
	if l.z > 0.0:
		d.y *= 0.3                          # dietro: si gira di lato, non si passa da sopra
	d = d.normalized() if d.length() > 0.01 else Vector2.RIGHT
	var t: float = DA + OGNI * i
	return {"n": i, "p": _mirino + d * t * lato, "giro": Basis(Vector3.BACK, atan2(-d.x, -d.y))}


func _scrivi(segno: String) -> void:
	var k: float = KitMenu.punto(get_viewport())
	var vista: Vector2 = get_viewport().get_visible_rect().size
	var lato: float = minf(vista.x, vista.y)
	var mano: ComandiGiocatore = Sessione.sorgente as ComandiGiocatore
	var in_mano: String = "dito" if mano == null or mano.a_dito() else "pad" if mano.dispositivo == &"controller" else "tasti"
	var aiuto: String = segno
	if segno in ["su", "giu"] and Impostazioni.leggi("comandi/inverti_beccheggio"):
		aiuto = "giu" if segno == "su" else "su"
	titolo.text = TestiMissione.testo("scuola.segno." + ("fatto" if _fatto else segno))
	come.text = "" if _fatto else TestiMissione.testo("scuola.%s.%s" % [in_mano, aiuto])
	titolo.add_theme_color_override(&"font_color", TemaUI.CREMA.lerp(VERDE, _verde))
	come.add_theme_color_override(&"font_color", TemaUI.CREMA)
	come.visible = come.text != ""
	if k != _k:
		_k = k
		titolo.add_theme_font_size_override(&"font_size", roundi(24.0 * k))
		come.add_theme_font_size_override(&"font_size", roundi(15.0 * k))
		var fondo: StyleBoxFlat = TemaUI.targa(roundi(8.0 * k), 0.62)
		fondo.content_margin_left = 16.0 * k
		fondo.content_margin_right = 16.0 * k
		fondo.content_margin_top = 4.0 * k
		fondo.content_margin_bottom = 6.0 * k
		_targa.add_theme_stylebox_override(&"panel", fondo)
	_targa.size = _targa.get_combined_minimum_size()
	var y: float = vista.y * (TARGA_IN_PIEDI if vista.y > vista.x else TARGA_DI_LATO)
	if y + _targa.size.y > _mirino.y - RETICOLO * lato:      # muso in su: il mirino sale fin lì, e la targa gli passa sotto
		y = _mirino.y + RETICOLO * lato
	_targa.position = Vector2((vista.x - _targa.size.x) / 2.0, y)
