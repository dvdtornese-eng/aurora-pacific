extends Control
## L'HUD di volo. Solo gli elementi ammessi sopra la scena (blocco 44 di prova-regressioni.mjs): contatori, strumenti,
## barre, pulsanti, minimappa, radio. Nessun cartello: le notizie le dice la radio.
##
## Ogni elemento è ancorato a un angolo, a un lato o al centro di AreaSicura (lo schermo meno tacca e barra Home).

const Pezzo := preload("res://pezzi/pezzo.gd")
const Pulsante := preload("res://pezzi/pulsante.gd")
const Tondo := preload("res://pezzi/tondo.gd")
const Contatori := preload("res://pezzi/contatori.gd")
const Strumento := preload("res://pezzi/strumento.gd")
const Minimappa := preload("res://pezzi/minimappa.gd")
const Radio := preload("res://pezzi/radio.gd")
const Stick := preload("res://pezzi/stick.gd")

const BASE_ORDINI: PackedStringArray = ["COVER", "ATTACK", "FORM UP"]
## nome -> [chiave del testo, diametro, corpo, colore]
const GRUPPO: Dictionary = {
	"FUOCO": ["FIRE", 96, 16, Color(1.0, 0.45, 0.3, 0.95)],
	"TURBO": ["BOOST", 68, 13, Color(0.95, 0.9, 0.78, 0.7)],
	"FRENO": ["BRAKE", 62, 12, Color(0.95, 0.9, 0.78, 0.7)],
	"manovra": ["EVADE", 64, 12, Color(0.47, 0.78, 1.0, 0.85)],
	"carrello": ["GEAR", 50, 10, Color(0.59, 0.88, 0.51, 0.85)],
	"ordini": ["COVER", 56, 10, Color(0.47, 0.78, 1.0, 0.85)],
	"bomba": ["BOMB", 56, 9, Color(1.0, 0.71, 0.24, 0.85)],
	"grappolo": ["CLUSTER", 56, 9, Color(1.0, 0.71, 0.24, 0.85)],
	"razzi": ["ROCKETS", 56, 9, Color(1.0, 0.71, 0.24, 0.85)],
	"vista": ["VIEW", 44, 10, Color(0.95, 0.9, 0.78, 0.6)],
	"dietro": ["LOOK BACK", 54, 9, Color(0.95, 0.9, 0.78, 0.6)],
}
const RADIO_PROVA: Array = [
	["RED TWO", "Red Two on your wing, Leader.", false],
	["MIDWAY", "More bandits closing from the east.", false],
	["RED TWO", "Watch your ammo, Leader, you're running low!", false],
]

var dimensioni: Vector2 = Vector2(390, 844)
var sicura: Array = [47.0, 0.0, 34.0, 0.0]   # alto, destra, basso, sinistra (pt)
var con_tocco: bool = true
var mancino: bool = false
var lingua: String = "it"
var testi: Dictionary = {}
var area: Control
var stick: Stick


func _ready() -> void:
	Pezzo.prepara_font()
	testi = JSON.parse_string(FileAccess.get_file_as_string("res://testi.json"))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	area = $AreaSicura
	stick = $Stick
	stick.size = Vector2(128, 128)
	stick.visible = false
	var comandi: Node = get_node_or_null("/root/Comandi")
	if comandi != null:
		comandi.stick_cambiato.connect(_su_stick)
		comandi.pulsante_cambiato.connect(_su_pulsante)


func t(chiave: String) -> String:
	return str((testi[lingua] as Dictionary).get(chiave, chiave))


func _su_stick(visibile: bool, origine: Vector2, pomello: Vector2) -> void:
	stick.visible = visibile
	stick.position = origine - global_position - stick.size / 2.0
	stick.pomello = pomello
	stick.queue_redraw()


func _su_pulsante(nome: String, premuto: bool) -> void:
	var p: Control = pezzo(nome)
	if p != null:
		p.set("premuto", premuto)
		p.queue_redraw()


func pezzo(nome: String) -> Control:
	return area.get_node_or_null(nome) as Control


## I bersagli da toccare, per Comandi.
func pulsanti() -> Dictionary:
	var mappa: Dictionary = {}
	for c: Node in area.get_children():
		var p: Pezzo = c as Pezzo
		if p != null and p.tocco:
			mappa[String(p.name)] = p
	return mappa


## Gli elementi visibili della disposizione fissa.
func elementi() -> Array[Pezzo]:
	var v: Array[Pezzo] = []
	for c: Node in area.get_children():
		if c is Pezzo and (c as Pezzo).visible:
			v.append(c as Pezzo)
	return v


func _nodo(nome: String, tipo: GDScript) -> Control:
	var n: Control = pezzo(nome)
	if n == null:
		n = tipo.new()
		n.name = nome
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		area.add_child(n)
	n.visible = true
	return n


## Ancora `n` al punto (ax, ay) di AreaSicura: `r` è il rettangolo voluto nelle coordinate dell'area.
func _ancora(n: Control, r: Rect2, ax: float, ay: float, specchia: bool) -> void:
	var w: float = area.size.x
	if specchia:
		r.position.x = w - r.position.x - r.size.x
		ax = 1.0 - ax
	var p: Vector2 = Vector2(w * ax, area.size.y * ay)
	n.anchor_left = ax
	n.anchor_right = ax
	n.anchor_top = ay
	n.anchor_bottom = ay
	n.offset_left = r.position.x - p.x
	n.offset_top = r.position.y - p.y
	n.offset_right = r.end.x - p.x
	n.offset_bottom = r.end.y - p.y
	n.queue_redraw()


func disponi() -> void:
	position = Vector2.ZERO
	size = dimensioni
	var alto: float = maxf(10.0, sicura[0])
	var destra: float = maxf(14.0, sicura[1])
	var basso: float = maxf(16.0, sicura[2])
	var sinistra: float = maxf(14.0, sicura[3])
	var basso_corto: bool = dimensioni.y < 500.0 and dimensioni.x > dimensioni.y   # telefono girato
	var in_piedi: bool = con_tocco and dimensioni.y > dimensioni.x and dimensioni.x < 500.0
	var piccolo: bool = minf(dimensioni.x, dimensioni.y) < 500.0
	area.anchor_left = 0.0
	area.anchor_top = 0.0
	area.anchor_right = 1.0
	area.anchor_bottom = 1.0
	area.offset_left = sinistra
	area.offset_top = alto
	area.offset_right = -destra
	area.offset_bottom = -basso
	var W: float = area.size.x
	var H: float = area.size.y
	# mancino: comandi, carta e radio si specchiano; col telefono girato anche gli angoli in alto
	var sp: bool = mancino
	var sp_alto: bool = mancino and basso_corto

	# ---- in alto: tre tondi e i contatori ----
	var nomi_tondi: PackedStringArray = ["visuale", "musica", "pausa"]
	for i: int in 3:
		var t1: Tondo = _nodo(nomi_tondi[i], Tondo)
		t1.icona = nomi_tondi[i]
		_ancora(t1, Rect2(W - 148.0 + i * 52.0, 0.0, 44.0, 44.0), 1.0, 0.0, sp_alto)
	var cont: Contatori = _nodo("contatori", Contatori)
	var largo_c: float = minf(340.0, W - 148.0 - 10.0)
	cont.voci = [[t("ZEROS"), "3/8"], [t("TIME"), "1:24.6"], [t("GROUND"), "1/5"], [t("GUNS"), ""]]
	cont.etichette = {"LOAD": t("LOAD"), "FUEL": t("FUEL"), "AMMO": t("AMMO"), "SERVICE": t("SERVICE")}
	_ancora(cont, Rect2(0.0, 0.0, largo_c, Contatori.altezza(largo_c)), 0.0, 0.0, sp_alto)

	# ---- in basso a destra: il gruppo del pollice (solo dove si tocca) ----
	# (distanza dal bordo destro, distanza dal basso) dell'angolo in basso a destra di ogni pulsante
	var posti: Dictionary = {
		"FUOCO": Vector2(0, 0), "TURBO": Vector2(104, 44), "FRENO": Vector2(20, 110), "manovra": Vector2(100, 122),
		"carrello": Vector2(180, 110) if in_piedi else Vector2(180, 52),
		"ordini": Vector2(86, 192), "dietro": Vector2(24, 182),
		"bomba": Vector2(0, 252) if basso_corto else Vector2(0, 262),
		"grappolo": Vector2(60, 252) if basso_corto else Vector2(0, 324),
		"razzi": Vector2(120, 252) if basso_corto else Vector2(0, 386),
		"vista": Vector2(174, 178) if in_piedi else Vector2(clampf(dimensioni.x / 2.0 - 182.0, 150.0, 180.0), 0),
	}
	for nome: String in GRUPPO:
		var d: Array = GRUPPO[nome]
		var b: Pulsante = _nodo(nome, Pulsante)
		b.testo = t(d[0])
		b.corpo = d[2]
		b.colore = d[3]
		b.mirino = nome == "FUOCO"
		b.carica = 0.7 if nome == "manovra" else -1.0
		b.conta = {"bomba": 2, "grappolo": 1, "razzi": 6}.get(nome, -1)
		var dim: float = d[1]
		var q: Vector2 = posti[nome]
		_ancora(b, Rect2(W - q.x - dim, H - q.y - dim, dim, dim), 1.0, 1.0, sp)
		b.visible = con_tocco

	# ---- in basso: i tre strumenti ----
	var rq: float = 27.0 if in_piedi else (34.0 if piccolo else 42.0)
	var dq: float = ceilf(rq * 2.2)
	var passo: float = dq + (3.0 if in_piedi else 6.0)
	var nomi_s: PackedStringArray = ["kmh", "hdg", "alt"]
	var valori: Array[float] = [412.0, 87.0, 850.0]
	for i: int in 3:
		var s: Strumento = _nodo(nomi_s[i], Strumento)
		s.tipo = nomi_s[i]
		s.valore = valori[i]
		s.rosa = {"de": "NOSW", "ja": "北東南西", "pt": "NLSO", "en": "NESW"}.get(lingua, "NESO")
		if in_piedi:
			_ancora(s, Rect2(i * passo, H - dq, dq, dq), 0.0, 1.0, sp)
		else:
			# centrati sullo schermo, non sull'area: con una tacca da un lato solo restano in mezzo
			var cx: float = dimensioni.x / 2.0 - sinistra
			_ancora(s, Rect2(cx + (i - 1) * passo - dq / 2.0, H - dq, dq, dq), 0.5, 1.0, false)

	# ---- la carta in basso a sinistra e la radio sopra ----
	var carta: Minimappa = _nodo("carta", Minimappa)
	var rm: float = 58.0 if in_piedi else (56.0 if piccolo else roundf(clampf(minf(dimensioni.x, dimensioni.y) * 0.14, 100.0, 124.0)))
	carta.raggio = rm
	var dm: Vector2 = Vector2(2.0 * rm + 8.0, 2.0 * rm + 24.0)
	var fondo_carta: float = H - dq - 6.0 if in_piedi else H
	_ancora(carta, Rect2(0.0, fondo_carta - dm.y, dm.x, dm.y), 0.0, 1.0, sp)

	var radio: Radio = _nodo("radio", Radio)
	radio.corpo = 13 if piccolo else 15
	radio.messaggi = []
	for m: Array in RADIO_PROVA:
		radio.messaggi.append([m[0], t(m[1]), m[2]])
	var lr: float = minf(34.0 * 0.6 * 13.0 if piccolo else 42.0 * 0.6 * 14.0, W * 0.64)
	var fondo_radio: float = fondo_carta - dm.y - 6.0
	if in_piedi:
		fondo_radio = H - 268.0   # sopra il gruppo del pollice, come nel gioco
	var hr: float = 112.0 if piccolo else 130.0
	_ancora(radio, Rect2(0.0, fondo_radio - hr, lr, hr), 0.0, 1.0, sp)

	# ---- il posto di mitragliere: solo il numero, sopra il mirino ----
	var posto: Pulsante = _nodo("posto", Pulsante)
	posto.tondo = false
	posto.testo = "2/4"
	posto.corpo = 15
	var cp: Vector2 = Vector2(dimensioni.x / 2.0 - sinistra, dimensioni.y / 2.0 - alto - 104.0)
	_ancora(posto, Rect2(cp - Vector2(32, 22), Vector2(64, 44)), 0.5, 0.5, false)
