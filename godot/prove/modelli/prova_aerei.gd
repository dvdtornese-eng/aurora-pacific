extends Prova
## Ogni aereo di mezzi/aerei/: scheda, parti con nome che si muovono davvero, carrello, texture, peso. Vale per tutti quelli che
## arriveranno: nessun elenco scritto a mano.

const CARTELLA: String = "res://mezzi/aerei/"
const TETTO_GIOCATORE: int = 60000
const TETTO_ALTRI: int = 40000
const TETTO_LONTANO: int = 3000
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
			verifica(absf(_estremo(v, "Elica*", 2, -1.0) - float(s.grezza["scatola"][0][2])) < 0.05, "%s: la scatola non comincia dalla punta dell'elica" % id)
			verifica(absf(_estremo(v, "Corpo", 1, -1.0) - float(s.grezza["scatola"][0][1])) < 0.05, "%s: la scatola non poggia sulla pancia" % id)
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
		for nome: String in ["Alettone_sx", "Alettone_dx", "Equilibratore", "Timone", "Flap_sx", "Flap_dx", "Elica"]:
			verifica(prima.has(nome), "%s: manca la parte «%s»" % [id, nome])
			if prima.has(nome):
				verifica(not prima[nome].basis.is_equal_approx(dopo[nome].basis), "%s: «%s» non si muove" % [id, nome])
				verifica(prima[nome].origin.is_equal_approx(dopo[nome].origin), "%s: «%s» si stacca dalla cerniera" % [id, nome])
		# tirando su: bordo d'uscita dell'equilibratore in alto. A destra: alettone destro su, sinistro giù. Flap giù
		if prima.size() > 6:
			verifica(_sale(prima, dopo, "Equilibratore") > 0.05, "%s: l'equilibratore va dalla parte sbagliata" % id)
			verifica(_sale(prima, dopo, "Alettone_dx") > 0.05, "%s: l'alettone destro va dalla parte sbagliata" % id)
			verifica(_sale(prima, dopo, "Alettone_sx") < -0.05, "%s: l'alettone sinistro va dalla parte sbagliata" % id)
			verifica(_sale(prima, dopo, "Flap_dx") < -0.2 and _sale(prima, dopo, "Flap_sx") < -0.2, "%s: i flap non scendono" % id)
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
		verifica(su > pancia - 0.05, "%s: col carrello su qualcosa sporge sotto la pancia (%.2f contro %.2f)" % [id, su, pancia])
		(v.mezzo as Aereo).comandi.carrello = true
		for i: int in 240:
			v.disegna(1.0, 1.0 / 30.0)
		var giu: float = _piu_basso(v, gambe)
		verifica(giu < pancia - 0.3, "%s: col carrello giù le ruote non superano la pancia" % id)
		nota("%s: pancia a %.2f m, ruote a %.2f m" % [id, pancia, giu])
		v.queue_free()


func prova_texture_secondo_il_dispositivo() -> void:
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
			verifica(m.visibility_range_end > 0.0, "%s: %s non sparisce mai da lontano" % [id, m.name])
			if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				ombre.append(String(m.name))
		verifica(fino_a <= 150.0, "%s: sul telefono il modello vicino si vede fino a %d m, il tetto è 150" % [id, fino_a])
		uguale(ombre, ["Corpo"] as Array[String], "%s: sul telefono fa ombra solo il corpo" % id)
		v.free()
	var nave: SchedaMezzo = SchedaMezzo.di(&"yorktown", &"nave")
	verifica(Vestito.stacco_di(nave, load("res://profili/mobile.tres") as ProfiloGrafico) > 3.0 * nave.misure.z, "una portaerei resta quella vera finché è grande sullo schermo")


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
		for i: int in 8:
			e = maxf(e, (t * m.get_aabb().get_endpoint(i))[asse] * verso)
	return e * verso


func _triangoli(n: Node) -> int:
	var t: int = 0
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (m as MeshInstance3D).mesh
		for s: int in mesh.get_surface_count():
			t += (mesh as ArrayMesh).surface_get_array_index_len(s) / 3
	return t
