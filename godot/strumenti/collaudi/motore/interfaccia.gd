class_name Interfaccia
extends RefCounted
## Controlli dell'interfaccia uguali su ogni schermo: niente fuori dall'area sicura, niente pulsanti sovrapposti o troppo piccoli, niente testi tagliati.
## Vengono dai difetti veri del gioco web (HUD dell'iPhone sotto la tacca, tasti uno sull'altro, scritte tagliate in altre lingue).

## area sicura finta per provare la tacca su un computer: [sinistra, alto, destra, basso] in punti della finestra. La legge anche il gioco.
const FINTA: String = "aurora/collaudo/tacca"
const DITO_PUNTI: float = 44.0
const TOLLERANZA: float = 1.5


static func area_sicura(finestra: Window) -> Rect2i:
	var tutta: Rect2i = Rect2i(Vector2i.ZERO, finestra.size)
	if ProjectSettings.has_setting(FINTA):
		var t: Array = ProjectSettings.get_setting(FINTA)
		return Rect2i(int(t[0]), int(t[1]), finestra.size.x - int(t[0]) - int(t[2]), finestra.size.y - int(t[1]) - int(t[3]))
	if OS.has_feature("mobile"):
		var s: Rect2i = DisplayServer.get_display_safe_area()
		if s.has_area():
			return s.intersection(tutta)
	return tutta


static func controlla(vista: Viewport, sicura: Rect2i, a_tocco: bool) -> Array[String]:
	var guai: Array[String] = []
	var visti: Array[Control] = []
	var riquadri: Array[Rect2] = []
	var scala: float = DisplayServer.screen_get_scale() if OS.get_name() == "iOS" else 1.0
	if OS.get_name() == "Android":
		scala = DisplayServer.screen_get_dpi() / 160.0
	for n: Node in vista.get_tree().root.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if not c.is_visible_in_tree() or c.get_global_transform_with_canvas().get_scale().x <= 0.0 or c.modulate.a < 0.05:
			continue
		var tasto: bool = c is BaseButton or c.has_meta(&"tocco")
		var testo: bool = c is Label and (c as Label).text.strip_edges() != ""
		if not tasto and not testo:
			continue
		# dai punti del disegno ai punti veri della finestra
		var r: Rect2 = vista.get_screen_transform() * (c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size))
		var dentro: Rect2 = Rect2(sicura).grow(TOLLERANZA)
		if not dentro.encloses(r) and not c.has_meta(&"fuori_ammesso"):
			guai.append("%s esce dall'area sicura: %s fuori da %s" % [c.name, _in_breve(r), _in_breve(Rect2(sicura))])
		if testo:
			var e: Label = c as Label
			if _larga(e) > e.size.x + TOLLERANZA or e.get_visible_line_count() < e.get_line_count():
				guai.append("%s: testo tagliato «%s»" % [c.name, e.text.left(40)])
		if tasto:
			if a_tocco and minf(r.size.x, r.size.y) < DITO_PUNTI * scala - TOLLERANZA:
				guai.append("%s troppo piccolo per un dito: %s, ne servono %d" % [c.name, _in_breve(r), int(DITO_PUNTI * scala)])
			for i: int in visti.size():
				if riquadri[i].grow(-TOLLERANZA).intersects(r) and not visti[i].is_ancestor_of(c) and not c.is_ancestor_of(visti[i]):
					guai.append("%s sta sopra %s" % [c.name, visti[i].name])
			visti.append(c)
			riquadri.append(r)
	return guai


## quanto è larga la scritta intera. Una Label che taglia dichiara larghezza minima zero: si misura con il suo carattere.
static func _larga(e: Label) -> float:
	if e.autowrap_mode != TextServer.AUTOWRAP_OFF or not (e.clip_text or e.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING):
		return 0.0
	var stile: LabelSettings = e.label_settings
	var carattere: Font = stile.font if stile != null and stile.font != null else e.get_theme_font(&"font")
	var corpo: int = stile.font_size if stile != null else e.get_theme_font_size(&"font_size")
	var testo: String = e.tr(e.text).to_upper() if e.uppercase else e.tr(e.text)
	return carattere.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1.0, corpo).x


static func _in_breve(r: Rect2) -> String:
	return "%d,%d %dx%d" % [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)]
