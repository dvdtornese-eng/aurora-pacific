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


## se il mare si disegnasse prima della terra, sotto un'isola o sull'entroterra si pagherebbe un mare intero che non si vede
func prova_il_mare_si_disegna_dopo_terra_e_mezzi() -> void:
	var mare: Oceano = _mare("web")
	var visti: int = 0
	for n: Node in mare.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as ShaderMaterial
		if m != null and m.shader == Oceano.SHADER:
			visti += 1
			verifica(m.render_priority > 0, "dopo gli opachi a priorità 0 (%d)" % m.render_priority)
	verifica(visti >= 2, "anelli e gonna (%d)" % visti)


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


## il conto veloce, che percorre il mare a tratti di riga, contro quello fatto punto per punto: isole a caso, una laguna, terra sul bordo
func prova_la_barriera_a_tratti_e_quella_punto_per_punto() -> void:
	const N := 128
	const LARGO := N * MappaBarriera.METRI_PER_PUNTO
	var img := Image.create_empty(N, N, false, Image.FORMAT_RF)
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var isole: Array[Vector3] = [Vector3(0.0, 64.0, 14.0)]            # (x, y, raggio): la prima sta sul bordo della mappa
	for k: int in 6:
		isole.append(Vector3(caso.randf() * N, caso.randf() * N, caso.randf_range(4.0, 18.0)))
	var quota: Callable = func(x: int, y: int) -> float:
		var h: float = -40.0
		for k: int in isole.size():
			var d: float = Vector2(x - isole[k].x, y - isole[k].y).length()
			h = maxf(h, 6.0 - absf(d - isole[k].z) * 4.0 if k % 2 == 1 else 10.0 - maxf(d - isole[k].z, 0.0) * 5.0)   # una sì e una no è un anello: dentro è laguna
		return h
	for y: int in N:
		for x: int in N:
			img.set_pixel(x, y, Color((maxf(quota.call(x, y), QUOTE.x) - QUOTE.x) / (QUOTE.y - QUOTE.x), 0.0, 0.0))
	var m: Image = MappaBarriera.calcola(img, QUOTE, LARGO)
	uguale(m.get_width(), N, "un punto per punto")
	verifica(is_same(m, MappaBarriera.calcola(img.duplicate(), QUOTE, LARGO)), "la stessa mappa non si ricalcola")
	verifica(not is_same(m, MappaBarriera.calcola(img, QUOTE, LARGO * 1.5)), "una diversa sì")
	var mare: Dictionary[Vector2i, bool] = {}
	var coda: Array[Vector2i] = []
	for k: int in N:
		for p: Vector2i in [Vector2i(k, 0), Vector2i(k, N - 1), Vector2i(0, k), Vector2i(N - 1, k)]:
			if not mare.has(p) and quota.call(p.x, p.y) < MappaBarriera.FONDO_APERTO:
				mare[p] = true
				coda.append(p)
	var i: int = 0
	while i < coda.size():
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var p: Vector2i = coda[i] + d
			if Rect2i(0, 0, N, N).has_point(p) and not mare.has(p) and quota.call(p.x, p.y) < MappaBarriera.FONDO_APERTO:
				mare[p] = true
				coda.append(p)
		i += 1
	var fronte: Array[Vector2i] = coda.duplicate()
	for giro: int in int(MappaBarriera.SCARPATA / MappaBarriera.METRI_PER_PUNTO):
		var dopo: Array[Vector2i] = []
		for t: Vector2i in fronte:
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p: Vector2i = t + d
				if Rect2i(0, 0, N, N).has_point(p) and not mare.has(p) and quota.call(p.x, p.y) < MappaBarriera.FONDO_CIGLIO:
					mare[p] = true
					dopo.append(p)
		fronte = dopo
	var sbagliati: int = 0
	var lontani: float = 0.0
	var a_terra: int = 0
	for y: int in N:
		for x: int in N:
			var letto: float = m.get_pixel(x, y).r * MappaBarriera.PORTATA_LETTA
			if mare.has(Vector2i(x, y)):
				sbagliati += int(letto != 0.0)
			else:
				a_terra += 1
				sbagliati += int(letto == 0.0)
				if (x * 7 + y * 13) % 29 == 0:
					var vero: float = INF
					for p: Vector2i in mare:
						vero = minf(vero, Vector2(p - Vector2i(x, y)).length() * MappaBarriera.METRI_PER_PUNTO)
					if vero <= MappaBarriera.PORTATA - MappaBarriera.METRI_PER_PUNTO:
						lontani = maxf(lontani, absf(vero - letto))
	verifica(a_terra > 1500 and mare.size() > 3000, "terra e mare ci sono tutti e due (%d, %d)" % [a_terra, mare.size()])
	uguale(sbagliati, 0, "il mare aperto è lo stesso, punto per punto")
	verifica(lontani <= 6.0, "e le distanze dal largo anche (al più %.1f m)" % lontani)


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
	verifica(pixel.contains("leggi_fondale_e_apertura(p);"), "ogni pixel legge il fondo")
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


## il difetto: da alta quota, sul telefono, si vedeva il bordo del quadrato del mare, sopra il quale una striscia diversa
func prova_il_mare_finisce_sull_orizzonte_vero() -> void:
	for quota: float in [500.0, 1500.0, 4300.0, 6500.0]:
		var vera: float = rad_to_deg(sqrt(2.0 * quota / MagliaMare.RAGGIO_TERRA))
		var disegnata: float = rad_to_deg(MagliaMare.depressione_disegnata(quota, MagliaMare.MARE_FINE))
		vicino(disegnata, vera, 0.05, "da %d m il mare finisce %.2f gradi sotto il piano" % [quota, vera])
		var prima: float = 90.0
		var scende: bool = true
		for i: int in 200:
			var d: float = lerpf(200.0, MagliaMare.MARE_FINE, i / 199.0)
			var a: float = rad_to_deg(MagliaMare.depressione_disegnata(quota, d))
			scende = scende and a < prima
			prima = a
			if d < MagliaMare.MARE_PIEGA:
				scende = scende and is_equal_approx(a, rad_to_deg(atan2(quota, d)))
		verifica(scende, "da %d m più lontano è sempre più in alto, e vicino il mare resta piatto" % quota)
	vicino(rad_to_deg(MagliaMare.depressione_disegnata(14.0, MagliaMare.MARE_FINE)), rad_to_deg(atan2(14.0, MagliaMare.MARE_FINE)),
			0.001, "a pelo d'acqua non si piega niente")
	var codice: String = FileAccess.get_file_as_string("res://oceano/piega.gdshaderinc")
	for costante: String in ["RAGGIO_TERRA = %.1f;" % MagliaMare.RAGGIO_TERRA, "MARE_PIEGA = %.1f;" % MagliaMare.MARE_PIEGA,
			"MARE_FINE = %.1f;" % MagliaMare.MARE_FINE]:
		verifica(codice.contains(costante), "nello shader c'è %s" % costante)


## il difetto: da 5.200 m sopra Tokyo la terra finiva a 17 km in un cerchio d'acqua, perché il mare lontano si alza verso
## l'orizzonte e la terra restava piatta. Ora si alza con lui (`terra_alzata`), e i riquadri la seguono
func prova_da_alta_quota_il_mare_non_copre_la_terra() -> void:
	for via: String in ["res://isole/oahu.gdshader", "res://isole/terreno.gdshader"]:
		var codice: String = FileAccess.get_file_as_string(via)
		verifica(codice.contains("VERTEX.y = terra_alzata(") and codice.contains("terra_coperta("), "%s segue il mare alzato" % via)
	for quota: float in [500.0, 1500.0, 2900.0, 5200.0, 6500.0]:
		var sotto: int = 0
		var fuori: int = 0
		for i: int in 200:
			var d: float = lerpf(2000.0, 60000.0, i / 199.0)
			var mare: float = _mare_disegnato(quota, d)
			for alto: float in [1.0, 40.0, 3776.0]:
				var y: float = _terra_disegnata(quota, d, alto)
				# contro il triangolo del mare, che sta sopra la curva vera, meno il margine con cui arretra lungo lo sguardo
				sotto += 0 if y > mare else 1
				var r: AABB = MagliaMare.riquadro_alzato(-1.0, alto + 2.0, Vector2(d - 1280.0, -640.0), 1280.0, Vector3(0.0, quota, 0.0))
				fuori += 0 if y > r.position.y and y < r.end.y else 1
		uguale(sotto, 0, "da %d m la terra sta sopra il mare fino a 60 km" % quota)
		uguale(fuori, 0, "da %d m il riquadro contiene la terra alzata" % quota)


## gemella di `terra_alzata()` in piega.gdshaderinc
func _terra_disegnata(quota: float, d: float, alto: float) -> float:
	if d < MagliaMare.MARE_PIEGA or quota < 100.0:
		return alto
	var su: float = MagliaMare.depressione_disegnata(quota, minf(d, MagliaMare.MARE_FINE)) - atan2(quota, d)
	return quota - d * tan(atan2(quota - alto, d) + su)


## la quota del mare disegnato a `d` metri: dritta fra due giri di vertici della gonna, poi arretrata lungo lo sguardo
func _mare_disegnato(quota: float, d: float) -> float:
	if d >= MagliaMare.MARE_FINE:
		return -1e9
	var giri: PackedFloat32Array = [8000.0]
	while giri[-1] < MagliaMare.MARE_FINE:
		giri.append(minf(MagliaMare.MARE_FINE, giri[-1] * MagliaMare.CRESCITA))
	var y: float = 0.0
	for i: int in giri.size() - 1:
		if d >= giri[i] and d <= giri[i + 1]:
			y = lerpf(MagliaMare.alzata(quota, giri[i]), MagliaMare.alzata(quota, giri[i + 1]), (d - giri[i]) / (giri[i + 1] - giri[i]))
	# un punto arretrato del 2% sta dietro alla terra se, sulla stessa linea dello sguardo, la terra è più vicina
	return y - (quota - y) * 0.02 * smoothstep(MagliaMare.MARE_PIEGA * 0.6, MagliaMare.MARE_PIEGA, d)


func prova_il_bordo_del_mare_è_un_cerchio_in_ogni_profilo() -> void:
	for nome: String in ["ultra", "high", "medium", "low", "mobile"]:
		var mare: Oceano = _mare(nome)
		var punti: PackedVector3Array = mare._gonna.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var giro: int = 8 * mare._m
		var minimo: float = INF
		var massimo: float = 0.0
		for k: int in giro:
			var a: Vector3 = punti[punti.size() - giro + k]
			var b: Vector3 = punti[punti.size() - giro + (k + 1) % giro]
			minimo = minf(minimo, ((a + b) * 0.5).length())
			massimo = maxf(massimo, a.length())
		vicino(massimo, MagliaMare.MARE_FINE, 1.0, "%s: il raggio del mare" % nome)
		verifica(massimo - minimo < 15.0, "%s: nessun angolo, il bordo si scosta dal cerchio di %.1f m" % [nome, massimo - minimo])
		verifica(mare._gonna.custom_aabb.end.y > 6500.0, "%s: il riquadro contiene il mare alzato" % nome)
		mare.free()


## i frangenti stanno sul ciglio anche dove la scarpata è larga: lo zero non è il mare fondo
func prova_i_frangenti_partono_dal_ciglio() -> void:
	const LARGO := 6000.0
	var n: int = 300
	var img := Image.create_empty(n, n, false, Image.FORMAT_RH)
	for y: int in n:
		for x: int in n:
			var r: float = Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5).length() * LARGO
			# mare fondo oltre 1700, scarpata di 200 m da -14 a -5, ciglio a -1 fra 1200 e 1500, laguna a -8
			var h: float = -60.0 if r > 1700.0 else (lerpf(-5.0, -14.0, (r - 1500.0) / 200.0) if r > 1500.0 else (-1.0 if r > 1200.0 else -8.0))
			img.set_pixel(x, y, Color((h - QUOTE.x) / (QUOTE.y - QUOTE.x), 0.0, 0.0))
	var m: Image = MappaBarriera.calcola(img, QUOTE, LARGO)
	var lato: int = m.get_width()
	var leggi := func(dal_centro: float) -> float:
		return m.get_pixel(int((dal_centro / LARGO + 0.5) * lato), lato / 2).r * MappaBarriera.PORTATA_LETTA
	vicino(leggi.call(1610.0), 0.0, 1.0, "sulla scarpata la distanza è zero")
	verifica(leggi.call(1470.0) < 60.0, "appena dentro il ciglio si è a pochi metri (%.0f)" % leggi.call(1470.0))
	verifica(leggi.call(1300.0) > 150.0, "più dentro la distanza cresce (%.0f)" % leggi.call(1300.0))
	vicino(leggi.call(600.0), MappaBarriera.PORTATA_LETTA, 3.0, "la laguna fonda non è mare aperto")


func prova_l_ombra_delle_nuvole_non_annera_la_laguna() -> void:
	var codice: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	var trovato: RegExMatch = RegEx.create_from_string("const float OMBRA_SUL_BASSO = ([0-9.]+);").search(codice)
	verifica(trovato != null and trovato.get_string(1).to_float() <= 0.40, "sul basso l'ombra toglie al più il 40% del sole")
	verifica(codice.contains("vec3 sole_mite = sole_colore * mix(1.0 - OMBRA_SUL_BASSO, 1.0, nuvola);") and codice.count("sole_mite") >= 5,
			"fondo, acqua, sabbia bagnata e schiuma del basso fondale usano quel sole")


func prova_i_bordi_della_scia_non_sono_denti_di_sega() -> void:
	var codice: String = FileAccess.get_file_as_string("res://oceano/scie.gdshaderinc")
	verifica(not codice.contains("sin(w.x"), "l'orlo della scia viene dalla trama, non da onde regolari")
	# la schiuma dei fianchi finisce al 105% dello scafo: se non sfuma prima, dietro un idrovolante resta una riga dritta
	verifica(codice.contains("resta = 1.0 - smoothstep(0.88, 1.05, x / lungo)") and codice.contains("densa *= resta;") and codice.contains("q *= resta;"),
			"la schiuma dei fianchi sfuma prima di finire")


## la schiuma delle creste (canale A delle pendenze) di un fotogramma calmo, a mipmap 2 come la si vede da 300 m
func _schiuma(cascata: int, fotogramma: int) -> Image:
	var atlante := Image.new()
	atlante.load_png_from_buffer(FileAccess.get_file_as_bytes(DatiOnde.VIA_PEND % cascata))
	var im: Image = atlante.get_region(Rect2i((fotogramma % 8) * 128, (fotogramma / 8) * 128, 128, 128))
	im.resize(32, 32, Image.INTERPOLATE_BILINEAR)
	return im


func _leggi(im: Image, q: Vector2) -> float:
	var n: int = im.get_width()
	var x: float = q.x * n - 0.5
	var y: float = q.y * n - 0.5
	var x0: int = posmod(floori(x), n)
	var y0: int = posmod(floori(y), n)
	var fx: float = x - floorf(x)
	var a: float = lerpf(im.get_pixel(x0, y0).a, im.get_pixel((x0 + 1) % n, y0).a, fx)
	var b: float = lerpf(im.get_pixel(x0, (y0 + 1) % n).a, im.get_pixel((x0 + 1) % n, (y0 + 1) % n).a, fx)
	return lerpf(a, b, y - floorf(y))


## quanta parte del mare è bianca nel punto vero p (la formula di mare.gdshader da lontano, senza vento a raffiche)
func _bianco(p: Vector2, s0: Image, s1: Image, rotta: bool) -> float:
	var q0: Vector2 = TramaMare.storto(0, p) if rotta else p
	var q1: Vector2 = TramaMare.storto(1, p) if rotta else p
	var nata: float = maxf(_leggi(s0, q0 / 523.0), _leggi(s1, q1 / 89.0) * 0.7)
	return clampf(nata * 0.8 * 0.6 * (TramaMare.porta(p) if rotta else 1.0), 0.0, 1.0)


## il difetto: da 300 m sul telefono i puntini di schiuma stavano in fila, a griglia, col passo delle tessere
func prova_la_schiuma_non_si_ripete_a_griglia() -> void:
	var s0: Image = _schiuma(0, 5)
	var s1: Image = _schiuma(1, 5)
	var passi: Array[Vector2] = [Vector2(89, 0), Vector2(0, 89), Vector2(89, 89), Vector2(178, 0), Vector2(523, 0), Vector2(0, 523)]
	var peggio: Array[float] = [0.0, 0.0]
	var medie: Array[float] = [0.0, 0.0]
	for rotta: int in [1, 0]:
		var qui := PackedFloat32Array()
		var punti := PackedVector2Array()
		for j: int in 180:
			for i: int in 180:
				# un quadrato di 2 km al largo; il passo non divide nessuna tessera
				var p := Vector2(-14000.0 + i * 11.3 + (j % 3) * 1.7, 12000.0 + j * 11.3 + (i % 5) * 1.3)
				punti.append(p)
				qui.append(_bianco(p, s0, s1, rotta == 1))
		var media: float = 0.0
		var quadrati: float = 0.0
		for v: float in qui:
			media += v
			quadrati += v * v
		media /= qui.size()
		var varianza: float = quadrati / qui.size() - media * media
		medie[rotta] = media
		for passo: Vector2 in passi:
			var somma: float = 0.0
			var media_la: float = 0.0
			for k: int in punti.size():
				var la: float = _bianco(punti[k] + passo, s0, s1, rotta == 1)
				somma += qui[k] * la
				media_la += la
			var c: float = (somma / qui.size() - media * media_la / qui.size()) / varianza
			peggio[rotta] = maxf(peggio[rotta], c)
			if rotta == 1:
				verifica(c < 0.2, "schiuma a %s m: somiglianza %.2f" % [passo, c])
	verifica(medie[1] > medie[0] * 0.3 and medie[1] > 0.001, "anche qui le creste ci sono: %.4f del mare è bianco" % medie[1])
	var porta: float = 0.0
	for i: int in 4000:
		porta += TramaMare.porta(Vector2(fposmod(i * 977.7, 40000.0) - 20000.0, fposmod(i * 3571.3, 40000.0) - 20000.0))
	verifica(absf(porta / 4000.0 - 1.0) < 0.2, "sul mare intero le creste sono quante prima (la porta in media vale %.2f)" % (porta / 4000.0))
	verifica(peggio[0] > 0.5, "e senza storcere la prova se ne accorge: somiglianza %.2f" % peggio[0])
	nota("somiglianza massima ai passi delle tessere: %.2f (senza il rimedio %.2f)" % [peggio[1], peggio[0]])


## byte di una texture nella memoria video, mipmap comprese
func _pesa(t: Texture) -> float:
	var strati: int = 1
	var lato := Vector2i.ZERO
	var formato: Image.Format = Image.FORMAT_RGBA8
	var mipmap: bool = true
	if t is TextureLayered:
		var l := t as TextureLayered
		strati = l.get_layers()
		lato = Vector2i(l.get_width(), l.get_height())
		formato = l.get_format()
		mipmap = l.has_mipmaps()
	else:
		lato = Vector2i((t as Texture2D).get_width(), (t as Texture2D).get_height())
		formato = (t as Texture2D).get_image().get_format()
	var a_testa: float = 4.0
	if formato in [Image.FORMAT_BPTC_RGBA, Image.FORMAT_ASTC_4x4, Image.FORMAT_DXT5, Image.FORMAT_ETC2_RGBA8]:
		a_testa = 1.0
	return lato.x * lato.y * strati * a_testa * (4.0 / 3.0 if mipmap else 1.0)


## il mare sul telefono pesava 16 MB, 11 di pendenze non compresse
func prova_la_memoria_delle_onde_sta_sotto_il_tetto() -> void:
	const TETTI: Dictionary[String, float] = {"mobile": 8.5, "low": 8.5, "medium": 10.0, "high": 10.0, "ultra": 10.0}
	for nome: String in TETTI:
		var mare: Oceano = _mare(nome)
		var totale: float = 0.0
		for chiave: StringName in [&"spost0", &"spost1", &"pend0", &"pend1", &"pend2", &"dettagli", &"schiuma_trama"]:
			var t: Texture = mare._mat.get_shader_parameter(chiave)
			verifica(t != null, "%s: c'è %s" % [nome, chiave])
			if t != null:
				totale += _pesa(t) / 1048576.0
		for i: int in 2:
			var p: TextureLayered = mare._mat.get_shader_parameter("pend%d" % i)
			verifica(p.get_layers() == 64 and p.get_format() in [Image.FORMAT_BPTC_RGBA, Image.FORMAT_ASTC_4x4],
					"%s: le pendenze %d sono compresse (64 strati)" % [nome, i])
		verifica(totale < TETTI[nome], "%s: le texture del mare pesano %.1f MB (tetto %.1f)" % [nome, totale, TETTI[nome]])
		nota("%s: texture del mare %.2f MB" % [nome, totale])
		mare.free()


## il difetto: al tramonto e all'alba la striscia del sole era un nastro bianco che bruciava
func prova_il_sole_sull_acqua_non_brucia() -> void:
	var codice: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	var trovato: RegExMatch = RegEx.create_from_string("float fondo_luce = spec / \\(1\\.0 \\+ spec \\* mix\\(1\\.0, ([0-9.]+), basso\\)\\);").search(codice)
	verifica(trovato != null, "il bagliore continuo sotto le scintille è compresso")
	if trovato != null:
		var k: float = trovato.get_string(1).to_float()
		verifica(3.2 / (1.0 + 3.2 * k) < 0.55, "col sole basso non supera metà del colore del sole (%.2f)" % (3.2 / (1.0 + 3.2 * k)))
	verifica(codice.contains("col += oro * (fondo_luce + luccica") and not codice.contains("col += sole * spec"),
			"sopra, scintille separate e dorate")
	verifica(codice.contains("float presso_q = (1.0 - smoothstep(VICINO_DA, VICINO_A, impronta))") and codice.contains("const float VICINO_A = 0.55;"),
			"il dettaglio radente si spegne quando un pixel copre mezzo metro: da quota non brulica")


## il difetto: da 4.000 m, sul telefono, le isole basse a strisce. La terra a un metro e il mare sotto cadevano nello
## stesso gradino di una profondità a 24 bit: il mare ora si tiene indietro quanto basta, e solo quanto basta
func prova_il_mare_non_buca_la_terra_da_lontano() -> void:
	const GRADINI := 16777215.0
	var pari_senza: int = 0
	var pari: int = 0
	for vicino_camera: float in [0.15, 0.3]:
		for quota_camera: float in [1000.0, 2000.0, 4000.0, 8000.0]:
			for gradi: int in range(18, 72, 3):
				var terra: float = (quota_camera - 1.0) / sin(deg_to_rad(gradi))
				var acqua: float = quota_camera / sin(deg_to_rad(gradi))
				var indietro: float = Oceano.arretramento(acqua, vicino_camera, Oceano.PASSI_24_BIT)
				# profondità rovesciata: più è grande il numero, più è vicino
				var t: float = roundf(vicino_camera / terra * GRADINI)
				pari_senza += int(t <= roundf(vicino_camera / acqua * GRADINI))
				pari += int(t <= roundf(vicino_camera / (acqua + indietro) * GRADINI))
	verifica(pari_senza > 20, "senza arretrare il mare passa davanti alla terra (%d casi)" % pari_senza)
	uguale(pari, 0, "arretrando il mare la terra a un metro sta sempre davanti")
	verifica(Oceano.arretramento(100.0, 0.15, Oceano.PASSI_24_BIT) < 0.02, "sulla riva da vicino il mare non si sposta: niente buchi")
	uguale(Oceano.arretramento(8000.0, 0.15, 0.0), 0.0, "con la profondità a 32 bit non si tocca niente")


## il difetto: a volo radente la schiuma erano trattini tutti in fila e righe parallele, disegnati da un rumore a celle. Adesso
## il posto lo decidono le creste della cottura (s1.w), e il bianco pieno da vicino è bucato dalla trama
func prova_la_schiuma_da_vicino_sta_sulle_creste() -> void:
	var s: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	var funzione: String = s.get_slice("float schiumette(", 1).get_slice("\n}\n", 0)
	verifica(funzione.length() > 60 and not funzione.contains("rumore2"), "le creste piccole non nascono da un rumore a celle")
	verifica(s.contains("schiumette(filo, s1.w)"), "stanno dove le onde medie si ripiegano")
	var vicino: String = s.get_slice("vec4 t = texture(schiuma_trama, cresta * p1", 1).get_slice("\n\t}\n", 0)
	verifica(vicino.contains("bianca *= mix(1.0,") and vicino.contains("presso_q);"), "la trama buca anche il bianco delle onde lunghe")


## Risacca e frangenti: la trama della schiuma deve tenere i suoi filamenti a ogni distanza. Con una misura fissa (21 m) da
## 150 m di quota restava la media sfocata, e la soglia la ritagliava in macchie bianche dal bordo netto
func prova_la_schiuma_di_riva_resta_a_filamenti() -> void:
	var testo: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	var cerca := RegEx.create_from_string("clamp\\(log2\\(pixel \\* ([0-9.]+) / lato\\), 0\\.0, ([0-9.]+)\\)")
	var trovato: RegExMatch = cerca.search(testo)
	verifica(trovato != null, "la misura della trama segue il pixel")
	if trovato == null:
		return
	var trama: Image = (load("res://oceano/dati/schiuma.png") as Texture2D).get_image()
	trama.decompress()
	trama.convert(Image.FORMAT_RGBA8)
	var livelli: Array[float] = []        # quanto sono staccati i filamenti dal fondo, a ogni livello di riduzione
	while trama.get_width() >= 8:
		livelli.append(_contrasto(trama))
		trama.shrink_x2()
	for pixel: float in [0.1, 0.2, 0.4, 0.6, 0.8]:
		var misura: float = clampf(log(pixel * trovato.get_string(1).to_float() / 21.0) / log(2.0), 0.0, trovato.get_string(2).to_float())
		var lato: float = 21.0 * pow(2.0, floorf(misura))
		var livello: int = clampi(roundi(log(maxf(1.0, pixel * 512.0 / lato)) / log(2.0)), 0, livelli.size() - 1)
		var resta: float = livelli[livello] / livelli[0]
		nota("pixel di %.1f m: trama larga %d m, contrasto rimasto %d%%" % [pixel, int(lato), int(resta * 100.0)])
		verifica(resta > 0.85, "pixel di %.1f m: i filamenti si vedono ancora (%d%%)" % [pixel, int(resta * 100.0)])


## le onde sono le letture più care del mare: con textureGrad() costavano quasi il doppio, a parità di immagine (misurato in Chromium)
func prova_le_onde_si_leggono_senza_gradienti_a_mano() -> void:
	var testo: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	for trama: String in ["t, vec3(uv", "pend0", "pend1", "pend2"]:
		verifica(not testo.contains("textureGrad(%s" % trama), "il mare legge «%s» con texture()" % trama)
	verifica(testo.contains("mix(texture(t, vec3(uv, f.x + base)), texture(t, vec3(uv, f.y + base)), f.z)"), "due fotogrammi delle onde sfumati fra loro")


## sul telefono il mare si paga a pixel: le trame che da lì non cambiano il colore non si leggono
func prova_il_mare_non_legge_trame_che_non_pesano() -> void:
	var testo: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	var trovato: RegExMatch = RegEx.create_from_string("const float MERLETTO_MEDIO = ([0-9.]+);").search(testo)
	verifica(trovato != null, "c'è la soglia del merletto")
	if trovato == null:
		return
	var soglia: float = trovato.get_string(1).to_float()
	# il merletto: la lettura sta dietro la stessa soglia a cui la sfumatura vale 1 (quindi la trama non conta più)
	var corpo: String = testo.get_slice("float merletto(", 1).get_slice("\n}\n", 0)
	var guardia: int = corpo.find("if (impronta_uv < MERLETTO_MEDIO) {")
	verifica(guardia >= 0 and guardia < corpo.find("textureLod(dettagli") and corpo.count("texture") == 1,
			"il merletto legge la trama solo sotto la soglia")
	verifica(corpo.contains("float m = quanta;") and corpo.contains("smoothstep(0.06, MERLETTO_MEDIO, impronta_uv)"),
			"e sopra vale ciò che la sfumatura dava: la parte coperta")
	var diversi: float = 0.0
	for t: float in [0.0, 0.5, 0.87, 1.0]:
		for quanta: float in [0.002, 0.3, 1.0]:
			for uv: float in [soglia, soglia * 1.5, 40.0]:
				var intero: float = lerpf(smoothstep(1.0 - quanta - 0.10, 1.0 - quanta + 0.14, t), quanta, smoothstep(0.06, soglia, uv))
				diversi = maxf(diversi, absf(intero - quanta))
	verifica(diversi < 1.0 / 1024.0, "oltre la soglia il colore è lo stesso (%.6f)" % diversi)
	# la schiuma di riva molto lontana è la media: le sue due letture si saltano
	var velo: String = testo.get_slice("float velo_schiuma(", 1).get_slice("\n}\n", 0)
	var presto: int = velo.find("if (lontano >= 1.0) {\n\t\treturn media;")
	verifica(presto >= 0 and presto < velo.find("textureGrad(") and velo.ends_with("return mix(copre * copre, media, lontano);"),
			"velo_schiuma: la media lontana esce prima di leggere")
	verifica(testo.contains("if (s > 0.0) {      // fuori dalle strie il merletto non si legge\n\t\t\tbianca = max(bianca, s *"),
			"col temporale il merletto delle strie si legge solo sulle strie")
	# quanto si salta: la parte dei pixel di mare di una foto oltre la soglia (il merletto delle creste è largo 23 m)
	var foto: Array = JSON.parse_string(FileAccess.get_file_as_string("res://prove/mondo/inquadrature.json"))
	for voce: Array in [["missione-atollo", 0.8], ["midway-alto", 0.45], ["mare-900", 0.25]]:
		for q: Dictionary in foto:
			if q["nome"] == voce[0]:
				var parte: float = _oltre_impronta(q, soglia * 23.0)
				verifica(parte > float(voce[1]), "%s: il merletto non si legge sul %d%% del mare" % [voce[0], int(parte * 100.0)])
				nota("%s: %d%% dei pixel di mare senza la lettura del merletto" % [voce[0], int(parte * 100.0)])


## la parte dei pixel di mare (piatto) di un'inquadratura che coprono almeno `metri`, a 1900 × 878 punti (iPhone, scala 0,75)
func _oltre_impronta(q: Dictionary, metri: float) -> float:
	var occhio := Vector3(q["da"][0], q["da"][1], q["da"][2])
	var vista := Basis.looking_at(Vector3(q["guarda"][0], q["guarda"][1], q["guarda"][2]) - occhio)
	var t: float = tan(deg_to_rad(float(q["fov"])) * 0.5)
	var punto := func(x: int, y: int) -> Variant:
		var d: Vector3 = vista * Vector3(((x + 0.5) / 950.0 - 1.0) * t * 1900.0 / 878.0, (1.0 - (y + 0.5) / 439.0) * t, -1.0)
		return null if d.y >= -1e-6 else occhio + d * (occhio.y / -d.y)
	var mare: int = 0
	var oltre: int = 0
	for y: int in range(0, 878, 16):
		for x: int in range(0, 1900, 32):
			var p: Variant = punto.call(x, y)
			var a: Variant = punto.call(x + 1, y)
			var b: Variant = punto.call(x, y + 1)
			if p != null and a != null and b != null and occhio.distance_to(p) < MagliaMare.MARE_FINE:
				mare += 1
				oltre += int(sqrt((a as Vector3).distance_to(p) * (b as Vector3).distance_to(p)) >= metri)
	return float(oltre) / maxi(mare, 1)


## il difetto: con l'iPhone in piedi, guardando giù da 400 m, le creste piccole che si rompono erano tondi bianchi pieni (puntini
## duri). Dentro un ciuffo la trama deve lasciare buchi: pochi punti bianchi, il resto trasparente. Qui si rifà `schiumette` dello shader
func prova_le_creste_piccole_sono_ciuffi_e_non_puntini() -> void:
	var testo: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	var cerca := RegEx.create_from_string("copre = smoothstep\\(0\\.0, ([0-9.]+), nata\\);\\s+float ciuffo = smoothstep\\(([0-9.]+) - copre \\* ([0-9.]+), ([0-9.]+) - copre \\* ([0-9.]+), filo\\)[^;]*;\\s+return ciuffo \\* ciuffo;")
	var t: RegExMatch = cerca.search(testo)
	verifica(t != null, "schiumette() si legge ancora")
	verifica(testo.contains("vec2(vv.x, vt.x * 0.4)"), "i filamenti sono lunghi come la cresta, di traverso al vento")
	if t == null:
		return
	var trama: Image = (load("res://oceano/dati/schiuma.png") as Texture2D).get_image()
	trama.decompress()
	for nata: float in [0.15, 0.3, 0.6]:
		var copre: float = smoothstep(0.0, t.get_string(1).to_float(), nata)
		var bianchi: int = 0
		var somma: float = 0.0
		for j: int in 64:
			for i: int in 64:
				var c: Color = trama.get_pixel(i * trama.get_width() / 64, j * trama.get_height() / 64)
				var ciuffo: float = smoothstep(t.get_string(2).to_float() - copre * t.get_string(3).to_float(),
						t.get_string(4).to_float() - copre * t.get_string(5).to_float(), c.r * 0.6 + c.b * 0.4)
				somma += ciuffo * ciuffo
				bianchi += int(ciuffo * ciuffo > 0.7)
		nota("cresta che si rompe %.2f: coperta al %d%%, bianca piena al %d%%" % [nata, int(somma / 40.96), int(bianchi / 40.96)])
		verifica(bianchi < 4096 * 0.25 and somma < 4096 * 0.45, "cresta %.2f: un ciuffo, non un tondo bianco" % nata)


## il difetto: col temporale, da 400 m, le creste rotte erano chiazze bianche piene, come lastre di ghiaccio. Dall'alto devono avere
## buchi, e fra l'una e l'altra ci vogliono righe lunghe nel vento. Qui si rifanno i conti dello shader sulla trama vera
func prova_la_schiuma_del_temporale_dall_alto_non_e_ghiaccio() -> void:
	var testo: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	var cerca := RegEx.create_from_string("tiene = smoothstep\\(([0-9.]+) - ([0-9.]+) \\* bianca, ([0-9.]+) - ([0-9.]+) \\* bianca, ciuffi\\);\\s+float riga = smoothstep\\(([0-9.]+), ([0-9.]+), righe\\)")
	var t: RegExMatch = cerca.search(testo)
	verifica(t != null, "ciuffi e righe del temporale si leggono ancora")
	verifica(testo.contains("max(bianca * (0.12 + 0.88 * tiene), riga), dall_alto)"), "e stanno nella schiuma vista dall'alto")
	if t == null:
		return
	var trama: Image = (load("res://oceano/dati/schiuma.png") as Texture2D).get_image()
	trama.decompress()
	var resta: float = 0.0
	var buchi: int = 0
	var righe: float = 0.0
	for j: int in 64:
		for i: int in 64:
			var g: float = trama.get_pixel(i * trama.get_width() / 64, j * trama.get_height() / 64).g
			var tiene: float = smoothstep(t.get_string(1).to_float() - t.get_string(2).to_float() * 0.95, t.get_string(3).to_float() - t.get_string(4).to_float() * 0.95, g)
			resta += tiene / 4096.0
			buchi += int(tiene < 0.3)
			righe += smoothstep(t.get_string(5).to_float(), t.get_string(6).to_float(), g) / 4096.0
	nota("chiazza piena: ne resta il %d%%, buchi %d%%, righe sul %d%%" % [int(resta * 100.0), int(buchi / 40.96), int(righe * 100.0)])
	verifica(resta > 0.35 and resta < 0.75 and buchi > 4096 * 0.2, "una chiazza piena si rompe in ciuffi ma non sparisce")
	verifica(righe > 0.05 and righe < 0.35, "le righe nel vento sono sottili")


func _contrasto(i: Image) -> float:
	var somma: float = 0.0
	var quadrati: float = 0.0
	var punti: PackedByteArray = i.get_data()
	var quanti: int = i.get_width() * i.get_height()
	for k: int in quanti:
		var v: float = punti[k * 4] / 255.0
		somma += v
		quadrati += v * v
	return sqrt(maxf(quadrati / quanti - pow(somma / quanti, 2.0), 0.0))


## onde.bin è impacchettato in WebP senza perdita: ciò che se ne tira fuori deve essere, byte per byte, ciò che cuoci_onde.py ha cotto
func prova_le_onde_aperte_sono_quelle_cotte() -> void:
	var d: DatiOnde = DatiOnde.new()
	d.info = JSON.parse_string(FileAccess.get_file_as_string(DatiOnde.VIA_INFO))
	var h: HashingContext = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	for nome: String in d.info["voci"]:
		var n: int = int(d.info["voci"][nome]["lato"])
		for im: Image in d._immagini(FileAccess.get_file_as_bytes(DatiOnde.VIA_DATI), [nome]):
			h.update(im.get_data().slice(0, n * n * 4))
	uguale(h.finish().hex_encode(), String(d.info["impronta"]), "le onde aperte sono quelle cotte")


## il browser riceve solo le parti del rumore che meteo e sagome usano davvero
func prova_il_rumore_piccolo_e_un_pezzo_di_quello_intero() -> void:
	var intero: PackedByteArray = FileAccess.get_file_as_bytes("res://nuvole/risorse/rumore_base.bin")
	var piccolo: PackedByteArray = FileAccess.get_file_as_bytes("res://nuvole/risorse/rumore_piccolo.bin")
	uguale(piccolo.size(), 128 * 128 + 64 * 64 * 64, "una fetta e il livello da 64")
	verifica(piccolo.slice(0, 128 * 128) == intero.slice(0, 128 * 128), "la fetta")
	verifica(piccolo.slice(128 * 128) == intero.slice(128 * 128 * 128, 128 * 128 * 128 + 64 * 64 * 64), "il livello da 64")
