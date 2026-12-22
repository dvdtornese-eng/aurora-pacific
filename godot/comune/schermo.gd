class_name Schermo
extends RefCounted
## Lo spazio che tacca, angoli tondi e barra Home tolgono allo schermo. Un posto solo per menu e strumenti in volo.

## margini finti per provare la tacca su un computer: [sinistra, alto, destra, basso] in pixel della finestra. Li mette il collaudo.
const FINTI: String = "aurora/collaudo/tacca"


## telefono o tablet, anche dentro il browser (lì «mobile» è falso)
static func e_telefono() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android") or PaginaWeb.e_ipad()


## margini dell'area sicura in pixel della finestra: x sinistra, y alto, z destra, w basso
static func margini(finestra: Window) -> Vector4:
	if ProjectSettings.has_setting(FINTI):
		var t: Array = ProjectSettings.get_setting(FINTI)
		return Vector4(t[0], t[1], t[2], t[3])
	# nel browser Godot non sa niente della tacca: la dice la pagina, in punti
	if finestra != null and PaginaWeb.web:
		return PaginaWeb.margini(finestra.size) * maxf(1.0, DisplayServer.screen_get_scale())
	if finestra == null or not OS.has_feature("mobile"):
		return Vector4.ZERO
	var s: Rect2i = DisplayServer.get_display_safe_area()
	if not s.has_area():
		return Vector4.ZERO
	return Vector4(s.position.x, s.position.y, finestra.size.x - s.end.x, finestra.size.y - s.end.y).maxf(0.0)
