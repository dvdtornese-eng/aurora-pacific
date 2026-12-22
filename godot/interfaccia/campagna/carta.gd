class_name CartaPacifico
extends Control
## La carta nautica del Pacifico: mare, coste, la rotta della guerra e i nomi dei luoghi. Si inquadra su un gruppo di punti
## e ci si sposta con dolcezza. Le posizioni sono (gradi est da 0 a 360, gradi nord); la proiezione è quella di Mercatore.

signal mossa                     ## la carta si è spostata: chi ci tiene sopra qualcosa lo rimette a posto

## ciò che c'è nell'immagine: gli stessi numeri di strumenti/interfaccia/carta_pacifico.py
const OVEST: float = 100.0
const EST: float = 222.0
const SUD: float = -34.0
const NORD: float = 52.0
const PASSAGGIO: float = 0.55    ## secondi per andare da un atto all'altro
const INCHIOSTRO: Color = Color(0.10, 0.10, 0.09, 0.85)
const CHIARO: Color = Color(0.95, 0.90, 0.76, 0.92)
## i nomi scritti sulla carta, come su una carta del tempo: non si traducono
const LUOGHI: Array[Array] = [
	["TOKYO", Vector2(139.7, 35.6)], ["PEARL HARBOR", Vector2(202.0, 21.3)], ["MIDWAY", Vector2(182.6, 28.2)], ["WAKE", Vector2(166.6, 19.3)],
	["TRUK", Vector2(151.8, 7.4)], ["RABAUL", Vector2(152.2, -4.2)], ["PORT MORESBY", Vector2(147.2, -9.5)], ["MANILA", Vector2(121.0, 14.6)],
	["OKINAWA", Vector2(127.9, 26.4)], ["IWO JIMA", Vector2(141.3, 24.8)], ["SAIPAN", Vector2(145.7, 15.1)], ["TARAWA", Vector2(173.0, 1.4)],
	["KWAJALEIN", Vector2(167.5, 9.2)], ["HENDERSON FIELD", Vector2(160.1, -9.4)], ["LEYTE", Vector2(125.0, 11.0)], ["SAMOA", Vector2(188.2, -13.8)],
	["DARWIN", Vector2(130.8, -12.5)], ["NOUMEA", Vector2(166.4, -22.3)], ["BRISBANE", Vector2(153.0, -27.5)], ["SHANGHAI", Vector2(121.5, 31.2)],
]

var centro: Vector2 = Vector2(165.0, 8.0)     ## gradi est e gradi di Mercatore al centro del controllo
var scala: float = 8.0                        ## unità dell'interfaccia in un grado
var meta_centro: Vector2 = centro             ## dove sta andando
var meta_scala: float = scala
var rotta: Array[Vector2] = []                ## i punti della guerra, in ordine
var rotta_fatta: int = 0                      ## fin dove la linea è piena
var occupati: Array[Rect2] = []               ## dove stanno le targhe: lì i nomi dei luoghi non si scrivono
var punto: float = 1.0
var cerchiato: Vector2 = Vector2.INF          ## il luogo che qualcuno ha segnato con un tondo: il suo nome si scrive più in là

var _fondo: ColorRect = ColorRect.new()
var _segni: Control = Control.new()
var _moto: Tween = null


func _init() -> void:
	name = "Carta"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://interfaccia/campagna/carta.gdshader") as Shader
	m.set_shader_parameter("carta", load("res://interfaccia/campagna/carta.png"))
	m.set_shader_parameter("gradi", Vector4(OVEST, EST, mercatore(SUD), mercatore(NORD)))
	_fondo.material = m
	for c: Control in [_fondo, _segni]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_segni.draw.connect(_disegna_segni)


## latitudine → gradi di Mercatore, nella stessa scala della longitudine
static func mercatore(lat: float) -> float:
	return rad_to_deg(log(tan(PI / 4.0 + deg_to_rad(lat) / 2.0)))


## dove cade un punto della terra, in unità del controllo; `alla_meta` = a spostamento finito
func dove(luogo: Vector2, alla_meta: bool = false) -> Vector2:
	var c: Vector2 = meta_centro if alla_meta else centro
	var s: float = meta_scala if alla_meta else scala
	return size * 0.5 + Vector2(luogo.x - c.x, c.y - mercatore(luogo.y)) * s


## porta i punti dentro `posto` (in unità del controllo), larghi il più possibile, senza mai uscire dall'immagine
func inquadra(punti: Array[Vector2], posto: Rect2, subito: bool = false, secondi: float = PASSAGGIO) -> void:
	var r: Rect2 = Rect2(Vector2(punti[0].x, mercatore(punti[0].y)), Vector2.ZERO)
	for l: Vector2 in punti:
		r = r.expand(Vector2(l.x, mercatore(l.y)))
	var alto: float = mercatore(NORD) - mercatore(SUD)
	var minima: float = maxf(size.x / (EST - OVEST), size.y / alto)
	meta_scala = maxf(minf(posto.size.x / maxf(r.size.x, 1.0), posto.size.y / maxf(r.size.y, 1.0)), minima)
	var fuori: Vector2 = (posto.get_center() - size * 0.5) / meta_scala
	meta_centro = r.get_center() + Vector2(-fuori.x, fuori.y)
	var mezza: Vector2 = size * 0.5 / meta_scala
	meta_centro.x = clampf(meta_centro.x, OVEST + mezza.x, EST - mezza.x)
	meta_centro.y = clampf(meta_centro.y, mercatore(SUD) + mezza.y, mercatore(NORD) - mezza.y)
	if _moto != null:
		_moto.kill()
		_moto = null
	if subito or not is_inside_tree():
		_porta(1.0, meta_centro, meta_scala)
		return
	_moto = create_tween()
	_moto.tween_method(_porta.bind(centro, scala), 0.0, 1.0, secondi).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _porta(quanto: float, da_centro: Vector2, da_scala: float) -> void:
	# la scala cambia in proporzione: l'ingrandimento sembra costante
	scala = da_scala * pow(meta_scala / da_scala, quanto)
	var passo: float = quanto if is_equal_approx(da_scala, meta_scala) else (1.0 / da_scala - 1.0 / scala) / (1.0 / da_scala - 1.0 / meta_scala)
	centro = da_centro.lerp(meta_centro, passo)
	var alto: float = mercatore(NORD) - mercatore(SUD)
	var misura: Vector2 = Vector2(size.x / (EST - OVEST), size.y / alto) / scala
	var angolo: Vector2 = Vector2((centro.x - OVEST) / (EST - OVEST), (mercatore(NORD) - centro.y) / alto) - misura * 0.5
	var m: ShaderMaterial = _fondo.material as ShaderMaterial
	m.set_shader_parameter("vista", Vector4(angolo.x, angolo.y, misura.x, misura.y))
	m.set_shader_parameter("punti_per_grado", scala / punto)
	m.set_shader_parameter("pixel", TemaUI.pixel_per_punto())
	_segni.queue_redraw()
	mossa.emit()


func aggiorna() -> void:
	_segni.queue_redraw()


func _disegna_segni() -> void:
	# la rotta: piena dove la guerra è già passata, a tratti dove deve ancora andare
	for i: int in rotta.size() - 1:
		var a: Vector2 = dove(rotta[i])
		var b: Vector2 = dove(rotta[i + 1])
		if i < rotta_fatta:
			_segni.draw_line(a, b, Color(TemaUI.ROSSO.darkened(0.25), 0.85), 2.0 * punto, true)
		else:
			_segni.draw_dashed_line(a, b, Color(TemaUI.ROSSO.darkened(0.25), 0.55), 1.5 * punto, 6.0 * punto, true, true)
	var font: Font = TemaUI.testo()
	var corpo: int = int(11.0 * punto)
	var presi: Array[Rect2] = occupati.duplicate()
	var bordo: Rect2 = Rect2(Vector2.ZERO, size).grow(-4.0 * punto)
	for l: Array in LUOGHI:
		var qui: Vector2 = dove(l[1])
		var largo: float = font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
		var stacco: float = (20.0 if cerchiato.is_finite() and dove(cerchiato).distance_to(qui) < 14.0 * punto else 6.0) * punto
		for lato: float in [1.0, -1.0]:   # a destra del punto, o a sinistra se lì è occupato
			var x: float = qui.x + stacco if lato > 0.0 else qui.x - stacco - largo
			var r: Rect2 = Rect2(x, qui.y - corpo * 0.65, largo, corpo * 1.3)
			if not bordo.encloses(r) or presi.any(func(o: Rect2) -> bool: return o.intersects(r)):
				continue
			presi.append(r)
			_segni.draw_circle(qui, 2.0 * punto, INCHIOSTRO, true, -1.0, true)
			var riga: Vector2 = Vector2(x, r.position.y + font.get_ascent(corpo))
			_segni.draw_string_outline(font, riga, l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, int(3.0 * punto), INCHIOSTRO)
			_segni.draw_string(font, riga, l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, CHIARO)
			break
