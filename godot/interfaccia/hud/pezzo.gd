extends Control
## Base degli elementi dell'HUD. Si disegna in punti dello schermo: ogni misura si moltiplica per `k` (unità per punto),
## così linee e scritte restano nitide a ogni densità (un nodo ingrandito con `scale` le sfoca).

const CREMA := TemaUI.CREMA
const AMBRA := TemaUI.AMBRA
const CARTA := TemaUI.CARTA
const SPENTO := TemaUI.SPENTO
const NOTTE := TemaUI.NOTTE
const OTTONE := TemaUI.OTTONE
const SFARFALLIO: float = 0.6   ## secondi: quanto trema uno strumento nel momento in cui si rompe

var k: float = 1.0
var tondo: bool = false     ## l'ingombro è il cerchio inscritto, non il rettangolo
var tocco: bool = false     ## è un bersaglio da toccare (almeno 44 x 44 punti)
var guasto: float = -1.0    ## secondi da quando si è rotto; < 0 = sano


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


## si rompe (e resta rotto) o torna sano
func rompi(si: bool) -> void:
	if si != (guasto >= 0.0):
		guasto = 0.0 if si else -1.0
		queue_redraw()


## lo fa avanzare l'HUD: finché dura lo sfarfallio si ridisegna, poi resta fermo
func invecchia(delta: float) -> void:
	if guasto >= 0.0 and guasto < SFARFALLIO:
		guasto += delta
		queue_redraw()


## durante lo sfarfallio lo schermo va e viene
func lampo() -> bool:
	return guasto >= 0.0 and guasto < SFARFALLIO and int(guasto * 14.0) % 2 == 0


## il vetro incrinato: un punto d'urto, le crepe che partono e due che le legano
func incrinature(c: Vector2, r: float) -> void:
	var urto: Vector2 = c + Vector2(-0.28, -0.22) * r
	var capi: Array[Vector2] = [Vector2(0.95, -0.3), Vector2(0.55, 0.82), Vector2(-0.35, 0.93), Vector2(-0.98, 0.15), Vector2(-0.6, -0.8), Vector2(0.2, -0.97)]
	var gomiti: PackedVector2Array = PackedVector2Array()
	for i: int in capi.size():
		var fine: Vector2 = c + capi[i] * r
		var mezzo: Vector2 = urto.lerp(fine, 0.45) + (fine - urto).orthogonal() * (0.13 if i % 2 == 0 else -0.1)
		gomiti.append(mezzo)
		spezzata(PackedVector2Array([urto, mezzo, fine]), Color(0, 0, 0, 0.75), 2.6)
		spezzata(PackedVector2Array([urto, mezzo, fine]), Color(1, 1, 1, 0.8), 1.1)
	for coppia: Vector2i in [Vector2i(0, 1), Vector2i(3, 4)]:
		linea(gomiti[coppia.x], gomiti[coppia.y], Color(1, 1, 1, 0.5), 0.8)
	disco(urto, r * 0.06, Color(1, 1, 1, 0.85))


## la misura del pezzo in punti
func dim() -> Vector2:
	return size / k


func disco(c: Vector2, r: float, colore: Color) -> void:
	draw_circle(c * k, r * k, colore, true, -1.0, true)


func anello(c: Vector2, r: float, colore: Color, spessore: float = 1.0) -> void:
	draw_arc(c * k, r * k, 0.0, TAU, 64, colore, spessore * k, true)


func arco(c: Vector2, r: float, da: float, a: float, colore: Color, spessore: float) -> void:
	draw_arc(c * k, r * k, da, a, 24, colore, spessore * k, true)


func linea(a: Vector2, b: Vector2, colore: Color, spessore: float = 1.0) -> void:
	draw_line(a * k, b * k, colore, spessore * k, true)


func rett(r: Rect2, colore: Color, pieno: bool = true, spessore: float = 1.0) -> void:
	if pieno:
		draw_rect(Rect2(r.position * k, r.size * k), colore)
	else:
		draw_rect(Rect2(r.position * k, r.size * k), colore, false, spessore * k)


## poligono pieno col bordo lisciato; `bordo` trasparente = bordo dello stesso colore
func poli(punti: PackedVector2Array, colore: Color, bordo: Color = Color.TRANSPARENT, spessore: float = 1.0) -> void:
	var p: PackedVector2Array = Transform2D.IDENTITY.scaled(Vector2(k, k)) * punti
	draw_colored_polygon(p, colore)
	p.append(p[0])
	draw_polyline(p, colore if bordo.a == 0.0 else bordo, spessore * k, true)


func spezzata(punti: PackedVector2Array, colore: Color, spessore: float) -> void:
	draw_polyline(Transform2D.IDENTITY.scaled(Vector2(k, k)) * punti, colore, spessore * k, true)


func largo(testo: String, corpo: int, font: Font) -> float:
	return font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(corpo * k)).x / k


## il corpo più grande, da `corpo` a 11 punti, con cui il testo sta in `massimo`; -1 se non basta
func corpo_per(testo: String, font: Font, corpo: int, massimo: float) -> int:
	for c: int in range(corpo, int(TemaUI.CORPO_MINIMO) - 1, -1):
		if largo(testo, c, font) <= massimo:
			return c
	return -1


## scritta centrata, col contorno scuro che la tiene leggibile su cielo e mare; si rimpicciolisce fino a 11 punti
func scritta(testo: String, centro: Vector2, corpo: int, colore: Color, massimo: float = 10000.0, font: Font = null,
		ombra: bool = true) -> void:
	var f: Font = TemaUI.titoli() if font == null else font
	var c: int = corpo_per(testo, f, corpo, massimo)
	var px: int = roundi((c if c > 0 else int(TemaUI.CORPO_MINIMO)) * k)
	var l: float = f.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p: Vector2 = Vector2(centro.x * k - l / 2.0, centro.y * k + (f.get_ascent(px) - f.get_descent(px)) / 2.0).round()
	if ombra:
		draw_string_outline(f, p, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(3.0 * k), Color(0, 0, 0, 0.6 * colore.a))
	draw_string(f, p, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colore)


## targhetta blu notte col filo di carta
func targa(r: Rect2, raggio: float = 6.0, alfa: float = 0.55) -> void:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(NOTTE, alfa)
	s.set_corner_radius_all(roundi(raggio * k))
	s.border_color = Color(CARTA, 0.28)
	s.set_border_width_all(maxi(1, roundi(k)))
	s.shadow_color = Color(0, 0, 0, 0.22)
	s.shadow_size = roundi(4.0 * k)
	draw_style_box(s, Rect2(r.position * k, r.size * k))


## testi che non stanno nemmeno a 11 punti (per la prova della disposizione)
func testi_stretti() -> PackedStringArray:
	return PackedStringArray()
