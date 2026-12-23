class_name SegniScuola
extends Node3D
## I segni della scuola di volo (Davide, 16/12: «segnali a schermo chiarissimi, 3D, da rosso a verde»; 18/12: «davanti all'aereo, non fra
## l'aereo e la telecamera»). Frecce vere nel mondo, più lontane dell'aereo di chi gioca, attorno a dove punta il muso: rosse finché non si
## fa quella cosa, verdi mentre la si fa. Sopra, due parole e come si fa con ciò che si ha in mano: dito, tasti o controller, la fila
## dei passi e quanto manca; sotto, il gesto mostrato davvero (`aiuto_scuola.gd`) e, quando riesce, «BRAVO!» coi coriandoli (Davide, 22/12).
## Guarda la partita e basta: chi decide quando un passo è fatto è la missione (ModoScuola).

const AiutoScuola := preload("res://modi/aiuto_scuola.gd")
const ROSSO: Color = Color("ff3b30")
const VERDE: Color = Color("30d158")
const OLTRE: float = 60.0            ## m oltre l'aereo di chi gioca: lui resta sempre davanti ai segni
const MUSO: float = 250.0            ## m: il punto che il muso guarda
const FRECCE: int = 6
const GRANDE: float = 0.085          ## mezza freccia, in parti del lato corto dello schermo (Davide, 22/12: una freccia GRANDE)
const DA: float = 0.17               ## la prima freccia, dal mirino
const OGNI: float = 0.11
const CRESCE: Array[float] = [0.75, 1.0, 1.35]     ## dalla prima all'ultima: la punta della fila è la più grande
const ALLINEATO: float = 0.9965      ## coseno: il bersaglio è nel mirino
const VERSO_CASA: float = 0.96
const STRETTO: float = 0.145         ## raggio del cerchio di frecce attorno al bersaglio
const SVELTO: float = 9.0            ## quanto in fretta cambia colore
const MARGINE: float = 0.1
const TARGA_IN_PIEDI: float = 0.6    ## dove comincia la targa, in parti dell'altezza: in piedi sta sotto il proprio aereo, sopra il pollice
const TARGA_SUL_TABLET: float = 0.645  ## sul tablet in piedi l'aereo è più grande: la targa scende per non tagliargli la coda
const TARGA_DI_LATO: float = 0.02      ## di lato sta in cima: sotto il mirino coprirebbe il proprio aereo
const RETICOLO: float = 0.09         ## il mirino dell'HUD col suo spazio attorno, in parti del lato corto
const SCOPPIO_S: float = 0.35        ## s: la targa salta quando il gesto riesce
const NEMICI: Dictionary[String, int] = {"mira": 1, "curva": 2, "duello": 2}     ## quanti bersagli ha il passo (per id)

var scena: ScenaVolo = null
var ok: bool = false                 ## chi gioca sta facendo la cosa giusta, adesso
var titolo: Label = null
var come: Label = null
var pallini: AiutoScuola.Pallini = null
var barra: AiutoScuola.Barra = null
var aiuto: AiutoScuola = null

var _tenuto: float = 0.0             ## s di gesto fatto, per i passi a tempo
var _da: float = 0.0                 ## angolo o distanza di partenza del passo
var _prima_s: float = 0.0
var _visti: bool = false             ## i bersagli del passo sono comparsi
var _salto: float = 0.0

var _frecce: Array[MeshInstance3D] = []
var _colore: ShaderMaterial = null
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
	_colore = ShaderMaterial.new()
	_colore.shader = load("res://modi/freccia.gdshader") as Shader
	_colore.render_priority = 100          # sopra alle nuvole
	var forma: QuadMesh = QuadMesh.new()
	forma.size = Vector2.ONE * 2.4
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
	pallini = AiutoScuola.Pallini.new()
	pallini.quanti = ModoScuola.PASSI.size()
	pallini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	righe.add_child(pallini)
	titolo = _scritta(TemaUI.voci(), righe)
	come = _scritta(TemaUI.note(), righe)
	barra = AiutoScuola.Barra.new()
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	righe.add_child(barra)
	aiuto = AiutoScuola.new()
	_tela.add_child(aiuto)               # dopo la targa: i coriandoli le volano davanti


func _scritta(font: Font, dove: Container) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_override(&"font", font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dove.add_child(l)
	return l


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
	var nuovo: bool = n != _passo
	if nuovo:
		_passo = n
		_verde = 0.0
		_tenuto = 0.0
		_da = 0.0
		_visti = false
		_prima_s = p.secondi()
	var riuscito: bool = ora["fatto"] and (nuovo or not _fatto)
	_fatto = ora["fatto"]
	var segno: String = ModoScuola.PASSI[n]["segno"]
	var dove: Vector3 = _meta(p, ModoScuola.PASSI[n])
	ok = _fatto or fa(segno, p.giocatore, dove)
	_verde = move_toward(_verde, 1.0 if ok else 0.0, delta * SVELTO)
	_colore.set_shader_parameter(&"colore", ROSSO.lerp(VERDE, _verde))
	_disegna(segno, dove, camera, p.giocatore)
	_salto = maxf(_salto - delta / SCOPPIO_S, 0.0)
	_scrivi(segno)
	pallini.passo = n
	pallini.fatto = _fatto
	barra.quanto = 1.0 if _fatto else _avanzamento(p, ModoScuola.PASSI[n], dove)
	_mostra_gesto(segno, hud)
	if riuscito:
		SuoniUI.suona(&"conferma")
		_salto = 1.0
		aiuto.scoppia(_targa.get_rect().grow_individual(_targa.size.x * 0.11, 0.0, _targa.size.x * 0.11, 0.0))   # il riquadro appena gonfiato
	_targa.pivot_offset = _targa.size / 2.0
	_targa.scale = Vector2.ONE * (1.0 + 0.22 * _salto)


## dove sta la scheda del passo sullo schermo
func riquadro() -> Rect2:
	return _targa.get_rect()


## quanto è stato fatto del passo, da 0 a 1: l'angolo che resta, il tempo tenuto, i bersagli caduti, la strada verso casa
func _avanzamento(p: Battaglia, passo: Dictionary, dove: Vector3) -> float:
	var io: Aereo = p.giocatore
	var segno: String = passo["segno"]
	var id: String = passo["id"]
	var quanto: float = clampf(p.secondi() - _prima_s, 0.0, 0.2)
	_prima_s = p.secondi()
	match segno:
		"sinistra", "destra":
			var d: Vector3 = (p.luogo(StringName("a_" + segno)) - io.pos) * Vector3(1, 0, 1)
			var gradi: float = rad_to_deg(d.angle_to(io.avanti() * Vector3(1, 0, 1)))
			if _da <= 0.0:
				_da = gradi
			return clampf((_da - gradi) / maxf(_da - 18.0, 1.0), 0.0, 1.0)
		"su", "giu", "turbo", "schivata":
			if fa(segno, io, dove):
				_tenuto += quanto
			return clampf(_tenuto / ModoScuola.TENERE[segno], 0.0, 1.0)
		"casa":
			var lontano: float = ((dove - io.pos) * Vector3(1, 0, 1)).length()
			if _da <= 0.0:
				_da = lontano
			return clampf((_da - lontano) / maxf(_da - 900.0, 1.0), 0.0, 1.0)
	var vivi: int = 0
	for g: String in passo.get("chi", []):
		for a: Aereo in p.in_scena(StringName(g)):
			vivi += 1 if a.vivo else 0
	_visti = _visti or vivi > 0
	return clampf(float(NEMICI[id] - vivi) / NEMICI[id], 0.0, 1.0) if _visti else 0.0


## il gesto fantasma: il pollice, il tasto o la leva; niente quando è già riuscito
func _mostra_gesto(segno: String, hud: Control) -> void:
	var mano: ComandiGiocatore = Sessione.sorgente as ComandiGiocatore
	aiuto.punto = _k
	aiuto.in_mano = _in_mano()
	aiuto.mancino = mano != null and mano.mancino()
	aiuto.gesto = "" if _fatto else _verso(segno)
	aiuto.turbo = Rect2()
	var tasto: Control = (hud.get(&"pulsanti") as Dictionary).get(&"turbo")
	if tasto != null and tasto.is_visible_in_tree():
		aiuto.turbo = tasto.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, tasto.size)


func _in_mano() -> String:
	var mano: ComandiGiocatore = Sessione.sorgente as ComandiGiocatore
	return "dito" if mano == null or mano.a_dito() else "pad" if mano.dispositivo == &"controller" else "tasti"


## con il beccheggio invertito si trascina dall'altra parte
func _verso(segno: String) -> String:
	if segno in ["su", "giu"] and Impostazioni.leggi("comandi/inverti_beccheggio"):
		return "giu" if segno == "su" else "su"
	return segno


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
			return {"n": n, "p": Vector2(mezzo, _mirino.y) + Vector2(s * a, 0.0) * lato, "scala": CRESCE[n],
				"giro": Basis(Vector3.UP, -s * (0.15 + 0.12 * n)) * Basis(Vector3.BACK, -s * PI / 2.0)}
		"schivata":
			return {"n": n, "p": Vector2(mezzo, _mirino.y) + Vector2(a, 0.07 - 0.1 * n) * lato, "scala": CRESCE[n],
				"giro": Basis(Vector3.BACK, -PI / 2.0 + 0.35 + 0.3 * n) * Basis(Vector3.UP, 0.5)}
		"turbo":
			return {"n": n, "p": _mirino + Vector2(fianco * (0.3 - 0.03 * n), 0.2 - 0.11 * n) * lato, "scala": 1.1 - 0.22 * n,
				"giro": Basis(Vector3.BACK, fianco * 0.25) * Basis(Vector3.RIGHT, -0.95)}
	var su: float = 1.0 if segno == "su" else -1.0
	return {"n": n, "p": _mirino + Vector2(fianco * 0.32, (0.1 - 0.11 * n) * su) * lato, "scala": CRESCE[n] * 0.85,
		"giro": Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, 0.0 if su > 0.0 else PI)}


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
		return {"n": 0, "p": s + Vector2(sin(a), -cos(a)) * r * lato, "scala": 0.4, "giro": Basis(Vector3.BACK, PI - a)}
	if i >= 3:
		return {}
	var d: Vector2 = Vector2(l.x, -l.y)
	if l.z > 0.0:
		d.y *= 0.3                          # dietro: si gira di lato, non si passa da sopra
	d = d.normalized() if d.length() > 0.01 else Vector2.RIGHT
	var t: float = DA + OGNI * i
	return {"n": i, "p": _mirino + d * t * lato, "scala": CRESCE[i] * 0.75, "giro": Basis(Vector3.BACK, atan2(-d.x, -d.y))}


func _scrivi(segno: String) -> void:
	var k: float = KitMenu.punto(get_viewport())
	var vista: Vector2 = get_viewport().get_visible_rect().size
	var lato: float = minf(vista.x, vista.y)
	titolo.text = TestiMissione.testo("scuola.segno." + ("fatto" if _fatto else segno))
	come.text = "" if _fatto else TestiMissione.testo("scuola.%s.%s" % [_in_mano(), _verso(segno)])
	titolo.add_theme_color_override(&"font_color", TemaUI.CREMA.lerp(VERDE, _verde))
	come.add_theme_color_override(&"font_color", TemaUI.CREMA)
	come.visible = come.text != ""
	if k != _k:
		_k = k
		titolo.add_theme_font_size_override(&"font_size", roundi(28.0 * k))
		come.add_theme_font_size_override(&"font_size", roundi(15.0 * k))
		pallini.punto = k
		barra.punto = k
		var fondo: StyleBoxFlat = TemaUI.targa(roundi(8.0 * k), 0.62)
		fondo.content_margin_left = 16.0 * k
		fondo.content_margin_right = 16.0 * k
		fondo.content_margin_top = 6.0 * k
		fondo.content_margin_bottom = 7.0 * k
		_targa.add_theme_stylebox_override(&"panel", fondo)
	_targa.size = _targa.get_combined_minimum_size()
	var in_piedi: bool = vista.y > vista.x
	var in_alto: float = TARGA_SUL_TABLET if vista.y < vista.x * 1.7 else TARGA_IN_PIEDI
	var y: float = vista.y * (in_alto if in_piedi else TARGA_DI_LATO)
	var r: float = RETICOLO * lato
	if y < _mirino.y + r and y + _targa.size.y > _mirino.y - r:      # il mirino arriva fin lì: la targa gli lascia il posto
		y = _mirino.y - r - _targa.size.y if in_piedi else _mirino.y + r
	_targa.position = Vector2((vista.x - _targa.size.x) / 2.0, y)
