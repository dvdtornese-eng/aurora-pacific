class_name FoglioFoto
extends RefCounted
## Mette tante foto in fila in un'immagine sola, per guardare un effetto istante per istante.


static func salva(foto: Array[Image], via: String, colonne: int, larga: int) -> Error:
	var c: int = clampi(colonne, 1, foto.size())
	var alta: int = roundi(float(larga) * foto[0].get_height() / foto[0].get_width())
	var tutta: Image = Image.create_empty(larga * c, alta * ceili(float(foto.size()) / c), false, Image.FORMAT_RGB8)
	for i: int in foto.size():
		if foto[i].get_width() != larga:
			foto[i].resize(larga, alta, Image.INTERPOLATE_LANCZOS)
		tutta.blit_rect(foto[i], Rect2i(0, 0, larga, alta), Vector2i((i % c) * larga, (i / c) * alta))
	if OS.has_feature("web"):      # nel browser non c'è una cartella: la foto resta nella pagina e la prende prova-browser-effetti.mjs
		JavaScriptBridge.eval("(window.foto ??= {})['%s'] = '%s'" % [via.get_file(), Marshalls.raw_to_base64(tutta.save_jpg_to_buffer(0.9))])
		return OK
	return tutta.save_jpg(via, 0.9)
