class_name TelaHud
extends SubViewport
## L'immagine unica dell'HUD. Ogni forma ferma (quadranti, pulsanti, carta, vetri rotti, segni, cifre, parole) è disegnata
## qui una volta sola; a ogni fotogramma i pezzi ne prendono solo riquadri, tutti dalla stessa immagine e con lo stesso
## materiale: così Godot li unisce in pochissime chiamate di disegno. Si rifà solo se cambiano densità, lingua, colori,
## misure o carico (`svuota`), o quando l'app torna davanti (`rifai`).

const PEZZO: GDScript = preload("res://interfaccia/hud/pezzo.gd")
const LARGA: int = 1024
const BORDO: int = 2          ## pixel vuoti attorno a ogni figura, perché il filtro non peschi quella accanto


class Figura extends RefCounted:
	var fonte: Rect2          ## pixel dell'immagine
	var dove: Vector2         ## unità del canvas dal punto d'ancora all'angolo in alto a sinistra
	var misura: Vector2       ## unità del canvas
	var regione: Rect2        ## il posto intero nell'immagine
	var ancora: Vector2       ## pixel dall'angolo della regione
	var disegna: Callable     ## (pezzo) la disegna col pittore, attorno all'origine, in punti


## le lettere di un corpo, per i numeri che cambiano: prima tutti i contorni, poi tutti i pieni, come fa draw_string
class Cifre extends RefCounted:
	var piene: Dictionary[int, Figura] = {}
	var contorni: Dictionary[int, Figura] = {}
	var passi: Dictionary[int, float] = {}    ## unità
	var mezzo: float = 0.0                    ## dal centro della riga alla linea di base, unità
	var corpo: int = 0
	var font: Font


var materiale: CanvasItemMaterial = CanvasItemMaterial.new()
var densita: float = 1.0      ## pixel veri per punto
var unita: float = 1.0        ## pixel veri per unità del canvas
var cotture: int = 0          ## quante volte si è disegnata (le prove controllano che in volo non succeda)
var _figure: Dictionary[String, Figura] = {}
var _cifre: Dictionary[int, Cifre] = {}     ## per corpo (negativo = non lo stencil dei titoli ma il Barlow dei pannelli); la lingua la rifà
# le figure chieste a ogni fotogramma si ritrovano per numeri, senza comporre il nome
var _linee: Dictionary[Vector2i, Figura] = {}
var _tondi: Dictionary[Vector2, Figura] = {}
var _ripiani: Array[Vector3i] = []        ## x occupata, y, altezza
var _fondo: int = 0
var _pittore: Control
var _tex: ViewportTexture
var _chiesta: bool = false


func _init() -> void:
	transparent_bg = true
	disable_3d = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	size = Vector2i(LARGA, 64)
	materiale.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_pittore = PEZZO.new() as Control
	_pittore.draw.connect(_dipingi)
	add_child(_pittore)
	_tex = get_texture()


## si ricomincia da un'immagine vuota: chi teneva una Figura la richiede
func svuota(pixel_per_punto: float, pixel_per_unita: float) -> void:
	densita = maxf(0.5, pixel_per_punto)
	unita = maxf(0.25, pixel_per_unita)
	_figure.clear()
	_cifre.clear()
	_linee.clear()
	_tondi.clear()
	_ripiani.clear()
	_fondo = 0
	rifai()


## la si ridisegna com'è: dopo un ritorno in primo piano (nel web il contesto grafico può essersi perso)
func rifai() -> void:
	if not _chiesta:
		_chiesta = true
		_cuoci.call_deferred()


func _cuoci() -> void:
	_chiesta = false
	size = Vector2i(LARGA, maxi(64, ceili(_fondo / 64.0) * 64))
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_pittore.queue_redraw()
	cotture += 1


func _dipingi() -> void:
	_pittore.set(&"k", densita)
	for f: Figura in _figure.values():
		_pittore.draw_set_transform(f.regione.position + f.ancora)
		f.disegna.call(_pittore)


## il primo posto libero: a ripiani, di altezza simile
func _posto(d: Vector2i) -> Vector2i:
	for i: int in _ripiani.size():
		var r: Vector3i = _ripiani[i]
		if d.y <= r.z and d.y * 4 >= r.z * 3 and r.x + d.x <= LARGA:
			_ripiani[i].x += d.x
			return Vector2i(r.x, r.y)
	_ripiani.append(Vector3i(d.x, _fondo, d.y))
	_fondo += d.y
	return Vector2i(0, _fondo - d.y)


## la figura `chiave`: se non c'è la si aggiunge. `riquadro` è in punti attorno al punto d'ancora
func figura(chiave: String, riquadro: Rect2, disegna: Callable) -> Figura:
	var f: Figura = _figure.get(chiave)
	if f != null:
		return f
	f = Figura.new()
	var d: Vector2i = Vector2i((riquadro.size * densita).ceil()) + Vector2i(BORDO, BORDO) * 2
	f.regione = Rect2(Vector2(_posto(d)), Vector2(d))
	f.fonte = f.regione
	f.ancora = (-riquadro.position * densita).ceil() + Vector2(BORDO, BORDO)
	f.dove = -f.ancora / unita
	f.misura = Vector2(d) / unita
	f.disegna = disegna
	_figure[chiave] = f
	rifai()
	return f


## i colori dell'HUD sono scritti «dritti»: l'immagine è premoltiplicata, quindi qui si moltiplicano per la trasparenza
static func premolt(c: Color) -> Color:
	return c if c.a >= 1.0 else Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)


## `p` in unità del canvas del pezzo `su`; il riquadro cade su pixel interi
func timbra(su: CanvasItem, f: Figura, p: Vector2, colore: Color = Color.WHITE) -> void:
	su.draw_texture_rect_region(_tex, Rect2(((p + f.dove) * unita).round() / unita, f.misura), f.fonte, premolt(colore))


func timbra_girata(su: CanvasItem, f: Figura, p: Vector2, angolo: float, colore: Color = Color.WHITE, scala: float = 1.0) -> void:
	su.draw_set_transform(p, angolo, Vector2(scala, scala))
	su.draw_texture_rect_region(_tex, Rect2(f.dove, f.misura), f.fonte, premolt(colore))
	su.draw_set_transform(Vector2.ZERO)


## stira la parte piena di una figura su un riquadro (in unità): rettangoli, targhe a nove pezzi
func stira(su: CanvasItem, dove: Rect2, fonte: Rect2, colore: Color) -> void:
	su.draw_texture_rect_region(_tex, dove, fonte, premolt(colore))


## un rettangolo pieno, coi bordi sui pixel
func barra(su: CanvasItem, r: Rect2, colore: Color) -> void:
	var f: Figura = bianco()
	var a: Vector2 = (r.position * unita).round()
	var b: Vector2 = (r.end * unita).round().max(a + Vector2.ONE)
	stira(su, Rect2(a / unita, (b - a) / unita), f.fonte, colore)


func bianco() -> Figura:
	var f: Figura = _figure.get("bianco")
	if f == null:
		f = figura("bianco", Rect2(0, 0, 8, 8), func(p: Control) -> void: p.draw_rect(Rect2(Vector2.ZERO, Vector2(8, 8) * densita), Color.WHITE))
		f.fonte = Rect2(f.regione.position + f.ancora + Vector2(2, 2), Vector2(2, 2))
	return f


## la sezione di una linea di spessore `w` punti, lisciata sui due fianchi; `verticale` = lungo y invece che lungo x
func linea(w: float, verticale: bool) -> Figura:
	var come: Vector2i = Vector2i(roundi(w * 100.0), int(verticale))
	var f: Figura = _linee.get(come)
	if f != null:
		return f
	var chiave: String = "linea|%d|%d" % [come.x, come.y]
	var mezza: float = w / 2.0 + 1.0
	var lungo: Vector2 = Vector2(0, 1) if verticale else Vector2(1, 0)
	var r: Rect2 = Rect2(-mezza, 0, mezza * 2.0, 8) if verticale else Rect2(0, -mezza, 8, mezza * 2.0)
	# disegnata solo dentro il suo riquadro (8 punti per il lungo); se ne prende un pezzetto di mezzo, tutta la larghezza
	f = figura(chiave, r, func(p: Control) -> void: p.draw_line(Vector2.ZERO, lungo * 8.0 * densita, Color.WHITE, w * densita, true))
	var meta: Vector2 = (f.regione.position + f.ancora + lungo * 4.0 * densita).round()
	f.fonte = Rect2(f.regione.position.x, meta.y, f.regione.size.x, 2) if verticale else Rect2(meta.x, f.regione.position.y, 2, f.regione.size.y)
	_linee[come] = f
	return f


## un disco (spessore 0) o un anello bianco, da tingere
func tondo(r: float, spessore: float) -> Figura:
	var come: Vector2 = Vector2(r, spessore)
	var f: Figura = _tondi.get(come)
	if f == null:
		var e: float = r + spessore / 2.0 + 1.0
		f = figura("tondo|%.2f|%.2f" % [r, spessore], Rect2(-e, -e, e * 2.0, e * 2.0), func(p: Control) -> void:
			if spessore > 0.0:
				p.call(&"anello", Vector2.ZERO, r, Color.WHITE, spessore)
			else:
				p.call(&"disco", Vector2.ZERO, r, Color.WHITE))
		_tondi[come] = f
	return f


## una linea da `a` a `b` (unità), spessa `w` punti, con le estremità tagliate dritte; quelle dritte cadono sui pixel
func tratto(su: CanvasItem, a: Vector2, b: Vector2, colore: Color, w: float) -> void:
	if is_equal_approx(a.y, b.y):
		var f: Figura = linea(w, false)
		var y: float = roundf((a.y + f.dove.y) * unita) / unita
		stira(su, Rect2(Vector2(minf(a.x, b.x), y), Vector2(absf(b.x - a.x), f.misura.y)), f.fonte, colore)
	elif is_equal_approx(a.x, b.x):
		var f: Figura = linea(w, true)
		var x: float = roundf((a.x + f.dove.x) * unita) / unita
		stira(su, Rect2(Vector2(x, minf(a.y, b.y)), Vector2(f.misura.x, absf(b.y - a.y))), f.fonte, colore)
	else:
		var f: Figura = linea(w, false)
		su.draw_set_transform(a, a.angle_to_point(b))
		stira(su, Rect2(Vector2(0, f.dove.y), Vector2(a.distance_to(b), f.misura.y)), f.fonte, colore)
		su.draw_set_transform(Vector2.ZERO)


## una parola intera (già tradotta) col suo contorno scuro, centrata sull'ancora, da tingere
func parola(testo: String, corpo: int, font: Font, ombra: bool) -> Figura:
	var chiave: String = "p|%d|%d|%d|%s" % [corpo, font.get_instance_id(), int(ombra), testo]
	var f: Figura = _figure.get(chiave)
	if f != null:
		return f
	var px: int = roundi(corpo * densita)
	var l: float = font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var alto: float = font.get_ascent(px)
	var basso: float = font.get_descent(px)
	var o: float = 3.0 * densita if ombra else 0.0
	var penna: Vector2 = Vector2(-l / 2.0, (alto - basso) / 2.0).round()
	var r: Rect2 = Rect2(penna.x - o - 2.0, penna.y - alto - o - 2.0, l + o * 2.0 + 4.0, alto + basso + o * 2.0 + 4.0)
	return figura(chiave, Rect2(r.position / densita, r.size / densita), func(p: Control) -> void:
		if ombra:
			p.draw_string_outline(font, penna, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(3.0 * densita), Color(0, 0, 0, 0.6))
		p.draw_string(font, penna, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px))


func cifre(corpo: int, font: Font, pronte: String = "") -> Cifre:
	var chiave: int = corpo if font == TemaUI.titoli() else -corpo
	var c: Cifre = _cifre.get(chiave)
	if c == null:
		c = Cifre.new()
		c.corpo = corpo
		c.font = font
		var px: int = roundi(corpo * densita)
		c.mezzo = (font.get_ascent(px) - font.get_descent(px)) / 2.0 / unita
		_cifre[chiave] = c
	for i: int in pronte.length():
		_lettera(c, pronte.unicode_at(i))
	return c


func _lettera(c: Cifre, codice: int) -> void:
	if c.piene.has(codice):
		return
	var t: String = String.chr(codice)
	var font: Font = c.font
	var px: int = roundi(c.corpo * densita)
	var l: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var o: float = 3.0 * densita + 2.0
	var r: Rect2 = Rect2(-o, -font.get_ascent(px) - o, l + o * 2.0, font.get_ascent(px) + font.get_descent(px) + o * 2.0)
	r = Rect2(r.position / densita, r.size / densita)
	var id: String = "%d|%d|%d" % [c.corpo, font.get_instance_id(), codice]
	c.passi[codice] = l / unita
	c.contorni[codice] = figura("co|" + id, r, func(p: Control) -> void:
		p.draw_string_outline(font, Vector2.ZERO, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(3.0 * densita), Color(0, 0, 0, 0.6)))
	c.piene[codice] = figura("pi|" + id, r, func(p: Control) -> void:
		p.draw_string(font, Vector2.ZERO, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px))


func largo_cifre(testo: String, c: Cifre) -> float:
	var l: float = 0.0
	for i: int in testo.length():
		var u: int = testo.unicode_at(i)
		_lettera(c, u)
		l += c.passi[u]
	return l


## un numero centrato in `centro` (unità)
func scrivi(su: CanvasItem, testo: String, c: Cifre, centro: Vector2, colore: Color, ombra: bool) -> void:
	var p: Vector2 = Vector2(centro.x - largo_cifre(testo, c) / 2.0, centro.y + c.mezzo)
	p = (p * unita).round() / unita
	if ombra:
		var x: float = p.x
		for i: int in testo.length():
			var u: int = testo.unicode_at(i)
			timbra(su, c.contorni[u], Vector2(x, p.y), Color(1, 1, 1, colore.a))
			x += c.passi[u]
	var x2: float = p.x
	for i: int in testo.length():
		var u: int = testo.unicode_at(i)
		timbra(su, c.piene[u], Vector2(x2, p.y), colore)
		x2 += c.passi[u]
