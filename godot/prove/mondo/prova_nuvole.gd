extends Prova
## Le nuvole senza scheda grafica: disposizione, densità per il gioco, nascondigli, e che telefoni e computer abbiano le
## stesse nuvole negli stessi posti. Le immagini si guardano con strumenti/mondo/scatta.sh (anche --scatto).

const Meteo := preload("res://nuvole/meteo.gd")


func _monta() -> Nuvole:
	var n := (load("res://nuvole/nuvole.tscn") as PackedScene).instantiate() as Nuvole
	radice.add_child(n)
	n.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	return n


func _ripristina() -> void:
	Mondo.tempo = 0.0
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.imposta(11.0, 0.0)


func prova_campo_di_bel_tempo() -> void:
	var inizio: int = Time.get_ticks_msec()
	var m := Meteo.new()
	m.genera(0.0, Mondo.vento)
	nota("disposizione fatta in %d ms: %d nuvole, coperto il %.0f%%" % [Time.get_ticks_msec() - inizio, m.nuvole.size(), m.copertura * 100.0])
	verifica(m.copertura >= 0.25 and m.copertura <= 0.35, "a livello 0 il cielo coperto è fra 25 e 35%% (%.2f)" % m.copertura)
	var piccole: int = 0
	var grandi: int = 0
	for n: Dictionary in m.nuvole:
		piccole += 1 if float(n["raggio"]) < 700.0 else 0
		grandi += 1 if float(n["raggio"]) > 950.0 else 0
		verifica(float(n["cima"]) <= Meteo.CIELO, "nessuna cima oltre lo strato in cui si marcia (%.0f)" % n["cima"])
	verifica(piccole > grandi * 3, "molte piccole e poche grandi (%d contro %d)" % [piccole, grandi])
	# vario ma giocabile dove si combatte: in (0,0), sul campo di Eastern Island e sulla rotta, anche col vento che gira
	for posto: Vector2 in [Vector2.ZERO, Vector2(2100, -393), Vector2(-3500, -5000)]:
		for tempo: float in [0.0, 300.0, 900.0]:
			var coperti: int = 0
			var tutti: int = 0
			for i: int in range(-20, 20):
				for j: int in range(-20, 20):
					var p: Vector2 = posto + Vector2(i, j) * 200.0 - Mondo.vento * tempo
					var sopra: bool = false
					for quota: float in [720.0, 800.0, 950.0]:
						sopra = sopra or m.densita_meteo(p.x, quota, p.y) > 0.1
					coperti += 1 if sopra else 0
					tutti += 1
			var parte: float = float(coperti) / tutti
			verifica(parte > 0.04 and parte < 0.45, "attorno a %s dopo %.0f s il cielo è vario e c'è posto (coperto %.2f)" % [posto, tempo, parte])


func prova_col_tempo_che_cambia_le_nuvole_restano() -> void:
	var m := Meteo.new()
	m.genera(0.0, Mondo.vento)
	var prima: Array = m.nuvole.duplicate(true)
	m.genera(0.6, Mondo.vento)
	verifica(m.nuvole.size() > prima.size(), "peggiorando se ne aggiungono")
	var perse: int = 0
	for i: int in prima.size():
		perse += 0 if (m.nuvole[i]["centro"] as Vector2).is_equal_approx(prima[i]["centro"]) else 1
	uguale(perse, 0, "quelle che c'erano restano dove sono")


## la marcia legge la mappa, il gioco anche: se una nuvola manca in un punto della mappa, lì viene tagliata
func prova_la_mappa_non_taglia_le_nuvole() -> void:
	var m := Meteo.new()
	m.genera(2.4, Mondo.vento)
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var pieni: int = 0
	var tagliati: int = 0
	for k: int in 4000:
		var i: int = caso.randi() % m.nuvole.size()
		var n: Dictionary = m.nuvole[i]
		var c: Vector2 = n["centro"]
		var p := Vector3(c.x + caso.randf_range(-1.0, 1.0) * float(n["raggio"]), Meteo.BASE + caso.randf() * float(n["alta"]),
			c.y + caso.randf_range(-1.0, 1.0) * float(n["raggio"]))
		var sola: float = m.densita_nuvola(i, p.x, p.y, p.z)
		if sola > 0.05:
			pieni += 1
			tagliati += 1 if m.densita_meteo(p.x, p.y, p.z) < sola - 0.001 else 0
	verifica(pieni > 300, "i punti provati dentro le nuvole sono abbastanza (%d)" % pieni)
	verifica(tagliati <= pieni / 200, "punti di nuvola che la mappa non vede: %d su %d" % [tagliati, pieni])


func prova_densita_combacia_con_il_disegno_dei_telefoni() -> void:
	# la vista dall'alto dell'atlante (quella che si vede) contro densita() in colonna (quella del gioco)
	var m := Meteo.new()
	m.genera(0.0, Mondo.vento)
	var atlante: Image = (load("res://nuvole/risorse/atlante_a.png") as Texture2D).get_image()
	atlante.decompress()
	var uguali: int = 0
	var tutti: int = 0
	var vista: Dictionary[int, bool] = {}
	for i: int in m.nuvole.size():
		var n: Dictionary = m.nuvole[i]
		var forma: int = n["forma"]
		if vista.has(forma):
			continue
		vista[forma] = true
		var raggio: float = n["raggio"]
		var c: Vector2 = n["centro"]
		for gx: int in 16:
			for gz: int in 16:
				var lx: float = (gx + 0.5) / 8.0 - 1.0
				var lz: float = (gz + 0.5) / 8.0 - 1.0
				var fitta: float = 0.0
				for k: int in 24:
					fitta = maxf(fitta, m.densita_nuvola(i, c.x + lx * raggio, Meteo.BASE + float(n["alta"]) * (k + 0.5) / 24.0, c.y + lz * raggio))
				# nell'atlante: destra = x (specchiata con la nuvola), su = -z
				var u: int = (forma % 8) * 256 + int((lx * float(n["specchio"]) * 0.5 + 0.5) * 256.0)
				var v: int = (forma / 8) * 512 + 352 + int((lz * 0.5 + 0.5) * 160.0)
				var copre: float = atlante.get_pixel(u, v).a
				if fitta > 0.6 or copre > 0.6 or (fitta < 0.05 and copre < 0.05):
					tutti += 1
					uguali += 1 if (fitta > 0.15) == (copre > 0.3) else 0
	nota("forme confrontate %d, punti d'accordo %d su %d" % [vista.size(), uguali, tutti])
	verifica(vista.size() >= 14, "si confrontano quasi tutte le forme (%d)" % vista.size())
	verifica(float(uguali) / tutti > 0.93, "disegno e densità vanno d'accordo (%.1f%%)" % (100.0 * uguali / tutti))


func prova_i_telefoni_hanno_le_stesse_nuvole() -> void:
	var nuvole: Nuvole = _monta()
	Mondo.imposta(10.0, 0.0)
	Mondo.tempo = 137.0
	var sagome: Node = nuvole.get(&"_sagome")
	var vero := Vector3(21000.0, 900.0, -13000.0)
	var spinta: Vector2 = nuvole.spostamento()
	# senza cono di vista: tutto quello che c'è attorno
	var inizio: int = Time.get_ticks_usec()
	var lista: Array[Array] = sagome.call(&"elenca", vero, Vector3.FORWARD, -1.0, 0.6)
	nota("elenco completo attorno: %d cartelli in %.1f ms" % [lista.size(), (Time.get_ticks_usec() - inizio) / 1000.0])
	var posti: Dictionary[Vector2i, bool] = {}
	for s: Array in lista:
		if int(s[7]) != 1:
			var p: Vector3 = s[1]
			posti[Vector2i(roundi(fposmod(p.x + vero.x - spinta.x, Meteo.PERIODO)), roundi(fposmod(p.z + vero.z - spinta.y, Meteo.PERIODO)))] = true
	var mancanti: int = 0
	var vicine: int = 0
	for n: Dictionary in nuvole.meteo.nuvole:
		var c: Vector2 = n["centro"]
		if Meteo.giro(c - Vector2(vero.x - spinta.x, vero.z - spinta.y)).length() < 12000.0:
			vicine += 1
			mancanti += 0 if posti.has(Vector2i(roundi(c.x), roundi(c.y))) else 1
	verifica(vicine > 100, "attorno ci sono nuvole (%d)" % vicine)
	uguale(mancanti, 0, "entro 12 km ogni nuvola del cielo ha il suo cartello, nel suo posto")
	_ripristina()


func prova_tetto_di_schermi_ridisegnati() -> void:
	var nuvole: Nuvole = _monta()
	var c := Camera3D.new()
	radice.add_child(c)
	c.current = true
	nuvole.imposta_camera(c)
	var sagome: Node = nuvole.get(&"_sagome")
	var peggio: float = 0.0
	var millisecondi: float = 0.0
	var giri: int = 0
	for livello: float in [0.0, 1.0, 3.0]:
		Mondo.imposta(10.0, livello)
		for quota: float in [30.0, 700.0, 1100.0, 2600.0]:
			for verso: float in [0.0, 1.7, 3.4, 5.0]:
				var qui := Vector3(verso * 3000.0, quota, -verso * 2000.0)
				c.look_at_from_position(Mondo.in_scena(qui), Mondo.in_scena(qui + Vector3(sin(verso), 0.0, cos(verso)) * 1000.0), Vector3.UP)
				var inizio: int = Time.get_ticks_usec()
				sagome.call(&"_aggiorna")
				millisecondi += (Time.get_ticks_usec() - inizio) / 1000.0
				giri += 1
				peggio = maxf(peggio, float(sagome.get(&"schermi_ridisegnati")))
				verifica(int(sagome.get(&"disegnati")) <= 350, "non più cartelli del profilo")
	nota("sagome: al massimo %.2f schermi ridisegnati; in media %.1f ms di processore a fotogramma" % [peggio, millisecondi / giri])
	verifica(peggio <= 2.0, "schermi ridisegnati sotto il tetto (%.2f)" % peggio)
	_ripristina()


func prova_nascondigli_e_densita() -> void:
	var nuvole: Nuvole = _monta()
	Mondo.imposta(10.0, 0.0)
	Mondo.tempo = 240.0
	var p := Vector3(2100.0, 900.0, -393.0)
	var trovate: Array[Vector4] = nuvole.nubi_vicine(p, 4000.0)
	verifica(trovate.size() >= 5, "attorno al campo ci sono nuvole in cui nascondersi (%d)" % trovate.size())
	var vuote: int = 0
	var prima: float = 0.0
	for v: Vector4 in trovate:
		var q := Vector3(v.x, v.y, v.z)
		verifica(q.distance_to(p) <= 4000.0 + v.w, "entro il raggio chiesto")
		verifica(q.distance_to(p) >= prima - 0.01, "dalla più vicina")
		prima = q.distance_to(p)
		vuote += 1 if nuvole.densita(q) < 0.6 else 0
		verifica(nuvole.densita(Vector3(v.x, 450.0, v.z)) == 0.0, "sotto la base non c'è nuvola")
	verifica(vuote <= trovate.size() / 20, "nel cuore dei nascondigli la nuvola è fitta (%d vuoti su %d)" % [vuote, trovate.size()])
	# la densità sta nelle coordinate vere: lo scatto dell'origine non la sposta
	var q0 := Vector3(trovate[0].x, trovate[0].y, trovate[0].z)
	var d0: float = nuvole.densita(q0)
	Mondo.metti_origine(Vector3(9000.0, 0.0, -9000.0))
	vicino(nuvole.densita(q0), d0, 0.0001, "densità uguale con l'origine spostata")
	# e col vento la nuvola si sposta
	Mondo.tempo = 250.0
	var mossa := Vector3(q0.x + Mondo.vento.x * 10.0, q0.y, q0.z + Mondo.vento.y * 10.0)
	vicino(nuvole.densita(mossa), d0, 0.01, "dieci secondi dopo è andata col vento")
	_ripristina()


func prova_dentro_una_nuvola_il_telefono_vede_bianco() -> void:
	var nuvole: Nuvole = _monta()
	Mondo.imposta(10.0, 0.0)
	var c := Camera3D.new()
	radice.add_child(c)
	c.current = true
	nuvole.imposta_camera(c)
	var v: Vector4 = nuvole.nubi_vicine(Vector3(0.0, 900.0, 0.0), 6000.0)[0]
	var sagome: Node = nuvole.get(&"_sagome")
	var velo: MeshInstance3D = sagome.get(&"_dentro")
	c.position = Mondo.in_scena(Vector3(v.x, v.y, v.z))
	sagome.call(&"_aggiorna")
	verifica(velo.visible, "dentro la nuvola il velo c'è")
	c.position = Mondo.in_scena(Vector3(v.x, 200.0, v.z))
	sagome.call(&"_aggiorna")
	verifica(not velo.visible, "sotto la base il velo non c'è")
	_ripristina()


## la stessa lettura di sole_tra_nuvole() in comune/aria.gdshaderinc: l'ombra cade dalla parte opposta al sole
func prova_l_ombra_cade_sotto_le_nuvole() -> void:
	var nuvole: Nuvole = _monta()
	Mondo.imposta(8.0, 0.0)
	Mondo.tempo = 410.0
	var c := Camera3D.new()
	radice.add_child(c)
	c.position = Mondo.in_scena(Vector3(20000.0, 100.0, -15000.0))
	nuvole.imposta_camera(c)
	var mappe: Dictionary = Mondo.get(&"_mappe")
	var ombra: Image = (mappe[&"nuvole_ombra"] as Texture2D).get_image()
	var r: Vector4 = nuvole.rettangolo_ombra()
	var sole: Vector3 = Mondo.direzione_sole()
	var verso := Vector2(sole.x, sole.z) / maxf(sole.y, 0.18)
	var sotto: float = 0.0
	var quanti: int = 0
	var spinta: Vector2 = nuvole.spostamento()
	for n: Dictionary in nuvole.meteo.nuvole:
		if float(n["raggio"]) < 600.0 or quanti >= 60:
			continue
		var cuore: Vector2 = (n["centro"] as Vector2) + spinta
		cuore += Vector2(roundf((20000.0 - cuore.x) / Meteo.PERIODO), roundf((-15000.0 - cuore.y) / Meteo.PERIODO)) * Meteo.PERIODO
		var terra: Vector2 = cuore - verso * (Meteo.BASE + float(n["alta"]) * 0.35)
		var uv: Vector2 = (terra - Vector2(r.x, r.y)) / Vector2(r.z, r.w)
		sotto += ombra.get_pixel(clampi(int(uv.x * ombra.get_width()), 0, ombra.get_width() - 1),
			clampi(int(uv.y * ombra.get_height()), 0, ombra.get_height() - 1)).r
		quanti += 1
	var media: float = 0.0
	for k: int in 2000:
		media += ombra.get_pixel((k * 37) % ombra.get_width(), (k * 91) % ombra.get_height()).r
	sotto /= maxi(quanti, 1)
	media /= 2000.0
	nota("sole che passa: %.2f sotto le nuvole grandi, %.2f in media" % [sotto, media])
	verifica(quanti >= 30, "nuvole grandi a sufficienza (%d)" % quanti)
	verifica(sotto < 0.55 and media > 0.65, "sotto le nuvole c'è ombra, altrove sole (%.2f contro %.2f)" % [sotto, media])
	_ripristina()
