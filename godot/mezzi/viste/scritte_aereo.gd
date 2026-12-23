class_name ScritteAereo
extends RefCounted
## Le scritte di chi gioca sul suo aereo (officina, R17): nome di battaglia e abbattimenti sotto l'abitacolo, nome dell'aereo e
## dedica verso il muso, numero, emblema e fascia sulla fusoliera. Non tocca la vernice: la stende sopra (material_overlay),
## proiettata di fianco. I posti di ogni aereo stanno in posti_scritte.json (strumenti/interfaccia/posti_scritte.gd).
##   ScritteAereo.metti(modello, scheda, scritte, squadra, al_chiuso)    si può richiamare: toglie le scritte di prima

const POSTI: String = "res://mezzi/viste/posti_scritte.json"
const OMBRA: String = "res://mezzi/viste/scritte_aereo.gdshader"
const EMBLEMI: String = "res://interfaccia/emblemi/%s.svg"
const CARATTERE: String = "res://interfaccia/tema/font/stardos-stencil-latin-700-normal.woff2"
const CARATTERE_JA: String = "res://interfaccia/tema/font/noto-sans-jp-700.woff2"
const PIXEL_AL_M: float = 200.0
const FASCE: Dictionary[String, Color] = {"bianca": Color(0.87, 0.85, 0.79), "gialla": Color(0.82, 0.62, 0.07), "rossa": Color(0.6, 0.08, 0.06), "blu": Color(0.09, 0.18, 0.42), "verde": Color(0.13, 0.3, 0.14), "nera": Color(0.05, 0.05, 0.05)}
const BIANCO: Color = Color(0.93, 0.92, 0.87)
const CONTORNO: Color = Color(0.06, 0.06, 0.07, 0.9)
const NOME: String = "Scritte"

static var _posti: Dictionary = {}
static var _font: Font = null


static func posti() -> Dictionary:
	if _posti.is_empty():
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(POSTI))
		if letto is Dictionary:
			_posti = letto
	return _posti


static func niente(scritte: Dictionary) -> bool:
	for k: String in ["pilota", "nome", "dedica", "numero", "emblema", "fascia"]:
		if str(scritte.get(k, "")) != "":
			return false
	return int(scritte.get("bandierine", 0)) == 0


## al_chiuso: nell'hangar, dove la luce è quella della sala (come la vernice: Vestito._al_chiuso)
static func metti(modello: Node3D, scheda: SchedaMezzo, scritte: Dictionary, squadra: int, al_chiuso: bool = false) -> void:
	togli(modello)
	var posto: Variant = posti().get(String(scheda.id))
	if posto == null or niente(scritte):
		return
	var tela: Tela = Tela.new(posto, scritte, squadra)
	modello.add_child(tela)
	var ombra: Shader = load(OMBRA) as Shader
	if al_chiuso:
		ombra = Vestito._al_chiuso(ombra)
	var r: Array = posto["riquadro"]
	var f: Array = posto["fascia"]
	var fascia: String = scritte.get("fascia", "")
	for nome: String in ["Vicino", "Lontano"]:
		var radice: Node = modello.get_node_or_null(nome)
		if radice == null:
			continue
		for n: MeshInstance3D in Vestito._maglie(radice):
			var suo: String = String(n.name)
			if suo.begins_with("Elica") or suo.begins_with("Carrello") or suo.begins_with("Portello"):
				continue
			var m: ShaderMaterial = ShaderMaterial.new()
			m.shader = ombra
			m.render_priority = 1
			m.set_shader_parameter(&"pannelli", tela.get_texture())
			m.set_shader_parameter(&"al_mezzo", _al_mezzo(n, modello))
			m.set_shader_parameter(&"riquadro", Vector4(r[0], r[1], r[2], r[3]))
			m.set_shader_parameter(&"largo", posto["largo"])
			m.set_shader_parameter(&"fascia", Vector4(f[0], f[1], f[2], f[3]))
			m.set_shader_parameter(&"fascia_largo", f[4])
			m.set_shader_parameter(&"fascia_colore", FASCE.get(fascia, Color(0, 0, 0, 0)))
			n.material_overlay = m


static func togli(modello: Node3D) -> void:
	var tela: Node = modello.get_node_or_null(NOME)
	if tela == null:
		return
	modello.remove_child(tela)
	tela.queue_free()
	for n: MeshInstance3D in Vestito._maglie(modello):
		n.material_overlay = null


static func _al_mezzo(n: Node3D, modello: Node3D) -> Transform3D:
	var t: Transform3D = n.transform
	var p: Node = n.get_parent()
	while p != modello and p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


static func carattere() -> Font:
	if _font == null:
		var f: FontVariation = FontVariation.new()
		f.base_font = load(CARATTERE) as Font
		f.fallbacks = [load(CARATTERE_JA) as Font]
		_font = f
	return _font


## la texture dei due pannelli, disegnata una volta sola
class Tela extends SubViewport:
	func _init(posto: Dictionary, scritte: Dictionary, squadra: int) -> void:
		name = NOME
		var r: Array = posto["riquadro"]
		var lato: Vector2i = Vector2i(ceili((r[2] - r[0]) * PIXEL_AL_M), ceili((r[3] - r[1]) * PIXEL_AL_M))
		size = Vector2i(lato.x, lato.y * 2)
		transparent_bg = true
		disable_3d = true
		render_target_update_mode = SubViewport.UPDATE_ONCE
		var foglio: Foglio = Foglio.new()
		foglio.posto = posto
		foglio.scritte = scritte
		foglio.squadra = squadra
		foglio.lato = lato
		add_child(foglio)


class Foglio extends Node2D:
	var posto: Dictionary
	var scritte: Dictionary
	var squadra: int
	var lato: Vector2i
	var _emblema: Texture2D = null      ## si tiene: il disegno ne conserva solo il numero, e senza padrone restava un quadrato bianco

	func _ready() -> void:
		var e: String = scritte.get("emblema", "")
		if e != "" and ResourceLoader.exists(EMBLEMI % e):
			_emblema = load(EMBLEMI % e) as Texture2D

	func _draw() -> void:
		var r: Array = posto["riquadro"]
		for destro: bool in [false, true]:
			var dove: Callable = func(voce: String) -> Vector3:
				var p: Array = posto["elementi"][voce]
				var u: float = (r[2] - p[0]) if destro else (p[0] - r[0])
				return Vector3(u * PIXEL_AL_M, (r[3] - p[1]) * PIXEL_AL_M + (lato.y if destro else 0), p[2] * PIXEL_AL_M)
			_riga(dove.call("pilota"), str(scritte.get("pilota", "")), BIANCO, 1.3)
			_riga(dove.call("nome"), str(scritte.get("nome", "")), Color(0.96, 0.8, 0.2), 1.7)
			_riga(dove.call("dedica"), str(scritte.get("dedica", "")), BIANCO, 1.7)
			_riga(dove.call("numero"), str(scritte.get("numero", "")), BIANCO, 1.2)
			_bandierine(dove.call("bandierine"), int(scritte.get("bandierine", 0)))
			if _emblema != null:
				var q: Vector3 = dove.call("emblema")
				draw_texture_rect(_emblema, Rect2(q.x - q.z * 0.5, q.y - q.z * 0.5, q.z, q.z), false)

	## centrata in q (pixel x, y; z = altezza), stretta se non ci sta in «larga» volte l'altezza × 5
	func _riga(q: Vector3, testo: String, colore: Color, larga: float) -> void:
		if testo == "":
			return
		var f: Font = ScritteAereo.carattere()
		var corpo: int = maxi(8, roundi(q.z * 1.25))
		var w: float = f.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
		var massimo: float = q.z * 5.0 * larga
		if w > massimo:
			corpo = maxi(8, roundi(corpo * massimo / w))
			w = f.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
		var base: Vector2 = Vector2(q.x - w * 0.5, q.y + corpo * 0.33)
		draw_string_outline(f, base, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, maxi(2, corpo / 7), CONTORNO)
		draw_string(f, base, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, colore)

	## una per abbattimento, a file di dieci: bandiera del nemico (il disco rosso per chi vola americano, la stella per chi vola giapponese)
	func _bandierine(q: Vector3, quante: int) -> void:
		var h: float = q.z
		var w: float = h * 1.5
		var file: int = ceili(quante / 10.0)
		for i: int in quante:
			var in_fila: int = mini(10, quante - (i / 10) * 10)
			var o: Vector2 = Vector2(q.x - in_fila * (w + 3.0) * 0.5 + (i % 10) * (w + 3.0), q.y - file * (h + 3.0) * 0.5 + (i / 10) * (h + 3.0))
			if squadra == Mezzo.USA:
				draw_rect(Rect2(o, Vector2(w, h)), BIANCO)
				draw_circle(o + Vector2(w, h) * 0.5, h * 0.34, Color(0.72, 0.06, 0.06))
			else:
				draw_rect(Rect2(o, Vector2(w, h)), Color(0.09, 0.18, 0.42))
				var stella: PackedVector2Array = []
				for k: int in 10:
					var a: float = -PI / 2.0 + k * PI / 5.0
					stella.append(o + Vector2(w, h) * 0.5 + Vector2(cos(a), sin(a)) * h * (0.42 if k % 2 == 0 else 0.17))
				draw_colored_polygon(stella, BIANCO)
