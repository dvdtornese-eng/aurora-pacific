extends Prova
## Il mare senza scheda grafica: la scia in virata (rotta.gd), la barriera (barriera.gd), la mappa presa dalle isole e il
## fondo letto in ogni pixel. La quota del mare contro lo shader si prova con la scheda: altezza_mare.tscn.

const QUOTE := Vector2(-60.0, 20.0)


class IsoleFinte extends Node:
	var fondale_rettangolo := Vector4(20.0, 20.0, 600.0, 600.0)
	var fondale_quote := Vector2(-60.0, 20.0)


func _mare(profilo: String = "mobile") -> Oceano:
	var mare: Oceano = (load("res://oceano/oceano.tscn") as PackedScene).instantiate() as Oceano
	radice.add_child(mare)
	mare.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	var camera := Camera3D.new()
	radice.add_child(camera)
	camera.position = Vector3(0.0, 100.0, 0.0)
	mare.imposta_camera(camera)
	return mare


## una rotta percorsa a `fps` fotogrammi al secondo: virata in radianti al secondo, verso dritta
func _naviga(fps: float, secondi: float, virata: float) -> RottaNave:
	var r := RottaNave.new()
	var p := Vector2(500.0, -300.0)
	var prua := Vector2(0.0, -1.0)
	for i: int in int(secondi * fps) + 1:
		r.segui(p, prua, i / fps)
		prua = prua.rotated(virata / fps)
		p += prua * 14.4 / fps
	return r


func prova_la_scia_dritta_resta_dritta() -> void:
	var r: RottaNave = _naviga(60.0, 90.0, 0.0)
	uguale(r.punti().size(), 0, "rotta dritta: nessun punto da mandare allo shader")
	# la trama della schiuma è legata ai metri: su una rotta dritta sono la distanza lungo la prua, ferma sull'acqua
	vicino(r.strada(), Vector2(500.0, -300.0 - 14.4 * 90.0).dot(Vector2(0.0, -1.0)), 1.0, "strada percorsa")


func prova_la_scia_segue_la_virata() -> void:
	var virata: float = deg_to_rad(1.0)
	var a: PackedVector3Array = _naviga(60.0, 90.0, virata).punti()
	var b: PackedVector3Array = _naviga(23.0, 90.0, virata).punti()
	verifica(a.size() >= 12 and a.size() <= RottaNave.PUNTI, "in virata ci sono i punti dell'ultimo minuto (%d)" % a.size())
	# il centro del cerchio percorso: a dritta del punto di partenza
	var raggio: float = 14.4 / virata
	var centro := Vector2(500.0 + raggio, -300.0)
	var fuori: float = 0.0
	for k: Vector3 in a:
		fuori = maxf(fuori, absf(Vector2(k.x, k.y).distance_to(centro) - raggio))
	verifica(fuori < 3.0, "i punti stanno sul cerchio percorso (scarto %.2f m)" % fuori)
	uguale(a.size(), b.size(), "stessi punti con 60 e con 23 fotogrammi al secondo")
	var diversi: float = 0.0
	for i: int in mini(a.size(), b.size()):
		diversi = maxf(diversi, Vector2(a[i].x, a[i].y).distance_to(Vector2(b[i].x, b[i].y)))
	verifica(diversi < 3.0, "la scia non dipende dai fotogrammi al secondo (scarto %.2f m)" % diversi)
	nota("scarto dal cerchio %.2f m, fra 60 e 23 al secondo %.2f m" % [fuori, diversi])


func prova_la_rotta_ricomincia_se_il_tempo_torna_o_la_nave_salta() -> void:
	var r: RottaNave = _naviga(30.0, 60.0, deg_to_rad(1.5))
	verifica(not r.punti().is_empty(), "c'è una rotta curva")
	r.segui(Vector2.ZERO, Vector2(0.0, -1.0), 10.0)
	uguale(r.punti().size(), 0, "il tempo è tornato indietro: si ricomincia")
	r = _naviga(30.0, 60.0, deg_to_rad(1.5))
	r.segui(Vector2(20000.0, 20000.0), Vector2(0.0, -1.0), 60.1)
	uguale(r.punti().size(), 0, "la nave è saltata altrove: si ricomincia")


func prova_il_mare_manda_la_rotta_allo_shader() -> void:
	var mare: Oceano = _mare()
	var nave := Node3D.new()
	radice.add_child(nave)
	Mondo.tempo = 30.0
	mare.aggiungi_scafo(nave, 250.0, 29.0, 28.0, false, 0.9)
	await fotogrammi(2)
	var quanti: PackedInt32Array = mare._mat.get_shader_parameter(&"scafo_punti")
	var scatola: PackedVector4Array = mare._mat.get_shader_parameter(&"scafo_scatola")
	var rotta: PackedVector3Array = mare._mat.get_shader_parameter(&"scafo_rotta")
	verifica(quanti[0] > 10, "la scia curva arriva allo shader (%d punti)" % quanti[0])
	var dentro: bool = true
	for k: int in quanti[0]:
		var p := Vector2(rotta[k].x, rotta[k].y)
		dentro = dentro and p.x > scatola[0].x and p.y > scatola[0].y and p.x < scatola[0].z and p.y < scatola[0].w
	verifica(dentro, "il riquadro contiene tutta la rotta")
	Mondo.tempo = 0.0


## un atollo finto: anello affiorante di raggio 1500 m, laguna fonda 20 m dentro, mare da 60 m fuori
func _atollo(n: int, largo: float) -> Image:
	var img := Image.create_empty(n, n, false, Image.FORMAT_RH)
	for y: int in n:
		for x: int in n:
			var r: float = Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5).length() * largo
			var h: float = -60.0 if r > 1600.0 else (-1.5 if r > 1200.0 else -20.0)
			img.set_pixel(x, y, Color((h - QUOTE.x) / (QUOTE.y - QUOTE.x), 0.0, 0.0))
	return img


func prova_i_frangenti_stanno_sul_lato_del_mare_aperto() -> void:
	const LARGO := 6000.0
	var m: Image = MappaBarriera.calcola(_atollo(300, LARGO), QUOTE, LARGO)
	var n: int = m.get_width()
	var leggi := func(dal_centro: Vector2) -> Color:
		return m.get_pixel(int((dal_centro.x / LARGO + 0.5) * n), int((dal_centro.y / LARGO + 0.5) * n))
	vicino((leggi.call(Vector2(2000.0, 0.0)) as Color).r, 0.0, 0.01, "in mare aperto la distanza è zero")
	var sulla: Color = leggi.call(Vector2(1500.0, 0.0))
	vicino(sulla.r * MappaBarriera.PORTATA_LETTA, 100.0, 40.0, "sulla barriera: metri dal mare aperto")
	verifica(sulla.g > 0.9 and absf(sulla.b - 0.5) < 0.2, "sulla barriera a est il largo sta a est")
	verifica((leggi.call(Vector2(-1500.0, 0.0)) as Color).g < 0.1, "a ovest il largo sta a ovest")
	vicino((leggi.call(Vector2(0.0, 0.0)) as Color).r, 1.0, 0.01, "in mezzo alla laguna non arriva l'onda del largo")
	vicino((leggi.call(Vector2(1100.0, 0.0)) as Color).r, 1.0, 0.01, "dal lato laguna, oltre la portata, niente frangenti")


func prova_il_mare_segue_la_mappa_delle_isole() -> void:
	var isole := IsoleFinte.new()
	radice.add_child(isole)
	var mare: Oceano = _mare()
	# dentro il rettangolo delle isole finte, mezzo metro d'acqua: le onde si spengono
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBAH)
	img.fill(Color((-0.5 - QUOTE.x) / (QUOTE.y - QUOTE.x), 0.5, 0.0, 1.0))
	Mondo.mappa(&"fondale_mappa", ImageTexture.create_from_image(img))
	Mondo.imposta(11.0, 3.0)
	Mondo.tempo = 41.3
	await fotogrammi(2)
	uguale(mare._fondale_rett, isole.fondale_rettangolo, "il rettangolo è quello pubblicato dalle isole")
	verifica(mare._mat.get_shader_parameter(&"barriera_mappa") is ImageTexture, "la barriera si calcola quando cambia il fondale")
	var basso: float = 0.0
	var fondo: float = 0.0
	for i: int in 40:
		basso = maxf(basso, absf(mare.altezza(60.0 + i * 8.0, 70.0 + i * 3.0)))
		fondo = maxf(fondo, absf(mare.altezza(-60.0 - i * 8.0, -70.0 - i * 3.0)))
	verifica(basso < 0.1 and fondo > 0.8, "onde spente solo dentro il rettangolo delle isole (%.2f m contro %.2f m)" % [basso, fondo])
	# cambia missione: il rettangolo si sposta senza cambiare mappa
	isole.fondale_rettangolo = Vector4(-6000.0, -6000.0, 4000.0, 4000.0)
	await fotogrammi(2)
	uguale(mare._fondale_rett, isole.fondale_rettangolo, "il rettangolo nuovo è arrivato")
	Mondo.tempo = 0.0
	Mondo.imposta(11.0, 0.0)
	Mondo.mappa(&"fondale_mappa", Mondo._tinta(Color(0.0, 1.0, 0.0, 0.0)))


func prova_il_fondo_non_si_sceglie_dai_vertici() -> void:
	# il taglio dritto nell'atollo sul telefono: il pixel decideva se leggere il fondo dal valore interpolato fra vertici
	# lontani chilometri. Il pixel lo legge sempre (fuori dalla mappa non costa niente)
	var codice: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	var pixel: String = codice.substr(codice.find("void fragment()"))
	verifica(pixel.contains("vec3 fondo = leggi_fondale(p);"), "ogni pixel legge il fondo")
	verifica(not pixel.contains("v_fondo"), "il pixel non usa il fondo dei vertici")


func prova_la_trama_della_schiuma_ha_istogramma_piatto() -> void:
	# «schiuma dove il valore supera 1 - q» deve coprire la parte q: serve l'istogramma piatto in tutti i canali
	var img: Image = (load("res://oceano/dati/schiuma.png") as Texture2D).get_image()
	var dati: PackedByteArray = img.get_data()
	var passo: int = 4
	var somme := Vector4.ZERO
	var alti := Vector4.ZERO
	var n: int = img.get_width() * img.get_height()
	for i: int in n:
		for c: int in 4:
			somme[c] += dati[i * passo + c]
			alti[c] += 1.0 if dati[i * passo + c] > 191 else 0.0
	for c: int in 4:
		vicino(somme[c] / n, 127.5, 1.5, "media del canale %d" % c)
		vicino(alti[c] / n, 0.25, 0.01, "quota sopra tre quarti del canale %d" % c)
