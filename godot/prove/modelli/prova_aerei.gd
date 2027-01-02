extends Prova
## Ogni aereo di mezzi/aerei/: scheda, parti con nome che si muovono davvero, carrello, texture, peso. Vale per tutti quelli che
## arriveranno: nessun elenco scritto a mano.

const CARTELLA: String = "res://mezzi/aerei/"
const TETTO_GIOCATORE: int = 60000
const TETTO_ALTRI: int = 40000
const TETTO_LONTANO: int = 3000
const DA_PEZZI: Array[String] = ["g3m", "ki21", "p40", "ki43", "pby", "a6m", "sbd", "b6n", "d4y", "a5m", "b26", "p47", "b25", "tbf", "b5n", "p38", "g4m", "j2m", "pb4y", "b29", "b17", "j7w", "t28"]        ## fatti con strumenti/modelli/monta_pezzi.py
const APPESI_ALLA_PANCIA: Array[String] = ["p47", "j2m"]        ## anche nel vero il portello di dentro pende dalla pancia, lontano dalla gamba
const TEXTURE_PIENA: float = 0.3        ## parte della texture coperta dalla pelle
const AFFONDA: float = 0.05                 ## m: sotto il peso Rullaggio fa scendere le gambe di 6,5 cm; la gomma si schiaccia di uno o due
const NEL_CORPO: Array[StringName] = [&"occhi", &"bocche", &"eliche", &"scarichi", &"luci"]


func _tutti() -> PackedStringArray:
	return DirAccess.get_directories_at(CARTELLA)


func _monta(id: String, profilo: String) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(id)
	a.giri = 0.8
	a.comandi.carrello = false
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return v


func prova_schede() -> void:
	verifica(not _tutti().is_empty(), "non c'è nemmeno un aereo")
	for id: String in _tutti():
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id))
		verifica(s != null, "%s: scheda.json manca o non si legge" % id)
		if s == null:
			continue
		uguale(String(s.id), id, "%s: l'id della scheda è un altro" % id)
		verifica(ResourceLoader.exists(s.scena), "%s: manca la scena %s" % [id, s.scena])
		verifica(s.misure.x > 6.0 and s.misure.x < 45.0 and s.misure.z > 5.0 and s.misure.z < 32.0, "%s: misure da rivedere %s" % [id, s.misure])
		if s.grezza.has("scatola"):              # muso, coda, ali e pancia dove la scheda dice
			var v: VistaAereo = _monta(id, "mobile")
			var davanti: float = minf(minf(_estremo(v, "Elica*", 2, -1.0), _estremo(v, "Corpo", 2, -1.0)), minf(_estremo(v, "Canne_*", 2, -1.0), _estremo(v, "Torretta_*", 2, -1.0)))      # nei bimotori il muso sta davanti alle eliche
			verifica(absf(davanti - float(s.grezza["scatola"][0][2])) < 0.05, "%s: la scatola non comincia dalla punta del muso o dell'elica" % id)
			var sotto: float = minf(minf(_estremo(v, "Corpo", 1, -1.0), _estremo(v, "Timone*", 1, -1.0)), minf(_estremo(v, "Torretta_*", 1, -1.0), _estremo(v, "Vano_?x", 1, -1.0)))   # P-38: i timoni sotto le travi; B-29: le cupole di ventre
			verifica(absf(sotto - float(s.grezza["scatola"][0][1])) < 0.05, "%s: la scatola non poggia sulla pancia" % id)
			v.queue_free()
		var scatola: AABB = AABB(s.centro - s.misure * 0.5, s.misure).grow(0.35)
		for nome: StringName in NEL_CORPO:
			for i: int in (s.punti.get(nome, []) as Array).size():
				verifica(scatola.has_point(s.punto(nome, i)), "%s: il punto %s %d è fuori dall'aereo" % [id, nome, i])
		verifica(s.punti.has(&"eliche"), "%s: mancano le eliche" % id)
		# con il tettuccio dipinto non c'è un posto per il pilota: la scheda lo dice, e allora «occhi» non deve esserci
		uguale(s.punti.has(&"occhi"), s.grezza.get("tettuccio", "") != "opaco", "%s: «occhi» e tettuccio non vanno d'accordo" % id)


## la missione dice quale modello fa le veci di quello che manca; appena quello giusto c'è, vince lui
func prova_ripiego() -> void:
	SchedaMezzo.ripieghi = {"non-esiste": "f6f", "f6f": "non-esiste"}
	uguale(String(SchedaMezzo.di(&"non-esiste").id), "f6f", "il modello che manca prende quello di ripiego")
	uguale(String(SchedaMezzo.di(&"f6f").id), "f6f", "il modello che c'è resta il suo")
	SchedaMezzo.ripieghi = {"a": "b", "b": ""}
	verifica(SchedaMezzo.di(&"a") == null, "nessun ripiego: null, senza giri infiniti")
	SchedaMezzo.ripieghi = {}


func prova_peso() -> void:
	for id: String in _tutti():
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id))
		var m: Node = (load(s.scena) as PackedScene).instantiate()
		var vicino_t: int = _triangoli(m.get_node("Vicino"))
		var lontano_t: int = _triangoli(m.get_node("Lontano"))
		m.free()
		var tetto: int = TETTO_GIOCATORE if String(s.grezza["uso"]).contains("giocatore") else TETTO_ALTRI
		verifica(vicino_t <= tetto, "%s: %d triangoli da vicino, il tetto è %d" % [id, vicino_t, tetto])
		verifica(lontano_t <= TETTO_LONTANO, "%s: %d triangoli da lontano, il tetto è %d" % [id, lontano_t, TETTO_LONTANO])
		uguale(int(s.grezza["triangoli"]["vicino"]), vicino_t, "%s: i triangoli scritti nella scheda" % id)
		nota("%s: %d triangoli vicino, %d lontano" % [id, vicino_t, lontano_t])


func prova_parti_mobili() -> void:
	for id: String in _tutti():
		var v: VistaAereo = _monta(id, "mobile")
		var a: Aereo = v.mezzo as Aereo
		for i: int in 60:
			v.disegna(1.0, 1.0 / 30.0)
		var prima: Dictionary[String, Transform3D] = _pose(v)
		a.comandi.rollio = 1.0
		a.comandi.beccheggio = 1.0
		a.comandi.imbardata = 1.0
		a.comandi.flap = 1.0
		for i: int in 60:
			v.disegna(1.0, 1.0 / 30.0)
		var dopo: Dictionary[String, Transform3D] = _pose(v)
		var flap: Array = [] if v.scheda.grezza.get("senza_flap", false) else ["Flap_sx", "Flap_dx"]        # il PBY non li aveva
		for nome: String in ["Alettone_sx", "Alettone_dx", "Equilibratore", "Timone", "Elica"] + flap + _gemelli(id):
			verifica(prima.has(nome), "%s: manca la parte «%s»" % [id, nome])
			if prima.has(nome):
				verifica(not prima[nome].basis.is_equal_approx(dopo[nome].basis), "%s: «%s» non si muove" % [id, nome])
				verifica(prima[nome].origin.is_equal_approx(dopo[nome].origin), "%s: «%s» si stacca dalla cerniera" % [id, nome])
		# tirando su: bordo d'uscita dell'equilibratore in alto. A destra: alettone destro su, sinistro giù. Flap giù
		if prima.size() > 6:
			var verso: float = -1.0 if v.scheda.grezza.get("canard", false) else 1.0      # davanti (J7W) va al contrario
			verifica(_sale(prima, dopo, "Equilibratore") * verso > 0.05, "%s: l'equilibratore va dalla parte sbagliata" % id)
			verifica(_sale(prima, dopo, "Alettone_dx") > 0.05, "%s: l'alettone destro va dalla parte sbagliata" % id)
			verifica(_sale(prima, dopo, "Alettone_sx") < -0.05, "%s: l'alettone sinistro va dalla parte sbagliata" % id)
			verifica(flap.is_empty() or _sale(prima, dopo, "Flap_dx") < -0.2 and _sale(prima, dopo, "Flap_sx") < -0.2, "%s: i flap non scendono" % id)
		v.queue_free()


## bimotori, quadrimotori e aerei con due derive: anche gli altri pezzi ci sono e si muovono
func _gemelli(id: String) -> Array[String]:
	var suoi: Array[String] = []
	var s: SchedaMezzo = SchedaMezzo.di(StringName(id))
	for i: int in range(2, (s.punti.get(&"eliche", []) as Array).size() + 1):       # due motori, o quattro
		suoi.append("Elica_%d" % i)
	if s.grezza.get("due_derive", false):
		suoi.append("Timone_2")
	return suoi


## il taglio delle pale al mozzo è netto: sfumato a grana lasciava quadretti neri attorno all'ogiva, visibili da vicino (29/12)
func prova_mozzo_senza_quadretti() -> void:
	verifica(not Vestito.ELICA.code.contains("smoothstep(mozzo"), "le pale si sgranano attorno al mozzo")


## l'ombra cotta lasciava chiazze nere sotto la fusoliera del B-25 (29/12): sulla pancia che guarda in giù non scende sotto 0,75
func prova_pancia_senza_chiazze() -> void:
	var ombra: Image = Image.new()
	ombra.load_webp_from_buffer(FileAccess.get_file_as_bytes(CARTELLA + "b25/b25_orm.webp"))
	var m: Node = (load(CARTELLA + "b25/b25.glb") as PackedScene).instantiate()
	var guardati: int = 0
	var neri: int = 0
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for s: int in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(s)
			var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i: int in range(0, idx.size() if not uv.is_empty() else 0, 3):
				var dove: Vector3 = n.position + (p[idx[i]] + p[idx[i + 1]] + p[idx[i + 2]]) / 3.0
				var fuori: Vector3 = (p[idx[i + 2]] - p[idx[i]]).cross(p[idx[i + 1]] - p[idx[i]]).normalized()
				if absf(dove.x) > 0.8 or dove.y > 0.0 or dove.z < -4.0 or dove.z > 10.0 or fuori.y > -0.7:
					continue
				var t: Vector2 = (uv[idx[i]] + uv[idx[i + 1]] + uv[idx[i + 2]]) / 3.0
				guardati += 1
				neri += 1 if ombra.get_pixel(int(t.x * ombra.get_width()) % ombra.get_width(), int(t.y * ombra.get_height()) % ombra.get_height()).r < 0.75 else 0
	m.free()
	verifica(guardati > 100 and neri <= guardati / 50, "B-25: %d triangoli neri su %d sotto la pancia" % [neri, guardati])


## le pale in moto spariscono oltre il «mozzo»: se l'ogiva è più larga di così, sparisce a puntini anche lei (P-38, 22/12)
func prova_ogiva_resta_intera() -> void:
	for id: String in _tutti():
		var mozzo: float = Vestito.mozzo_di(SchedaMezzo.di(StringName(id)))
		var v: VistaAereo = _monta(id, "mobile")
		for elica: Node in v.find_children("Elica*", "MeshInstance3D", true, false):
			var spicchi: int = 0
			var a: Array = (elica as MeshInstance3D).mesh.surface_get_arrays(0)
			var punti: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var indici: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for f: int in indici.size() / 3:
				var c: Vector3 = (punti[indici[f * 3]] + punti[indici[f * 3 + 1]] + punti[indici[f * 3 + 2]]) / 3.0
				var r: float = Vector2(c.x, c.y).length()
				if r > mozzo * 1.05 and r < mozzo * 1.5:
					spicchi |= 1 << int(fposmod(atan2(c.y, c.x), TAU) / TAU * 36.0)
			var pieni: int = 0
			for i: int in 36:
				pieni += spicchi >> i & 1
			verifica(pieni < 24, "%s: %s, l'ogiva esce dal mozzo di %.2f m (%d spicchi su 36), scrivere «mozzo» nella scheda" % [id, elica.name, mozzo, pieni])
		v.queue_free()


## chi ha i freni in picchiata li apre in due: sopra vanno su, sotto (gli stessi del flap) giù. All'atterraggio scende solo la metà di sotto
## Un pezzo di pala rimasto fuori dal taglio dell'elica resta fermo in aria davanti all'ala (visto sul G4M):
## ogni isola del corpo deve stare vicina alla pelle dell'aereo.
func prova_niente_pezzi_in_aria() -> void:
	for id: String in _tutti():
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id))
		var m: Node = (load(s.scena) as PackedScene).instantiate()
		var corpo: MeshInstance3D = m.get_node("Vicino").find_child("Corpo", true, false) as MeshInstance3D
		if corpo == null:
			nota("%s: nessun nodo «Corpo»" % id)
			m.free()
			continue
		var altri: PackedVector3Array = []                       # il fanalino di coda sta sul timone, non sul corpo
		for mobile: Node in m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
			if mobile != corpo and not String(mobile.name).begins_with("Elica"):
				var posa: Transform3D = _posa(corpo.get_parent(), corpo).affine_inverse() * _posa(corpo.get_parent(), mobile)
				var f: PackedVector3Array = posa * (mobile as MeshInstance3D).mesh.get_faces()
				for i: int in range(0, f.size(), 3):
					altri.append_array(_sul_triangolo(f[i], f[i + 1], f[i + 2], 0.3))
		for resto: Array in _pezzi_in_aria(corpo.mesh, 0.3, altri):
			verifica(false, "%s: un pezzo di %d punti sta in aria a %s, a più di 30 cm dall'aereo" % [id, resto.size(), resto[0]])
		m.free()
	# il controllo sa trovare il guasto: un corpo con un triangolino a un metro
	var finto: ArrayMesh = ArrayMesh.new()
	var a: Array = BoxMesh.new().get_mesh_arrays()
	var punti: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var indici: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for p: Vector3 in [Vector3(1.6, 0, 0), Vector3(1.7, 0, 0), Vector3(1.6, 0.1, 0)]:
		indici.append(punti.size())
		punti.append(p)
	var b: Array = []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = punti
	b[Mesh.ARRAY_INDEX] = indici
	finto.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	uguale(_pezzi_in_aria(finto, 0.3).size(), 1, "il controllo trova il pezzo in aria messo apposta")


## le facce (tre punti di fila) divise in pezzi che non si toccano: per ogni pezzo, dove comincia ognuna delle sue facce
func _divise(facce: PackedVector3Array) -> Dictionary[int, Array]:
	var chi: Dictionary[Vector3i, int] = {}
	var padre: PackedInt32Array = []
	var di: PackedInt32Array = []
	for p: Vector3 in facce:
		var k: Vector3i = Vector3i((p * 1000.0).round())
		if not chi.has(k):
			chi[k] = padre.size()
			padre.append(padre.size())
		di.append(chi[k])
	for i: int in range(0, di.size(), 3):
		var r: int = _capo(padre, di[i])
		padre[_capo(padre, di[i + 1])] = r
		padre[_capo(padre, di[i + 2])] = r
	var isole: Dictionary[int, Array] = {}
	for i: int in range(0, di.size(), 3):
		var r: int = _capo(padre, di[i])
		if not isole.has(r):
			isole[r] = []
		isole[r].append(i)
	return isole


## le isole di una mesh che stanno a più di `lontano` dal resto dell'aereo; `altri` = punti della pelle dei pezzi che si muovono
func _pezzi_in_aria(mesh: Mesh, lontano: float, altri: PackedVector3Array = []) -> Array[Array]:
	var facce: PackedVector3Array = mesh.get_faces()
	var isole: Dictionary[int, Array] = {}
	var divise: Dictionary[int, Array] = _divise(facce)
	for r: int in divise:
		isole[r] = []
		for i: int in divise[r]:
			isole[r].append_array(_sul_triangolo(facce[i], facce[i + 1], facce[i + 2], lontano))
	var grande: int = -1
	for r: int in isole:
		if grande < 0 or isole[r].size() > isole[grande].size():
			grande = r
	# un'isola è dell'aereo se sta vicina alla più grande o a una che lo è già: la deriva del G3M tocca il piano di coda, non la fusoliera
	var pelle: Dictionary[Vector3i, PackedVector3Array] = {}
	_stendi(pelle, isole[grande], lontano)
	_stendi(pelle, altri, lontano)
	isole.erase(grande)
	var cresce: bool = true
	while cresce:
		cresce = false
		for r: int in isole.keys():
			if _vicina(pelle, isole[r], lontano):
				_stendi(pelle, isole[r], lontano)
				isole.erase(r)
				cresce = true
	var fuori: Array[Array] = []
	fuori.assign(isole.values())
	return fuori


## i punti di una mesh divisi in pezzi che non si toccano, il più grande per primo
func _isole(mesh: Mesh) -> Array[Array]:
	var facce: PackedVector3Array = mesh.get_faces()
	var elenco: Array[Array] = []
	for quali: Array in _divise(facce).values():
		var punti: Array = []
		for i: int in quali:
			punti.append_array([facce[i], facce[i + 1], facce[i + 2]])
		elenco.append(punti)
	elenco.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return elenco


## 22/12: sull'F4F l'equilibratore si portava via un pezzo del cono di coda e il timone una lama del piano; e la cerniera, misurata a metà
## fra piano e cono, passava 15 centimetri sotto la pelle. Sull'F6F il timone girava su un asse storto di 10 gradi.
func prova_cerniere_dentro_la_pelle() -> void:
	for id: String in _tutti():
		var m: Node = (load(SchedaMezzo.di(StringName(id)).scena) as PackedScene).instantiate()
		for n: Node in m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
			var tipo: String = String(n.name).get_slice("_", 0)
			if tipo not in ["Alettone", "Flap", "Equilibratore", "Timone"]:
				continue
			var s: MeshInstance3D = n as MeshInstance3D
			var lungo: int = Vector3.AXIS_Y if tipo == "Timone" else Vector3.AXIS_X
			var spesso: int = Vector3.AXIS_X if tipo == "Timone" else Vector3.AXIS_Y
			var isole: Array[Array] = _isole(s.mesh)
			var tutta: Array = isole.reduce(func(a: Array, b: Array) -> Array: return a + b, [])
			for i: int in range(1, isole.size()):                    # la punta di bilanciamento dell'equilibratore del G3M è corta ma prende tutta la corda: è sua
				var corto: bool = _lungo(isole[i], lungo) < _lungo(tutta, lungo) * 0.12    # il naso del D3A, fra cono e prima cerniera, è il 13%
				if _da_a(isole[i], Vector3.AXIS_Z).x > _da_a(tutta, Vector3.AXIS_Z).y * 0.5:
					continue                                  # nella metà di dietro c'è solo la superficie mobile: il fanale sul timone del P-47 è suo
				verifica(not corto or _lungo(isole[i], Vector3.AXIS_Z) > _lungo(tutta, Vector3.AXIS_Z) * 0.5, "%s: con %s si muove un pezzetto che non è suo, a %s" % [id, s.name, isole[i][0]])
			if tipo == "Timone":
				var asse: Vector3 = _posa(m, s).basis.y.normalized()
				verifica(absf(asse.x) < 0.02, "%s: l'asse di %s pende di lato di %.0f gradi" % [id, s.name, rad_to_deg(asin(absf(asse.x)))])
			if tipo == "Flap":
				continue                                          # l'ala a gabbiano dell'F4U: una cerniera dritta sola non può stare tutta nella pelle
			var vicini: Array = []
			for isola: Array in isole:
				vicini += isola.filter(func(p: Vector3) -> bool: return absf(p.z) < 0.05)
			var largo: Vector2 = _da_a(vicini, spesso)
			verifica(absf(largo.x + largo.y) * 0.5 < 0.06, "%s: la cerniera di %s passa a %.0f cm dal mezzo della pelle" % [id, s.name, absf(largo.x + largo.y) * 50.0])
		m.free()


func _lungo(punti: Array, asse: int) -> float:
	var r: Vector2 = _da_a(punti, asse)
	return r.y - r.x


func _da_a(punti: Array, asse: int) -> Vector2:
	var r: Vector2 = Vector2(INF, -INF)
	for p: Vector3 in punti:
		r = Vector2(minf(r.x, p[asse]), maxf(r.y, p[asse]))
	return r


## punti sparsi su un triangolo, mai più lontani di mezzo `passo`: un'ala intera può essere fatta di pochi triangoli lunghi
func _sul_triangolo(a: Vector3, b: Vector3, c: Vector3, passo: float) -> PackedVector3Array:
	var n: int = maxi(1, ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / (passo * 0.5)))
	var punti: PackedVector3Array = []
	for i: int in n + 1:
		for k: int in n + 1 - i:
			punti.append(a + (b - a) * (float(i) / n) + (c - a) * (float(k) / n))
	return punti


## i punti messi in cubetti di lato `lato`, per trovare in fretta i vicini
func _stendi(pelle: Dictionary[Vector3i, PackedVector3Array], punti: Array, lato: float) -> void:
	for p: Vector3 in punti:
		var c: Vector3i = Vector3i((p / lato).floor())
		if not pelle.has(c):
			pelle[c] = PackedVector3Array()
		pelle[c].append(p)


func _vicina(pelle: Dictionary[Vector3i, PackedVector3Array], punti: Array, lontano: float) -> bool:
	for p: Vector3 in punti:
		var c: Vector3i = Vector3i((p / lontano).floor())
		for i: int in 27:
			for q: Vector3 in pelle.get(c + Vector3i(i % 3 - 1, i / 3 % 3 - 1, i / 9 - 1), PackedVector3Array()):
				if p.distance_squared_to(q) <= lontano * lontano:
					return true
	return false


func _capo(padre: PackedInt32Array, i: int) -> int:
	while padre[i] != i:
		padre[i] = padre[padre[i]]
		i = padre[i]
	return i


func prova_freni_in_picchiata() -> void:
	for id: String in _tutti():
		if not StringName(id) in ComandiGiocatore.CON_FRENI_PICCHIATA:
			continue
		var v: VistaAereo = _monta(id, "mobile")
		var a: Aereo = v.mezzo as Aereo
		v.disegna(1.0, 0.03)
		var chiusi: Dictionary[String, Transform3D] = _pose(v)
		verifica(chiusi.has("Freno_sx") and chiusi.has("Freno_dx"), "%s: i freni in picchiata non si aprono, mancano «Freno_sx» e «Freno_dx»" % id)
		if not (chiusi.has("Freno_sx") and chiusi.has("Freno_dx")):
			v.queue_free()
			continue
		a.comandi.flap = 1.0
		for i: int in 120:
			v.disegna(1.0, 1.0 / 30.0)
		var atterra: Dictionary[String, Transform3D] = _pose(v)
		a.comandi.flap = 0.0
		a.comandi.freni_picchiata = true
		for i: int in 120:
			v.disegna(1.0, 1.0 / 30.0)
		var picchia: Dictionary[String, Transform3D] = _pose(v)
		for lato: String in ["sx", "dx"]:
			verifica(absf(_sale(chiusi, atterra, "Freno_" + lato)) < 0.01, "%s: col flap si apre anche il freno di sopra (%s)" % [id, lato])
			verifica(_sale(chiusi, picchia, "Freno_" + lato) > 0.25, "%s: il freno di sopra non si alza (%s)" % [id, lato])
			verifica(_sale(chiusi, picchia, "Flap_" + lato) < -0.25, "%s: il freno di sotto non scende (%s)" % [id, lato])
		v.queue_free()


func prova_carrello() -> void:
	for id: String in _tutti():
		var v: VistaAereo = _monta(id, "mobile")
		var gambe: Array[Node] = v.find_children("Carrello_*", "MeshInstance3D", true, false)
		if gambe.is_empty():                       # carrello fisso o idrovolante: lo dice la scheda
			verifica(v.scheda.grezza.has("carrello"), "%s: nessun carrello e la scheda non dice perché" % id)
			v.queue_free()
			continue
		v.disegna(1.0, 0.03)
		var su: float = _piu_basso(v, gambe)
		var pancia: float = _piu_basso(v, v.find_children("Corpo", "MeshInstance3D", true, false))
		# «ruote_fuori»: metri di ruota che anche l'aereo vero lascia fuori a carrello chiuso (C-47, B-17)
		verifica(su > pancia - float(v.scheda.grezza.get("ruote_fuori", 0.05)), "%s: col carrello su qualcosa sporge sotto la pancia (%.2f contro %.2f)" % [id, su, pancia])
		(v.mezzo as Aereo).comandi.carrello = true
		for i: int in int((v.mezzo as Aereo).secondi_carrello * 30.0) + 30:
			v.disegna(1.0, 1.0 / 30.0)
		var giu: float = _piu_basso(v, gambe)
		if id == "pby":                            # non ruote ma galleggianti: non arrivano sotto lo scafo, basta che scendano
			verifica(giu < su - 1.0, "%s: i galleggianti non scendono (%.2f, chiusi %.2f)" % [id, giu, su])
			v.queue_free()
			continue
		verifica(giu < pancia - 0.3, "%s: col carrello giù le ruote non superano la pancia" % id)
		nota("%s: pancia a %.2f m, ruote a %.2f m" % [id, pancia, giu])
		v.queue_free()


## 22/12: da chiuso il portello dell'F6F pendeva 13 centimetri sotto l'ala, davanti, e se ne vedeva l'interno. Ogni punto del portello si
## confronta con la pelle rivolta in giù che gli sta attorno
func prova_portelli_a_filo() -> void:
	for id: String in _tutti():
		var v: VistaAereo = _monta(id, "mobile")
		v.disegna(1.0, 0.03)
		var corpo: MeshInstance3D = v.find_children("Corpo", "MeshInstance3D", true, false)[0] as MeshInstance3D
		for n: Node in v.find_children("Portello_*", "MeshInstance3D", true, false):
			var punti: PackedVector3Array = _posa(v, n) * ((n as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var zona: AABB = AABB(punti[0], Vector3.ZERO)
			for p: Vector3 in punti:
				zona = zona.expand(p)
			# i portelli larghi (il ruotino del B-29) in mezzo hanno solo il cielo del vano: si guarda fino al bordo più vicino
			var attorno: float = maxf(0.25, minf(zona.size.x, zona.size.z) + 0.1)
			zona = zona.grow(attorno)
			var a: Array = corpo.mesh.surface_get_arrays(0)
			var dove: Transform3D = _posa(v, corpo)
			var pelle: PackedVector3Array = PackedVector3Array()
			for i: int in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
				if (a[Mesh.ARRAY_NORMAL][i] as Vector3).y < -0.85 and zona.has_point(dove * (a[Mesh.ARRAY_VERTEX][i] as Vector3)):
					pelle.append(dove * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
			var peggio: float = 0.0
			for p: Vector3 in punti:
				var bassa: float = INF
				for q: Vector3 in pelle:                    # la più bassa lì attorno: il cielo del vano sta sopra e non conta
					if Vector2(p.x - q.x, p.z - q.z).length() < attorno:
						bassa = minf(bassa, q.y)
				peggio = maxf(peggio, bassa - p.y if bassa != INF else 0.0)
			nota("%s: %s sporge al più di %.2f m" % [id, n.name, peggio])
			verifica(peggio < 0.06, "%s: chiuso, %s pende %.2f m sotto la pelle" % [id, n.name, peggio])


## 22/12, D4Y: chiuso, il coperchio della gamba usciva di un palmo davanti all'ala. Visto da sopra, il carrello su sta dentro la pianta
func prova_carrello_chiuso_dentro_la_pianta() -> void:
	for id: String in _tutti():
		var v: VistaAereo = _monta(id, "mobile")
		v.disegna(1.0, 0.03)
		if id != "pby":
			var corpo: MeshInstance3D = v.find_children("Corpo", "MeshInstance3D", true, false)[0] as MeshInstance3D
			var pianta: TriangleMesh = corpo.mesh.generate_triangle_mesh()
			var fuori: float = 0.0                 # m² di pelle, contati nel mezzo di ogni triangolo
			for g: Node in v.find_children("Carrello_*", "MeshInstance3D", true, false) + v.find_children("Portello_*", "MeshInstance3D", true, false):
				var posa: Transform3D = corpo.global_transform.affine_inverse() * (g as MeshInstance3D).global_transform
				var facce: PackedVector3Array = posa * (g as MeshInstance3D).mesh.get_faces()
				for i: int in range(0, facce.size(), 3):
					var m: Vector3 = (facce[i] + facce[i + 1] + facce[i + 2]) / 3.0
					var dentro: bool = [Vector3.ZERO, Vector3(0.0, 0.0, 0.025), Vector3(0.0, 0.0, -0.025), Vector3(0.025, 0.0, 0.0), Vector3(-0.025, 0.0, 0.0)].any(       # due dita di guancia non sono un difetto (SBD)
							func(d: Vector3) -> bool: return not pianta.intersect_segment(Vector3(m.x + d.x, -10.0, m.z + d.z), Vector3(m.x + d.x, 10.0, m.z + d.z)).is_empty())
					if not dentro:
						fuori += (facce[i + 1] - facce[i]).cross(facce[i + 2] - facce[i]).length() * 0.5
			var tetto: float = 0.3 if id == "p40" else 0.03       # le gobbe delle gambe del P-40 sporgono davanti all'ala anche nel vero
			verifica(fuori < tetto, "%s: a carrello su %.2f m² di gambe e portelli escono dalla sagoma vista da sopra" % [id, fuori])
		v.queue_free()


## 22/12: ogni modello nuovo ha gambe sue, e Rullaggio.TERRA (quanto stanno sotto le ruote, assetto da fermo) restava quella di prima: sul
## ponte lo Zero galleggiava e lo SBD affondava. Qui si misura il modello col carrello giù: la retta su cui poggia, sotto il baricentro
func prova_ruote_a_terra() -> void:
	for id: String in _tutti():
		var v: VistaAereo = _monta(id, "mobile")
		# 23/12: bastava una riga «carrello» nella scheda per restare fuori: il P-51 stava 62 cm sopra il ponte, l'F4U 21. E chi ha le
		# ruote fisse (A5M, D3A: stanno nel Corpo) non si misurava: 35-40 cm. Restano fuori i galleggianti del PBY
		if id == "pby":
			v.queue_free()
			continue
		(v.mezzo as Aereo).comandi.carrello = true
		for i: int in int((v.mezzo as Aereo).secondi_carrello * 30.0) + 30:
			v.disegna(1.0, 1.0 / 30.0)
		var profilo: PackedVector2Array = PackedVector2Array()
		for n: Node in v.find_children("*", "MeshInstance3D", true, false):
			var tipo: String = String(n.name).get_slice("_", 0)
			if (n as MeshInstance3D).mesh != null and (tipo == "Corpo" or tipo == "Carrello"):
				var dove: Transform3D = _posa(v, n)
				for s: int in (n as MeshInstance3D).mesh.get_surface_count():
					for p: Vector3 in (n as MeshInstance3D).mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
						var q: Vector3 = dove * p
						profilo.append(Vector2(q.z, q.y))
		var giro: PackedVector2Array = Geometry2D.convex_hull(profilo)
		for i: int in giro.size() - 1:
			var a: Vector2 = giro[i] if giro[i].x < giro[i + 1].x else giro[i + 1]
			var b: Vector2 = giro[i + 1] if giro[i].x < giro[i + 1].x else giro[i]
			var y: float = a.y if is_equal_approx(a.x, b.x) else lerpf(a.y, b.y, -a.x / (b.x - a.x))
			if a.x > 0.0 or b.x < 0.0 or y > 0.0:
				continue
			var assetto: float = atan2(b.y - a.y, b.x - a.x)
			var alto: float = -y * cos(assetto)
			var suoi: Array = Rullaggio.TERRA.get(StringName(id), Rullaggio.TERRA_ALTRI)
			nota("%s: ruote a %.2f m, muso su %.3f rad" % [id, alto, assetto])
			verifica(absf(float(suoi[0]) - alto - AFFONDA) < 0.08, "%s: a terra le ruote stanno %.2f m sotto, Rullaggio.TERRA dice %.2f" % [id, alto + AFFONDA, suoi[0]])
			verifica(absf(float(suoi[1]) - assetto) < 0.03, "%s: da fermo il muso sta su di %.3f rad, Rullaggio.TERRA dice %.3f" % [id, assetto, suoi[1]])
		v.queue_free()


## 23/12, TBF: la canna ventrale puntava in giù di 30° e a terra entrava nel ponte di 36 cm. Con l'aereo seduto sulle sue ruote nessuna
## canna di postazione tocca il suolo
func prova_canne_sopra_il_suolo() -> void:
	for id: String in _tutti():
		if id == "pby":                   # sta sull'acqua, non su un ponte
			continue
		var v: VistaAereo = _monta(id, "mobile")
		var suoi: Array = Rullaggio.TERRA.get(StringName(id), Rullaggio.TERRA_ALTRI)
		var piu_basso: float = INF
		for n: Node in v.find_children("Canne_*", "MeshInstance3D", true, false):
			var dove: Transform3D = _posa(v, n)
			for p: Vector3 in (n as MeshInstance3D).mesh.get_faces():
				var q: Vector3 = dove * p
				piu_basso = minf(piu_basso, float(suoi[0]) + q.y * cos(float(suoi[1])) - q.z * sin(float(suoi[1])))
		verifica(piu_basso > 0.02, "%s: a terra una canna sta %.2f m sopra il suolo" % [id, piu_basso])
		v.queue_free()


## 23/12, P-40: a carrello su gambe e ruote restavano appoggiate sotto l'ala, fino a 29 cm fuori: carrello_dentro.py le affonda
func prova_p40_carrello_dentro_l_ala() -> void:
	var v: VistaAereo = _monta("p40", "mobile")
	v.disegna(1.0, 0.03)
	var corpo: MeshInstance3D = v.find_children("Corpo", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var pelle: TriangleMesh = corpo.mesh.generate_triangle_mesh()
	var fuori: float = 0.0                 # m² di gamba che da sotto si vedono, a più di 4 cm dalla pelle
	for g: Node in v.find_children("Carrello_*", "MeshInstance3D", true, false):
		var posa: Transform3D = corpo.global_transform.affine_inverse() * (g as MeshInstance3D).global_transform
		var facce: PackedVector3Array = posa * (g as MeshInstance3D).mesh.get_faces()
		for i: int in range(0, facce.size(), 3):
			var m: Vector3 = (facce[i] + facce[i + 1] + facce[i + 2]) / 3.0 + Vector3.UP * 0.04
			if pelle.intersect_segment(m + Vector3.DOWN * 8.0, m).is_empty() and not pelle.intersect_segment(m, m + Vector3.UP * 1.5).is_empty():
				fuori += (facce[i + 1] - facce[i]).cross(facce[i + 2] - facce[i]).length() * 0.5
	nota("p40: a carrello su %.3f m² di gambe fuori dall'ala" % fuori)
	verifica(fuori < 0.08, "p40: a carrello su %.2f m² di gambe e ruote si vedono sotto l'ala" % fuori)
	v.queue_free()


## 22/12, F6F: col carrello giù i portelli pendevano staccati fra le gambe, come due lastre. A carrello fuori un portello o è tornato
## al suo posto o tocca la sua gamba
func prova_portelli_non_pendono() -> void:
	for id: String in _tutti():
		var v: VistaAereo = _monta(id, "mobile")
		v.disegna(1.0, 0.03)
		var chiusi: Dictionary[String, Transform3D] = _pose(v)
		(v.mezzo as Aereo).comandi.carrello = true
		for i: int in int((v.mezzo as Aereo).secondi_carrello * 30.0) + 30:
			v.disegna(1.0, 1.0 / 30.0)
		var aperti: Dictionary[String, Transform3D] = _pose(v)
		for nome: String in aperti:
			if nome.begins_with("Portello_"):
				var tornato: bool = chiusi[nome].basis.is_equal_approx(aperti[nome].basis)
				var gamba: String = nome.replace("Portello", "Carrello")
				if id in APPESI_ALLA_PANCIA:
					var alto: Vector3 = Vector3(0.0, -INF, 0.0)        # il bordo della cerniera
					var corpo: MeshInstance3D = v.find_children("Corpo", "MeshInstance3D", true, false)[0] as MeshInstance3D
					var porta: MeshInstance3D = v.find_children(nome, "MeshInstance3D", true, false)[0] as MeshInstance3D
					for q: Vector3 in porta.mesh.get_faces():
						var w: Vector3 = corpo.global_transform.affine_inverse() * porta.global_transform * q
						if w.y > alto.y:
							alto = w
					var lontano: float = INF
					var facce: PackedVector3Array = corpo.mesh.get_faces()
					for k: int in range(0, facce.size(), 3):
						lontano = minf(lontano, Geometry3D.get_closest_point_to_segment(alto, facce[k], facce[k + 1]).distance_to(alto))
					verifica(lontano < 0.06, "%s: a carrello giù «%s» è staccato dalla pancia di %.0f cm" % [id, nome, lontano * 100.0])
					continue
				if v.find_children(gamba, "MeshInstance3D", true, false).is_empty():
					gamba = gamba.trim_suffix("_dx").trim_suffix("_sx")          # il ruotino del B-29: due portelli per una gamba sola
				var vicini: AABB = _scatola(v, gamba)
				var asta: String = gamba.insert(gamba.find("_"), "_gamba")        # chi ha ruota e gamba in due nodi (F6F): Carrello_gamba_dx
				if v.find_child(asta, true, false) != null:
					vicini = vicini.merge(_scatola(v, asta))
				verifica(tornato or _scatola(v, nome).grow(0.06).intersects(vicini), "%s: a carrello giù «%s» pende lontano dalla gamba" % [id, nome])
		v.queue_free()


func prova_texture_secondo_il_dispositivo() -> void:
	Pacchetti.usa(null)          # una pagina finta lasciata da un'altra prova cambia quale immagine c'è (23/12: rosso solo in un certo ordine)
	Vestito.dimentica()         # e la vernice già fatta con quella pagina resta in memoria: a6m a 4096 sul telefono (24/12)
	for id: String in _tutti():
		var lati: Array[int] = []
		for profilo: String in ["high", "mobile"]:
			var v: VistaAereo = _monta(id, profilo)
			var corpo: MeshInstance3D = v.find_children("Corpo", "MeshInstance3D", true, false)[0] as MeshInstance3D
			var m: ShaderMaterial = corpo.get_surface_override_material(0) as ShaderMaterial
			for mappa: StringName in [&"colore", &"orm", &"normali"]:
				verifica(m != null and m.get_shader_parameter(mappa) is Texture2D, "%s (%s): manca la mappa %s" % [id, profilo, mappa])
			lati.append((m.get_shader_parameter(&"colore") as Texture2D).get_width())
			v.queue_free()
		verifica(lati[1] <= 2048, "%s: sul telefono la texture è di %d punti" % [id, lati[1]])
		verifica(lati[0] >= lati[1], "%s: sul computer la texture è più piccola che sul telefono" % id)


## 22/12: l'app per iPhone esce senza le texture a misura piena. Un aereo che ha solo quelle da telefono si veste lo stesso, con la sua
## livrea, e non resta bianco nemmeno se qualcuno alza la grafica. L'aereo finto vive solo in memoria
func prova_solo_texture_da_telefono() -> void:
	var cartella: String = "res://prove/modelli/finto/"
	var in_memoria: Array[Texture2D] = []
	for n: String in ["finto_colore", "finto_orm", "finto_normali", "finto_marina_colore"]:
		var t: PlaceholderTexture2D = PlaceholderTexture2D.new()
		t.take_over_path(cartella + n + "_telefono.webp")
		in_memoria.append(t)
	var s: SchedaMezzo = SchedaMezzo.da_dizionario({"id": "finto", "categoria": "aereo", "nome": "finto", "misure": [1, 1, 1], "scena": cartella + "finto.tscn"})
	for profilo: String in ["mobile", "high"]:
		for livrea: String in ["", "marina", "mai_vista"]:
			var radice: Node3D = Node3D.new()
			var vicino: MeshInstance3D = MeshInstance3D.new()
			vicino.name = "Vicino"
			vicino.mesh = BoxMesh.new()
			radice.add_child(vicino)
			Vestito.metti(radice, s, load("res://profili/%s.tres" % profilo) as ProfiloGrafico, livrea)
			var m: ShaderMaterial = vicino.get_surface_override_material(0) as ShaderMaterial
			uguale(m.get_shader_parameter(&"colore"), in_memoria[3 if livrea == "marina" else 0], "%s, livrea «%s»: il colore da telefono" % [profilo, livrea])
			uguale(m.get_shader_parameter(&"orm"), in_memoria[1], "%s: l'orm da telefono" % profilo)
			uguale(m.get_shader_parameter(&"normali"), in_memoria[2], "%s: le normali da telefono" % profilo)
			radice.free()


## High: colore pieno, rilievo e materiali a metà misura (sul Mac di Davide le texture prendevano 781 MB); nell'hangar tutto pieno
func prova_rilievo_a_meta_in_high() -> void:
	var cartella: String = "res://prove/modelli/misure/"
	var in_memoria: Dictionary[String, Texture2D] = {}
	for n: String in ["colore", "orm", "normali"]:
		for coda: String in ["", "_telefono"]:
			var t: PlaceholderTexture2D = PlaceholderTexture2D.new()
			t.take_over_path(cartella + "misure_" + n + coda + ".webp")
			in_memoria[n + coda] = t
	var s: SchedaMezzo = SchedaMezzo.da_dizionario({"id": "misure", "categoria": "aereo", "nome": "misure", "misure": [1, 1, 1], "scena": cartella + "misure.tscn"})
	for caso: Array in [["mobile", false, "_telefono", "_telefono"], ["high", false, "", "_telefono"], ["high", true, "", ""], ["ultra", false, "", ""]]:
		var radice: Node3D = Node3D.new()
		var vicino: MeshInstance3D = MeshInstance3D.new()
		vicino.name = "Vicino"
		vicino.mesh = BoxMesh.new()
		radice.add_child(vicino)
		Vestito.metti(radice, s, load("res://profili/%s.tres" % caso[0]) as ProfiloGrafico, "", caso[1])
		var m: ShaderMaterial = vicino.get_surface_override_material(0) as ShaderMaterial
		uguale(m.get_shader_parameter(&"colore"), in_memoria["colore" + caso[2]], "%s: colore" % [caso])
		uguale(m.get_shader_parameter(&"orm"), in_memoria["orm" + caso[3]], "%s: materiali" % [caso])
		uguale(m.get_shader_parameter(&"normali"), in_memoria["normali" + caso[3]], "%s: rilievo" % [caso])
		radice.free()


## 22/12, F6F: il numero sul muso a destra si leggeva allo specchio, perché Meshy riflette un fianco sull'altro. Si guarda il colore
## vero sui due fianchi: una scritta dritta corre verso il muso a destra e verso la coda a sinistra
func prova_scritte_dritte() -> void:
	for id: String in _tutti():
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id))
		if not s.grezza.has("scritte"):
			continue
		var img: Image = (load("%s%s/%s_colore.webp" % [CARTELLA, id, id]) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var m: Node = (load(s.scena) as PackedScene).instantiate()
		var parti: Array[Node] = m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false)
		for q: Dictionary in s.grezza["scritte"]:
			var destra: PackedFloat32Array = _striscia(m, parti, img, q, 1.0)
			var sinistra: PackedFloat32Array = _striscia(m, parti, img, q, -1.0)
			var allo_specchio: float = _somiglia(destra, sinistra, false)
			var dritta: float = _somiglia(destra, sinistra, true)
			verifica(dritta > 0.35 and dritta > allo_specchio + 0.1, "%s: «%s» si legge allo specchio da una parte (%.2f contro %.2f)" % [id, q["testo"], dritta, allo_specchio])
		m.free()


## 22/12: fra ala e alettoni restava una fessura; sul telefono, da dietro, si vedeva una riga di puntini neri. Ora la pelle dell'ala
## entra di qualche millimetro sotto quella della superficie mobile: due millimetri dietro alla cerniera l'ala c'è ancora
func prova_cerniere_senza_fessura() -> void:
	for id: String in _tutti():
		var m: Node = (load(SchedaMezzo.di(StringName(id)).scena) as PackedScene).instantiate()
		var vicino: Node3D = m.get_node("Vicino") as Node3D
		var corpo: MeshInstance3D = vicino.find_children("Corpo", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var pelle: TriangleMesh = corpo.mesh.generate_triangle_mesh()
		for n: Node in vicino.find_children("*", "MeshInstance3D", true, false):
			if String(n.name).get_slice("_", 0) not in ["Alettone", "Flap"]:
				continue
			var s: MeshInstance3D = n as MeshInstance3D
			var a: Transform3D = _posa(m, corpo).affine_inverse() * _posa(m, s)
			var largo: AABB = s.mesh.get_aabb()
			var mobile: TriangleMesh = s.mesh.generate_triangle_mesh()
			var piene: int = 0
			for k: int in 20:
				var x: float = largo.position.x + largo.size.x * (0.05 + 0.9 * k / 19.0)
				if not pelle.intersect_segment(a * Vector3(x, 0.5, 0.002), a * Vector3(x, -0.5, 0.002)).is_empty() or _senza_luce(pelle, mobile, a, x):
					piene += 1
			verifica(piene >= 17, "%s: fra ala e %s c'è una fessura (pelle continua in %d punti su 20)" % [id, s.name, piene])
		m.free()


## Il pezzo col naso tondo davanti al perno (G3M con l'ala doppia Junkers, Ki-21) non sta sotto la pelle dell'ala: lì la fessura non c'è se,
## da 30 cm davanti al perno a 5 dietro, guardando dall'alto si incontra sempre o l'ala o il pezzo
func _senza_luce(pelle: TriangleMesh, mobile: TriangleMesh, a: Transform3D, x: float) -> bool:
	for i: int in 71:
		var alto: Vector3 = Vector3(x, 0.5, -0.3 + 0.005 * i)
		var basso: Vector3 = Vector3(x, -0.5, -0.3 + 0.005 * i)
		if mobile.intersect_segment(alto, basso).is_empty() and pelle.intersect_segment(a * alto, a * basso).is_empty():
			return false
	return true


## una livrea in più è completa: da vicino, per il telefono e da lontano
func prova_livree_in_piu() -> void:
	for id: String in _tutti():
		for livrea: Dictionary in SchedaMezzo.di(StringName(id)).grezza.get("livree", []) as Array:
			var l: String = livrea["id"]
			for n: String in ["%s_%s_colore", "%s_%s_colore_telefono", "%s_lontano_%s_colore"]:
				verifica(ResourceLoader.exists("%s%s/%s.webp" % [CARTELLA, id, n % [id, l]]), "%s: alla livrea %s manca %s" % [id, l, n % [id, l]])


## l'occlusione cotta male mette al buio tutto l'aereo (22/12: gli originali sovrapposti ai pezzi finiti la portavano a un quarto)
## 22/12: con 27 aerei in scena il telefono disegnava 850.000 triangoli e mille pezzi, perché teneva il modello vicino fino a 380 metri
## e faceva fare ombra anche a flap e portelli
func prova_leggeri_sul_telefono() -> void:
	for id: String in _tutti():
		var v: VistaAereo = _monta(id, "mobile")
		var ombre: Array[String] = []
		var fino_a: float = 0.0
		for n: Node in v.find_child("Vicino", true, false).find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = n as MeshInstance3D
			fino_a = maxf(fino_a, m.visibility_range_end)
			if m.mesh is QuadMesh:
				continue                     # il disco delle pale si vede a ogni distanza: prova_eliche_lontane
			verifica(m.visibility_range_end > 0.0, "%s: %s non sparisce mai da lontano" % [id, m.name])
			if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				ombre.append(String(m.name))
		verifica(fino_a <= 150.0, "%s: sul telefono il modello vicino si vede fino a %d m, il tetto è 150" % [id, fino_a])
		uguale(ombre, ["Corpo"] as Array[String], "%s: sul telefono fa ombra solo il corpo" % id)
		v.free()
	var nave: SchedaMezzo = SchedaMezzo.di(&"yorktown", &"nave")
	verifica(Vestito.stacco_di(nave, load("res://profili/mobile.tres") as ProfiloGrafico) > 3.0 * nave.misure.z, "una portaerei resta quella vera finché è grande sullo schermo")


## a qualunque distanza nasca, un aereo si deve vedere: chi è appena nato resta nascosto nel margine dello scambio, e se i due margini si
## toccano lì non c'è né il modello vicino né quello lontano (succedeva fra 250 e 282 metri)
func prova_si_vede_a_ogni_distanza() -> void:
	for id: String in _tutti():
		for profilo: String in ["mobile", "high"]:
			var v: VistaAereo = _monta(id, profilo)
			var fino: float = INF
			var da: float = 0.0
			for n: Node in v.find_child("Vicino", true, false).find_children("*", "MeshInstance3D", true, false):
				var m: MeshInstance3D = n as MeshInstance3D
				if m.visibility_range_end > 0.0:
					fino = minf(fino, m.visibility_range_end - m.visibility_range_end_margin)
			for n: Node in v.find_child("Lontano", true, false).find_children("*", "MeshInstance3D", true, false):
				var m: MeshInstance3D = n as MeshInstance3D
				da = maxf(da, m.visibility_range_begin + m.visibility_range_begin_margin)
			verifica(da > 0.0 and da <= fino + 0.01, "%s su %s: fra %d e %d metri non si vede niente" % [id, profilo, fino, da])
			v.queue_free()


## Le normali portate dal modello intero a quello ridotto possono finire dalla faccia sbagliata sui bordi sottili: lì la luce dà lame nere
## (alettoni del P-40, 22/12). Chi esce da monta_pezzi.py le ha tutte dalla parte giusta; per gli altri basta che siano poche
func prova_normali_dalla_parte_giusta() -> void:
	for id: String in _tutti():
		var m: Node = (load(SchedaMezzo.di(StringName(id)).scena) as PackedScene).instantiate()
		var tutta: float = 0.0
		var storta: float = 0.0
		for pezzo: Node in m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (pezzo as MeshInstance3D).mesh
			for s: int in mesh.get_surface_count():
				var a: Array = mesh.surface_get_arrays(s)
				var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for i: int in range(0, ind.size(), 3):
					var faccia: Vector3 = (p[ind[i + 2]] - p[ind[i]]).cross(p[ind[i + 1]] - p[ind[i]])
					tutta += faccia.length() * 3.0
					for k: int in 3:
						if n[ind[i + k]].dot(faccia) < 0.0:
							storta += faccia.length()
		m.free()
		var tetto: float = 0.002 if DA_PEZZI.has(id) else 0.015
		verifica(storta <= tutta * tetto, "%s: %.2f%% della pelle ha la luce dalla parte sbagliata, il massimo è %.1f%%" % [id, 100.0 * storta / tutta, 100.0 * tetto])


## Chi ha la voce «rivesti» nella ricetta deve avere anche le sue lamiere: una cottura nuova rimette la pelle liscia, di plastica, e il segno
## nella scheda sparisce con lei. Se è rossa: python strumenti/modelli/rivesti_aereo.py <id>
func prova_lamiere_dopo_ogni_cottura() -> void:
	var quanti: int = 0
	for id: String in _tutti():
		var via: String = "res://strumenti/modelli/ricette/%s.json" % id
		if FileAccess.file_exists(via) and (JSON.parse_string(FileAccess.get_file_as_string(via)) as Dictionary).has("rivesti"):
			quanti += 1
			verifica(SchedaMezzo.di(StringName(id)).grezza.get("rivestito", false) == true, "%s: è stato ricotto ma le lamiere non sono state ridipinte" % id)
	verifica(quanti >= 6, "nessun aereo da rivestire: le ricette si leggono ancora?")


## le lamiere non sono bombate: quanto cambia la pendenza da un punto all'altro della mappa del rilievo, in millesimi. Con le fessure larghe e i
## pannelli a cuscino del 30/12 ogni aereo sta sopra il suo tetto (il valore di oggi più un decimo)
const RILIEVO_MASSIMO: Dictionary = {
	"a5m": 34, "a6m": 19, "b17": 22, "b25": 19, "b26": 27, "b29": 33, "b5n": 40, "b6n": 25, "c47": 20, "d3a": 211,
	"d4y": 24, "f4f": 181, "f4u": 18, "f6f": 19, "g3m": 30, "g4m": 24, "j2m": 20, "j7w": 20, "ki21": 28, "ki43": 27,
	"p38": 18, "p40": 20, "p47": 25, "p51": 24, "pb4y": 24, "pby": 24, "sbd": 23, "t28": 50, "tbd": 220, "tbf": 47,
}


func prova_lamiere_lisce() -> void:
	for id: String in _tutti():
		var i: Image = Image.load_from_file("res://mezzi/aerei/%s/%s_normali.webp" % [id, id])
		i.convert(Image.FORMAT_RGB8)
		i.resize(1024, 1024, Image.INTERPOLATE_BILINEAR)
		var b: PackedByteArray = i.get_data()
		var somma: int = 0
		for y: int in range(0, 1024, 4):
			for x: int in range(2, 1022, 4):
				var k: int = (y * 1024 + x) * 3
				somma += maxi(absi(b[k] * 2 - b[k - 6] - b[k + 6]), absi(b[k + 1] * 2 - b[k - 5] - b[k + 7]))
		var quanto: int = roundi(somma * 1000.0 / 127.5 / (256 * 255))
		verifica(quanto <= int(RILIEVO_MASSIMO.get(id, 0)), "%s: lamiere bombate, rilievo %d su %d" % [id, quanto, RILIEVO_MASSIMO.get(id, 0)])


## il bordo sotto il tettuccio del T-28 è liscio: tagliando gli alettoni da tutto l'aereo i suoi triangoli si rifacevano a ventaglio, tutti ammaccati
## (voce «ali_oltre» della ricetta: si taglia dalle sole ali)
func prova_t28_bordo_del_tettuccio() -> void:
	_liscia("t28", {"nodi": ["Corpo"], "angolo": 25.0, "scatola": AABB(Vector3(0.25, 0.2, 0.0), Vector3(0.5, 0.7, 2.3))})


## Le zone ritoccate (voce «ritocchi_pelle» delle ricette) restano a posto anche dopo una cottura nuova: né ammaccature né macchie.
## Se è rossa: python strumenti/modelli/ritocca.py mezzi/aerei/<id> strumenti/modelli/ricette/<id>.json
func prova_ritocchi_applicati() -> void:
	for id: String in _tutti():
		var via: String = "res://strumenti/modelli/ricette/%s.json" % id
		if not FileAccess.file_exists(via):
			continue
		var ricetta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(via))
		for voce: Dictionary in ricetta.get("ritocchi_pelle", []):
			if voce["fai"] == "liscia":
				_liscia(id, voce)
				continue
			if voce["fai"] in ["contorno", "tondo"]:
				_rotonda(id, voce)
				continue
			if voce["fai"] == "fondo":
				var c: Vector3 = Vector3(voce["centro"][0], voce["centro"][1], voce["sezioni"][1])
				_chiuso(id, AABB(c, Vector3.ZERO).grow(0.002))
				continue
			if voce["fai"] == "tappo":
				var t: Array = voce["scatola"]
				var mezzo: Vector3 = Vector3((t[0][0] + t[0][1]) / 2.0, t[1][0], (t[2][0] + t[2][1]) / 2.0)
				_chiuso(id, AABB(mezzo, Vector3(0.0, t[1][1] - t[1][0], 0.0)).grow(0.002))
				continue
			var spiana: bool = voce["fai"] == "spiana"
			var file: String = "%s%s/%s_%s.webp" % [CARTELLA, id, id, "normali" if spiana else "colore"]
			var img: Image = Image.load_from_file(ProjectSettings.globalize_path(file))
			img.resize(img.get_width() / 8, img.get_height() / 8, Image.INTERPOLATE_TRILINEAR)
			var da: Array = voce.get("da", [0.0, 0.0, 0.0])
			var qui: Array[Color] = _colori_in(id, img, voce, Vector3.ZERO)
			verifica(qui.size() > 0, "%s: nessun punto nella zona del ritocco %s" % [id, voce["scatola"]])
			if spiana:
				var storti: int = 0
				for c: Color in qui:
					storti += 1 if Vector2(c.r - 0.5, c.g - 0.5).length() > 0.1 else 0
				verifica(storti <= qui.size() / 50, "%s: ammaccatura sulla pelle in %s, %d punti su %d" % [id, voce["scatola"], storti, qui.size()])
			elif voce.has("al_posto_di"):
				var prima: Color = Color.html(voce["al_posto_di"])
				var rimasti: int = 0
				for c: Color in qui:
					rimasti += 1 if maxf(absf(c.r - prima.r), maxf(absf(c.g - prima.g), absf(c.b - prima.b))) < 0.08 else 0
				verifica(rimasti <= qui.size() / 20, "%s: %d punti su %d di %s hanno ancora il colore %s" % [id, rimasti, qui.size(), voce["nodi"], voce["al_posto_di"]])
			elif voce["fai"] == "vernicia":
				var dato: Color = Color.html(voce["colore"])
				var visto: Color = _medio(qui)
				verifica(maxf(absf(visto.r - dato.r), maxf(absf(visto.g - dato.g), absf(visto.b - dato.b))) < 0.08, "%s: in %s c'è %s invece della vernice %s" % [id, voce["scatola"], visto.to_html(false), voce["colore"]])
			else:
				var fonte: Array[Color] = _colori_in(id, img, voce, Vector3(da[0], da[1], da[2]))
				var a: Color = _medio(qui)
				var b: Color = _medio(fonte)
				var scarto: float = maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
				verifica(scarto < 0.03, "%s: macchia di un altro colore in %s, scarto %.3f" % [id, voce["scatola"], scarto])


## la luce sui piani mobili segue la forma: un alettone tagliato dall'ala aveva normali prese dalla faccia di taglio e sembrava ammaccato (F6F)
func _liscia(id: String, voce: Dictionary) -> void:
	var m: Node = (load(SchedaMezzo.di(StringName(id)).scena) as PackedScene).instantiate()
	for n: Node in m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
		if String(n.name).get_slice("_", 0) not in voce["nodi"]:
			continue
		var a: Array = (n as MeshInstance3D).mesh.surface_get_arrays(0)
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var luce: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var tutta: float = 0.0
		var storta: float = 0.0
		for i: int in range(0, ind.size(), 3):
			var fuori: Vector3 = (p[ind[i + 2]] - p[ind[i]]).cross(p[ind[i + 1]] - p[ind[i]])
			var c: Vector3 = (p[ind[i]] + p[ind[i + 1]] + p[ind[i + 2]]) / 3.0
			if voce.has("scatola") and not (voce["scatola"] as AABB).has_point(Vector3(absf(c.x), c.y, c.z)):
				continue
			tutta += fuori.length()
			for k: int in 3:
				if luce[ind[i + k]].dot(fuori.normalized()) < cos(deg_to_rad(float(voce.get("angolo", 35.0)) + 5.0)):
					storta += fuori.length()
					break
		verifica(tutta > 0.0 and storta < tutta * 0.03, "%s: su %s la luce non segue la forma nel %.0f%% della pelle" % [id, n.name, 100.0 * storta / tutta])
	m.free()


## i bordi arrotondati non sono tornati a segmenti: la deriva non ha spigoli oltre i 24 gradi, la punta dell'ogiva ha un vertice quasi in ogni spicchio di dieci
func _rotonda(id: String, voce: Dictionary) -> void:
	var m: Node = (load(SchedaMezzo.di(StringName(id)).scena) as PackedScene).instantiate()
	var s: Array = voce["scatola"]
	for lato: float in ([1.0, -1.0] if voce.get("specchio", false) else [1.0]) as Array[float]:
		var profilo: PackedVector2Array = PackedVector2Array()
		var spicchi: Dictionary = {}
		for n: Node in m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
			if String(n.name).get_slice("_", 0) not in voce["nodi"]:
				continue
			for p: Vector3 in (n as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var q: Vector3 = p + ((n as Node3D).position if voce["fai"] == "contorno" else Vector3.ZERO)
				q.x *= lato
				if q.x < s[0][0] or q.x > s[0][1] or q.y < s[1][0] or q.y > s[1][1] or q.z < s[2][0] or q.z > s[2][1]:
					continue
				profilo.append(Vector2(q.z, q.y))
				if q.z < -0.2:
					spicchi[int(rad_to_deg(fposmod(Vector2(q.x, q.y).angle(), TAU)) / 10.0)] = true
		if voce["fai"] == "tondo":
			verifica(spicchi.size() >= 35, "%s: ogiva a segmenti, %d spicchi su 36" % [id, spicchi.size()])
			continue
		var giro: PackedVector2Array = PackedVector2Array()
		for q: Vector2 in Geometry2D.convex_hull(profilo):
			if giro.is_empty() or q.distance_to(giro[-1]) > 0.04:
				giro.append(q)
		var spigolo: float = 0.0
		for k: int in range(1, giro.size() - 1):
			if giro[k].x > float(s[2][0]) + 0.3:      # davanti c'è l'innesto nel trave di coda
				spigolo = maxf(spigolo, rad_to_deg(absf((giro[k] - giro[k - 1]).angle_to(giro[k + 1] - giro[k]))))
		verifica(giro.size() > 20 and spigolo < 24.0, "%s: deriva a segmenti, spigolo di %.0f gradi" % [id, spigolo])
	m.free()


## le toppe della fusoliera ci sono: senza il fondo si vede il cielo dalla presa d'aria (P-51), senza il tappo un buco davanti alla gamba (F6F)
func _chiuso(id: String, dove: AABB) -> void:
	var m: Node = (load(SchedaMezzo.di(StringName(id)).scena) as PackedScene).instantiate()
	var mesh: Mesh = (m.get_node("Vicino").find_child("Corpo", true, false) as MeshInstance3D).mesh
	var trovati: int = 0
	for s: int in mesh.get_surface_count():
		for p: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			trovati += 1 if dove.has_point(p) else 0
	m.free()
	verifica(trovati > 0, "%s: manca la toppa in %s" % [id, dove.get_center()])


func _medio(colori: Array[Color]) -> Color:
	var somma: Color = Color(0, 0, 0, 0)
	for c: Color in colori:
		somma += c
	return somma / maxf(1.0, colori.size())


## i colori dell'immagine nei punti della pelle che cadono nella scatola della voce (spostata di «da»), a un paio di centimetri l'uno dall'altro
func _colori_in(id: String, img: Image, voce: Dictionary, da: Vector3) -> Array[Color]:
	var s: Array = voce["scatola"]
	var basso: Vector3 = Vector3(s[0][0], s[1][0], s[2][0]) + da
	var alto: Vector3 = Vector3(s[0][1], s[1][1], s[2][1]) + da
	var v: Array = voce.get("verso", [0.0, 0.0, 0.0])
	var verso: Vector3 = Vector3(v[0], v[1], v[2]).normalized()
	var colori: Array[Color] = []
	var stringe: Dictionary = voce.get("affusola", {})
	var m: Node = (load(SchedaMezzo.di(StringName(id)).scena) as PackedScene).instantiate()
	for n: Node in m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).mesh.surface_get_material(0).resource_name != "vernice" or (voce.has("nodi") and String(n.name).get_slice("_", 0) not in voce["nodi"]):
			continue
		var a: Array = (n as MeshInstance3D).mesh.surface_get_arrays(0)
		var qui: Vector3 = (n as Node3D).position                  # solo spostato, non girato: come fa ritocca.py
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i: int in range(0, ind.size(), 3):
			var t: Array[Vector3] = [p[ind[i]] + qui, p[ind[i + 1]] + qui, p[ind[i + 2]] + qui]
			var minimo: Vector3 = t[0].min(t[1]).min(t[2])
			var massimo: Vector3 = t[0].max(t[1]).max(t[2])
			if massimo.x < basso.x or minimo.x > alto.x or massimo.y < basso.y or minimo.y > alto.y or massimo.z < basso.z or minimo.z > alto.z:
				continue
			var fuori: Vector3 = (t[2] - t[0]).cross(t[1] - t[0])
			if verso != Vector3.ZERO and fuori.normalized().dot(verso) < 0.5:
				continue
			var passi: int = clampi(ceili(sqrt(fuori.length()) / 0.02), 1, 60)
			for h: int in passi:
				for k: int in passi - h:
					var x: float = (h + 0.33) / passi
					var y: float = (k + 0.33) / passi
					var q: Vector3 = t[0] * (1.0 - x - y) + t[1] * x + t[2] * y
					if q.clamp(basso, alto) == q and (stringe.is_empty() or absf(q.x) <= alto.x * _lungo_z(stringe, q.z) - 0.01):
						var w: Vector2 = uv[ind[i]] * (1.0 - x - y) + uv[ind[i + 1]] * x + uv[ind[i + 2]] * y
						colori.append(img.get_pixel(clampi(int(w.x * img.get_width()), 0, img.get_width() - 1), clampi(int(w.y * img.get_height()), 0, img.get_height() - 1)))
	m.free()
	return colori


## «affusola» della ricetta: quanto è larga la scatola a questa z
func _lungo_z(stringe: Dictionary, z: float) -> float:
	var zz: Array = stringe["z"]
	var kk: Array = stringe["k"]
	for i: int in range(1, zz.size()):
		if z < zz[i]:
			return lerpf(kk[i - 1], kk[i], clampf(inverse_lerp(zz[i - 1], zz[i], z), 0.0, 1.0))
	return kk[-1]


## Un'isola storta lunga quanto la texture rimpicciolisce tutte le altre: i file sono da 4096 ma i pannelli si vedono sfocati (TBF, 22/12)
func prova_texture_piena() -> void:
	for id: String in _tutti():
		var m: Node = (load(SchedaMezzo.di(StringName(id)).scena) as PackedScene).instantiate()
		var piena: float = 0.0
		for pezzo: Node in m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (pezzo as MeshInstance3D).mesh
			for s: int in mesh.get_surface_count():
				if mesh.surface_get_material(s) == null or not mesh.surface_get_material(s).resource_name.begins_with("vernice"):
					continue
				var a: Array = mesh.surface_get_arrays(s)
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for i: int in range(0, ind.size(), 3):
					piena += absf((uv[ind[i + 1]] - uv[ind[i]]).cross(uv[ind[i + 2]] - uv[ind[i]])) * 0.5
		m.free()
		nota("%s: texture piena al %d%%" % [id, roundi(piena * 100.0)])
		verifica(piena > TEXTURE_PIENA, "%s: la texture è piena solo al %d%%, il minimo è %d%%" % [id, roundi(piena * 100.0), roundi(TEXTURE_PIENA * 100.0)])


## marconista, osservatore e mitragliere siedono dove dice la scheda: «equipaggio» guarda avanti, «mitragliere» indietro
func prova_equipaggio_a_bordo() -> void:
	for id: String in _tutti():
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id))
		var avanti: int = s.punti.get(&"equipaggio", []).size()
		var dietro: int = s.punti.get(&"mitragliere", []).size()
		if avanti + dietro == 0:
			continue
		var v: VistaAereo = _monta(id, "mobile")
		var chi: Array[Node] = v.find_children("*", "PilotaInCabina", false, false)
		uguale(chi.size(), avanti + dietro + 1, "%s: pilota ed equipaggio a bordo" % id)
		var girati: int = 0
		for p: Node in chi:
			var n: Node3D = p as Node3D
			girati += 1 if (n.basis * Vector3.FORWARD).z > 0.5 else 0
			for q: Node in chi:
				verifica(p == q or n.position.distance_to((q as Node3D).position) > 0.6, "%s: due persone nello stesso posto" % id)
		uguale(girati, dietro, "%s: i mitraglieri guardano indietro" % id)
		v.free()


## chi ha un tettuccio di vetro vero non ha finestrini dipinti: sull'Avenger erano riquadri scuri sui montanti
func prova_niente_vetri_dipinti() -> void:
	for id: String in DA_PEZZI:
		var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://strumenti/modelli/ricette/%s.json" % id))
		var livree: Array = (r.get("livree", {}) as Dictionary).values() + [r["livrea"]]
		for l: Dictionary in livree:
			verifica(not l.has("vetri"), "%s: la livrea ridipinge i vetri («vetri» nella ricetta) sopra quelli veri" % id)


func prova_occlusione_chiara() -> void:
	for id: String in _tutti():
		var t: Texture2D = load("%s%s/%s_orm.webp" % [CARTELLA, id, id]) as Texture2D
		var img: Image = t.get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(64, 64, Image.INTERPOLATE_BILINEAR)
		var somma: float = 0.0
		for y: int in 64:
			for x: int in 64:
				somma += img.get_pixel(x, y).r
		verifica(somma / 4096.0 > 0.45, "%s: occlusione media %.2f, troppo buia" % [id, somma / 4096.0])


func _pose(v: VistaAereo) -> Dictionary[String, Transform3D]:
	var d: Dictionary[String, Transform3D] = {}
	for n: Node in v.find_children("*", "MeshInstance3D", true, false):
		d[String(n.name)] = (n as Node3D).transform
	return d


## di quanto sale il bordo d'uscita (mezzo metro dietro alla cerniera) di una superficie
func _sale(prima: Dictionary[String, Transform3D], dopo: Dictionary[String, Transform3D], nome: String) -> float:
	var dietro: Vector3 = prima[nome].affine_inverse() * (prima[nome].origin + Vector3(0.0, 0.0, 0.5))
	return (dopo[nome] * dietro).y - (prima[nome] * dietro).y


func _piu_basso(v: VistaAereo, quali: Array[Node]) -> float:
	return _estremo_di(v, quali, 1, -1.0)


func _estremo(v: VistaAereo, nome: String, asse: int, verso: float) -> float:
	return _estremo_di(v, v.find_children(nome, "MeshInstance3D", true, false), asse, verso)


## la coordinata più bassa (verso −1) o più alta (+1) di quei pezzi lungo un asse dell'aereo
func _estremo_di(v: VistaAereo, quali: Array[Node], asse: int, verso: float) -> float:
	var e: float = -INF
	for n: Node in quali:
		var m: MeshInstance3D = n as MeshInstance3D
		var t: Transform3D = v.global_transform.affine_inverse() * m.global_transform
		for p: Vector3 in m.mesh.get_faces():       # i punti veri: gli spigoli della scatola di una gamba ripiegata di sbieco scendono sotto la ruota
			e = maxf(e, (t * p)[asse] * verso)
	return e * verso


const COLONNE: int = 40
const RIGHE: int = 9


## la luce del colore sul fianco (verso +1 = destra) in una griglia attorno alla scritta; −1 dove non c'è l'aereo.
## Guarda tutti i pezzi verniciati: il codice di coda sta metà sulla deriva e metà sul timone
func _striscia(radice: Node, parti: Array[Node], img: Image, q: Dictionary, verso: float) -> PackedFloat32Array:
	var centro: Vector2 = Vector2(q["centro"][0], q["centro"][1])
	var mezza: Vector2 = Vector2(float(q["misura"]) * 0.5, float(q["misura"]) * 0.12)
	var scatola: Rect2 = Rect2(centro - mezza, mezza * 2.0)
	var luce: PackedFloat32Array = PackedFloat32Array()
	luce.resize(COLONNE * RIGHE)
	luce.fill(-1.0)
	var fuori: PackedFloat32Array = PackedFloat32Array()
	fuori.resize(COLONNE * RIGHE)
	fuori.fill(-INF)
	for n: Node in parti:
		var m: MeshInstance3D = n as MeshInstance3D
		var dove: Transform3D = _posa(radice, m)
		for s: int in m.mesh.get_surface_count():
			if String(m.mesh.surface_get_material(s).resource_name) == "vernice":
				_campiona(dove, m.mesh.surface_get_arrays(s), img, scatola, verso, luce, fuori)
	return luce


## dove sta un pezzo rispetto alla radice, anche fuori dalla scena
func _posa(radice: Node, n: Node) -> Transform3D:
	var dove: Transform3D = Transform3D.IDENTITY
	while n != radice:
		dove = (n as Node3D).transform * dove
		n = n.get_parent()
	return dove


func _campiona(dove: Transform3D, a: Array, img: Image, scatola: Rect2, verso: float, luce: PackedFloat32Array, fuori: PackedFloat32Array) -> void:
	var p: PackedVector3Array = dove * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var indici: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t: int in range(0, indici.size(), 3):
		var i: int = indici[t]
		var j: int = indici[t + 1]
		var k: int = indici[t + 2]
		var A: Vector2 = Vector2(p[i].z, p[i].y)
		var B: Vector2 = Vector2(p[j].z, p[j].y)
		var C: Vector2 = Vector2(p[k].z, p[k].y)
		var r: Rect2 = Rect2(A, Vector2.ZERO).expand(B).expand(C)
		var area: float = (B - A).cross(C - A)
		if (p[i].x + p[j].x + p[k].x) * verso < 0.0 or absf(area) < 1e-9 or not scatola.intersects(r, true):
			continue
		for y: int in RIGHE:
			for x: int in COLONNE:
				var g: Vector2 = scatola.position + scatola.size * Vector2((x + 0.5) / COLONNE, (y + 0.5) / RIGHE)
				var u: float = (g - A).cross(C - A) / area
				var w: float = (B - A).cross(g - A) / area
				if u < 0.0 or w < 0.0 or u + w > 1.0:
					continue
				var x3: float = (p[i].x * (1.0 - u - w) + p[j].x * u + p[k].x * w) * verso
				if x3 > fuori[y * COLONNE + x]:
					fuori[y * COLONNE + x] = x3
					var d: Vector2 = uv[i] * (1.0 - u - w) + uv[j] * u + uv[k] * w
					var c: Color = img.get_pixel(clampi(int(d.x * img.get_width()), 0, img.get_width() - 1), clampi(int(d.y * img.get_height()), 0, img.get_height() - 1))
					luce[y * COLONNE + x] = c.r - c.g * 0.5 + c.b * 0.5


## quanto due griglie si somigliano (1 = uguali), con la seconda girata da davanti a dietro oppure no
func _somiglia(a: PackedFloat32Array, b: PackedFloat32Array, girata: bool) -> float:
	var coppie: PackedVector2Array = PackedVector2Array()
	var media: Vector2 = Vector2.ZERO
	for y: int in RIGHE:
		for x: int in COLONNE:
			var q: Vector2 = Vector2(a[y * COLONNE + x], b[y * COLONNE + (COLONNE - 1 - x if girata else x)])
			if q.x > -1.0 and q.y > -1.0:
				coppie.append(q)
				media += q
	if coppie.size() < 60:
		return -1.0
	media /= coppie.size()
	var s: Vector3 = Vector3.ZERO
	for q: Vector2 in coppie:
		var d: Vector2 = q - media
		s += Vector3(d.x * d.y, d.x * d.x, d.y * d.y)
	return s.x / maxf(sqrt(s.y * s.z), 1e-9)


func _scatola(v: VistaAereo, nome: String) -> AABB:
	var m: MeshInstance3D = v.find_children(nome, "MeshInstance3D", true, false)[0] as MeshInstance3D
	return v.global_transform.affine_inverse() * m.global_transform * m.get_aabb()


func _triangoli(n: Node) -> int:
	var t: int = 0
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (m as MeshInstance3D).mesh
		for s: int in mesh.get_surface_count():
			t += (mesh as ArrayMesh).surface_get_array_index_len(s) / 3
	return t


## i fianchi con numeri e stelle hanno abbastanza immagine: nel browser e sul telefono è larga 2048 punti, e a 131 punti per metro le scritte
## erano sgranate. Qui stanno gli aerei già rifiniti e quanti punti per metro devono avere (l'SBD ha il doppio della pelle: partiva da 103)
func prova_scritte_nitide() -> void:
	var minimi: Dictionary[String, float] = {"p51": 160.0, "p40": 160.0, "sbd": 140.0, "a6m": 155.0, "b25": 85.0, "tbf": 105.0,
			"p47": 144.0, "f4u": 150.0, "p38": 103.0, "f6f": 133.0, "g4m": 76.0,
			"a5m": 180.0, "ki43": 170.0, "j2m": 145.0}
	for id: String in minimi:
		var v: VistaAereo = _monta(id, "mobile")
		var m: Mesh = (v.find_child("Corpo", true, false) as MeshInstance3D).mesh
		var pelle: float = 0.0
		var immagine: float = 0.0
		for s: int in m.get_surface_count():
			var d: Array = m.surface_get_arrays(s)
			var p: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = d[Mesh.ARRAY_TEX_UV]
			var t: PackedInt32Array = d[Mesh.ARRAY_INDEX]
			for i: int in range(0, t.size(), 3):
				var c: Vector3 = (p[t[i]] + p[t[i + 1]] + p[t[i + 2]]) / 3.0
				var n: Vector3 = (p[t[i + 1]] - p[t[i]]).cross(p[t[i + 2]] - p[t[i]])
				if c.z < 2.5 or c.z > 4.0 or absf(c.x) < 0.15 or -n.x * signf(c.x) < n.length() * 0.7:      # solo la pelle di fuori
					continue
				pelle += n.length()
				immagine += absf((uv[t[i + 1]] - uv[t[i]]).cross(uv[t[i + 2]] - uv[t[i]]))
		var fitta: float = 2048.0 * sqrt(immagine / maxf(pelle, 0.001))
		verifica(fitta > minimi[id], "%s: sui fianchi solo %.0f punti per metro, le scritte sono sgranate" % [id, fitta])
		v.queue_free()
