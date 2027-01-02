class_name AereoHangar
extends Node3D
## Un aereo parcheggiato: la scena del modello messa nell'assetto di terra (ruote sul pavimento, carrello giù, eliche ferme),
## la vernice scelta, i punti estremi per inquadrarlo e l'ombra di contatto. Il nodo si sposta di lato quando si cambia aereo;
## la posa sta nel figlio «Posa».

const OMBRA_PX: int = 96

var id: StringName
var scheda: SchedaMezzo
var punti: PackedVector3Array = PackedVector3Array()   ## vertici estremi, con l'aereo al suo posto
var pale: PackedVector3Array = PackedVector3Array()    ## le punte delle eliche ferme, nello stesso posto: la prima schermata non le taglia
var ingombro: AABB
var assetto: float = 0.0                               ## muso su quando poggia a terra, radianti
var livree: Array[Dictionary] = []                     ## solo quelle che la scheda dichiara
var triangoli: int = 0
var superfici: int = 0
var ombra: ImageTexture
var ombra_rett: Vector4                                ## centro x, z e mezzo lato x, z

var _modello: Node3D
var _eliche: Array[Node3D] = []
var _dischi: Array[MeshInstance3D] = []
var _a_terra: float = 0.0                              # quota della posa, per il tremolio del motore
var _posa: Node3D = Node3D.new()
var _dipinte: Array[Dictionary] = []                   # {mesh, superficie, originale, copie}
var _faccette: PackedVector3Array = PackedVector3Array()
var _guscio: PackedVector3Array = PackedVector3Array()   # i soli vertici esterni: quelli che possono essere estremi
var _guscio_pale: PackedVector3Array = PackedVector3Array()   # e quelli delle eliche, che non contano per l'appoggio

## La posa (assetto, ingombro, punti, ombra) di un modello si calcola una volta sola.
static var _pose: Dictionary[String, Posa] = {}
static var _lavori: Dictionary[String, int] = {}       # chiave -> lavoro in un altro filo
static var _in_arrivo: Dictionary[String, Posa] = {}   # la posa che quel lavoro sta riempiendo


class Posa:
	var assetto: float = 0.0
	var trasformata: Transform3D
	var ingombro: AABB
	var punti: PackedVector3Array
	var pale: PackedVector3Array
	var ombra_img: Image
	var ombra: ImageTexture
	var ombra_rett: Vector4


var _pilota: PilotaInCabina


func prepara(s: SchedaMezzo, scena: PackedScene, imbardata: float) -> void:
	scheda = s
	id = s.id
	name = "Aereo_" + id
	add_to_group(&"aereo_hangar")
	_posa.name = "Posa"
	add_child(_posa)
	var modello: Node3D = scena.instantiate() as Node3D
	_modello = modello
	_veste("")
	_posa.add_child(modello)
	_carrello_giu(modello)
	var chiave: String = _chiave(s, imbardata)
	_aspetta_lavoro(chiave)
	_leggi_maglie(modello, not _pose.has(chiave))
	if not _pose.has(chiave):
		_pose[chiave] = Posa.new()
		_appoggia(_faccette, _guscio, _guscio_pale, imbardata, _pose[chiave])
	_faccette = PackedVector3Array()
	_guscio = PackedVector3Array()
	_guscio_pale = PackedVector3Array()
	_metti_in_posa(_pose[chiave])
	for v: Variant in s.grezza.get("livree", []):
		if v is Dictionary and (v as Dictionary).has("id"):
			livree.append(v as Dictionary)
		elif v is String:
			livree.append({"id": v, "nome": str(v).to_upper()})


## le scritte di chi gioca sull'aereo in mostra (officina) e, se i piloti sono già arrivati, lui in cabina col suo casco
func personalizza(scritte: Dictionary, pilota_in_cabina: bool) -> void:
	if not _modello.has_node("Vicino"):
		return
	var squadra: int = Mezzo.GIAPPONE if ScritturaModi.parte_di(id) == "giappone" else Mezzo.USA
	ScritteAereo.metti(_modello, scheda, scritte, squadra, true)
	if _pilota == null and pilota_in_cabina and scheda.punti.has(&"occhi") and ResourceLoader.exists(PilotaInCabina.MODELLI[squadra]) and not Pacchetti.deve_arrivare(PilotaInCabina.MODELLI[squadra]):
		_pilota = PilotaInCabina.per_squadra(squadra, scheda.grezza.has("interni"))
		_modello.add_child(_pilota)
		_pilota.siedi(scheda.punti[&"occhi"][0], 1000.0)
		_pilota.mani_ferme = true
	if _pilota != null:
		_pilota.visible = pilota_in_cabina
		_pilota.casco(StringName(scritte.get("casco", "")))


## i modelli della catena (Vicino e Lontano, texture fuori dal .glb) si vestono come in volo; gli altri tengono i loro materiali
func _veste(livrea: String) -> void:
	if _modello.has_node("Vicino"):
		Vestito.metti(_modello, scheda, Impostazioni.profilo_grafico(), livrea, true)
		if not _modello.has_node(^"Interni"):
			var interni: InterniAereo = InterniAereo.di(scheda, Impostazioni.profilo_grafico(), true)
			if interni != null:
				_modello.add_child(interni)


func _carrello_giu(modello: Node) -> void:
	for n: Node in modello.find_children("*", "AnimationPlayer", true, false):
		var a: AnimationPlayer = n as AnimationPlayer
		a.stop()   # niente eliche che girano da sole
		if a.has_animation(&"carrello"):
			a.play(&"carrello")
			a.seek(a.current_animation_length, true)
			a.pause()


## dove sta un particolare, con l'aereo parcheggiato: &"elica" (il mozzo; di un bimotore quello a destra) o un punto della scheda
func posto(quale: StringName) -> Vector3:
	if quale == &"elica":
		for n: Node in _modello.find_children("Elica*", "Node3D", true, false):
			return _posa.transform * _rispetto_a(n as Node3D, _posa).origin
	elif scheda.punti.has(quale):
		return _posa.transform * (scheda.punti[quale][0] as Vector3)
	return ingombro.get_center()


func prepara_elica() -> void:
	if not _eliche.is_empty() or _modello == null:
		return
	for n: Node in _modello.find_children("Elica*", "Node3D", true, false):
		var e: Node3D = n as Node3D
		_eliche.append(e)
		var d: MeshInstance3D = Vestito.disco(scheda)
		if d != null:
			e.get_parent().add_child(d)
			d.position = e.position
			var m: ShaderMaterial = ShaderMaterial.new()
			m.shader = load("res://interfaccia/hangar/sala/disco.gdshader") as Shader
			for quale: String in ["raggio", "mozzo", "pale"]:
				m.set_shader_parameter(quale, ((d.mesh as QuadMesh).material as ShaderMaterial).get_shader_parameter(quale))
			d.material_override = m
			_dischi.append(d)


## il motore si avvia: tre strappi del motorino, poi prende e le pale lasciano il posto al disco (stessi regimi di VistaAereo, che qui
## non si nomina: porterebbe nel menu i file del volo)
func gira_elica(da: float, dt: float) -> void:
	var strappi: float = 7.0 * absf(sin(minf(da, 0.35) * 18.0))
	var giri: float = lerpf(strappi, 92.0, smoothstep(0.28, 1.15, da))
	var mosso: float = smoothstep(22.0, 55.0, giri)
	for e: Node3D in _eliche:
		e.rotate_object_local(Vector3.BACK, -giri * dt * scheda.elica_verso)
		if e is GeometryInstance3D and not _dischi.is_empty():
			(e as GeometryInstance3D).set_instance_shader_parameter(&"sparita", mosso)
	for d: MeshInstance3D in _dischi:
		d.visible = mosso > 0.0
		d.set_instance_shader_parameter(&"forza", mosso)
		d.set_instance_shader_parameter(&"fase", -5.0 * da * scheda.elica_verso)
	_posa.position.y = _a_terra + sin(da * 71.0) * 0.006 * smoothstep(0.2, 0.8, da)


## si spegne: le pale rallentano e tornano a vedersi (k da 1, acceso, a 0, fermo)
func rallenta_elica(k: float, dt: float) -> void:
	var giri: float = 92.0 * k * k
	var mosso: float = smoothstep(22.0, 55.0, giri)
	for e: Node3D in _eliche:
		e.rotate_object_local(Vector3.BACK, -giri * dt * scheda.elica_verso)
		if e is GeometryInstance3D and not _dischi.is_empty():
			(e as GeometryInstance3D).set_instance_shader_parameter(&"sparita", mosso)
	for d: MeshInstance3D in _dischi:
		d.visible = mosso > 0.0
		d.set_instance_shader_parameter(&"forza", mosso)
	_posa.position.y = _a_terra


func ferma_elica() -> void:
	for e: Node3D in _eliche:
		if e is GeometryInstance3D:
			(e as GeometryInstance3D).set_instance_shader_parameter(&"sparita", 0.0)
	for d: MeshInstance3D in _dischi:
		d.visible = false
	_posa.position.y = _a_terra


static func _rispetto_a(n: Node3D, antenato: Node) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var x: Node = n
	while x != antenato and x is Node3D:
		t = (x as Node3D).transform * t
		x = x.get_parent()
	return t


## le superfici dipinte e, se serve la posa, i vertici di ogni maglia vicina (non quelle da lontano) nelle coordinate del modello
func _leggi_maglie(modello: Node3D, vertici_servono: bool) -> void:
	for n: Node in modello.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		if m.mesh == null or m.visibility_range_begin > 0.0:
			m.visible = m.mesh != null and m.visibility_range_begin <= 0.0
			continue
		var elica: bool = false
		var dentro: bool = false      # sedile e comandi stanno chiusi nella fusoliera: né bordi né ombra, solo tempo in più
		var su: Node = m
		while su != modello:
			elica = elica or String(su.name).begins_with("Elica")
			dentro = dentro or su is InterniAereo
			su = su.get_parent()
		var t: Transform3D = _rispetto_a(m, _posa)
		if vertici_servono and not dentro:   # l'involucro lo calcola il motore: provare ogni vertice qui fermava il gioco 0,7 secondi
			var esterni: PackedVector3Array = t * m.mesh.create_convex_shape(true, false).points
			if elica:
				_guscio_pale.append_array(esterni)
			else:
				_guscio.append_array(esterni)
		for i: int in m.mesh.get_surface_count():
			superfici += 1
			# quanti indici, senza leggere i vertici (lo sanno le maglie importate; per le altre si leggono)
			var indici_n: int = m.mesh.call(&"surface_get_array_index_len", i) if m.mesh.has_method(&"surface_get_array_index_len") else 0
			if indici_n == 0 or (vertici_servono and not elica and not dentro):
				var arrays: Array = m.mesh.surface_get_arrays(i)
				var vertici: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var indici: Variant = arrays[Mesh.ARRAY_INDEX]
				var lista: PackedInt32Array = indici if indici != null else PackedInt32Array()
				vertici = t * vertici
				var quanti: int = lista.size() if not lista.is_empty() else vertici.size()
				indici_n = quanti
				if vertici_servono and not elica and not dentro:   # l'elica in moto non tocca terra: non conta per l'appoggio
					for k: int in quanti:
						_faccette.append(vertici[lista[k]] if not lista.is_empty() else vertici[k])
			triangoli += indici_n / 3
			var mat: BaseMaterial3D = m.get_active_material(i) as BaseMaterial3D
			if mat != null and mat.albedo_texture != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				_dipinte.append({"mesh": m, "superficie": i, "originale": mat, "copie": {}})


## La linea di terra è il tratto del profilo inferiore (visto di lato) che passa sotto il baricentro: le ruote principali
## davanti (il muso guarda −z, CONTRATTI.md §7) e il ruotino (o la ruota anteriore) dall'altra parte. L'aereo si inclina finché quel tratto è orizzontale.
static func assetto_di_terra(vertici: PackedVector3Array) -> float:
	if vertici.is_empty():
		return 0.0
	var zmin: float = INF
	var zmax: float = -INF
	for v: Vector3 in vertici:
		zmin = minf(zmin, v.z)
		zmax = maxf(zmax, v.z)
	var fette: int = 96
	var basso: PackedFloat32Array = PackedFloat32Array()
	basso.resize(fette)
	basso.fill(INF)
	var passo: float = maxf(1e-4, (zmax - zmin) / fette)
	for v: Vector3 in vertici:
		var i: int = clampi(int((v.z - zmin) / passo), 0, fette - 1)
		basso[i] = minf(basso[i], v.y)
	var scafo: Array[Vector2] = []
	for i: int in fette:
		if basso[i] == INF:
			continue
		var p: Vector2 = Vector2(zmin + (i + 0.5) * passo, basso[i])
		while scafo.size() > 1 and (scafo[-1] - scafo[-2]).cross(p - scafo[-2]) <= 0.0:
			scafo.pop_back()
		scafo.append(p)
	var centro: float = 0.0 if zmin < 0.0 and zmax > 0.0 else (zmin + zmax) * 0.5
	for i: int in scafo.size() - 1:
		if scafo[i].x <= centro and scafo[i + 1].x >= centro:
			var d: Vector2 = scafo[i + 1] - scafo[i]
			return clampf(atan2(d.y, d.x), -0.06, 0.32)
	return 0.0


# ---------------------------------------------------------------- posa

static func _chiave(s: SchedaMezzo, imbardata: float) -> String:
	return "%s|%.3f" % [s.scena, imbardata]


static func posa_pronta(s: SchedaMezzo, imbardata: float) -> bool:
	var chiave: String = _chiave(s, imbardata)
	if _lavori.has(chiave) and WorkerThreadPool.is_task_completed(_lavori[chiave]):
		_aspetta_lavoro(chiave)
	return not _lavori.has(chiave)


static func _aspetta_lavoro(chiave: String) -> void:
	if _lavori.has(chiave):
		WorkerThreadPool.wait_for_task_completion(_lavori[chiave])
		_lavori.erase(chiave)
		_pose[chiave] = _in_arrivo[chiave]
		_in_arrivo.erase(chiave)


## calcola la posa in un altro filo, così l'attesa intanto si muove. `dove` ospita per un attimo il modello da leggere
static func prepara_posa(dove: Node, s: SchedaMezzo, scena: PackedScene, imbardata: float) -> void:
	var chiave: String = _chiave(s, imbardata)
	if _pose.has(chiave) or _lavori.has(chiave):
		return
	var a: AereoHangar = AereoHangar.new()
	a.scheda = s
	a.visible = false
	a.add_child(a._posa)
	dove.add_child(a)
	var modello: Node3D = scena.instantiate() as Node3D
	a._modello = modello
	a._veste("")   # come in `prepara`: vestito decide quali maglie sono quelle vicine
	a._posa.add_child(modello)
	a._carrello_giu(modello)
	a._leggi_maglie(modello, true)
	var faccette: PackedVector3Array = a._faccette
	var guscio: PackedVector3Array = a._guscio
	var pale_sue: PackedVector3Array = a._guscio_pale
	a.free()
	var p: Posa = Posa.new()
	_in_arrivo[chiave] = p
	_lavori[chiave] = WorkerThreadPool.add_task(func() -> void: _appoggia(faccette, guscio, pale_sue, imbardata, p))


static func _appoggia(faccette: PackedVector3Array, guscio: PackedVector3Array, eliche: PackedVector3Array, imbardata: float, posa: Posa) -> void:
	# assetto, ingombro ed estremi stanno tutti sull'involucro: qualche centinaio di punti invece di 150 mila
	posa.assetto = assetto_di_terra(guscio)
	var giro: Basis = Basis(Vector3.UP, imbardata) * Basis(Vector3.RIGHT, posa.assetto)
	var girato: PackedVector3Array = Transform3D(giro, Vector3.ZERO) * guscio
	var scatola: AABB = AABB(girato[0], Vector3.ZERO) if not girato.is_empty() else AABB()
	for v: Vector3 in girato:
		scatola = scatola.expand(v)
	# il centro della sagoma va sul centro della pedana, le ruote sul pavimento
	var sposta: Vector3 = -Vector3(scatola.get_center().x, scatola.position.y, scatola.get_center().z)
	posa.trasformata = Transform3D(giro, sposta)
	posa.ingombro = AABB(scatola.position + sposta, scatola.size)
	posa.punti = _cerca_estremi(posa.trasformata * guscio)
	posa.pale = _cerca_estremi(posa.trasformata * eliche) if not eliche.is_empty() else PackedVector3Array()
	_cuoci_ombra(posa.trasformata * faccette, posa)


func _metti_in_posa(p: Posa) -> void:
	assetto = p.assetto
	_posa.transform = p.trasformata
	_a_terra = _posa.position.y
	ingombro = p.ingombro
	punti = p.punti
	pale = p.pale
	if p.ombra == null:
		p.ombra = ImageTexture.create_from_image(p.ombra_img)
	ombra = p.ombra
	ombra_rett = p.ombra_rett


static func _cerca_estremi(vertici: PackedVector3Array) -> PackedVector3Array:
	var direzioni: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]
	for i: int in 90:   # spirale di Fibonacci: direzioni ben sparse sulla sfera
		var y: float = 1.0 - 2.0 * (float(i) + 0.5) / 90.0
		var r: float = sqrt(1.0 - y * y)
		var a: float = float(i) * 2.399963
		direzioni.append(Vector3(cos(a) * r, y, sin(a) * r))
	var migliori: PackedFloat32Array = PackedFloat32Array()
	migliori.resize(direzioni.size())
	migliori.fill(-INF)
	var estremi: PackedVector3Array = PackedVector3Array()
	estremi.resize(direzioni.size())
	for v: Vector3 in vertici:
		for i: int in direzioni.size():
			var k: float = v.dot(direzioni[i])
			if k > migliori[i]:
				migliori[i] = k
				estremi[i] = v
	return estremi


## L'ombra di contatto: i triangoli schiacciati sul pavimento (più scuri quanto più vicini), poi sfumati.
static func _cuoci_ombra(faccette: PackedVector3Array, posa: Posa) -> void:
	var meta: Vector2 = Vector2(posa.ingombro.size.x, posa.ingombro.size.z) * 0.62
	var centro: Vector2 = Vector2(posa.ingombro.get_center().x, posa.ingombro.get_center().z)
	posa.ombra_rett = Vector4(centro.x, centro.y, meta.x, meta.y)
	var n: int = OMBRA_PX
	var buio: PackedFloat32Array = PackedFloat32Array()
	buio.resize(n * n)
	var scala: Vector2 = Vector2(n, n) / (meta * 2.0)
	var origine: Vector2 = centro - meta
	# tutti i vertici in pixel dell'ombra in un colpo solo (x e z sul foglio, y resta la quota)
	var f: PackedVector3Array = Transform3D(Basis.from_scale(Vector3(scala.x, 1.0, scala.y)), Vector3(-origine.x * scala.x, 0.0, -origine.y * scala.y)) * faccette
	for t: int in range(0, f.size() - 2, 3):
		var a: Vector3 = f[t]
		var b: Vector3 = f[t + 1]
		var c: Vector3 = f[t + 2]
		var x0: int = clampi(int(minf(a.x, minf(b.x, c.x))), 0, n - 1)
		var x1: int = clampi(int(maxf(a.x, maxf(b.x, c.x))), 0, n - 1)
		var y0: int = clampi(int(minf(a.z, minf(b.z, c.z))), 0, n - 1)
		var y1: int = clampi(int(maxf(a.z, maxf(b.z, c.z))), 0, n - 1)
		var forza: float = 1.0 / (1.0 + maxf(0.0, a.y + b.y + c.y) * 0.15)
		if x0 == x1 and y0 == y1:   # quasi tutti i triangoli stanno in un pixel
			if buio[y0 * n + x0] < forza:
				buio[y0 * n + x0] = forza
			continue
		var pa: Vector2 = Vector2(a.x, a.z)
		var ab: Vector2 = Vector2(b.x, b.z) - pa
		var ac: Vector2 = Vector2(c.x, c.z) - pa
		var det: float = ab.cross(ac)
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				if buio[y * n + x] >= forza:
					continue
				if absf(det) > 1.5:
					var q: Vector2 = Vector2(x + 0.5, y + 0.5) - pa
					var u: float = q.cross(ac) / det
					var w: float = ab.cross(q) / det
					if u < -0.05 or w < -0.05 or u + w > 1.05:
						continue
				buio[y * n + x] = forza
	for giro: int in 3:
		buio = _sfuma(_sfuma(buio, n, 1), n, n)
	var byte: PackedByteArray = PackedByteArray()
	byte.resize(n * n)
	for i: int in n * n:
		byte[i] = int(clampf(buio[i], 0.0, 1.0) * 255.0)
	var img: Image = Image.create_from_data(n, n, false, Image.FORMAT_L8, byte)
	img.generate_mipmaps()
	posa.ombra_img = img


## ogni punto diventa la media di cinque lungo la riga (passo 1) o la colonna (passo n); la somma scorre, non si rifà a ogni punto
static func _sfuma(v: PackedFloat32Array, n: int, passo: int) -> PackedFloat32Array:
	var r: PackedFloat32Array = PackedFloat32Array()
	r.resize(v.size())
	for riga: int in n:
		var i: int = riga * (n if passo == 1 else 1)
		var somma: float = v[i] + v[i + passo]
		for k: int in n:
			if k + 2 < n:
				somma += v[i + 2 * passo]
			if k > 2:
				somma -= v[i - 3 * passo]
			r[i] = somma * 0.2
			i += passo
	return r


## La vernice: una tinta (della scheda) moltiplica il colore delle parti dipinte; senza tinta torna quella di fabbrica
func vesti(id_livrea: StringName) -> void:
	_veste(String(id_livrea))
	var tinta: String = ""
	for l: Dictionary in livree:
		if StringName(l["id"]) == id_livrea:
			tinta = str(l.get("tinta", ""))
	for x: Dictionary in _dipinte:
		var mat: BaseMaterial3D = x["originale"]
		if tinta != "":
			var copie: Dictionary = x["copie"]
			if not copie.has(tinta):
				var c: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
				c.albedo_color = mat.albedo_color * Color(tinta)
				copie[tinta] = c
			mat = copie[tinta]
		(x["mesh"] as MeshInstance3D).set_surface_override_material(x["superficie"] as int, mat)
