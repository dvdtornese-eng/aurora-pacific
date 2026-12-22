extends Prova
## Le nuvole senza scheda grafica: disposizione, densità per il gioco, nascondigli, e che telefoni e computer abbiano le
## stesse nuvole negli stessi posti. Le immagini si guardano con strumenti/mondo/scatta.sh (anche --scatto).

const Meteo := preload("res://nuvole/meteo.gd")
const Sagome := preload("res://nuvole/sagome/sagome.gd")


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


func _monta_con_camera() -> Array:
	var nuvole: Nuvole = _monta()
	var c := Camera3D.new()
	radice.add_child(c)
	c.current = true
	nuvole.imposta_camera(c)
	return [nuvole, c, nuvole.get(&"_sagome")]


func _punta(c: Camera3D, qui: Vector3, verso: Vector3) -> void:
	c.look_at_from_position(Mondo.in_scena(qui), Mondo.in_scena(qui + verso * 1000.0), Vector3.UP)


## le nuvole del cielo che stanno nell'inquadratura entro `raggio` e non hanno il loro cartello nel loro posto
func _mancanti(nuvole: Nuvole, c: Camera3D, sagome: Node, raggio_max: float, raggio_min: float) -> Vector2i:
	var posti: Dictionary[Vector2i, bool] = {}
	for v: Array in sagome.call(&"voci"):
		var p: Vector3 = v[0]
		posti[Vector2i(roundi(fposmod(p.x, Meteo.PERIODO)), roundi(fposmod(p.z, Meteo.PERIODO)))] = true
	var vero: Vector3 = Mondo.in_simulazione(c.global_position)
	var spinta: Vector2 = nuvole.spostamento()
	var forma: float = c.get_viewport().get_visible_rect().size.aspect()
	var tan_mezzo: float = tan(deg_to_rad(c.fov) * 0.5)
	var quante: int = 0
	var senza: int = 0
	for n: Dictionary in nuvole.meteo.nuvole:
		var centro: Vector2 = n["centro"]
		var rel: Vector2 = Meteo.giro(centro - Vector2(vero.x - spinta.x, vero.z - spinta.y))
		var d := Vector3(rel.x, Meteo.BASE + float(n["alta"]) * 0.5 - vero.y, rel.y)
		if rel.length() > raggio_max or float(n["raggio"]) < raggio_min:
			continue
		var fondo: float = d.dot(-c.global_basis.z)
		if fondo <= 0.0 or absf(d.dot(c.global_basis.x)) > fondo * tan_mezzo * forma or absf(d.dot(c.global_basis.y)) > fondo * tan_mezzo:
			continue
		quante += 1
		var k := Vector2i(roundi(fposmod(centro.x, Meteo.PERIODO)), roundi(fposmod(centro.y, Meteo.PERIODO)))
		senza += 0 if posti.has(k) else 1
	return Vector2i(quante, senza)


func prova_i_telefoni_hanno_le_stesse_nuvole() -> void:
	var m: Array = _monta_con_camera()
	var nuvole: Nuvole = m[0]
	var c: Camera3D = m[1]
	var sagome: Node = m[2]
	Mondo.imposta(10.0, 0.0)
	Mondo.tempo = 137.0
	var quante: int = 0
	var senza: int = 0
	for k: int in 6:
		_punta(c, Vector3(21000.0, 900.0, -13000.0), Vector3(sin(k * 1.05), 0.0, cos(k * 1.05)))
		sagome.call(&"_aggiorna")
		var r: Vector2i = _mancanti(nuvole, c, sagome, 9000.0, 0.0)
		quante += r.x
		senza += r.y
	verifica(quante > 100, "attorno ci sono nuvole (%d)" % quante)
	verifica(senza <= quante / 100, "entro 9 km ogni nuvola inquadrata ha il suo cartello, nel suo posto (%d senza su %d)" % [senza, quante])
	_ripristina()


## sul telefono il campo non finisce a 16 km: le nuvole grandi si vedono fino a 40 km e più
func prova_i_telefoni_vedono_lontano() -> void:
	var m: Array = _monta_con_camera()
	var c: Camera3D = m[1]
	var sagome: Node = m[2]
	Mondo.imposta(6.75, 0.2)
	var lontane: int = 0
	var tutte: int = 0
	for k: int in 4:
		var qui := Vector3(-5300.0, 4300.0, -7100.0)
		var verso := Vector3(sin(k * 1.57), -0.1, cos(k * 1.57)).normalized()
		_punta(c, qui, verso)
		sagome.call(&"_aggiorna")
		var spinta: Vector2 = Mondo.vento * Mondo.tempo
		var fin_dove: int = 0
		for v: Array in sagome.call(&"voci"):
			var d: float = Vector2((v[0] as Vector3).x + spinta.x - qui.x, (v[0] as Vector3).z + spinta.y - qui.z).length()
			fin_dove += 1 if d > 30000.0 and float(v[3]) > 0.5 else 0
		lontane += fin_dove
		tutte += int(sagome.get(&"disegnati"))
		verifica(fin_dove >= 15, "oltre 30 km ci sono ancora nuvole (%d)" % fin_dove)
		verifica(int(sagome.get(&"disegnati")) <= Sagome.TETTO_CARTELLI, "non più di %d cartelli" % Sagome.TETTO_CARTELLI)
	nota("cartelli: %d in media, di cui %d oltre 30 km; triangoli %d" % [tutte / 4, lontane / 4, tutte / 4 * 8])
	_ripristina()


## il processore: a camera che vola e vira l'elenco si rifà a rate. Si conta il lavoro, non il tempo.
func prova_il_lavoro_del_processore_e_a_rate() -> void:
	var m: Array = _monta_con_camera()
	var nuvole: Nuvole = m[0]
	var c: Camera3D = m[1]
	var sagome: Node = m[2]
	Mondo.imposta(10.0, 0.0)
	var qui := Vector3(-4000.0, 900.0, 3000.0)
	var rotta: float = 0.0
	_punta(c, qui, Vector3.FORWARD)
	sagome.call(&"_aggiorna")
	var rifatti: int = sagome.get(&"subito")
	var peggio: int = 0
	var somma: int = 0
	var quante: int = 0
	var senza: int = 0
	var fotogrammi: int = 600
	var inizio: int = Time.get_ticks_usec()
	for k: int in fotogrammi:
		# 30 fotogrammi al secondo, 130 m/s, una virata a 30 gradi al secondo per metà del volo
		rotta += deg_to_rad(1.0) if k > 300 else 0.0
		var verso := Vector3(sin(rotta), 0.0, -cos(rotta))
		qui += verso * 130.0 / 30.0
		Mondo.tempo += 1.0 / 30.0
		_punta(c, qui, verso)
		sagome.call(&"_aggiorna")
		var fatto: int = sagome.get(&"lavoro")
		peggio = maxi(peggio, fatto)
		somma += fatto
		if k % 20 == 19:
			var r: Vector2i = _mancanti(nuvole, c, sagome, 9000.0, 300.0)
			quante += r.x
			senza += r.y
	var micro: float = (Time.get_ticks_usec() - inizio) / float(fotogrammi)
	nota("lavoro a fotogramma: in media %d unità, al più %d; elenchi finiti %d; qui %.0f us a fotogramma, prova compresa (solo indicativo)" % [
		somma / fotogrammi, peggio, sagome.get(&"giri"), micro])
	uguale(int(sagome.get(&"subito")), rifatti, "volando e virando l'elenco non si rifà mai tutto in una volta")
	verifica(peggio <= Sagome.LAVORO + 2, "a fotogramma al più %d unità (%d)" % [Sagome.LAVORO, peggio])
	verifica(somma / fotogrammi <= Sagome.LAVORO, "in media meno del tetto")
	verifica(int(sagome.get(&"giri")) > 15, "l'elenco si rinnova spesso (%d volte in 20 s)" % sagome.get(&"giri"))
	verifica(quante > 200 and senza <= quante / 50, "intanto nessuna nuvola manca dall'inquadratura (%d su %d)" % [senza, quante])
	# uno stacco di camera (come nei filmati e nelle foto), anche corto: l'elenco è giusto al primo fotogramma
	var prima: int = sagome.get(&"subito")
	_punta(c, qui + Vector3(600.0, 0.0, 0.0), Vector3.FORWARD)
	var t0: int = Time.get_ticks_usec()
	sagome.call(&"_aggiorna")
	nota("elenco rifatto in una volta: %d unità, %.1f ms (solo agli stacchi)" % [sagome.get(&"lavoro"), (Time.get_ticks_usec() - t0) / 1000.0])
	uguale(int(sagome.get(&"subito")), prima + 1, "dopo uno stacco l'elenco si rifà subito")
	verifica(_mancanti(nuvole, c, sagome, 9000.0, 300.0).y <= 3, "e non manca niente")
	# fermi, non si lavora
	for k: int in 40:
		sagome.call(&"_aggiorna")
	uguale(int(sagome.get(&"lavoro")), 0, "a camera ferma l'elenco non si tocca")
	_ripristina()


func prova_tetto_di_schermi_ridisegnati() -> void:
	var m: Array = _monta_con_camera()
	var c: Camera3D = m[1]
	var sagome: Node = m[2]
	var peggio: float = 0.0
	var fogli: float = 0.0
	for livello: float in [0.0, 1.0, 3.0]:
		Mondo.imposta(10.0, livello)
		for quota: float in [30.0, 700.0, 1100.0, 2600.0]:
			for verso: float in [0.0, 1.7, 3.4, 5.0]:
				_punta(c, Vector3(verso * 3000.0, quota, -verso * 2000.0), Vector3(sin(verso), 0.0, cos(verso)))
				sagome.call(&"_aggiorna")
				peggio = maxf(peggio, float(sagome.get(&"schermi_ridisegnati")))
				fogli = maxf(fogli, float(sagome.get(&"secondi_fogli")))
				verifica(int(sagome.get(&"disegnati")) <= Sagome.TETTO_CARTELLI, "non più cartelli del tetto")
	nota("sagome: al massimo %.2f schermi ridisegnati, più %.2f per il secondo foglio delle vicine" % [peggio, fogli])
	verifica(fogli <= 1.8, "il secondo foglio resta nel tetto (%.2f)" % fogli)
	verifica(peggio <= 2.0, "schermi ridisegnati sotto il tetto (%.2f)" % peggio)
	_ripristina()


## gruppi in file con larghi vuoti, poche grandi che dominano, le piccole velate
func prova_campo_a_gruppi_con_vuoti() -> void:
	var m := Meteo.new()
	m.genera(0.0, Mondo.vento)
	var coperti := PackedByteArray()
	coperti.resize(128 * 128)
	for y: int in 128:
		for x: int in 128:
			var p := Vector2(x + 0.5, y + 0.5) * 250.0
			var k: int = (floori(p.y / Meteo.TEXEL) * Meteo.LATO + floori(p.x / Meteo.TEXEL)) * 2
			for o: int in 2:
				var i: int = m.indici[k + o]
				if i != 0:
					for quota: float in [720.0, 850.0, 1000.0]:
						if m.densita_nuvola(i - 1, p.x, quota, p.y) > 0.05:
							coperti[y * 128 + x] = 1
	var vuoti: int = 0
	for y: int in range(0, 128, 2):
		for x: int in range(0, 128, 2):
			var libero: bool = true
			for dy: int in range(-4, 5):
				for dx: int in range(-4, 5):
					if dx * dx + dy * dy <= 16 and coperti[posmod(y + dy, 128) * 128 + posmod(x + dx, 128)] == 1:
						libero = false
			vuoti += 1 if libero else 0
	var parte: float = vuoti / 4096.0
	nota("mare a più di 1 km da ogni nuvola: %.0f%%" % (parte * 100.0))
	verifica(parte > 0.10, "ci sono vuoti larghi almeno 2 km fra i gruppi (%.2f del mare)" % parte)
	for n: Dictionary in m.nuvole:
		var raggio: float = n["raggio"]
		verifica((float(n["densa"]) < 1.0) == (raggio < 520.0), "le piccole sono velate, le altre compatte")


func prova_ci_si_nasconde_solo_nelle_nuvole_compatte() -> void:
	var nuvole: Nuvole = _monta()
	Mondo.imposta(10.0, 0.0)
	var velate: int = 0
	for v: Vector4 in nuvole.nubi_vicine(Vector3(0.0, 900.0, 0.0), 8000.0):
		velate += 1 if v.w < 80.0 else 0
	uguale(velate, 0, "fra i nascondigli non ci sono sbuffi")
	_ripristina()


## la luce: la marcia e i cartelli usano le stesse costanti, l'ombra è più azzurra del sole. (Il rapporto fra lato al sole
## e lato in ombra si misura sui pixel: circa 2,2 a 1 alle 6:45 e 1,7-1,9 alle 11.)
func prova_la_luce_e_una_sola() -> void:
	var luce: String = FileAccess.get_file_as_string("res://nuvole/luce.gdshaderinc")
	var marcia: String = FileAccess.get_file_as_string("res://nuvole/volume/marcia.comp")
	for nome: String in ["NUV_FONDO", "NUV_AVANTI", "NUV_ROVESCIO"]:
		vicino(_costante(marcia, nome), _costante(luce, nome), 0.0001, "%s uguale nella marcia e nei cartelli" % nome)
	for via: String in ["res://nuvole/volume/componi.gdshader", "res://nuvole/sagome/sagoma.gdshader"]:
		verifica(FileAccess.get_file_as_string(via).contains("#include \"res://nuvole/luce.gdshaderinc\""), "%s usa la luce comune" % via)
	var forno: String = FileAccess.get_file_as_string("res://nuvole/cuoci.py")
	verifica(forno.contains("np.exp(-od * 0.34) * 0.84 + np.exp(-od * 0.05) * 0.16") and marcia.contains("0.84 * exp(-od * 0.34) + 0.16 * exp(-od * 0.05)"),
		"l'atlante è cotto con la stessa curva della marcia")
	verifica(forno.contains("0.62 + 0.38 * piega") and is_equal_approx(_costante(marcia, "NUV_PIEGA"), 0.62), "le pieghe pesano uguale")
	var dati := DatiCielo.new()
	for ora: float in [6.75, 11.0]:
		Mondo.imposta(ora, 0.0)
		var sole: Vector3 = Mondo.direzione_sole()
		var colore: Vector3 = dati.luce_sole(rad_to_deg(asin(sole.y)))
		var zenit: Vector3 = dati.colore_cielo(sole.y, 0.0, 1.0)
		var ombra: Vector3 = Vector3.ONE.lerp(zenit / zenit.dot(Vector3(0.2126, 0.7152, 0.0722)), _costante(luce, "NUV_AZZURRO"))
		verifica(ombra.z / ombra.x > 1.2 and ombra.z / ombra.x > colore.z / colore.x * 1.2,
			"alle %.2f l'ombra è azzurro-grigia, più fredda del sole (%.2f contro %.2f)" % [ora, ombra.z / ombra.x, colore.z / colore.x])
	_ripristina()


func _costante(testo: String, nome: String) -> float:
	var re := RegEx.create_from_string(nome.replace("+", "\\+").replace(".", "\\.") + "(?:\\s*=)?\\s*([0-9.]+)")
	var r: RegExMatch = re.search(testo)
	return r.get_string(1).to_float() if r != null else -1.0


## lo shader e il processore devono essere d'accordo su fin dove si vede
func prova_lo_stesso_orizzonte_in_shader_e_in_elenco() -> void:
	var shader: String = FileAccess.get_file_as_string("res://nuvole/sagome/sagoma.gdshader")
	vicino(_costante(shader, "const float ORIZZONTE"), Sagome.ORIZZONTE, 0.1, "orizzonte")
	vicino(_costante(shader, "const float LONTANO_PICCOLE"), Sagome.LONTANO_PICCOLE, 0.1, "piccole")
	vicino(_costante(shader, "const float PICCOLO"), Sagome.PICCOLO, 0.00001, "puntini")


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


## la continuità sui telefoni: in volo a 120 m/s con virate, nessuna nuvola ben visibile compare, sparisce o cambia di colpo
func prova_in_volo_le_nuvole_non_scattano() -> void:
	var m: Array = _monta_con_camera()
	var c: Camera3D = m[1]
	var sagome: Node = m[2]
	var scatti: int = 0
	var peggio: float = 0.0
	var guardate: int = 0
	for volo: Array in [[Vector3(-4000.0, 900.0, 3000.0), 0.0], [Vector3(9000.0, 1800.0, -5000.0), 2.0], [Vector3(-12000.0, 60.0, 12000.0), 4.0]]:
		Mondo.imposta(10.0, 0.3)
		Mondo.tempo = 30.0
		var qui: Vector3 = volo[0]
		var rotta: float = volo[1]
		var prima: Dictionary[Vector2i, float] = {}
		for k: int in 600:
			rotta += deg_to_rad(15.0 / 30.0) if k > 200 else 0.0
			var verso := Vector3(sin(rotta), 0.0, -cos(rotta))
			qui += verso * 120.0 / 30.0
			Mondo.tempo += 1.0 / 30.0
			_punta(c, qui, verso)
			sagome.call(&"_aggiorna")
			var adesso: Dictionary[Vector2i, float] = {}
			var spinta: Vector2 = Mondo.vento * Mondo.tempo
			var voci: Array = sagome.call(&"voci")
			for v: Array in voci:
				var p: Vector3 = v[0]
				adesso[Vector2i(roundi(p.x), roundi(p.z))] = v[3]
			if k > 0:
				# le nuvole ben in vista: dentro l'inquadratura e alte almeno un cinquantesimo dello schermo
				for v: Array in voci:
					var p: Vector3 = v[0]
					var d := Vector3(p.x + spinta.x - qui.x, p.y - qui.y, p.z + spinta.y - qui.z)
					var fondo: float = d.dot(verso)
					var mezza: float = float(v[1]) * 0.35 / maxf(d.length(), 1.0)
					if fondo <= 0.0 or d.length() > 25000.0 or mezza < 0.025 or absf(d.dot(c.global_basis.x)) > fondo * 0.9 or absf(d.y) > fondo * 0.5:
						continue
					guardate += 1
					var salto: float = absf(float(v[3]) - float(prima.get(Vector2i(roundi(p.x), roundi(p.z)), 0.0)))
					peggio = maxf(peggio, salto)
					scatti += 1 if salto > 0.2 else 0
			prima = adesso
	nota("nuvole in vista seguite per %d fotogrammi-nuvola: %d scatti di opacità oltre 0,2 (il peggiore %.2f)" % [guardate, scatti, peggio])
	verifica(guardate > 3000, "si seguono abbastanza nuvole (%d)" % guardate)
	verifica(scatti == 0, "nessuna nuvola ben visibile compare o sparisce di colpo (%d)" % scatti)
	_ripristina()


## tramonto e alba dorati: con il sole sotto i 12 gradi la luce diretta sulle nuvole è molto più satura di quella a 16-20
func prova_tramonto_e_alba_piu_saturi() -> void:
	var luce: String = FileAccess.get_file_as_string("res://nuvole/luce.gdshaderinc")
	var soglie: PackedStringArray = RegEx.create_from_string("NUV_BASSO = vec2\\(([0-9.]+), ([0-9.]+)\\)").search(luce).strings
	var saturo: float = _costante(luce, "NUV_SATURO")
	var bianco: float = _costante(luce, "NUV_BIANCO")
	var dati := DatiCielo.new()
	var pesi := Vector3(0.2126, 0.7152, 0.0722)
	var rapporti := PackedFloat32Array()
	for gradi: float in [10.0, 18.0]:
		var sole: Vector3 = dati.luce_sole(gradi)
		var c: Vector3 = sole.lerp(sole.dot(pesi) * Vector3(1.05, 1.0, 0.93), bianco)
		var basso: float = 1.0 - smoothstep(soglie[1].to_float(), soglie[2].to_float(), sin(deg_to_rad(gradi)))
		var n: Vector3 = c / c.dot(pesi)
		var e: float = lerpf(1.0, saturo, basso)
		rapporti.append(pow(n.x, e) / pow(n.z, e))
	nota("rosso su blu della luce sulle nuvole: %.1f a 10 gradi, %.1f a 18" % [rapporti[0], rapporti[1]])
	verifica(rapporti[0] > 5.0, "al tramonto la luce è arancio-oro (rosso su blu %.1f)" % rapporti[0])
	verifica(rapporti[0] > rapporti[1] * 2.5, "molto più satura che a 18 gradi")
	verifica(rapporti[1] < 2.0, "a metà mattina è un bianco caldo (%.1f)" % rapporti[1])


## le torri: poche, non più di una ogni 6 km in media, e di quattro sagome diverse
func prova_torri_poche_e_diverse() -> void:
	var m := Meteo.new()
	m.genera(0.0, Mondo.vento)
	var torri: int = 0
	var sagome: Dictionary[int, bool] = {}
	var alte := PackedFloat32Array()
	for n: Dictionary in m.nuvole:
		if int(n["forma"]) >= Meteo.CONGESTO.x and int(n["forma"]) < Meteo.CUMULONEMBO.x:
			torri += 1
			sagome[int(n["forma"])] = true
			alte.append(n["alta"])
	var distanza: float = sqrt(Meteo.PERIODO * Meteo.PERIODO / maxf(torri, 1.0)) / 1000.0
	alte.sort()
	nota("torri: %d, una ogni %.1f km, alte da %.0f a %.0f m, %d sagome" % [torri, distanza, alte[0], alte[alte.size() - 1], sagome.size()])
	verifica(distanza >= 6.0 and distanza <= 14.0, "una torre ogni 6-14 km (%.1f)" % distanza)
	verifica(sagome.size() >= 3, "almeno tre sagome diverse (%d)" % sagome.size())
	verifica(alte[alte.size() - 1] > alte[0] * 1.6, "altezze diverse")
	var rapporti: Array[float] = []
	for k: int in Meteo.CONGESTO.y:
		rapporti.append(float(m.forme[Meteo.CONGESTO.x + k]["aspetto"]))
	verifica(rapporti.max() > rapporti.min() * 1.5, "le quattro forme hanno proporzioni diverse")


## memoria sul telefono: atlante compresso (un byte a punto, con i livelli ridotti), forme e rumore del processore, mappe
func prova_memoria_sul_telefono() -> void:
	var m := Meteo.new()
	m.genera(0.0, Mondo.vento)
	var atlante: int = 0
	for nome: String in ["atlante_a", "atlante_b"]:
		var t := load("res://nuvole/risorse/%s.png" % nome) as Texture2D
		atlante += t.get_width() * t.get_height() * 4 / 3
		verifica(FileAccess.get_file_as_string("res://nuvole/risorse/%s.png.import" % nome).contains("compress/mode=2"), "%s compresso" % nome)
	var processore: int = (m.get(&"_sdf") as PackedByteArray).size() + (m.get(&"_base") as PackedByteArray).size() \
			+ m.indici.size() * 4 + 256 * 256 * 2 + m.dati.size() * 4
	var ombra: int = 384 * 384
	var totale: float = (atlante + processore + ombra) / 1048576.0
	nota("nuvole in memoria sul telefono: atlante %.1f MB, processore %.1f MB, ombra %.2f MB, in tutto %.1f MB" % [
		atlante / 1048576.0, processore / 1048576.0, ombra / 1048576.0, totale])
	verifica(totale < 10.0, "sotto i 10 MB (%.1f)" % totale)


## un aereo davanti a una nuvola non sparisce: la composizione confronta ogni nuvola con la profondità del punto.
## (La misura vera, punto per punto, è prove/mondo/nuvole/davanti.tscn con la scheda grafica.)
func prova_la_composizione_guarda_la_profondita() -> void:
	var componi: String = FileAccess.get_file_as_string("res://nuvole/volume/componi.gdshader")
	verifica(componi.contains("texelFetch(nuvole, p, 0) * mix(1.0, davanti, oltre)"), "ogni vicino è tagliato alla profondità del punto")
	verifica(FileAccess.get_file_as_string("res://nuvole/volume/marcia.comp").contains("vec4(scena, lontano, prima, 0.0)"),
		"la marcia dice dove comincia la nuvola")
	verifica(FileAccess.get_file_as_string("res://nuvole/sagome/sagoma.gdshader").contains("DUE_FOGLI"), "sui telefoni i cartelli vicini hanno due fogli")


## nel browser le classi della scheda video usate dalla marcia non esistono: con un preload nuvole.gd intero non si caricava
func prova_la_marcia_si_carica_solo_se_serve() -> void:
	var testo: String = FileAccess.get_file_as_string("res://nuvole/nuvole.gd")
	verifica(not testo.contains("preload(\"res://nuvole/volume"), "niente preload della marcia volumetrica in nuvole.gd")
	verifica(load("res://nuvole/volume/effetto.gd") is GDScript, "la marcia volumetrica si carica su richiesta")
