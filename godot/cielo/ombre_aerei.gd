class_name OmbreAerei
extends MultiMeshInstance3D
## Le ombre degli aerei dove il sole non fa ombre (il browser, vedi Cielo.sole_con_ombre): dicono quanto manca all'acqua, alla
## pista o al ponte. Un cartoncino piatto per ognuno degli aerei bassi più vicini, tutti in un solo ordine di disegno.
## La sagoma è la foto dall'alto del modello (cuoci/ombre_aerei.gd); il cartoncino sta dove il raggio del sole che passa per
## l'aereo tocca mare, terra o ponte, con gli assi dell'aereo proiettati lungo il sole sul piano di lì.

const MASSIMO: int = 8                  ## come OMBRE nello shader
const PONTI_MAX: int = 8
const SAGOME: String = "res://cielo/dati/ombre_aerei.webp"
const SCHEDA: String = "res://cielo/dati/ombre_aerei.json"
## sopra la superficie (m): piena fino a, sparita da
const QUOTA_PIENA: float = 150.0
const QUOTA_ZERO: float = 250.0
## dalla camera (m)
const DISTANZA_PIENA: float = 1800.0
const DISTANZA_ZERO: float = 2500.0
## gradi di sole sopra l'orizzonte: a zero sotto, piena sopra
const SOLE_ZERO: float = 8.0
const SOLE_PIENO: float = 14.0
## quanto scurisce al massimo, sullo schermo: l'acqua rimanda soprattutto il cielo e l'ombra ci si vede meno
const SCURA_SOLIDO: float = 0.56
const SCURA_MARE: float = 0.44
const LUNA: float = 0.3                 ## di notte, rispetto al giorno
## il sole è largo mezzo grado: la penombra cresce di quasi 1 m ogni 100 m di raggio (qui il raggio dello sfumo, la metà)
const PENOMBRA: float = 0.0047
const BORDO: float = 0.06               ## m: un bordo mai del tutto netto
## lo sfumo più largo, in parti del riquadro: oltre il vuoto lasciato attorno alla sagoma (0,14) si mescolerebbe con le vicine
const MARGINE_SFUMO: float = 0.1
const PASSI: int = 10                   ## al massimo, per cercare dove il raggio tocca il terreno
const PASSO_M: float = 12.0             ## un passo ogni tanti metri di spostamento in pianta: col sole alto ne bastano pochi
const PARTI: int = 16                   ## numeri per istanza nel buffer: 12 di posa, 4 di dati

## quota del suolo in coordinate vere, come Isole.quota; senza isole è tutto mare
var quota_suolo: Callable
## m dalla camera entro cui terra e ponti hanno già l'ombra vera del sole (Ultra): lì il cartoncino non si mette
var vere_fino: float = 0.0

var _scena: ScenaVolo
var _aerei: Dictionary = {}                                  ## modello -> [riquadro, lato in m, centro del riquadro nel modello]
var _buffer := PackedFloat32Array()
var _taglio := PackedVector4Array()
var _quante: int = 0
var _sul_ponte: bool = false
var _scelti: Array[VistaAereo] = []                          ## i più vicini di questo fotogramma, dal più vicino
var _lontani := PackedFloat32Array()                         ## e quanto distano (al quadrato)
var _partita: Partita
var _strisce: Dictionary[Nave, Striscia] = {}                ## le misure dei ponti, prese una volta per nave
var _ponti_posa: Array[Transform3D] = []                     ## le portaerei di questo fotogramma, come sono disegnate
var _ponti: Array[Striscia] = []
var _n_ponti: int = 0
# dove tocca il raggio dell'ultimo aereo guardato
var _tocca := Vector3.ZERO
var _normale := Vector3.UP
var _ponte: int = -1


## un ponte di volo visto dalla nave: x a dritta, z verso poppa
class Striscia:
	var quota: float
	var prua: float
	var poppa: float
	var mezze := PackedVector2Array()      ## (z, mezza larghezza) da prua a poppa

	## quella del modello che si vede (scheda.json, «ponte»): è lì che l'ombra deve cadere. Senza, quella della
	## simulazione (Ponte), che per le portaerei giapponesi sta a una quota diversa da quella disegnata
	static func di(n: Nave, v: VistaMezzo) -> Striscia:
		var s := Striscia.new()
		var p: Dictionary = v.scheda.grezza.get("ponte", {}) if v.scheda != null else {}
		if p.is_empty():
			var sim: Ponte = Ponte.di_nave(n)
			s.quota = sim.quota
			s.prua = sim.prua
			s.poppa = sim.poppa
			s.mezze = PackedVector2Array([Vector2(sim.prua, sim.mezza), Vector2(sim.poppa, sim.mezza)])
			return s
		s.quota = p["quota"]
		s.prua = p["prua_z"]
		s.poppa = p["poppa_z"]
		var tabella: Array = p["mezza_larghezza"]         # in scheda va da poppa a prua
		for i: int in range(tabella.size() - 1, -1, -1):
			s.mezze.append(Vector2(tabella[i][0], tabella[i][1]))
		return s

	func mezza(z: float) -> float:
		var i: int = 1
		while i < mezze.size() - 1 and mezze[i].x < z:
			i += 1
		var a: Vector2 = mezze[i - 1]
		var b: Vector2 = mezze[i]
		return lerpf(a.y, b.y, clampf((z - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))

	func sopra(x: float, z: float) -> bool:
		return z >= prua and z <= poppa and absf(x) <= mezza(z)


func _init() -> void:
	name = "OmbreAerei"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# le istanze si muovono: un riquadro largo quanto il teatro, così non le scarta mai nessuno
	custom_aabb = AABB(Vector3(-1.0e5, -1.0e3, -1.0e5), Vector3(2.0e5, 1.0e4, 2.0e5))
	var scheda: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCHEDA))
	var aerei: Dictionary = scheda["aerei"]
	for tipo: String in aerei:
		var a: Dictionary = aerei[tipo]
		var c: Array = a["centro"]
		_aerei[StringName(tipo)] = [float(a["cella"]), float(a["lato"]), Vector3(c[0], c[1], c[2])]
	var carta := PlaneMesh.new()          # due triangoli, sul piano x z: l'alto della foto è il muso (-z)
	carta.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = load("res://cielo/ombre_aerei.gdshader")
	m.set_shader_parameter(&"sagome", load(SAGOME))
	m.set_shader_parameter(&"riquadri", Vector2(float(scheda["colonne"]), float(scheda["righe"])))
	m.set_shader_parameter(&"punti", float(scheda["punti"]))
	m.render_priority = -10               # prima di fumi e spruzzi, che non si devono scurire
	carta.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = carta
	multimesh.instance_count = MASSIMO
	multimesh.visible_instance_count = 0
	visible = false
	_buffer.resize(MASSIMO * PARTI)
	_taglio.resize(MASSIMO * 2)
	_scelti.resize(MASSIMO)
	_lontani.resize(MASSIMO)
	_ponti_posa.resize(PONTI_MAX)
	_ponti.resize(PONTI_MAX)


func imposta_scena(s: ScenaVolo) -> void:
	_scena = s


## una volta per fotogramma, dopo le viste e la camera
func fotogramma(camera: Camera3D) -> void:
	if _scena == null or camera == null:
		return
	# le isole si montano dopo il cielo: si cercano qui, la prima volta che ci sono
	if not quota_suolo.is_valid() and _scena.pezzi.has(&"isole"):
		quota_suolo = Callable(_scena.pezzi[&"isole"], &"quota")
	aggiorna(_scena.viste, Sessione.partita, Mondo.in_simulazione(camera.global_position))


## quanto sole (o luna) c'è per fare un'ombra, 0..1: poco quando è basso, di notte e col coperto
static func forza_luce() -> float:
	var buio: float = Mondo.buio()
	var alto: float = Cielo.sole_vero().y
	var giorno: float = (1.0 - smoothstep(0.0, 0.45, buio)) * smoothstep(sin(deg_to_rad(SOLE_ZERO)), sin(deg_to_rad(SOLE_PIENO)), alto)
	var notte: float = LUNA * smoothstep(0.55, 1.0, buio)          # come la luce in Cielo.aggiorna: in mezzo si spegne
	var livello: float = clampf(Mondo.livello_qui(), 0.0, 3.0)
	var i: int = mini(2, int(livello))
	var passa: float = lerpf(Cielo.PASSA[i], Cielo.PASSA[i + 1], livello - i)
	return (giorno + notte) * sqrt(passa) * (1.0 - 0.5 * smoothstep(0.45, 0.9, Mondo.copertura_qui()))


## `occhio` e le posizioni delle viste sono in coordinate vere
func aggiorna(viste: Dictionary[int, VistaMezzo], p: Partita, occhio: Vector3) -> void:
	_quante = 0
	_sul_ponte = false
	var luce: float = forza_luce()
	if p != _partita:
		_partita = p
		_strisce.clear()
	if p != null and luce > 0.01:
		_raccogli_ponti(viste, p)
		var verso: Vector3 = Mondo.direzione_sole()
		var quanti: int = _scegli(viste, occhio)
		for i: int in quanti:
			_posa(_scelti[i], verso, occhio, luce)
			_scelti[i] = null
	multimesh.visible_instance_count = _quante
	visible = _quante > 0
	if _quante > 0:
		multimesh.buffer = _buffer
		if _sul_ponte:
			(multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"ponti", _taglio)


## quante ombre si disegnano adesso
func quante() -> int:
	return _quante


## la posa del cartoncino `i` in coordinate di scena (per le prove: il buffer è quello che va alla scheda grafica)
func posa_di(i: int) -> Transform3D:
	var o: int = i * PARTI
	var b := _buffer
	return Transform3D(Basis(Vector3(b[o], b[o + 4], b[o + 8]), Vector3(b[o + 1], b[o + 5], b[o + 9]), Vector3(b[o + 2], b[o + 6], b[o + 10])),
			Vector3(b[o + 3], b[o + 7], b[o + 11]))


## (riquadro, quanto è scura, sfumatura, m sopra la superficie) del cartoncino `i`
func dati_di(i: int) -> Vector4:
	var o: int = i * PARTI + 12
	return Vector4(_buffer[o], _buffer[o + 1], _buffer[o + 2], _buffer[o + 3])


## i più vicini alla camera fra quelli interi e non troppo alti; rende quanti
func _scegli(viste: Dictionary[int, VistaMezzo], occhio: Vector3) -> int:
	var n: int = 0
	for id: int in viste:
		var v := viste[id] as VistaAereo
		# la sagoma è quella del modello che si vede: un tipo senza il suo usa quello di un altro («ripiego_modelli»)
		if v == null or v.scheda == null or not _aerei.has(v.scheda.id):
			continue
		var danni := (v.mezzo as Aereo).danni as Danni
		if danni != null and not danni.presente():          # esploso o schiantato: restano solo i rottami
			continue
		var dove: Vector3 = v.position
		# la camera sta sopra o sotto di poco: la distanza in pianta basta a scartare
		var d: float = (dove.x - occhio.x) * (dove.x - occhio.x) + (dove.z - occhio.z) * (dove.z - occhio.z)
		if d >= DISTANZA_ZERO * DISTANZA_ZERO or (n == MASSIMO and d >= _lontani[n - 1]):
			continue
		if dove.y - _suolo(dove.x, dove.z) > 2.0 * QUOTA_ZERO:
			continue
		var i: int = mini(n, MASSIMO - 1)
		while i > 0 and _lontani[i - 1] > d:
			_lontani[i] = _lontani[i - 1]
			_scelti[i] = _scelti[i - 1]
			i -= 1
		_lontani[i] = d
		_scelti[i] = v
		n = mini(n + 1, MASSIMO)
	return n


## la superficie sotto (x, z): il terreno o il mare a quota 0
func _suolo(x: float, z: float) -> float:
	return maxf(quota_suolo.call(x, z), 0.0) if quota_suolo.is_valid() else 0.0


func _raccogli_ponti(viste: Dictionary[int, VistaMezzo], p: Partita) -> void:
	_n_ponti = 0
	for n: Nave in p.navi:
		if n.classe != &"portaerei" or _n_ponti == PONTI_MAX:
			continue
		var v: VistaMezzo = viste.get(n.id)
		if v == null:
			continue
		if not _strisce.has(n):
			_strisce[n] = Striscia.di(n, v)
		_ponti_posa[_n_ponti] = v.transform
		_ponti[_n_ponti] = _strisce[n]
		_n_ponti += 1


## cerca dove il raggio che parte da `da` e va via dal sole tocca la superficie: scrive _tocca, _normale, _ponte e rende
## quanti metri di raggio ci sono
func _raggio(da: Vector3, verso: Vector3) -> float:
	# terra e mare: si scende a passi fino a finire sotto la superficie, poi si stringe
	var fondo: float = maxf(da.y / verso.y, 0.0)          # qui il raggio è al livello del mare
	var t: float = fondo
	if quota_suolo.is_valid():
		var prima: float = 0.0
		var sotto_prima: float = da.y - _suolo(da.x, da.z)
		t = 0.0
		if sotto_prima > 0.0:
			t = fondo
			var passi: int = clampi(ceili(fondo * Vector2(verso.x, verso.z).length() / PASSO_M), 1, PASSI)
			for k: int in range(1, passi + 1):
				var qui: float = fondo * k / passi
				var alto: float = da.y - verso.y * qui - _suolo(da.x - verso.x * qui, da.z - verso.z * qui)
				if alto <= 0.0:
					# falsa posizione: sul terreno quasi piano due giri bastano
					var poi: float = qui
					for j: int in 4:
						t = prima + (poi - prima) * sotto_prima / maxf(sotto_prima - alto, 1.0e-6)
						var q: float = da.y - verso.y * t - _suolo(da.x - verso.x * t, da.z - verso.z * t)
						if q > 0.0:
							prima = t
							sotto_prima = q
						else:
							poi = t
							alto = q
					break
				prima = qui
				sotto_prima = alto
	_tocca = da - verso * t
	_tocca.y = _suolo(_tocca.x, _tocca.z)
	_normale = Vector3.UP
	if _tocca.y > 0.05:
		const E: float = 4.0
		_normale = Vector3(_suolo(_tocca.x - E, _tocca.z) - _suolo(_tocca.x + E, _tocca.z), 2.0 * E,
				_suolo(_tocca.x, _tocca.z - E) - _suolo(_tocca.x, _tocca.z + E)).normalized()
	_ponte = -1
	# se il raggio passa per la pianta di un ponte prima di arrivare giù, vince il ponte
	for i: int in _n_ponti:
		var nave: Transform3D = _ponti_posa[i]
		var o: Vector3 = (da - nave.origin) * nave.basis          # gli assi della nave sono a squadra: la trasposta li inverte
		var d: Vector3 = -verso * nave.basis
		if d.y > -0.01:
			continue
		var fino: float = (_ponti[i].quota - o.y) / d.y
		if fino < -3.0 / verso.y or fino > t + 1.0:          # chi ci sta sopra con le ruote ha il centro poco sopra il piano
			continue
		var tocca: Vector3 = o + d * fino
		if not _ponti[i].sopra(tocca.x, tocca.z):
			continue
		t = maxf(fino, 0.0)
		_tocca = nave * Vector3(tocca.x, _ponti[i].quota, tocca.z)
		_normale = nave.basis.y
		_ponte = i
	return t


func _posa(v: VistaAereo, verso: Vector3, occhio: Vector3, luce: float) -> void:
	var sagoma: Array = _aerei[v.scheda.id]
	var lato: float = sagoma[1]
	var assi: Basis = v.basis
	var centro: Vector3 = v.position + assi * (sagoma[2] as Vector3)
	if verso.y < 0.05:
		return
	var t: float = _raggio(centro, verso)
	var giu: float = maxf(centro.y - _tocca.y, 0.0)
	var contro: float = _normale.dot(verso)          # un pendio voltato dall'altra parte è già in ombra
	var forza: float = luce * (1.0 - smoothstep(QUOTA_PIENA, QUOTA_ZERO, giu)) * smoothstep(0.08, 0.25, contro) \
			* (1.0 - smoothstep(DISTANZA_PIENA, DISTANZA_ZERO, _tocca.distance_to(occhio))) \
			* (SCURA_SOLIDO if _ponte >= 0 or _tocca.y > 0.05 else SCURA_MARE) * lerpf(1.0, 0.7, clampf(giu / QUOTA_ZERO, 0.0, 1.0))
	if forza < 0.01 or ((_ponte >= 0 or _tocca.y > 0.05) and _tocca.distance_to(occhio) < vere_fino):
		return
	# gli assi dell'aereo schiacciati sul piano lungo il sole: un'ala inclinata accorcia la sagoma, il sole basso la allunga
	var destra: Vector3 = assi.x * lato
	var dietro: Vector3 = assi.z * lato
	destra -= verso * (_normale.dot(destra) / contro)
	dietro -= verso * (_normale.dot(dietro) / contro)
	var dove: Vector3 = centro - verso * (_normale.dot(centro - _tocca) / contro)
	var sfumo: float = minf(t * PENOMBRA + BORDO, lato * MARGINE_SFUMO) / lato
	# quanto passare sopra: sul mare le creste, sul terreno le gobbe della maglia; mai fino a coprire l'aereo stesso
	var alza: float = 0.12
	if _ponte < 0:
		alza = 0.8 if _tocca.y > 0.05 else lerpf(0.6, 2.2, Mondo.tempesta())
		alza = clampf(giu * 0.45, 0.12, alza)
	var scena: Vector3 = dove - Mondo.origine
	var o: int = _quante * PARTI
	_buffer[o] = destra.x
	_buffer[o + 1] = _normale.x
	_buffer[o + 2] = dietro.x
	_buffer[o + 3] = scena.x
	_buffer[o + 4] = destra.y
	_buffer[o + 5] = _normale.y
	_buffer[o + 6] = dietro.y
	_buffer[o + 7] = scena.y
	_buffer[o + 8] = destra.z
	_buffer[o + 9] = _normale.z
	_buffer[o + 10] = dietro.z
	_buffer[o + 11] = scena.z
	_buffer[o + 12] = sagoma[0]
	_buffer[o + 13] = forza
	_buffer[o + 14] = sfumo
	_buffer[o + 15] = alza
	if _ponte < 0:
		_taglio[_quante * 2] = Vector4.ZERO
	else:
		# il ponte visto dal riquadro: ciò che sporge oltre il bordo non resta appeso in aria
		_sul_ponte = true
		var nave: Transform3D = _ponti_posa[_ponte]
		var striscia: Striscia = _ponti[_ponte]
		var c: Vector3 = (dove - nave.origin) * nave.basis
		var u: Vector3 = destra * nave.basis
		var w: Vector3 = dietro * nave.basis
		var mezzo: float = (striscia.poppa + striscia.prua) * 0.5
		var lungo: float = (striscia.poppa - striscia.prua) * 0.5
		var largo: float = striscia.mezza(c.z)
		_taglio[_quante * 2] = Vector4(c.x / largo, u.x / largo, w.x / largo, 1.0)
		_taglio[_quante * 2 + 1] = Vector4((c.z - mezzo) / lungo, u.z / lungo, w.z / lungo, 0.0)
	_quante += 1
