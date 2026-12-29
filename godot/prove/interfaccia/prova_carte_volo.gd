extends Prova
## La carta «Formazione di bombardieri» era molto più scura delle altre (collaudo del 23/12): il mare visto dall'alto, al centro
## del ritaglio. Si misura la parte dell'immagine che si vede davvero, nei tre tagli che la scelta del volo usa.

## altezza / larghezza della carta: quasi quadrata (tablet e telefono), alta (una fila sola), larga (telefono di lato)
const TAGLI: Array[float] = [1.0, 1.72, 0.81]


func prova_la_carta_dei_bombardieri_e_chiara_come_le_altre() -> void:
	for taglio: float in TAGLI:
		var sua: float = 0.0
		var altre: Array[float] = []
		for m: StringName in SceltaVolo.MODALITA:
			var luce: float = _luce(m, taglio)
			if m == &"bombardieri":
				sua = luce
			else:
				altre.append(luce)
		altre.sort()
		var mediana: float = altre[altre.size() / 2]
		nota("taglio %.2f: bombardieri %.0f, mediana delle altre %.0f" % [taglio, sua * 255.0, mediana * 255.0])
		verifica(sua >= mediana * 0.85, "taglio %.2f: la carta dei bombardieri è scura (%.0f contro %.0f)" % [taglio, sua * 255.0, mediana * 255.0])


## la luminosità media di ciò che la carta mostra, con lo stesso ritaglio di taglio.gdshader
func _luce(m: StringName, taglio: float) -> float:
	var img: Image = Image.new()
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(CartaVolo.QUI + "carte/%s.webp" % m)) != OK:
		verifica(false, "%s: immagine della carta illeggibile" % m)
		return 0.0
	var grande: Vector2 = img.get_size()
	var misura: Vector2 = Vector2(100.0, 100.0 * taglio)
	var s: float = maxf(misura.x / grande.x, misura.y / grande.y)
	var finestra: Vector2 = misura / s
	var alto: float = (grande.y - finestra.y) * CartaVolo.FUOCO[m]
	var r: Rect2i = Rect2i(int((grande.x - finestra.x) * 0.5), int(alto), int(finestra.x), int(finestra.y))
	var pezzo: Image = img.get_region(r)
	pezzo.resize(24, 24, Image.INTERPOLATE_BILINEAR)
	var somma: float = 0.0
	for y: int in pezzo.get_height():
		for x: int in pezzo.get_width():
			somma += pezzo.get_pixel(x, y).get_luminance()
	return somma / (pezzo.get_width() * pezzo.get_height())


## schiarirla non deve velarla: il punto più scuro dell'immagine resta scuro, come nelle altre (29/12: la prima correzione era lattiginosa)
func prova_la_carta_dei_bombardieri_non_e_velata() -> void:
	var img: Image = Image.new()
	verifica(img.load_webp_from_buffer(FileAccess.get_file_as_bytes(CartaVolo.QUI + "carte/bombardieri.webp")) == OK, "immagine leggibile")
	var luci: PackedFloat32Array = []
	for y: int in range(0, img.get_height(), 4):
		for x: int in range(0, img.get_width(), 4):
			luci.append(img.get_pixel(x, y).get_luminance())
	luci.sort()
	var nero: float = luci[luci.size() / 50]
	verifica(nero <= 0.25, "i neri della carta sono velati (%.0f su 255)" % (nero * 255.0))
