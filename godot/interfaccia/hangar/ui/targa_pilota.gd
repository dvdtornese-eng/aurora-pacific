class_name TargaPilota
extends Button
## La targa del pilota in alto a sinistra: stemma, nome, stelle prese sulle stelle che ci sono e la barra che si riempie.
## Si tocca e apre il libretto del pilota.

const ORO: Color = Color(1.0, 0.82, 0.44)   ## la barra: oro, non l'ambra piena di VOLA

var nome: Label = KitMenu.etichetta()
var conto_stelle: Label = KitMenu.etichetta("", TemaUI.CREMA)
var stella: StellaUI = StellaUI.new(true, 12.0)
var quota: float = 0.0:      ## stelle prese su tutte, da 0 a 1
	set(v):
		quota = clampf(v, 0.0, 1.0)
		queue_redraw()

var _stemma: Texture2D = load("res://interfaccia/hangar/ui/segni/pilota.svg") as Texture2D
var _p: float = 1.0


func _init() -> void:
	name = "pilota"
	focus_mode = Control.FOCUS_ALL
	set_meta(&"genere", "targa")
	pressed.connect(KitMenu.suono.bind(&"clic"))
	nome.name = "Nome"
	conto_stelle.name = "Stelle"
	add_child(nome)
	add_child(stella)
	add_child(conto_stelle)


## dove sta lo stemma e quanto spazio resta alle scritte
func _lato_stemma() -> float:
	return minf(size.y - 12.0 * _p, 38.0 * _p)


func disponi(p: float, chi: String) -> void:
	_p = p
	KitMenu.vesti(self, p)
	var lato: float = _lato_stemma()
	var x: float = 10.0 * p + lato + 8.0 * p
	var largo: float = maxf(1.0, size.x - x - 10.0 * p)
	KitMenu.adatta(nome, chi, TemaUI.forte(), 17.0, largo, p)
	nome.clip_text = true
	nome.position = Vector2(x, 4.0 * p)
	nome.size = Vector2(largo, 20.0 * p)
	stella.custom_minimum_size = Vector2(12.0, 12.0) * p
	stella.size = Vector2(12.0, 12.0) * p
	stella.position = Vector2(x, 25.0 * p)
	KitMenu.adatta(conto_stelle, conto_stelle.text, TemaUI.note(), 13.0, largo - 17.0 * p, p)
	conto_stelle.clip_text = true
	conto_stelle.position = Vector2(x + 17.0 * p, 23.0 * p)
	conto_stelle.size = Vector2(largo - 17.0 * p, 16.0 * p)
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0:
		return
	var p: float = _p
	var lato: float = _lato_stemma()
	var centro: Vector2 = Vector2(10.0 * p + lato * 0.5, size.y * 0.5)
	var r: float = lato * 0.5
	var rombo: PackedVector2Array = [centro + Vector2(0, -r), centro + Vector2(r, 0), centro + Vector2(0, r), centro + Vector2(-r, 0)]
	draw_colored_polygon(rombo, Color(TemaUI.INCHIOSTRO, 0.95))
	rombo.append(rombo[0])
	draw_polyline(rombo, ORO, maxf(1.0, 1.6 * p), true)
	var segno: float = lato * 0.52
	draw_texture_rect(_stemma, Rect2(centro - Vector2(segno, segno) * 0.5, Vector2(segno, segno)), false, TemaUI.CREMA)
	# la barra delle stelle, inclinata come la targa
	var x0: float = 10.0 * p + lato + 8.0 * p
	var x1: float = size.x - 12.0 * p
	var y: float = size.y - 10.0 * p
	var alta: float = 4.0 * p
	var piega: float = alta * 0.6
	_barra(x0, x1, y, alta, piega, Color(TemaUI.CARTA, 0.20))
	if quota > 0.0:
		_barra(x0, x0 + maxf(alta, (x1 - x0) * quota), y, alta, piega, ORO)


func _barra(da: float, a: float, y: float, alta: float, piega: float, colore: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(da + piega, y), Vector2(a + piega, y), Vector2(a, y + alta), Vector2(da, y + alta)]), colore)
