class_name CartaArte
extends Button
## Una carta illustrata dal taglio inclinato: la base della prima schermata e della scelta del volo. Il disegno (la figura che si muove
## piano, il velo sotto le scritte, cornice e alone) lo fa `taglio.gdshader`; qui si tengono figura, misure e stato. Le scritte le
## aggiunge chi usa la carta.

const QUI: String = "res://interfaccia/hangar/ui/"
const PENDENZA: float = 0.09    ## come inclina la carta (StyleBoxFlat.skew.x)
const ALONE: float = 14.0       ## punti: quanto esce dal riquadro il disegno, per alone e ombra

var figura: TextureRect = TextureRect.new()
var viva: bool = true           ## la figura si muove: la sala è sveglia e il movimento non è stato tolto
var _materiale: ShaderMaterial = ShaderMaterial.new()
var _fase: float = 0.0
var _luce: Tween = null
var _alzata: Tween = null
var _primo_piano: float = 0.0   ## 1 = sempre con cornice e alone (la carta in primo piano, la scelta)
var _p: float = 1.0
var _angolo: float = 12.0


func _init(arte: String = "atollo", fuoco_y: float = 0.5) -> void:
	focus_mode = Control.FOCUS_ALL
	set_meta(&"genere", "carta")
	_materiale.shader = load(QUI + "taglio.gdshader") as Shader
	_materiale.set_shader_parameter("pendenza", PENDENZA)
	for chiave: String in ["acceso", "scelta", "fase"]:          # senza un valore la proprietà non c'è e non si può animare
		_materiale.set_shader_parameter(chiave, 0.0)
	figura.name = "Figura"
	figura.material = _materiale
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(figura)
	cambia_arte(arte, fuoco_y)
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
		s.connect(_accendi)
	resized.connect(_stendi)


## l'immagine della carta (in `carte/`) e quale sua altezza tenere quando la carta è più bassa (0 in alto, 1 in basso)
func cambia_arte(arte: String, fuoco_y: float) -> void:
	figura.texture = load(QUI + "carte/%s.webp" % arte) as Texture2D
	figura.set_meta(&"arte", arte)
	_materiale.set_shader_parameter("fuoco_y", fuoco_y)


## il soggetto dell'arte (altezza 0..1) portato a quell'altezza della carta, qualunque sia la sua forma
func mira_a(soggetto: float, mira: float) -> void:
	_materiale.set_shader_parameter("soggetto", soggetto)
	_materiale.set_shader_parameter("mira", mira)


func arte() -> String:
	return str(figura.get_meta(&"arte", ""))


## cornice e alone d'ambra fissi (0 niente, 1 pieni)
func in_primo_piano(quanto: float) -> void:
	_primo_piano = quanto
	_materiale.set_shader_parameter("scelta", quanto)


## i margini dello stile e la cornice del fuoco: si richiama a ogni nuova disposizione
func disponi(p: float, angolo: float = 12.0, velo_da: float = 0.40) -> void:
	_p = p
	_angolo = angolo
	for stato: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	add_theme_stylebox_override("focus", cornice(Color.WHITE, 2.5 * p, (angolo + 2.0) * p, 3.0 * p, PENDENZA))
	_materiale.set_shader_parameter("velo_da", velo_da)
	_stendi()


func _stendi() -> void:
	var fuori: float = ALONE * _p
	figura.position = -Vector2(fuori, fuori)
	figura.size = size + Vector2(fuori, fuori) * 2.0
	_materiale.set_shader_parameter("misura", size)
	_materiale.set_shader_parameter("margine", fuori)
	_materiale.set_shader_parameter("taglio", _angolo * _p)
	_materiale.set_shader_parameter("spesso", maxf(1.0, 1.5 * _p))


func _process(dt: float) -> void:
	if viva and is_visible_in_tree():
		_fase += dt
		_materiale.set_shader_parameter("fase", _fase)


## sveglia o ferma la figura (chi tiene la carta lo sa: la sala dorme, o il movimento è stato tolto)
func veglia(si: bool) -> void:
	viva = si


## sotto il dito o il puntatore la carta si illumina; col puntatore si alza anche un poco
func _accendi() -> void:
	if not is_inside_tree():
		return
	var quanto: float = 1.0 if is_hovered() or button_pressed or (has_focus() and not has_focus(true)) else 0.0
	if _luce != null:
		_luce.kill()
	_luce = create_tween()
	_luce.tween_property(_materiale, ^"shader_parameter/acceso", quanto, 0.18 if MosseUI.vive() else 0.0)
	if MosseUI.vive() and not MosseUI.in_corso(self) and not DisplayServer.is_touchscreen_available():
		if _alzata != null:
			_alzata.kill()
		offset_transform_enabled = true
		_alzata = create_tween()
		_alzata.tween_property(self, ^"offset_transform_position", Vector2(0.0, -6.0 * _p if is_hovered() else 0.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## la cornice (solo il bordo) con lo stesso taglio della carta
static func cornice(colore: Color, spessa: float, angolo: float, fuori: float, pendenza: float) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = colore
	s.set_border_width_all(maxi(1, int(spessa)))
	s.set_corner_radius_all(int(angolo))
	s.corner_detail = 1
	s.skew = Vector2(pendenza, 0.0)
	s.set_expand_margin_all(fuori)
	return s
