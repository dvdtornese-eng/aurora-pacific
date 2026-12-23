extends Prova
## Le nuvole senza scheda grafica: disposizione, densità per il gioco, nascondigli, e che telefoni e computer abbiano le
## stesse nuvole negli stessi posti. Le immagini si guardano con strumenti/mondo/scatta.sh (anche --scatto).

const Meteo := preload("res://nuvole/meteo.gd")
const Sagome := preload("res://nuvole/sagome/sagome.gd")

## dodici momenti della rotta di op3-m1 con la camera della Regia (secondo, posto, sguardo, alto, campo visivo), più due punti
## bassi vicino all'atollo. Il conto degli schermi ridisegnati si fa qui
const ROTTA: Array = [
	[2.0, -5483, 4292, -7304, -0.6694, -0.1627, -0.7248, -0.1104, 0.9867, -0.1195, 60.0],
	[10.0, -6085, 4234, -7960, -0.6656, -0.1607, -0.7288, -0.1084, 0.9870, -0.1186, 60.0],
	[20.0, -6866, 4161, -8783, -0.6871, -0.1652, -0.7075, -0.1150, 0.9863, -0.1186, 60.0],
	[36.0, -8184, 4011, -10040, -0.7315, -0.2012, -0.6515, -0.1503, 0.9795, -0.1337, 60.0],
	[50.0, -9471, 3811, -10972, -0.8738, -0.3470, -0.3406, -0.3235, 0.9379, -0.1256, 60.0],
	[55.0, -9850, 3561, -11039, 0.1920, -0.2349, 0.9529, -0.9357, -0.3366, 0.1055, 60.0],
	[75.0, -9290, 3640, -9960, 0.1236, -0.0852, 0.9887, 0.0101, 0.9964, 0.0846, 60.0],
	[105.0, -8111, 3668, -7839, -0.5702, -0.2325, 0.7879, -0.1362, 0.9726, 0.1885, 43.5],
	[170.0, -7858, 3130, -6695, -0.1530, -0.6964, 0.7011, -0.9844, 0.0446, -0.1705, 60.0],
	[200.0, -5970, 2244, -5897, 0.9994, 0.0191, -0.0281, -0.0192, 0.9998, -0.0052, 60.0],
	[300.0, -4607, 905, -2615, 0.4125, -0.2290, 0.8862, 0.0970, 0.9734, 0.2085, 62.0],
	[330.0, -5100, 1300, -4200, 0.3000, -0.1000, 0.9490, 0.0300, 0.9950, 0.0950, 60.0],
]


## qui si provano forme, densità e nascondigli: le nuvole vicine ci sono come nelle missioni in cui ci si nasconde. Che altrove
## stiano solo al largo lo prova prova_nuvole_al_largo.gd
func _monta() -> Nuvole:
	Meteo.nascondiglio = true
	var n := (load("res://nuvole/nuvole.tscn") as PackedScene).instantiate() as Nuvole
	radice.add_child(n)
	n.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	return n


func _ripristina() -> void:
	Meteo.nascondiglio = false
	Mondo.tempo = 0.0
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.imposta(11.0, 0.0)


func prova_campo_di_bel_tempo() -> void:
	var inizio: int = Time.get_ticks_msec()
	var m := Meteo.new()
	m.genera(0.0, Mondo.vento)
	nota("disposizione fatta in %d ms: %d nuvole, coperto il %.0f%%" % [Time.get_ticks_msec() - inizio, m.nuvole.size(), m.copertura * 100.0])
	verifica(m.copertura >= 0.12 and m.copertura <= 0.16, "a livello 0 il cielo coperto è fra 12 e 16%% (%.2f)" % m.copertura)
	# 22/12, Davide: «va bene anche la metà delle nuvole» (erano 1369, 2136, 2367 e 2213 ai livelli 0-3)
	for voce: Array in [[0.0, 750, 1369], [1.0, 1150, 2136], [2.0, 1300, 2367], [3.0, 1100, 2213]]:
		var quante := Meteo.new()
		quante.genera(voce[0], Mondo.vento)
		verifica(quante.nuvole.size() <= voce[1], "a livello %.0f le nuvole sono al più %d (%d)" % [voce[0], voce[1], quante.nuvole.size()])
		# circa la metà vale anche dall'altra parte: non meno di 40 su 100 di quelle di allora (il temporale oggi è al 44)
		var parte: float = float(quante.nuvole.size()) / voce[2]
		nota("livello %.0f: %d nuvole, il %.0f%% di quelle del 22/12 (%d)" % [voce[0], quante.nuvole.size(), parte * 100.0, voce[2]])
		verifica(parte >= 0.40, "a livello %.0f le nuvole sono circa la metà, non molte meno (%d su %d)" % [voce[0], quante.nuvole.size(), voce[2]])
	var piccole: int = 0
	var grandi: int = 0
	for n: Dictionary in m.nuvole:
		piccole += 1 if float(n["raggio"]) < 700.0 else 0
		grandi += 1 if float(n["raggio"]) > 950.0 else 0
		verifica(float(n["cima"]) <= Meteo.CIELO, "nessuna cima oltre lo strato in cui si marcia (%.0f)" % n["cima"])
	verifica(piccole > grandi * 3, "molte piccole e poche grandi (%d contro %d)" % [piccole, grandi])
	# vario ma giocabile dove si combatte: in (0,0), sul campo di Eastern Island e sulla rotta, anche col vento che gira
	var somma: float = 0.0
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
			somma += parte
			verifica(parte < 0.25, "attorno a %s dopo %.0f s c'è posto (coperto %.2f)" % [posto, tempo, parte])
	verifica(somma / 9.0 > 0.04, "dove si combatte le nuvole ci sono ancora (coperto in media %.2f)" % (somma / 9.0))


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
	var viste: Array = _contorni()["viste"]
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
				# nell'atlante: destra = x (specchiata con la nuvola), su = -z; la cella è ritagliata sul disegno
				var q: Array = viste[forma * 3 + 2]
				var fx: float = (lx * float(n["specchio"]) - float(q[0])) / (float(q[1]) - float(q[0]))
				var fy: float = (float(q[3]) + lz) / (float(q[3]) - float(q[2]))
				var copre: float = 0.0
				if fx >= 0.0 and fx < 1.0 and fy >= 0.0 and fy < 1.0:
					copre = atlante.get_pixel((forma % 8) * 256 + int(fx * 256.0), (forma / 8) * 512 + 352 + int(fy * 160.0)).a
				if fitta > 0.6 or copre > 0.6 or (fitta < 0.05 and copre < 0.05):
					tutti += 1
					uguali += 1 if (fitta > 0.15) == (copre > 0.3) else 0
	nota("forme confrontate %d, punti d'accordo %d su %d" % [vista.size(), uguali, tutti])
	verifica(vista.size() >= 13, "si confrontano quasi tutte le forme (%d)" % vista.size())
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
	nota("cartelli: %d in media, di cui %d oltre 30 km; triangoli %d" % [tutte / 4, lontane / 4, tutte / 4 * 6])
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


func _contorni() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://nuvole/risorse/atlante_contorni.json"))


## i poligoni attorno al disegno: nessun punto che si vede resta fuori (sennò la nuvola in gioco è tagliata dritta)
func prova_il_poligono_contiene_il_disegno() -> void:
	var atlante: Image = (load("res://nuvole/risorse/atlante_a.png") as Texture2D).get_image()
	atlante.decompress()
	var viste: Array = _contorni()["viste"]
	uguale(viste.size(), 48, "sedici forme per tre viste")
	var fuori: int = 0
	var dentro: int = 0
	var area: float = 0.0
	for v: int in viste.size():
		var q: Array = viste[v]
		var forma: int = v / 3
		var alto: int = 160 if v % 3 == 2 else 176
		var p := PackedVector2Array()
		for k: int in 8:
			p.append(_punto(q, k))
		for y: int in range(0, alto, 2):
			for x: int in range(0, 256, 2):
				if atlante.get_pixel((forma % 8) * 256 + x, (forma / 8) * 512 + (v % 3) * 176 + y).a < 0.1:
					continue
				var punto := Vector2(lerpf(q[0], q[1], (x + 0.5) / 256.0), lerpf(q[3], q[2], (y + 0.5) / alto))
				if Geometry2D.is_point_in_polygon(punto, p):
					dentro += 1
				else:
					fuori += 1
		area += _area_poligono(p) / ((float(q[5]) - float(q[4])) * (float(q[7]) - float(q[6])))
	nota("poligoni: %.0f%% del riquadro stretto, punti di nuvola fuori %d su %d" % [area / 48.0 * 100.0, fuori, dentro])
	verifica(fuori <= dentro / 2000, "il disegno sta tutto nel suo poligono (%d punti fuori)" % fuori)
	verifica(area / 48.0 < 0.9, "gli angoli vuoti sono tagliati")


## il punto `k` del poligono di una vista, come in sagoma.gdshader
func _punto(q: Array, k: int) -> Vector2:
	var x0: float = q[4]
	var x1: float = q[5]
	var y0: float = q[6]
	var y1: float = q[7]
	match k:
		0: return Vector2(q[8], y0)
		1: return Vector2(q[9], y0)
		2: return Vector2(x1, q[10])
		3: return Vector2(x1, q[11])
		4: return Vector2(q[13], y1)
		5: return Vector2(q[12], y1)
		6: return Vector2(x0, q[15])
		_: return Vector2(x0, q[14])


func _area_poligono(p: PackedVector2Array) -> float:
	var a: float = 0.0
	for i: int in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return absf(a) * 0.5


## il conto degli schermi ridisegnati: il vertice di sagoma.gdshader rifatto punto per punto (poligono della forma, viste,
## allungamento dall'alto, foglio davanti), tagliato dall'inquadratura. A 844x390 e 390x844, in dodici punti della rotta
func prova_schermi_ridisegnati_sulla_rotta() -> void:
	var viste: Array = _contorni()["viste"]
	var com_era: Vector2 = Mondo.vento
	for vento: Vector2 in _venti():
		_schermi_col_vento(viste, vento)
	Mondo.vento = com_era                     # le prove dopo ritrovano il loro cielo
	_ripristina()


## il vento di partenza e otto direzioni a tre forze: il cielo si dispone e si sposta col vento, e il caso peggiore cambia con lui
func _venti() -> Array[Vector2]:
	var venti: Array[Vector2] = [Vector2(-5.4, 7.2)]
	for forza: float in [3.0, 6.0, 9.0]:
		for k: int in 8:
			venti.append((Vector2.from_angle(k * TAU / 8.0) * forza).snappedf(0.01))
	return venti


func _schermi_col_vento(viste: Array, vento: Vector2) -> void:
	Mondo.vento = vento
	var m: Array = _monta_con_camera()
	var nuvole: Nuvole = m[0]
	var c: Camera3D = m[1]
	var sagome: Node = m[2]
	for misura: Vector2 in [Vector2(844, 390), Vector2(390, 844)]:
		c.get_window().size = Vector2i(misura)
		var somma: float = 0.0
		var peggio: float = 0.0
		var fogli: int = 0
		var riga: String = ""
		for p: Array in ROTTA:
			Mondo.tempo = p[0]
			Mondo.imposta(6.832, 0.2, 0.15, 72.93)
			var qui := Vector3(p[1], p[2], p[3])
			var avanti := Vector3(p[4], p[5], p[6])
			c.fov = p[10]
			c.look_at_from_position(Mondo.in_scena(qui), Mondo.in_scena(qui + avanti * 1000.0), Vector3(p[7], p[8], p[9]))
			sagome.call(&"_aggiorna")
			var r: Vector2 = _schermi(nuvole, c, sagome, viste, misura)
			somma += r.x
			peggio = maxf(peggio, r.x)
			fogli += int(r.y)
			riga += " %d:%.2f" % [int(p[0]), r.x]
		nota("vento %s, %dx%d: %.2f schermi in media, %.2f al peggio, fogli davanti %d in 12 punti |%s" % [
			vento, int(misura.x), int(misura.y), somma / ROTTA.size(), peggio, fogli, riga])
		verifica(somma / ROTTA.size() <= 1.2, "in media al più 1,2 schermi ridisegnati (%.2f)" % (somma / ROTTA.size()))
		verifica(peggio <= 2.0, "nel caso peggiore al più 2 (%.2f)" % peggio)
	c.get_window().size = Vector2i(1280, 720)
	nuvole.free()
	c.free()


## x = schermi ridisegnati dai cartelli a schermo, y = quanti fogli davanti si disegnano
func _schermi(nuvole: Nuvole, c: Camera3D, sagome: Node, viste: Array, misura: Vector2) -> Vector2:
	var per_posto: Dictionary[Vector2i, Dictionary] = {}
	for n: Dictionary in nuvole.meteo.nuvole:
		per_posto[Vector2i((n["centro"] as Vector2 / 8.0).round())] = n
	var spinta: Vector2 = Mondo.vento * Mondo.tempo
	var cam: Vector3 = Mondo.in_simulazione(c.global_position)
	var lungo_v: Vector2 = (Mondo.vento + Vector2(1e-4, 0.0)).normalized()
	var ty: float = tan(deg_to_rad(c.fov) * 0.5)
	var tx: float = ty * misura.x / misura.y
	var tot: float = 0.0
	var davanti: int = 0
	for v: Array in sagome.call(&"voci"):
		var pm: Vector3 = v[0]
		var chiave := Vector2i((Vector2(fposmod(pm.x, Meteo.PERIODO), fposmod(pm.z, Meteo.PERIODO)) / 8.0).round())
		var n: Dictionary = {}
		for dx: int in [0, -1, 1]:
			for dy: int in [0, -1, 1]:
				if n.is_empty():
					n = per_posto.get(chiave + Vector2i(dx, dy), n)
		if n.is_empty():
			continue
		var raggio: float = v[1]
		var alta: float = n["alta"]
		var centro := Vector3(pm.x + spinta.x, pm.y, pm.z + spinta.y)
		var rel: Vector3 = centro - cam
		var scalata: float = Vector3(rel.x, (Meteo.BASE + alta * 0.35 - cam.y) * raggio / alta, rel.z).length()
		var limite: float = Sagome.ORIZZONTE if int(n["tipo"]) == 1 else lerpf(Sagome.LONTANO_PICCOLE, Sagome.ORIZZONTE, smoothstep(320.0, 850.0, raggio))
		var opaco: float = float(v[3]) * smoothstep(raggio * 0.2, raggio * 0.65, scalata) * (1.0 - smoothstep(limite * 0.84, limite, Vector2(rel.x, rel.z).length())) \
				* smoothstep(Sagome.PICCOLO * 0.8, Sagome.PICCOLO * 1.25, alta * 0.5 / (ty * maxf(rel.length(), 1.0)))
		if opaco < 0.01:
			continue
		var verso: Vector3 = -rel.normalized()
		var gradi: float = rad_to_deg(asin(clampf(verso.y, -1.0, 1.0)))
		var destra: Vector3 = Vector3.UP.cross(verso)
		var piano: float = destra.length()
		destra = c.global_basis.x.lerp(destra / maxf(piano, 1e-4), piano * 4.0).normalized() if piano < 0.25 else destra / piano
		var su: Vector3 = verso.cross(destra)
		var e: float = deg_to_rad(absf(gradi))
		var semi: float = (alta * cos(e) + 2.0 * raggio * sin(e)) * 0.5
		var prima: int = 0
		var seconda: int = 1
		var t: float = smoothstep(3.0, 14.0, gradi)
		var sotto: bool = false
		if gradi >= 34.0:
			prima = 1
			seconda = 2
			t = smoothstep(38.0, 78.0, gradi)
		elif gradi < 0.0:
			seconda = 2
			t = smoothstep(14.0, 62.0, -gradi)
			sotto = true
		if t >= 0.999:
			prima = seconda
		elif t <= 0.001:
			seconda = prima
			sotto = false
		var alte: Array[float] = [alta, alta * 0.848 + raggio * 1.06, raggio * 2.0]
		var specchio: float = n["specchio"]
		var forma: int = n["forma"]
		var lati := Vector4(1e9, -1e9, 1e9, -1e9)
		var giu := Vector4(1e9, -1e9, 1e9, -1e9)
		var sopra := Vector4(1e9, -1e9, 1e9, -1e9)
		var quali: Array = [[prima, sotto and prima == 2], [seconda, sotto and seconda == 2]]
		for vista: Array in quali:
			var q: Array = viste[forma * 3 + int(vista[0])]
			var f: float = minf(semi * 2.0, 1.12 * alte[int(vista[0])]) / (semi * 2.0)
			var o: float = f - 1.0 if int(vista[0]) == 0 else 0.0
			var l := Vector4(q[4], q[5], q[6], q[7])
			var g := Vector4(q[8], q[9], q[10], q[11])
			var s := Vector4(q[12], q[13], q[14], q[15])
			if vista[1]:
				l = Vector4(l.x, l.y, -l.w, -l.z)
				var h: Vector4 = g
				g = Vector4(s.x, s.y, -h.w, -h.z)
				s = Vector4(h.x, h.y, -s.w, -s.z)
			if specchio < 0.0:
				l = Vector4(-l.y, -l.x, l.z, l.w)
				var h: Vector4 = g
				g = Vector4(-h.y, -h.x, s.z, s.w)
				s = Vector4(-s.y, -s.x, h.z, h.w)
			l = Vector4(l.x, l.y, l.z * f + o, l.w * f + o)
			g = Vector4(g.x, g.y, g.z * f + o, g.w * f + o)
			s = Vector4(s.x, s.y, s.z * f + o, s.w * f + o)
			lati = Vector4(minf(lati.x, l.x), maxf(lati.y, l.y), minf(lati.z, l.z), maxf(lati.w, l.w))
			giu = Vector4(minf(giu.x, g.x), maxf(giu.y, g.y), minf(giu.z, g.z), maxf(giu.w, g.w))
			sopra = Vector4(minf(sopra.x, s.x), maxf(sopra.y, s.y), minf(sopra.z, s.z), maxf(sopra.w, s.w))
		var punti: Array[Vector2] = [Vector2(giu.x, lati.z), Vector2(giu.y, lati.z), Vector2(lati.y, giu.z), Vector2(lati.y, giu.w),
			Vector2(sopra.y, lati.w), Vector2(sopra.x, lati.w), Vector2(lati.x, sopra.w), Vector2(lati.x, sopra.z)]
		var distanza: float = rel.length()
		if su.y > 0.3:
			var fin: float = distanza / (distanza + raggio * 0.8) if cam.y > 540.0 else 1.0
			var minima: float = minf((cam.y + (520.0 - cam.y) / maxf(fin, 0.5) - centro.y) / (su.y * semi), 0.0)
			if minima > lati.z:
				punti[0] = Vector2(lati.x, minima)
				punti[1] = Vector2(lati.y, minima)
				punti[2].y = maxf(punti[2].y, minima)
				punti[7].y = maxf(punti[7].y, minima)
		var dall_alto: float = smoothstep(0.22, 0.75, absf(verso.y)) * (1.0 - smoothstep(600.0, 1100.0, raggio))
		var diversa: float = fposmod(forma * 0.37 + raggio * 0.013, 1.0)
		var poli: Array[Vector3] = []
		for q: Vector2 in punti:
			var dc: Vector3 = destra * q.x * raggio + su * q.y * semi
			var lungo: float = Vector2(dc.x, dc.z).dot(lungo_v)
			var traverso: float = Vector2(dc.x, dc.z).dot(Vector2(-lungo_v.y, lungo_v.x))
			var agg: Vector2 = (lungo_v * lungo * (0.10 + 0.40 * diversa) - Vector2(-lungo_v.y, lungo_v.x) * traverso * (0.10 + 0.24 * diversa)) * dall_alto
			var w: Vector3 = rel + dc + Vector3(agg.x, 0.0, agg.y)
			poli.append(Vector3(w.dot(c.global_basis.x), w.dot(c.global_basis.y), w.dot(-c.global_basis.z)))
		var area: float = _a_schermo(poli, tx, ty)
		var doppia: bool = distanza < 2.0 * raggio and raggio >= 520.0 and float(v[4]) > 0.01
		davanti += 1 if doppia and area > 0.0 else 0
		tot += area * (2.0 if doppia else 1.0)
	return Vector2(tot, davanti)


## area in schermi di un poligono in coordinate di vista (x destra, y su, z avanti), tagliato dall'inquadratura
func _a_schermo(poli: Array[Vector3], tx: float, ty: float) -> float:
	var piani: Array[Vector3] = [Vector3(0, 0, 1), Vector3(1, 0, tx), Vector3(-1, 0, tx), Vector3(0, 1, ty), Vector3(0, -1, ty)]
	var p: Array[Vector3] = poli
	for k: int in piani.size():
		var out: Array[Vector3] = []
		var soglia: float = 1.0 if k == 0 else 0.0
		for i: int in p.size():
			var a: Vector3 = p[i]
			var b: Vector3 = p[(i + 1) % p.size()]
			var da: float = a.dot(piani[k]) - soglia
			var db: float = b.dot(piani[k]) - soglia
			if da >= 0.0:
				out.append(a)
			if (da >= 0.0) != (db >= 0.0):
				out.append(a.lerp(b, da / (da - db)))
		p = out
		if p.size() < 3:
			return 0.0
	var area: float = 0.0
	for i: int in p.size():
		var j: int = (i + 1) % p.size()
		area += Vector2(p[i].x / (p[i].z * tx), p[i].y / (p[i].z * ty)).cross(Vector2(p[j].x / (p[j].z * tx), p[j].y / (p[j].z * ty)))
	return absf(area) * 0.5 / 4.0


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
	verifica(trovate.size() >= 2, "attorno al campo ci sono nuvole in cui nascondersi (%d)" % trovate.size())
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


## il difetto: dentro una nuvola spariva anche il proprio aereo e lo schermo sembrava rotto. Ogni aereo, con ogni forma di schermo,
## deve stare tutto prima del secondo foglio di nebbia, e il primo foglio deve coprire poco
func prova_dentro_una_nuvola_il_proprio_aereo_si_vede() -> void:
	var testo: String = FileAccess.get_file_as_string("res://nuvole/sagome/dentro.gdshader")
	var copre: PackedFloat64Array = testo.get_slice("COPRE[5] = {", 1).get_slice("}", 0).split_floats(",")
	verifica(copre.size() == 5 and copre[1] > 0.1 and copre[1] <= 0.35, "la nebbia sull'aereo copre poco (%s)" % [copre])
	verifica(copre[4] >= 0.9, "e lontano copre tutto")
	verifica(testo.contains("LONTANO[4] = {0.0, 1.0,"), "il secondo foglio sta a `vicino` metri")
	verifica(not testo.contains("depth_test_disabled"), "i fogli rispettano ciò che sta davanti")
	var visti: int = 0
	for tipo: String in DirAccess.get_directories_at("res://mezzi/aerei"):
		var via: String = "res://mezzi/aerei/%s/scheda.json" % tipo
		if not FileAccess.file_exists(via):
			continue
		visti += 1
		var scheda: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(via))
		var misure := Vector3(scheda["misure"][0], scheda["misure"][1], scheda["misure"][2])
		if misure.x > 36.0 and not String(scheda["uso"]).contains("giocatore"):
			continue                                                         # il B-29 si scorta e basta: la camera non gli sta mai dietro da vicino
		for schermo: Vector2 in [Vector2(844, 390), Vector2(390, 844), Vector2(820, 1180), Vector2(1180, 820), Vector2(1440, 900)]:
			var quanto: PackedFloat32Array = Inquadratura.per_velocita(misure, 60.0, schermo)
			var lontano: float = 0.0
			for vel: float in [40.0, 82.0, 130.0, 180.0]:
				lontano = maxf(lontano, Inquadratura.distanza(vel) * Inquadratura.quanto_a(quanto, vel) + maxf(misure.x, misure.z) * 0.5)
			verifica(lontano < Sagome.fin_dove_si_vede(schermo.aspect()), "%s su %s sta entro %.0f m" % [tipo, schermo, lontano])
	verifica(visti >= 12, "aerei guardati: %d" % visti)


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
	var scatti: int = 0
	var peggio: float = 0.0
	var guardate: int = 0
	var viste: Array = _contorni()["viste"]
	var costo: float = 0.0
	var com_era: Vector2 = Mondo.vento
	# il vento di partenza e i due in cui il tetto morde di più: lì si vede se qualcosa scatta
	for vento: Vector2 in [Vector2(-5.4, 7.2), Vector2(0.0, 3.0), Vector2(6.36, -6.36)]:
		Mondo.vento = vento
		var m: Array = _monta_con_camera()
		var c: Camera3D = m[1]
		var sagome: Node = m[2]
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
				if k % 5 == 0:
					costo = maxf(costo, _schermi(m[0], c, sagome, viste, c.get_viewport().get_visible_rect().size).x)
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
		(m[0] as Node).free()
		c.free()
	Mondo.vento = com_era
	nota("nuvole in vista seguite per %d fotogrammi-nuvola: %d scatti di opacità oltre 0,2 (il peggiore %.2f)" % [guardate, scatti, peggio])
	nota("in volo, al peggio %.2f schermi ridisegnati (col secondo foglio)" % costo)
	verifica(costo <= 2.0, "anche mentre le opacità cambiano per gradi si resta sotto il tetto (%.2f)" % costo)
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
	verifica(componi.contains("qui[k] * mix(1.0, davanti, oltre)"), "ogni vicino è tagliato alla profondità del punto")
	verifica(FileAccess.get_file_as_string("res://nuvole/volume/marcia.comp").contains("vec4(scena, lontano, prima, g_assaggi)"),
		"la marcia dice dove comincia la nuvola")
	verifica(FileAccess.get_file_as_string("res://nuvole/sagome/sagoma.gdshader").contains("DUE_FOGLI"), "sui telefoni i cartelli vicini hanno due fogli")


## nel browser le classi della scheda video usate dalla marcia non esistono: con un preload nuvole.gd intero non si caricava
func prova_la_marcia_si_carica_solo_se_serve() -> void:
	var testo: String = FileAccess.get_file_as_string("res://nuvole/nuvole.gd")
	verifica(not testo.contains("preload(\"res://nuvole/volume"), "niente preload della marcia volumetrica in nuvole.gd")
	verifica(load("res://nuvole/volume/effetto.gd") is GDScript, "la marcia volumetrica si carica su richiesta")


## un vettore scritto in luce.gdshaderinc
func _vettore(testo: String, nome: String) -> Vector3:
	var r: RegExMatch = RegEx.create_from_string(nome + " = vec3\\((-?[0-9.]+), (-?[0-9.]+), (-?[0-9.]+)\\)").search(testo)
	return Vector3(r.get_string(1).to_float(), r.get_string(2).to_float(), r.get_string(3).to_float()) if r != null else Vector3.ZERO


func _coppia(testo: String, nome: String) -> Vector2:
	var r: RegExMatch = RegEx.create_from_string(nome + " = vec2\\((-?[0-9.]+), (-?[0-9.]+)\\)").search(testo)
	return Vector2(r.get_string(1).to_float(), r.get_string(2).to_float()) if r != null else Vector2.ZERO


## con il sole basso o sotto l'orizzonte le nuvole non sono mai nere, rosa-arancio verso il sole e lilla-azzurre
## dall'altra parte: qui si rifanno i conti di nuvola_luci() e nuvola_pavimento() (una sola per telefono e computer)
func prova_al_crepuscolo_le_nuvole_non_sono_mai_nere() -> void:
	var t: String = FileAccess.get_file_as_string("res://nuvole/luce.gdshaderinc")
	verifica(t.contains("max(dot(satura, NUV_PESI), 1e-5)"), "col sole spento non si divide zero per zero (nuvole nere)")
	verifica(FileAccess.get_file_as_string("res://nuvole/sagome/sagoma.gdshader").contains("col = max(col, pavimento)"), "i cartelli hanno il loro pavimento")
	verifica(FileAccess.get_file_as_string("res://nuvole/volume/componi.gdshader").contains("nuvola_luci(dir, dist"), "il computer usa la stessa luce")
	var pesi := Vector3(0.2126, 0.7152, 0.0722)
	var dati := DatiCielo.new()
	var crep: Vector2 = _coppia(t, "NUV_CREP")
	var sera: Vector2 = _coppia(t, "NUV_SERA")
	var soli: Array[Vector3] = [_vettore(t, "NUV_SOLE_M6"), _vettore(t, "NUV_SOLE_M3"), _vettore(t, "NUV_SOLE_0"), _vettore(t, "NUV_SOLE_3"), _vettore(t, "NUV_SOLE_6")]
	var pavimento: float = _costante(t, "NUV_PAVIMENTO")
	var luna := Vector3(0.6203, 0.6203, 0.4802)
	var prima: float = 0.0
	var riga: String = ""
	for gradi: float in [-6.0, -3.0, 0.0, 1.0, 3.0, 6.0, 10.0]:
		var y: float = sin(deg_to_rad(gradi))
		# l'ora della tavola con il sole a quell'altezza (sotto le 6 scende di 11,3 gradi all'ora)
		Mondo.imposta(6.0 - (8.5 - gradi) / 11.3 if gradi < 8.5 else 6.15, 0.2)
		var buio: float = Mondo.buio()
		var peso_crep: float = 1.0 - smoothstep(crep.x, crep.y, y)
		var notte: float = 1.0 - smoothstep(sera.x, sera.y, y)
		var peggiore_telefono: float = 1e9
		var peggiore_computer: float = 1e9
		var chiara: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
		var tinte: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
		var k: int = 0
		for davanti: float in [1.0, -1.0, 0.0]:
			var caldo: float = smoothstep(-0.7, 0.8, davanti)
			for h: float in [0.06, 0.3]:
				var cielo: Vector3 = dati.colore_cielo(y, davanti, h)
				# il sole sorge a est: la luna vista nella stessa direzione
				var piano := Vector2(davanti, sqrt(1.0 - davanti * davanti))
				var di_luna: Vector3 = dati.colore_cielo(luna.y, piano.dot(Vector2(luna.x, luna.z).normalized()), h)
				cielo += (di_luna * Vector3(0.034, 0.044, 0.068) + Vector3(0.0022, 0.0042, 0.0100)) * buio
				var livello: float = clampf(cielo.dot(pesi), _costante(t, "NUV_NOTTE_MINIMO"), _costante(t, "NUV_CREP_TETTO"))
				var cima: Vector3 = _tinta(_vettore(t, "NUV_LILLA")).lerp(_tinta(_vettore(t, "NUV_ROSA")), caldo)
				var piede: Vector3 = _tinta(_vettore(t, "NUV_AZZURRINO")).lerp(_tinta(_vettore(t, "NUV_ARANCIO")), caldo)
				var blu: Vector3 = _tinta(_vettore(t, "NUV_NOTTE"))
				cima = cima.lerp(blu, notte) * livello * _costante(t, "NUV_CREP_CIMA")
				piede = piede.lerp(blu, notte) * livello * _costante(t, "NUV_CREP_PIEDE")
				# il punto più scuro: sul telefono il pavimento, sul computer il 37% della luce del cielo (marcia.comp)
				var sotto_cielo: float = maxf(cielo.dot(pesi), 1e-5)
				peggiore_telefono = minf(peggiore_telefono, pavimento * peso_crep * cielo.dot(pesi) / sotto_cielo)
				if peso_crep > 0.99:
					peggiore_computer = minf(peggiore_computer, minf(cima.dot(pesi), piede.dot(pesi)) * 0.37 / sotto_cielo)
				if h < 0.1 and k < 2:
					var sole: Vector3 = soli[0].lerp(soli[1], smoothstep(-0.105, -0.052, y))
					sole = sole.lerp(soli[2], smoothstep(-0.052, 0.0, y))
					sole = sole.lerp(soli[3], smoothstep(0.0, 0.052, y))
					sole = sole.lerp(soli[4], smoothstep(0.052, 0.105, y))
					sole *= Vector3(0.93, 0.89, 0.85).lerp(Vector3.ONE, caldo)
					var quanto: float = (1.0 - smoothstep(0.03, 0.14, y)) * smoothstep(sera.x, sera.y, y)
					sole = (dati.luce_sole(gradi) * 1.14).lerp(sole, quanto)
					# una faccia a mezza luce: metà sole e il cielo
					chiara[k] = sole * 0.5 + (cima + piede) * 0.5 * 0.8
					tinte[k] = (cima + piede) * 0.5
			k += 1
		var luce: float = (chiara[0] + chiara[1]).dot(pesi) * 0.5
		riga += " %+.0f: %.3f (tel. %.2f, pc %s)" % [gradi, luce, peggiore_telefono, "%.2f" % peggiore_computer if peggiore_computer < 1e8 else "-"]
		verifica(luce > 0.0 and not is_nan(luce), "a %.0f gradi c'è luce" % gradi)
		verifica(luce >= prima * 0.95, "salendo il sole le nuvole non si scuriscono (%.0f gradi)" % gradi)
		prima = luce
		if gradi <= 6.0:
			verifica(peggiore_telefono >= 0.35, "a %.0f gradi sul telefono la nuvola è almeno 0,35 volte il cielo (%.2f)" % [gradi, peggiore_telefono])
		if peggiore_computer < 1e8:
			verifica(peggiore_computer >= 0.35, "e sul computer (%.2f a %.0f gradi)" % [peggiore_computer, gradi])
		if gradi >= -3.0 and gradi <= 3.0:
			verifica(tinte[0].x > tinte[0].z * 1.05, "verso il sole rosa-arancio (%.0f gradi)" % gradi)
			verifica(tinte[1].z > tinte[1].x * 1.2, "dall'altra parte lilla-azzurre (%.0f gradi)" % gradi)
		elif gradi < -5.9:
			verifica(tinte[1].z > tinte[1].x * 1.2, "di sera tardi blu")
	nota("luce sulle nuvole e punto più scuro rispetto al cielo dietro, per gradi di sole:%s" % riga)
	_ripristina()


func _tinta(v: Vector3) -> Vector3:
	return v / v.dot(Vector3(0.2126, 0.7152, 0.0722))


## sul telefono la nuvola a due passi è un disegno ingrandito cinque volte: senza una lettura fitta del rumore tornava una
## macchia sfocata con l'orlo da ritaglio. Lontano quella lettura non si paga
func prova_le_nuvole_vicine_del_telefono_hanno_il_minuto() -> void:
	var s: String = FileAccess.get_file_as_string("res://nuvole/sagome/sagoma.gdshader").get_slice("void fragment()", 1)
	var vicino: String = s.get_slice("if (accanto > 0.0) {", 1).get_slice("\n\t}\n", 0)
	uguale(vicino.count("texture("), 1, "una lettura in più, e solo da vicino")
	verifica(vicino.contains("grana.xy * 5.3") and vicino.contains("roso"), "il rumore fitto fa i bozzi e rode l'orlo")
	verifica(s.count("texture(") <= 7, "al più 7 letture per punto (%d)" % s.count("texture("))


## attraversandole (Mac) le nuvole erano pennellate lisce: entro 900 m l'orlo ha anche i bioccoli piccoli, più lontano non si pagano
func prova_le_nuvole_a_volume_da_vicinissimo_hanno_i_bioccoli() -> void:
	var s: String = FileAccess.get_file_as_string("res://nuvole/volume/marcia.comp")
	var pezzo: String = s.get_slice("if (g_accanto > 0.0) {", 1).get_slice("}", 0)
	verifica(pezzo.count("textureLod(") == 1 and pezzo.contains("20.0 * g_accanto"), "una lettura sola, solo da vicino")
	verifica(s.contains("g_accanto = 1.0 - smoothstep(350.0, 900.0, t);"), "e sfuma: nessuno scatto avvicinandosi")
	verifica(s.contains("FINE_MASSIMO = 63.0"), "il salto nel vuoto tiene conto di quanto gonfia")


## il cumulonembo dei telefoni era un ceppo quasi nero coperto di ghiaia: deve essere chiaro come i congesti e aprirsi in cima
func prova_il_cumulonembo_e_chiaro_e_si_apre_in_cima() -> void:
	var atlante: Image = (load("res://nuvole/risorse/atlante_a.png") as Texture2D).get_image()
	atlante.decompress()
	var chiari := PackedFloat32Array()
	for forma: int in range(10, 16):
		var luce: float = 0.0
		var pieni: int = 0
		var larghe := PackedInt32Array()
		for y: int in 176:
			var qui: int = 0
			for x: int in 256:
				var c: Color = atlante.get_pixel((forma % 8) * 256 + x, (forma / 8) * 512 + y)
				if c.a > 0.5:
					qui += 1
					luce += (c.r + c.g + c.b) / 3.0
			pieni += qui
			larghe.append(qui)
		chiari.append(luce / pieni)
		if forma < 14:
			continue
		var cima: int = 0
		var vita: int = 256
		for y: int in 176:
			if y < 50:
				cima = maxi(cima, larghe[y])
			elif y < 90:
				vita = mini(vita, larghe[y])
		verifica(cima > vita * 1.15, "forma %d: la cima (%d punti) è più larga della torre (%d)" % [forma, cima, vita])
	var congesti: float = (chiari[0] + chiari[1] + chiari[2] + chiari[3]) / 4.0
	for k: int in [4, 5]:
		verifica(chiari[k] > congesti * 0.8, "forma %d: luce %.2f contro %.2f dei congesti" % [10 + k, chiari[k], congesti])
	verifica(FileAccess.get_file_as_string("res://nuvole/sagome/sagoma.gdshader").contains("torre > 0.5 ? raggio * 1.6 : 1700.0"),
			"la grana cresce con il cumulonembo")


## chi gioca aspettava tre volte lo stesso conto: preparando la missione, entrando in volo e quando un pilota cercava riparo
func prova_lo_stesso_cielo_si_calcola_una_volta() -> void:
	var primo: RefCounted = Meteo.new()
	Meteo._fatti.clear()
	primo.genera(0.6, Vector2(4.0, 1.5))
	var secondo: RefCounted = Meteo.new()
	secondo.genera(0.6, Vector2(4.0, 1.5))
	verifica(is_same(primo.nuvole, secondo.nuvole) and is_same(primo.indici, secondo.indici), "stesso tempo e stesso vento: il cielo già fatto")
	uguale([secondo.copertura, secondo.cima_massima, secondo.strato], [primo.copertura, primo.cima_massima, primo.strato], "con gli stessi numeri")
	var quante: int = primo.nuvole.size()
	var occupati: int = primo.indici.count(0)
	secondo.genera(2.6, Vector2(4.0, 1.5))
	verifica(secondo.nuvole.size() != quante and secondo.cima_massima > primo.cima_massima, "se il tempo cambia si ricalcola")
	uguale([primo.nuvole.size(), primo.indici.count(0)], [quante, occupati], "e il cielo di prima non si tocca")
	secondo.genera(0.6, Vector2(-4.0, 1.5))
	verifica(secondo.nuvole[0]["centro"] != primo.nuvole[0]["centro"] or not is_same(primo.nuvole, secondo.nuvole), "con un altro vento anche")
	for l: float in [0.0, 0.3, 0.9, 1.3]:
		secondo.genera(l, Vector2.ONE)
	verifica(Meteo._fatti.size() <= Meteo.RICORDATI, "se ne tengono pochi")
	uguale(secondo.texture, null, "le texture delle volumetriche solo a chi le disegna")


## il posto già pieno si scarta guardando solo il punto di mezzo: vale se ogni forma lo copre, comunque cada nella casella
func prova_ogni_forma_copre_il_suo_centro() -> void:
	var m: RefCounted = Meteo.new()
	for i: int in m.forme.size():
		for j: int in [9, 10]:
			uguale(int(m.forme[i]["larga"][j]) & (3 << 9), 3 << 9, "forma %d, riga %d" % [i, j])
