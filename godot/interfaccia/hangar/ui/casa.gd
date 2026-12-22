class_name PaginaCasa
extends Control
## La prima schermata: il titolo, le voci ai bordi e VOLA. L'aereo resta libero nel mezzo.

signal vola
signal voce(quale: StringName)   ## &"volo" (che cosa si vola: duelli, battaglie, sfida del giorno), &"campagna", &"hangar", &"pilota", &"impostazioni", &"account"; nel browser &"esci" e &"intero"

const VOCI: Array[Array] = [[&"campagna", "CAMPAIGN"], [&"volo", "BATTLES"], [&"hangar", "HANGAR"], [&"pilota", "PILOT"], [&"impostazioni", "SETTINGS"], [&"account", "ACCOUNT"]]

var tasti: Dictionary[StringName, Button] = {}
var tasto_vola: Button = KitMenu.pulsante("via")
var tasto_volo: Button = KitMenu.pulsante("targa")   ## che cosa si vola: apre la scelta del volo
## solo nel browser, negli angoli in alto: torna al Portale, e schermo intero dove si può (su iPhone no)
var angoli: Dictionary[StringName, Button] = {}
var riquadro: Rect2                                  ## il posto lasciato all'aereo, in frazioni dello schermo

var _titolo: Label = KitMenu.etichetta("AURORA PACIFIC")
var _sotto: Label = KitMenu.etichetta()
var _riga_volo: Label = KitMenu.etichetta()
var _stelle: HBoxContainer = null   # le stelle della missione scelta
var _riga_aereo: Label = KitMenu.etichetta("", TemaUI.SPENTO)
var _nome_aereo: String = ""


func _init(con_account: bool = false) -> void:
	name = "Casa"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_titolo)
	add_child(_sotto)
	for v: Array in VOCI:
		if v[0] == &"account" and not con_account:
			continue
		var b: Button = KitMenu.pulsante("voce")
		b.name = String(v[0])
		b.pressed.connect(func() -> void: voce.emit(v[0]))
		add_child(b)
		tasti[v[0]] = b
	if PaginaWeb.schermo_intero_possibile():
		_angolo(&"intero", "Full screen")
	if PaginaWeb.si_esce():
		_angolo(&"esci", "EXIT")
	add_child(tasto_volo)
	tasto_volo.name = "Volo"
	tasto_volo.pressed.connect(func() -> void: voce.emit(&"volo"))
	tasto_volo.add_child(_riga_volo)
	tasto_volo.add_child(_riga_aereo)
	add_child(tasto_vola)
	tasto_vola.name = "Vola"
	tasto_vola.pressed.connect(func() -> void: vola.emit())


func _angolo(quale: StringName, nome: String) -> void:
	var b: Button = KitMenu.pulsante("targa")
	b.name = String(quale)
	b.accessibility_name = Traduzioni.t(nome)
	b.pressed.connect(func() -> void: voce.emit(quale))
	b.draw.connect(_segno.bind(b, quale))
	add_child(b)
	angoli[quale] = b


## la figura del tasto: una porta con la freccia, o i quattro angoli dello schermo
static func _segno(b: Button, quale: StringName) -> void:
	var c: Vector2 = b.size * 0.5
	var a: float = b.size.x * 0.21
	var t: float = maxf(1.0, b.size.x * 0.05)
	var colore: Color = TemaUI.CREMA
	if quale == &"esci":
		b.draw_polyline([c + Vector2(a * 0.1, -a), c + Vector2(-a, -a), c + Vector2(-a, a), c + Vector2(a * 0.1, a)], colore, t, true)
		b.draw_line(c + Vector2(-a * 0.3, 0.0), c + Vector2(a * 1.1, 0.0), colore, t, true)
		b.draw_polyline([c + Vector2(a * 0.5, -a * 0.55), c + Vector2(a * 1.1, 0.0), c + Vector2(a * 0.5, a * 0.55)], colore, t, true)
		return
	for lato: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var v: Vector2 = c + lato * a
		b.draw_polyline([v - Vector2(lato.x * a * 0.7, 0.0), v, v - Vector2(0.0, lato.y * a * 0.7)], colore, t, true)


## di lato stanno in alto a destra, uno accanto all'altro; in piedi il titolo è in mezzo e ne sta uno per angolo
func _impagina_angoli(area: Rect2, p: float, in_piedi: bool) -> void:
	var x: float = area.end.x
	for quale: StringName in [&"esci", &"intero"]:
		if not angoli.has(quale):
			continue
		var b: Button = angoli[quale]
		KitMenu.vesti(b, p)
		b.size = Vector2(44.0, 44.0) * p
		b.position = Vector2(area.position.x if in_piedi and quale == &"intero" else x - b.size.x, area.position.y)
		x -= b.size.x + 8.0 * p


func aggiorna(nome_aereo: String) -> void:
	_nome_aereo = nome_aereo
	_scritte()


func _scritte() -> void:
	if size.x <= 0.0 or tasto_volo.size.x <= 0.0:
		return
	var p: float = KitMenu.punto(get_viewport())
	var largo: float = tasto_volo.size.x - 40.0 * p
	var chi: String = Traduzioni.t(SceltaVolo.NOMI_MODALITA[SceltaVolo.modalita])
	if SceltaVolo.modalita == &"campagna":
		chi += " · " + str(SceltaVolo.dati_missione(SceltaVolo.missione_campagna)["nome"])
	KitMenu.adatta(_riga_volo, chi, TemaUI.titoli(), 15.0, largo, p)
	# in campagna l'aereo lo dà la missione: al suo posto stanno le stelle già prese
	var in_campagna: bool = SceltaVolo.modalita == &"campagna"
	_riga_aereo.visible = not in_campagna
	KitMenu.adatta(_riga_aereo, _nome_aereo, TemaUI.testo(), 13.0, largo, p)
	if _stelle != null:
		tasto_volo.remove_child(_stelle)
		_stelle.queue_free()
		_stelle = null
	if in_campagna:
		_stelle = StellaUI.fila(Archivio.missione(SceltaVolo.missione_campagna)["stelle"], 14.0, p)
		tasto_volo.add_child(_stelle)
		var w: float = (14.0 * 3.0 + 3.0 * 2.0) * p
		_stelle.position = Vector2((tasto_volo.size.x - w) * 0.5, tasto_volo.size.y - 19.0 * p)
	_sotto.text = _dove()
	KitMenu.adatta(tasto_vola, Traduzioni.t("FLY"), TemaUI.titoli(), 32.0, tasto_vola.size.x - 24.0 * p, p)


## il sottotitolo: dove e quando si vola (senza l'ora); di un volo libero, che cosa si fa: il posto cambia ogni volta
func _dove() -> String:
	if SceltaVolo.modalita != &"campagna":
		return Traduzioni.t(SceltaVolo.spiega(SceltaVolo.modalita))
	return str(SceltaVolo.dati_missione(SceltaVolo.missione_campagna)["luogo"]).get_slice(". ", 0)


func impagina(area: Rect2, p: float) -> void:
	# la misura minima segue il carattere di prima: senza rimpicciolirlo, girando il telefono i riquadri restano alti
	# com'erano e si montano uno sull'altro (il carattere giusto torna più sotto, con `adatta`)
	for c: Control in [tasto_volo, tasto_vola, _riga_volo, _riga_aereo] + tasti.values():
		c.add_theme_font_size_override("font_size", 1)
	position = Vector2.ZERO
	var vista: Vector2 = get_viewport().get_visible_rect().size
	size = vista
	var in_piedi: bool = area.size.x < area.size.y
	var alto_pt: float = area.size.y / p
	var corpo_titolo: float = clampf(minf(area.size.x / p * 0.085, alto_pt * 0.095), 24.0, 52.0)
	KitMenu.carattere(_titolo, TemaUI.titoli(), corpo_titolo * p)
	_titolo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_titolo.add_theme_constant_override("shadow_offset_y", int(2.0 * p))
	_sotto.add_theme_color_override("font_color", TemaUI.OTTONE.lightened(0.35))
	_sotto.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_sotto.add_theme_constant_override("shadow_offset_y", int(1.0 * p))
	# il sottotitolo è piccolo e può finire sul cielo chiaro: un contorno scuro lo tiene leggibile
	_sotto.add_theme_color_override("font_outline_color", Color(TemaUI.NOTTE, 0.85))
	_sotto.add_theme_constant_override("outline_size", int(4.0 * p))
	KitMenu.adatta(_sotto, _dove(), TemaUI.testo(), clampf(corpo_titolo * 0.45, 13.0, 18.0), area.size.x - 12.0 * p, p)
	var h_titolo: float = corpo_titolo * 1.3 * p
	var h_sotto: float = h_titolo * 0.6
	_titolo.size = Vector2(0.0, h_titolo)
	_sotto.size = Vector2(0.0, h_sotto)
	var w_titolo: float = maxf(_titolo.get_minimum_size().x, _sotto.get_minimum_size().x)
	_titolo.size = Vector2(minf(w_titolo, area.size.x), h_titolo)
	_sotto.size = Vector2(minf(w_titolo, area.size.x), h_sotto)
	for t: Button in tasti.values():
		KitMenu.vesti(t, p)
	for t: Button in [tasto_volo, tasto_vola]:
		KitMenu.vesti(t, p)
	var h_voce: float = 46.0 * p
	var h_vola: float = (68.0 if minf(area.size.x, area.size.y) / p < 600.0 else 80.0) * p
	var h_volo: float = 52.0 * p
	var spazio: float = 8.0 * p
	var ids: Array = tasti.keys()
	for t: Label in [_titolo, _sotto]:
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if in_piedi else HORIZONTAL_ALIGNMENT_LEFT
	if in_piedi:
		_titolo.position = Vector2(area.get_center().x - _titolo.size.x * 0.5, area.position.y + 4.0 * p)
		_sotto.position = Vector2(area.get_center().x - _sotto.size.x * 0.5, _titolo.position.y + h_titolo)
		var largo: float = minf(area.size.x, 460.0 * p)
		var x: float = area.get_center().x - largo * 0.5
		# le voci a coppie in fondo; se sono dispari l'ultima prende tutta la riga
		var righe: int = ceili(ids.size() / 2.0)
		var y0: float = area.end.y - righe * h_voce - (righe - 1) * spazio
		for i: int in ids.size():
			var t: Button = tasti[ids[i]]
			var solo: bool = i == ids.size() - 1 and ids.size() % 2 == 1
			t.size = Vector2(largo if solo else (largo - spazio) * 0.5, h_voce)
			t.position = Vector2(x + (i % 2) * ((largo - spazio) * 0.5 + spazio), y0 + (i / 2) * (h_voce + spazio))
			t.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tasto_vola.size = Vector2(largo, h_vola)
		tasto_vola.position = Vector2(x, y0 - spazio * 1.5 - h_vola)
		tasto_volo.size = Vector2(largo, h_volo)
		tasto_volo.position = Vector2(x, tasto_vola.position.y - spazio - h_volo)
		var su: float = _sotto.position.y + h_sotto
		riquadro = _frazioni(Rect2(area.position.x + 4.0 * p, su, area.size.x - 8.0 * p, tasto_volo.position.y - su - spazio), vista)
	else:
		_titolo.position = Vector2(area.position.x + 6.0 * p, area.position.y)
		_sotto.position = Vector2(area.position.x + 6.0 * p, area.position.y + h_titolo)
		var largo: float = clampf(area.size.x * 0.22 / p, 170.0, 260.0) * p
		# su un iPhone di lato sei voci stanno sotto il titolo solo se si stringono un po': mai meno di 44 punti l'una
		var fra: float = spazio * 0.75
		var libero: float = area.size.y - h_titolo - h_sotto
		if ids.size() * h_voce + (ids.size() - 1) * fra > libero:
			h_voce = 44.0 * p
			fra = clampf((libero - ids.size() * h_voce) / (ids.size() - 1), 2.0 * p, fra)
		var y: float = area.end.y - ids.size() * h_voce - (ids.size() - 1) * fra
		for i: int in ids.size():
			var t: Button = tasti[ids[i]]
			t.size = Vector2(largo, h_voce)
			t.position = Vector2(area.position.x, y + i * (h_voce + fra))
			t.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var largo_vola: float = clampf(area.size.x * 0.27 / p, 220.0, 320.0) * p
		tasto_vola.size = Vector2(largo_vola, h_vola)
		tasto_vola.position = area.end - tasto_vola.size
		tasto_volo.size = Vector2(largo_vola, h_volo)
		tasto_volo.position = Vector2(tasto_vola.position.x, tasto_vola.position.y - spazio - h_volo)
		# l'aereo sta a destra delle voci, sotto il bordo alto, sopra il riquadro di VOLA
		var x0: float = area.position.x + largo + spazio
		var alto: float = area.position.y + (h_titolo * 0.6 if area.position.x + w_titolo < x0 + area.size.x * 0.1 else h_titolo + h_sotto * 0.5)
		riquadro = _frazioni(Rect2(x0, alto, area.end.x - x0, tasto_volo.position.y - alto - 4.0 * p), vista)
	_impagina_angoli(area, p, in_piedi)
	for i: int in ids.size():
		var t: Button = tasti[ids[i]]
		var scritta: String = Traduzioni.t(VOCI.filter(func(v: Array) -> bool: return v[0] == ids[i])[0][1])
		KitMenu.adatta(t, scritta, TemaUI.titoli(), 19.0, t.size.x - 24.0 * p, p)
		t.clip_text = true
	tasto_vola.clip_text = true
	tasto_volo.clip_text = true
	for riga: Label in [_riga_volo, _riga_aereo]:
		riga.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		riga.clip_text = true
		riga.size = Vector2(h_volo, h_volo * 0.45)
		riga.size.x = tasto_volo.size.x - 16.0 * p
	_riga_volo.position = Vector2(8.0 * p, 5.0 * p)
	_riga_aereo.position = Vector2(8.0 * p, h_volo - 5.0 * p - h_volo * 0.45)   # non size.y: può essere ancora quella del carattere di prima
	_scritte()


static func _frazioni(r: Rect2, vista: Vector2) -> Rect2:
	return Rect2(r.position / vista, r.size / vista)
