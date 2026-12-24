extends "res://interfaccia/hud/pezzo.gd"
## La salute di chi gioca: la sagoma di un aereo, la barra e quanto resta su cento. Si accende quando lo colpiscono e, sotto un
## quarto, pulsa. Davide, 23/12: «prevedi anche una mia barra nella schermata che mi indichi come sto».

const ALTA: float = 15.0
const AVVISO_S: float = 0.45
const BASSA: float = 0.25
const CORPO: int = 13

var salute: float = -1.0       ## -1 = il nucleo non la dice: la barra non si mostra
var colpi: int = 0             ## colpi presi finora: quando crescono la barra lampeggia, anche se i danni sono spenti
var avviso: float = 0.0         ## secondi che restano al avviso
var _fase: int = 0


func metti(sal: float, presi: int, tempo: float, delta: float) -> void:
	var l: float = AVVISO_S if presi > colpi else maxf(0.0, avviso - delta)
	colpi = presi
	var fase: int = int(tempo * 3.0) % 2 if sal >= 0.0 and sal <= BASSA else 0
	if sal != salute or l != avviso or fase != _fase:
		salute = sal
		avviso = l
		_fase = fase
		queue_redraw()


func colore() -> Color:
	return TemaUI.amico()      # la salute nostra è blu, come gli amici (Davide, 24/12): quando è poca lampeggia


func _aeroplano() -> TelaHud.Figura:
	return figura("mio_aereo", Rect2(-10, -9, 20, 18), func(p: Control) -> void:
		p.call(&"linea", Vector2(0, -7), Vector2(0, 7), Color.WHITE, 2.4)
		p.call(&"linea", Vector2(-8, -1), Vector2(8, -1), Color.WHITE, 2.4)
		p.call(&"linea", Vector2(-3.5, 6), Vector2(3.5, 6), Color.WHITE, 1.8))


func cataloga() -> void:
	targa_figura(ALTA / 2.0, 0.4)
	_aeroplano()
	cifre(CORPO, "0123456789%")


func _draw() -> void:
	if salute < 0.0:
		return
	var d: Vector2 = dim()
	lastra(Rect2(Vector2.ZERO, d), d.y / 2.0, 0.4)
	timbro(_aeroplano(), Vector2(14.0, d.y / 2.0), CREMA)
	var barretta: Rect2 = Rect2(27.0, d.y / 2.0 - 4.0, d.x - 27.0 - 40.0, 8.0)
	barra(barretta, Color(0, 0, 0, 0.55))
	if salute > 0.0:
		barra(Rect2(barretta.position, Vector2(maxf(2.0, barretta.size.x * clampf(salute, 0.0, 1.0)), 8.0)), Color(colore(), 1.0 if _fase == 0 else 0.45))
	numero("%d%%" % roundi(clampf(salute, 0.0, 1.0) * 100.0), Vector2(d.x - 21.0, d.y / 2.0), CORPO, CREMA)
	if avviso > 0.0:
		cornice(barretta.grow(2.0), Color(TemaUI.ROSSO, avviso / AVVISO_S), 1.5)
