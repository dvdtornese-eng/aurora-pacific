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
## il «vetro scuro» dei pannelli che parlano in volo (obiettivo e radio): inchiostro velato, filo sottile, testo bianco caldo
const VELO_VETRO: float = 0.68
const BIANCO_CALDO: Color = TemaUI.CREMA

var k: float = 1.0
var tela: TelaHud = null    ## l'immagine comune; il suo pittore non ne ha
var tondo: bool = false     ## l'ingombro è il cerchio inscritto, non il rettangolo
var tocco: bool = false     ## è un bersaglio da toccare (almeno 44 x 44 punti)
var guasto: float = -1.0    ## secondi da quando si è rotto; < 0 = sano


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


## registra nell'immagine comune ciò che il pezzo può mostrare, così in volo non si ridisegna più
func cataloga() -> void:
	pass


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


# ---------------------------------------------------------------- riquadri presi dall'immagine comune (in punti)

## una figura disegnata coi metodi di sotto attorno a (0, 0); `r` è il suo ingombro
func figura(chiave: String, r: Rect2, disegna: Callable) -> TelaHud.Figura:
	return tela.figura(chiave, r, disegna)


func tondo_figura(r: float) -> TelaHud.Figura:
	return tela.tondo(r, 0.0)


func anello_figura(r: float, spessore: float) -> TelaHud.Figura:
	return tela.tondo(r, spessore)


func crepe_figura(r: float) -> TelaHud.Figura:
	return figura("crepe|%.2f" % r, Rect2(-r - 2.0, -r - 2.0, r * 2.0 + 4.0, r * 2.0 + 4.0), func(p: Control) -> void:
		p.call(&"incrinature", Vector2.ZERO, r))


func timbro(f: TelaHud.Figura, c: Vector2, colore: Color = Color.WHITE) -> void:
	tela.timbra(self, f, c * k, colore)


func girato(f: TelaHud.Figura, c: Vector2, angolo: float, colore: Color = Color.WHITE, scala: float = 1.0) -> void:
	tela.timbra_girata(self, f, c * k, angolo, colore, scala)


func tondo_pieno(c: Vector2, r: float, colore: Color) -> void:
	timbro(tondo_figura(r), c, colore)


func cerchio_vuoto(c: Vector2, r: float, colore: Color, spessore: float) -> void:
	timbro(anello_figura(r, spessore), c, colore)


func barra(r: Rect2, colore: Color) -> void:
	tela.barra(self, Rect2(r.position * k, r.size * k), colore)


func cornice(r: Rect2, colore: Color, spessore: float) -> void:
	var m: float = spessore / 2.0
	barra(Rect2(r.position.x - m, r.position.y - m, r.size.x + spessore, spessore), colore)
	barra(Rect2(r.position.x - m, r.end.y - m, r.size.x + spessore, spessore), colore)
	barra(Rect2(r.position.x - m, r.position.y + m, spessore, r.size.y - spessore), colore)
	barra(Rect2(r.end.x - m, r.position.y + m, spessore, r.size.y - spessore), colore)


func tratto(a: Vector2, b: Vector2, colore: Color, spessore: float = 1.0) -> void:
	tela.tratto(self, a * k, b * k, colore, spessore)


## la targa di `targa()`, presa a nove pezzi: serve a ogni misura con una figura sola
func targa_figura(raggio: float, alfa: float, di_vetro: bool = false) -> TelaHud.Figura:
	var lato: float = raggio * 2.0 + 4.0
	return figura("targa|%.2f|%.2f|%d" % [raggio, alfa, int(di_vetro)], Rect2(-6, -6, lato + 12.0, lato + 12.0), func(p: Control) -> void:
		p.call(&"vetro" if di_vetro else &"targa", Rect2(0, 0, lato, lato), raggio, alfa))


func lastra(r: Rect2, raggio: float = 6.0, alfa: float = 0.55, di_vetro: bool = false) -> void:
	raggio = minf(raggio, minf(r.size.x, r.size.y) / 2.0)
	var f: TelaHud.Figura = targa_figura(raggio, alfa, di_vetro)
	# pixel: quanto prende ogni angolo (ombra compresa) nell'immagine e sullo schermo
	var angolo: float = f.ancora.x + roundf(raggio * tela.densita)
	var u: float = tela.unita
	var a: Vector2 = (r.position * k * u).round() - f.ancora
	var b: Vector2 = (r.end * k * u).round() + f.ancora
	var x: PackedFloat32Array = [0.0, angolo, f.regione.size.x - angolo, f.regione.size.x]
	var y: PackedFloat32Array = [0.0, angolo, f.regione.size.y - angolo, f.regione.size.y]
	var qx: PackedFloat32Array = [a.x, a.x + angolo, b.x - angolo, b.x]
	var qy: PackedFloat32Array = [a.y, a.y + angolo, b.y - angolo, b.y]
	for i: int in 3:
		for j: int in 3:
			var d: Rect2 = Rect2(qx[i], qy[j], qx[i + 1] - qx[i], qy[j + 1] - qy[j])
			if d.size.x > 0.0 and d.size.y > 0.0:
				tela.stira(self, Rect2(d.position / u, d.size / u), Rect2(f.regione.position + Vector2(x[i], y[j]), Vector2(x[i + 1] - x[i], y[j + 1] - y[j])), Color.WHITE)


## come `scritta`, per le parole: la parola intera sta nell'immagine
func parola(testo: String, centro: Vector2, corpo: int, colore: Color, massimo: float = 10000.0, font: Font = null,
		ombra: bool = true) -> void:
	var f: Font = TemaUI.titoli() if font == null else font
	var c: int = corpo_per(testo, f, corpo, massimo)
	timbro(tela.parola(testo, c if c > 0 else int(TemaUI.CORPO_MINIMO), f, ombra), centro, colore)


## le lettere dei numeri a un corpo; `pronte` le mette subito nell'immagine. Di solito a stencil (i quadranti)
func cifre(corpo: int, pronte: String = "", font: Font = null) -> TelaHud.Cifre:
	return tela.cifre(corpo, TemaUI.titoli() if font == null else font, pronte)


## come `scritta`, per i numeri che cambiano
func numero(testo: String, centro: Vector2, corpo: int, colore: Color, ombra: bool = true, font: Font = null) -> void:
	tela.scrivi(self, testo, cifre(corpo, "", font), centro * k, colore, ombra)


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
func targa(r: Rect2, raggio: float = 6.0, alfa: float = 0.55, visibile: float = 1.0) -> void:
	draw_style_box(stile_targa(k, raggio, alfa, visibile), Rect2(r.position * k, r.size * k))


## visibile: 1 = intera, 0 = sparita, bordo e ombra compresi (se no, sfumata la scritta, resterebbe una cornice vuota)
static func stile_targa(punto: float, raggio: float, alfa: float, visibile: float) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(NOTTE, alfa * visibile)
	s.set_corner_radius_all(roundi(raggio * punto))
	s.border_color = Color(CARTA, 0.28 * visibile)
	s.set_border_width_all(maxi(1, roundi(punto)))
	s.shadow_color = Color(0, 0, 0, 0.22 * visibile)
	s.shadow_size = roundi(4.0 * punto)
	return s


## il pannello di vetro scuro; `visibile` come in `targa()`
func vetro(r: Rect2, raggio: float = 6.0, alfa: float = VELO_VETRO, visibile: float = 1.0) -> void:
	draw_style_box(stile_vetro(k, raggio, alfa, visibile), Rect2(r.position * k, r.size * k))


static func stile_vetro(punto: float, raggio: float, alfa: float, visibile: float) -> StyleBoxFlat:
	var s: StyleBoxFlat = stile_targa(punto, raggio, alfa, visibile)
	s.bg_color = Color(TemaUI.INCHIOSTRO, alfa * visibile)
	s.border_color = Color(BIANCO_CALDO, 0.16 * visibile)
	return s


## testi che non stanno nemmeno a 11 punti (per la prova della disposizione)
func testi_stretti() -> PackedStringArray:
	return PackedStringArray()
