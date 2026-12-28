class_name CartaVolo
extends Button
## Un volo da scegliere, a figura piena: l'immagine del gioco, il nome e una riga che dice che cosa si fa.

const QUI: String = "res://interfaccia/hangar/ui/"

## che altezza dell'immagine tenere quando la carta è più bassa (0 = in alto, 1 = in basso)
const FUOCO: Dictionary[StringName, float] = {&"campagna": 0.79, &"atollo": 0.85, &"scuola": 0.42, &"dogfight": 0.62, &"sopravvivenza": 0.8, &"libera": 0.55, &"giorno": 0.4, &"bombardieri": 0.5}

var modalita: StringName
var scelta: bool = false

var _figura: TextureRect = TextureRect.new()
var _nome: Label = KitMenu.etichetta()
var _riga: Label = KitMenu.etichetta("", TemaUI.CARTA)
var _mat: ShaderMaterial = ShaderMaterial.new()
var _bordo: Panel = Panel.new()
var _luce: Tween


func _init(m: StringName, gia_scelta: bool) -> void:
	modalita = m
	scelta = gia_scelta
	name = "Carta_" + String(m)
	focus_mode = Control.FOCUS_ALL
	_mat.shader = load(QUI + "carta.gdshader") as Shader
	_mat.set_shader_parameter("acceso", 1.0 if scelta else 0.0)
	_mat.set_shader_parameter("fuoco_y", FUOCO[m])
	_figura.texture = load(QUI + "carte/%s.webp" % m) as Texture2D
	_figura.material = _mat
	_figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figura)
	_bordo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bordo.visible = scelta
	add_child(_bordo)
	add_child(_nome)
	add_child(_riga)
	_riga.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_riga.clip_text = true   # l'altezza la dà la carta: da sola l'etichetta resterebbe alta come quando era vuota
	_riga.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
		s.connect(_accendi)


func _accendi() -> void:
	if not is_inside_tree():
		return
	var quanto: float = 1.0 if scelta or is_hovered() or button_pressed or (has_focus() and not has_focus(true)) else 0.0
	if _luce != null:
		_luce.kill()
	_luce = create_tween()
	_luce.tween_property(_mat, ^"shader_parameter/acceso", quanto, 0.18 if MosseUI.vive() else 0.0)


func riempi(titolo: String, spiega: String, p: float) -> void:
	for stato: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	var raggio: float = 10.0 * p
	add_theme_stylebox_override("focus", _cornice(Color.WHITE, 2.5 * p, raggio, 3.0 * p))
	_bordo.add_theme_stylebox_override("panel", _cornice(TemaUI.AMBRA, 2.5 * p, raggio, 0.0))
	_bordo.size = size
	_figura.size = size
	_mat.set_shader_parameter("misura", size)
	_mat.set_shader_parameter("raggio", raggio)
	var dentro: float = size.x - 20.0 * p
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
	_riga.position = Vector2(10.0 * p, size.y - alta - 6.0 * p)
	KitMenu.adatta(_nome, titolo, TemaUI.voci(), 21.0, dentro, p)
	_nome.size = Vector2(dentro, 26.0 * p)
	_nome.position = Vector2(10.0 * p, _riga.position.y - _nome.size.y)


static func _cornice(colore: Color, spessa: float, raggio: float, fuori: float) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = colore
	s.set_border_width_all(maxi(1, int(spessa)))
	s.set_corner_radius_all(int(raggio + fuori))
	s.set_expand_margin_all(fuori)
	return s
