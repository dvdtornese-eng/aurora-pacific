class_name CartaVolo
extends CartaArte
## Un volo da scegliere, a figura piena: l'immagine del gioco, il nome in corsivo e una riga che dice che cosa si fa.

## che altezza dell'immagine tenere quando la carta è più bassa (0 = in alto, 1 = in basso)
const FUOCO: Dictionary[StringName, float] = {&"campagna": 0.79, &"atollo": 0.85, &"scuola": 0.42, &"dogfight": 0.62, &"sopravvivenza": 0.8, &"libera": 0.55, &"giorno": 0.4, &"bombardieri": 0.5}

var modalita: StringName
var scelta: bool = false

var _nome: Label = KitMenu.etichetta()
var _riga: Label = KitMenu.etichetta("", TemaUI.CARTA)


func _init(m: StringName, gia_scelta: bool) -> void:
	super(String(m), FUOCO[m])
	modalita = m
	scelta = gia_scelta
	name = "Carta_" + String(m)
	in_primo_piano(1.0 if scelta else 0.0)
	_nome.uppercase = false
	add_child(_nome)
	add_child(_riga)
	_riga.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_riga.clip_text = true   # l'altezza la dà la carta: da sola l'etichetta resterebbe alta come quando era vuota
	_riga.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for l: Label in [_nome, _riga]:
		l.add_theme_color_override("font_shadow_color", Color(TemaUI.NOTTE, 0.85))
		l.add_theme_constant_override("shadow_offset_x", 0)


func riempi(titolo: String, spiega: String, p: float) -> void:
	disponi(p, 12.0, 0.38)
	var margine: float = 12.0 * p
	var dentro: float = size.x - margine * 2.0
	# la spiegazione al corpo più grande con cui sta in due righe, o in tre al corpo minimo. Le righe le conta l'etichetta stessa
	var corpo: int = int(ceil(TemaUI.CORPO_MINIMO * p))
	_riga.text = spiega
	_riga.add_theme_constant_override("line_spacing", 0)
	for c: int in range(int(14.0 * p), corpo - 1, -1):
		KitMenu.carattere(_riga, TemaUI.note(), c)
		_riga.size = Vector2(dentro, 200.0 * p)
		if _riga.get_line_count() <= 2:
			break
	var alta: float = _riga.get_line_count() * _riga.get_line_height() + 2.0
	_riga.size = Vector2(dentro, alta)
	_riga.position = Vector2(margine, size.y - alta - 7.0 * p)
	KitMenu.adatta(_nome, titolo, TemaUI.forte(), 24.0, dentro, p)
	_nome.add_theme_constant_override("shadow_offset_y", int(2.0 * p))
	_nome.size = Vector2(dentro, 28.0 * p)
	_nome.position = Vector2(margine, _riga.position.y - _nome.size.y)
