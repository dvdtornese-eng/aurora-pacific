class_name MappaIntera
extends "res://interfaccia/hud/pezzo.gd"
## La mappa a tutto schermo della Battaglia aperta (Davide, 29/12: «se la ingrandisco devo proprio vedere la mappa a tutto schermo» e il
## gioco si ferma). Nord in alto, tutta la zona di battaglia, il bordo oltre cui l'aereo non va, la quota massima, tutti i mezzi con gli
## stessi segni che in volo. È una fotografia: il gioco è in pausa, si disegna una volta sola. Un tocco la chiude; finché svanisce il
## gioco resta fermo, così chi vola ritrova la scena prima di riprendere i comandi.

signal chiusa
signal modifica          ## toccato «Modifica la scena»

const Minimappa := preload("res://interfaccia/hud/minimappa.gd")
const Strumento := preload("res://interfaccia/hud/strumento.gd")
const SORDO_S: float = 0.35      ## s: appena aperta i tocchi non contano (è ancora il dito che l'ha aperta)
const ENTRA_S: float = 0.18
const ESCE_S: float = 0.4
const ORLO: float = 8.0          ## punti fra il bordo della zona e quello dello schermo sicuro
const VOCE: float = 21.0         ## punti: una riga della legenda
const PASSO_RILIEVO: float = 2400.0   ## il chiaroscuro del terreno, come su una carta di questa portata
## punti: aereo, nave, ciò che sta a terra
const MISURE: Array[float] = [5.0, 6.5, 3.0]
const VICINE: float = 20.0       ## punti: mete più vicine di così hanno un anello solo
const SOTTO_LUOGO: float = 22.0  ## punti fra il posto e il suo nome
const MARE: Color = Color(0.055, 0.13, 0.19)

var area: Rect2 = Rect2()              ## area sicura in punti
var col_dito: bool = true
var centro: Vector2 = Vector2.ZERO     ## la zona di battaglia (x, z), e fin dove si vola
var raggio: float = 10000.0
var tetto: float = 0.0                 ## m; 0 = nessun limite di quota
var qui: Vector2 = Vector2.ZERO
var avanti: Vector2 = Vector2(0, -1)
var contatti: Array[Dictionary] = []   ## { pos (x, z), chi (Minimappa.NEMICO…), genere (Segni.Genere) }
var fronti: Array[Dictionary] = []     ## gli obiettivi A-D, come in Obiettivi
var fronte: String = ""
var mete: PackedVector2Array = []      ## nelle missioni, dove andare e che cosa colpire o difendere: un anello ambra
var luoghi: Array = []                 ## nomi scritti nello scenario: { nome, pos [x, z] }
var piste: Array[PackedVector2Array] = []
var in_chiusura: bool = false
var regia: bool = false                 ## sul sito, nella Battaglia aperta: c'è il tasto che porta alla Regia
var _terra: ColorRect = ColorRect.new()
var _fuori: ShaderMaterial = null      ## il terreno della carta piccola, coi suoi rilievi
var _t: float = 0.0
var _c: Vector2 = Vector2.ZERO         ## il centro della zona sullo schermo, in punti
var _r: float = 100.0                  ## e il suo raggio


func _init() -> void:
	super()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_terra.show_behind_parent = true
	_terra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_terra.color = MARE
	add_child(_terra)


## il terreno è quello già pronto della carta piccola
func metti_terra(carta: Minimappa) -> void:
	piste = carta.piste
	if carta.con_mappa():
		_fuori = (carta.terra.material as ShaderMaterial).duplicate() as ShaderMaterial
		_terra.material = _fuori


func _ready() -> void:
	modulate.a = 0.0
	disponi()


func disponi() -> void:
	size = get_viewport_rect().size
	_terra.size = size
	var d: Vector2 = dim()
	_r = minf(area.size.x, area.size.y) / 2.0 - ORLO
	_c = area.get_center()
	if in_piedi():                      # sotto ci vanno la legenda e la scritta per chiudere
		_c.y = area.position.y + maxf(_r + ORLO, (area.size.y - _alta_legenda()) / 2.0)
	var al_punto: float = raggio / _r
	if _fuori != null:
		var mezzo: Vector2 = d / 2.0 * al_punto
		_fuori.set_shader_parameter(&"qui", centro + (d / 2.0 - _c) * al_punto)
		_fuori.set_shader_parameter(&"avanti", Vector2(0, -1))
		_fuori.set_shader_parameter(&"raggio", PASSO_RILIEVO)
		_fuori.set_shader_parameter(&"mezzo", mezzo)
		_fuori.set_shader_parameter(&"confine", Vector3(centro.x, centro.y, raggio))
	queue_redraw()


func in_piedi() -> bool:
	return area.size.y > area.size.x


## dal mondo (x, z) allo schermo, in punti
func sullo_schermo(w: Vector2) -> Vector2:
	return _c + (w - centro) / raggio * _r


func _process(delta: float) -> void:
	_t += delta
	if not in_chiusura:
		modulate.a = clampf(_t / ENTRA_S, 0.0, 1.0)
		return
	modulate.a = clampf(1.0 - _t / ESCE_S, 0.0, 1.0)
	if _t >= ESCE_S:
		set_process(false)
		chiusa.emit()


func _input(e: InputEvent) -> void:
	if in_chiusura:
		return                           # chi rimette già il pollice sulla leva la ritrova premuta
	var premuto: bool = (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed() and not e.is_echo()
	if not premuto:
		return
	get_viewport().set_input_as_handled()
	if _t >= SORDO_S:
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and tasto().has_point(e.position / k):
			set_process_input(false)     # si va alla Regia: la mappa resta lì finché la pagina cambia
			modifica.emit()
			return
		in_chiusura = true
		_t = 0.0


# ---------------------------------------------------------------- il disegno

func _segno(p: Vector2, chi: int, s: float) -> void:
	if chi == Minimappa.IGNOTO:
		anello(p, s * 0.85, Color(0, 0, 0, 0.8), 3.2)
		anello(p, s * 0.85, CREMA, 1.8)
		return
	var q: float = s * 0.8
	var amico: bool = chi == Minimappa.AMICO
	poli(PackedVector2Array([p + Vector2(-q, -q), p + Vector2(q, -q), p + Vector2(q, q), p + Vector2(-q, q)]) if amico
		else PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)]),
		TemaUI.amico() if amico else TemaUI.nemico(), Color(0, 0, 0, 0.8), 0.8)


func _targa_obiettivo(p: Vector2, lettera: String, nemico: bool, vicino: bool) -> void:
	rett(Rect2(p - Vector2(9, 9), Vector2(18, 18)), Color(0, 0, 0, 0.55))
	rett(Rect2(p - Vector2(8, 8), Vector2(16, 16)), Color(TemaUI.nemico() if nemico else TemaUI.amico(), 1.0 if vicino else 0.8))
	scritta(lettera, p, 13, CREMA, 16.0, null, false)


func _meta(p: Vector2, r: float = 11.0) -> void:
	anello(p, r, Color(0, 0, 0, 0.6), 3.6)
	anello(p, r, AMBRA, 1.8)


func _punta(p: Vector2, verso: Vector2, s: float) -> void:
	var a: float = atan2(verso.x, -verso.y)
	poli(Transform2D(a, p) * PackedVector2Array([Vector2(0, -s), Vector2(s * 0.75, s * 0.8), Vector2(0, s * 0.35), Vector2(-s * 0.75, s * 0.8)]),
		CREMA, Color(0, 0, 0, 0.85), 1.0)


## le righe della legenda: che segno e che parola
func righe() -> Array[Array]:
	var v: Array[Array] = [[&"tu", "YOU"], [&"nemico", "ENEMIES"], [&"amico", "ALLIES"], [&"obiettivo", "OBJECTIVES"], [&"confine", "MAP LIMIT"]]
	return v


func quota_massima() -> String:
	return Traduzioni.t("MAX ALTITUDE") + "  " + TemaUI.migliaia(roundi(tetto * Strumento.PIEDI / 100.0) * 100) + " FT"


func _tocca() -> String:
	return Traduzioni.t("TAP TO CLOSE" if col_dito else "CLICK TO CLOSE")


## in piedi la legenda sta su due colonne sotto la mappa
func _alta_legenda() -> float:
	return 3.0 * VOCE + 62.0 if in_piedi() else 0.0


func _legenda(da: Vector2, largo_max: float, colonne: int) -> void:
	var v: Array[Array] = righe()
	var per: int = ceili(float(v.size()) / colonne)
	for i: int in v.size():
		var p: Vector2 = da + Vector2(i / per * largo_max / colonne + 12.0, (i % per + 0.5) * VOCE)
		match v[i][0]:
			&"tu": _punta(p, Vector2(0, -1), 8.0)
			&"nemico": _segno(p, Minimappa.NEMICO, 6.0)
			&"amico": _segno(p, Minimappa.AMICO, 6.0)
			&"obiettivo":
				if fronti.is_empty():
					_meta(p, 7.0)
				else:
					_targa_obiettivo(p, "A", true, true)
			&"confine": linea(p - Vector2(8, 0), p + Vector2(8, 0), AMBRA, 2.0)
		_a_sinistra(Traduzioni.t(v[i][1]), p + Vector2(16, 0), 13, largo_max / colonne - 30.0)


func _a_sinistra(testo: String, p: Vector2, corpo: int, massimo: float) -> void:
	var c: int = maxi(corpo_per(testo, TemaUI.titoli(), corpo, massimo), int(TemaUI.CORPO_MINIMO))
	scritta(testo, p + Vector2(largo(testo, c, TemaUI.titoli()) / 2.0, 0), c, CREMA, massimo)


## quanto è lunga una distanza tonda sulla mappa
func _scala(p: Vector2) -> void:
	var l: float = 5000.0 / raggio * _r
	linea(p, p + Vector2(l, 0), CREMA, 1.6)
	for x: float in [0.0, l]:
		linea(p + Vector2(x, -4), p + Vector2(x, 4), CREMA, 1.6)
	scritta("5 KM", p + Vector2(l / 2.0, -10), 12, CREMA)


func _nord(p: Vector2) -> void:
	poli(PackedVector2Array([p + Vector2(0, -9), p + Vector2(5, 5), p + Vector2(0, 2), p + Vector2(-5, 5)]), CREMA, Color(0, 0, 0, 0.8), 0.8)
	scritta("N" if Traduzioni.lingua != "ja" else "北", p + Vector2(0, 14), 13, CREMA)


## «Modifica la scena»: in piedi sotto la scritta per chiudere, di lato sopra di lei
func tasto() -> Rect2:
	if not regia:
		return Rect2()
	var b: Rect2 = colonna(true)
	var d: Vector2 = Vector2(minf(area.size.x - 24.0, 240.0) if in_piedi() else minf(b.size.x - 4.0, 200.0), 44.0)
	var p: Vector2 = Vector2(area.get_center().x, minf(_c.y + _r + 3.0 * VOCE + 84.0, area.end.y - 24.0)) if in_piedi() else Vector2(b.get_center().x, b.end.y - 64.0)
	return Rect2(p - d / 2.0, d)


## la colonna libera di lato alla zona, di lato; larga quanto resta
func colonna(a_destra: bool) -> Rect2:
	var l: float = _c.x - _r - 14.0 - area.position.x
	return Rect2(area.end.x - l if a_destra else area.position.x, area.position.y, l, area.size.y)


func _draw() -> void:
	for giro: float in [0.25, 0.5, 0.75]:
		anello(_c, _r * giro, Color(CARTA, 0.07), 1.0)
	anello(_c, _r, Color(0, 0, 0, 0.45), 4.0)
	anello(_c, _r, AMBRA, 2.0)
	for capi: PackedVector2Array in piste:
		linea(sullo_schermo(capi[0]), sullo_schermo(capi[1]), Color(0.90, 0.88, 0.80, 0.95), 2.0)
	# prima ciò che sta sotto: a terra, navi, aerei
	for genere: int in [2, 1, 0]:
		for v: Dictionary in contatti:
			if v["genere"] == genere:
				_segno(sullo_schermo(v["pos"]), v["chi"], MISURE[genere] * (Minimappa.A_COLPIRE if v["chi"] == Minimappa.BERSAGLIO else 1.0))
	# i nomi dopo i mezzi, se no i rombi ne coprono le lettere
	for l: Dictionary in luoghi:
		var r: Rect2 = posto_nome(l)
		scritta(Traduzioni.t(l["nome"]), r.get_center(), 12, CARTA, 120.0)
	var segnate: PackedVector2Array = []
	for w: Vector2 in mete:
		var p: Vector2 = sullo_schermo(w)
		if not Array(segnate).any(func(q: Vector2) -> bool: return q.distance_to(p) < VICINE):      # una flotta ha un anello, non quindici
			segnate.append(p)
			_meta(p)
	for o: Dictionary in fronti:
		var p: Vector2 = sullo_schermo(Vector2(o["pos"].x, o["pos"].z))
		_targa_obiettivo(p + Vector2(0, -17), o["lettera"], o["nemico"], o["id"] == fronte)
	var io: Vector2 = sullo_schermo(qui)
	anello(io, 15.0, Color(0, 0, 0, 0.5), 3.0)
	anello(io, 15.0, CREMA, 1.4)
	_punta(io, avanti, 10.0)
	if regia:
		var t: Rect2 = tasto()
		targa(t, 8.0, 0.7)
		rett(t, AMBRA, false, 1.4)
		scritta(Traduzioni.t("EDIT THE SCENE"), t.get_center(), 14, CREMA, t.size.x - 12.0)
	if in_piedi():
		var y: float = _c.y + _r + 16.0
		var largo_l: float = minf(area.size.x - 24.0, 420.0)
		_legenda(Vector2(area.get_center().x - largo_l / 2.0, y), largo_l, 2)
		if tetto > 0.0:
			scritta(quota_massima(), Vector2(area.get_center().x, y + 3.0 * VOCE + 12.0), 13, CREMA, area.size.x - 20.0)
		scritta(_tocca(), Vector2(area.get_center().x, y + 3.0 * VOCE + 34.0), 15, AMBRA, area.size.x - 20.0)
		_nord(Vector2(area.end.x - 20.0, area.position.y + 18.0))
		_scala(area.position + Vector2(14.0, 26.0))
		return
	var a: Rect2 = colonna(false)
	var b: Rect2 = colonna(true)
	_legenda(a.position + Vector2(4.0, 12.0), a.size.x - 4.0, 1)
	_scala(Vector2(a.position.x + 8.0, a.end.y - 14.0))
	_nord(Vector2(b.end.x - 16.0, b.position.y + 22.0))
	var cx: float = b.get_center().x
	if tetto > 0.0:
		scritta(Traduzioni.t("MAX ALTITUDE"), Vector2(cx, b.get_center().y - 10.0), 13, CREMA, b.size.x)
		scritta(quota_massima().get_slice("  ", 1), Vector2(cx, b.get_center().y + 10.0), 18, CREMA, b.size.x)
	scritta(_tocca(), Vector2(cx, b.end.y - 18.0), 15, AMBRA, b.size.x)


## dove va il nome di un luogo: sotto, se no sopra o più giù, dove non lo copre la lettera di un obiettivo o chi gioca
func posto_nome(l: Dictionary) -> Rect2:
	var p: Vector2 = sullo_schermo(Vector2(l["pos"][0], l["pos"][1]))
	var d: Vector2 = Vector2(minf(120.0, largo(Traduzioni.t(l["nome"]), 12, TemaUI.titoli())), 14.0)
	var primo: Rect2 = Rect2(p + Vector2(0, SOTTO_LUOGO) - d / 2.0, d)
	for y: float in [SOTTO_LUOGO, -30.0, 38.0]:
		var r: Rect2 = Rect2(p + Vector2(0, y) - d / 2.0, d)
		if not _coperti().any(func(q: Rect2) -> bool: return q.intersects(r)):
			return r
	return primo


func _coperti() -> Array:
	var v: Array = [Rect2(sullo_schermo(qui) - Vector2(15, 15), Vector2(30, 30))]
	for o: Dictionary in fronti:
		v.append(Rect2(sullo_schermo(Vector2(o["pos"].x, o["pos"].z)) + Vector2(-10, -27), Vector2(20, 20)))
	return v


func testi_stretti() -> PackedStringArray:
	var v: PackedStringArray = []
	var posto: float = minf(area.size.x - 24.0, 420.0) / 2.0 - 30.0 if in_piedi() else colonna(false).size.x - 34.0
	for r: Array in righe():
		if corpo_per(Traduzioni.t(r[1]), TemaUI.titoli(), 13, posto) < 0:
			v.append("«%s» non sta nella legenda" % Traduzioni.t(r[1]))
	var largo_b: float = area.size.x - 20.0 if in_piedi() else colonna(true).size.x
	for t: String in [_tocca(), quota_massima() if in_piedi() else Traduzioni.t("MAX ALTITUDE")] + ([Traduzioni.t("EDIT THE SCENE")] if regia else []):
		if corpo_per(t, TemaUI.titoli(), 15, largo_b) < 0:
			v.append("«%s» non sta di lato alla mappa" % t)
	return v
