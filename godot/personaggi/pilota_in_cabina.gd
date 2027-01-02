class_name PilotaInCabina
extends Node3D
## Il pilota seduto al suo posto: mani, testa e busto seguono quello che fa l'aereo e la testa si gira verso il nemico. Da vicino
## 4.200 triangoli con le ossa, da lontano 290 mossi da uno shader; un materiale solo, nessuna animazione registrata. Il volto che
## parla nei briefing è un altro (Personaggio).
##   var p: PilotaInCabina = PilotaInCabina.per_squadra(aereo.squadra)
##   vista.add_child(p); p.siedi(vista.punto(&"occhi"), Vestito.stacco_di(scheda, profilo))
##   p.segui(aereo, delta)                    a ogni fotogramma, dopo la posizione dell'aereo
## Assi dell'aereo: x destra, y alto, -z avanti. Il nodo sta dove sono gli occhi del pilota.

const MODELLI: Dictionary[int, String] = {
	Mezzo.USA: "res://personaggi/pilota-cabina/usa.glb",
	Mezzo.GIAPPONE: "res://personaggi/pilota-cabina/giap.glb",
}
const LONTANI: Dictionary[int, String] = {
	Mezzo.USA: "res://personaggi/pilota-cabina/usa_lontano.glb",
	Mezzo.GIAPPONE: "res://personaggi/pilota-cabina/giap_lontano.glb",
}
## dagli occhi al centro della testa, che è l'origine del modello
const OCCHI_TESTA: Vector3 = Vector3(0.0, -0.01, 0.095)
const SPANNA: float = 0.10                   ## m dalla camera: dalla cabina, più vicino di così del pilota non si disegna niente
## dalla cabina testa, collo e petto si chiudono in fondo alla schiena: davanti agli occhi restano maniche intere, mani e gambe
const VIA_DAGLI_OCCHI: Dictionary[StringName, StringName] = {&"Testa": &"Bacino", &"Collo": &"Bacino", &"Petto": &"Bacino", &"Colonna": &"Bacino", &"SpallaDx": &"BraccioDx", &"SpallaSx": &"BraccioSx"}
## m: oltre non si disegna, se chi lo mette a sedere non dice dove finisce il vetro (il modello lontano dell'aereo è tutto chiuso)
const VISTO_FINO_A: float = 160.0
## m: più in là basta la versione da lontano. Dove gli aerei perdono presto il dettaglio (telefono) la perde prima anche lui
const VICINO_FINO_A: float = 70.0
const PARTE_VICINA: float = 0.3
const TESTA_GIRO: float = deg_to_rad(135.0)
const COLLO_GIRO: float = deg_to_rad(82.0)
const GIRA_IL_BUSTO: float = deg_to_rad(55.0)
const INCLINA: float = 0.1                    ## parte del giro che diventa inclinazione, guardando oltre la spalla
const CLOCHE: Vector2 = Vector2(0.06, 0.05)   ## m di corsa della mano destra: di lato, avanti e indietro
const MANETTA: float = 0.10                   ## m di corsa della mano sinistra
const STACCA: float = 0.5                     ## guardando in alto il busto viene avanti, o la nuca entra nel poggiatesta
## quanto il busto sta in avanti (radianti): a 1 g è un poco staccato dallo schienale, in cabrata la spinta ce lo schiaccia
## contro, quando si spinge la cloche va a tirare le cinghie
const SEDUTO: float = 0.07
const SCHIACCIATO: float = -0.05
const APPESO: float = 0.13
const NEMICO_VISTO: float = 2500.0            ## m: più lontano non lo segue con la testa
const CORTO: String = "Pilota_corto"        ## la maglia ferma alle ginocchia (strumenti/personaggi/ginocchia.py)
const OCCHI_SOLI: String = "_cabina"       ## fine del nome della maglia di sole braccia e gambe, al posto dell'altra dagli occhi
const INGOMBRO: AABB = AABB(Vector3(-0.5, -1.1, -1.0), Vector3(1.0, 1.4, 1.5))
const OCCHIATA: float = 5.2                   ## s fra un'occhiata intorno e l'altra

## le mani restano ferme sui comandi qualunque cosa faccia l'aereo (il trailer di Davide le vuole così)
var mani_ferme: bool = false
## un punto della simulazione da guardare. INF = guarda da solo: il nemico che la sua IA insegue o fugge, se no dove va l'aereo
var bersaglio: Vector3 = Vector3.INF
## visto dalla sua cabina: spariscono testa, casco e colletto e restano busto, gambe e braccia sui comandi
var in_soggettiva: bool = false:
	set(si):
		if si != in_soggettiva:
			in_soggettiva = si
			_vicino_agli_occhi(si)


## una grandezza che insegue la meta senza scatti e senza rimbalzi, uguale a 30 e a 120 fotogrammi
class Molla extends RefCounted:
	var x: float = 0.0
	var v: float = 0.0

	func verso(meta: float, svelta: float, delta: float) -> float:
		var d: float = x - meta
		var a: float = (v + svelta * d) * delta
		var e: float = exp(-svelta * delta)
		v = (v - svelta * a) * e
		x = meta + (d + a) * e
		return x


class Braccio extends RefCounted:
	var spalla: int
	var gomito: int
	var polso: int
	var riposo_spalla: Vector3
	var riposo_gomito: Vector3
	var riposo_polso: Vector3


## i caschi che si scelgono in officina; «cuoio» è quello di serie. Il colore si stende dove dice la maschera
const CASCHI: Dictionary[StringName, Color] = {&"khaki": Color(0.55, 0.49, 0.31), &"bianco": Color(0.86, 0.84, 0.79), &"nero": Color(0.05, 0.05, 0.055), &"rosso": Color(0.56, 0.06, 0.05), &"blu": Color(0.07, 0.13, 0.36)}
const MASCHERE: Dictionary[int, String] = {
	Mezzo.USA: "res://personaggi/pilota-cabina/casco_usa.png",
	Mezzo.GIAPPONE: "res://personaggi/pilota-cabina/casco_giap.png",
}
const COPRE: float = 0.8

static var _materiali: Dictionary[int, ShaderMaterial] = {}

var _ossa: Skeleton3D
var _casco: BaseMaterial3D
var _squadra: int = Mezzo.USA
var _vicini: Array[MeshInstance3D] = []
static var _da_dentro: Dictionary[BaseMaterial3D, BaseMaterial3D] = {}
var _lontano: MeshInstance3D
var _stacco: float = VISTO_FINO_A * PARTE_VICINA
var _fine: float = VISTO_FINO_A
var _osso: Dictionary[StringName, int] = {}
var _destro: Braccio
var _sinistro: Braccio
var _nemico: Vector3 = Vector3.INF
var _tempo: float = 0.0
var _seme: float = 0.0
var _nato: bool = false
var _testa_giro: Molla = Molla.new()
var _testa_alza: Molla = Molla.new()
var _busto_giro: Molla = Molla.new()
var _busto_lato: Molla = Molla.new()
var _busto_avanti: Molla = Molla.new()
var _g: Molla = Molla.new()
var _cloche_x: Molla = Molla.new()
var _cloche_z: Molla = Molla.new()
var _manetta: Molla = Molla.new()


## `gambe`: fino ai piedi, per gli aerei con la pedaliera vera (InterniAereo). Negli altri il pavimento è più alto e si fermano alle ginocchia
static func per_squadra(squadra: int, gambe: bool = false) -> PilotaInCabina:
	var p: PilotaInCabina = PilotaInCabina.new()
	p.name = "Pilota"
	p._squadra = squadra
	p._monta(MODELLI[squadra], gambe)
	p._monta_lontano(squadra)
	p._distanze()
	return p


## `fino_a`: a quanti metri l'aereo passa al suo modello da lontano, che non ha più il vetro né chi ci sta dietro
func siedi(occhi: Vector3, fino_a: float = VISTO_FINO_A) -> void:
	position = occhi
	_fine = fino_a
	_stacco = minf(VICINO_FINO_A, fino_a * PARTE_VICINA)
	_distanze()


## `delta` in secondi veri: con la partita in pausa si passa 0 e il pilota resta com'è
func segui(a: Aereo, delta: float) -> void:
	var quanto: float = _distanza()
	if _nato and (delta <= 0.0 or quanto > _fine * 1.05):
		return
	var passo: float = minf(delta, 0.1)
	if not _nato:
		_seme = fposmod(a.id * 0.6180339, 1.0) * 40.0
	_tempo += passo
	var c: ComandiVolo = a.comandi
	var sveglio: float = clampf(a.menomazioni.pilota, 0.0, 1.0) if a.vivo else 0.0
	var tira: float = c.beccheggio * sveglio
	var piega: float = c.rollio * sveglio
	var sguardo: Vector2 = _dove_guarda(a, piega, tira) * sveglio
	var carico: float = clampf(a.carico, -1.5, 7.0)
	if not _nato:
		_nato = true
		_testa_giro.x = sguardo.x
		_testa_alza.x = sguardo.y
		_g.x = carico
	var svelta: float = 9.0 if _nemico.is_finite() else 7.0
	var giro: float = _testa_giro.verso(sguardo.x, svelta, passo)
	var alza: float = _testa_alza.verso(sguardo.y, svelta, passo)
	var g: float = _g.verso(carico, 5.0, passo)
	var oltre: float = signf(giro) * maxf(0.0, absf(giro) - GIRA_IL_BUSTO)
	var b_giro: float = _busto_giro.verso(clampf(oltre * 0.6, -0.8, 0.8), 6.0, passo)
	# il corpo resta indietro: nella virata va verso l'esterno, tirando si schiaccia sullo schienale; chi ha perso i sensi si accascia
	var b_lato: float = _busto_lato.verso(piega * 0.16, 4.5, passo)
	var accascia: float = 1.0 - sveglio
	var schiena: float = lerpf(SEDUTO, SCHIACCIATO, smoothstep(1.0, 4.5, g)) if g > 1.0 else lerpf(SEDUTO, APPESO, minf((1.0 - g) * 0.45, 1.0))
	# per voltarsi indietro ci si stacca dallo schienale, spinta o no
	schiena = lerpf(schiena, maxf(schiena, SEDUTO), minf(absf(oltre) * 2.5, 1.0))
	var b_avanti: float = _busto_avanti.verso(schiena * sveglio + minf(0.14, absf(oltre) * 0.2) + maxf(0.0, alza - 0.2) * STACCA + accascia * 0.36, 5.0, passo)
	# oltre i cinque g la testa comincia a pesare e il mento scende
	var peso: float = deg_to_rad(clampf((g - 5.0) * 5.0, 0.0, 12.0)) + accascia * 0.6
	if quanto > _stacco * 0.9:
		_lontano.set_instance_shader_parameter(&"posa", Vector4(giro, alza - peso, b_avanti, b_lato))
	if quanto > _stacco * 1.1:
		return
	var respiro: float = sin((_tempo + _seme) * 1.9) * 0.012 * sveglio
	var trema: float = sin(_tempo * 31.0 + _seme) * 0.0016 * (1.0 + maxf(0.0, g - 2.0))

	var colonna: Quaternion = _giro(Vector3(-b_avanti * 0.5, b_giro * 0.4, b_lato * 0.5), EULER_ORDER_XYZ)
	var petto: Quaternion = _giro(Vector3(-b_avanti * 0.5 + respiro, b_giro * 0.6, b_lato * 0.5), EULER_ORDER_XYZ)
	_ossa.set_bone_pose_rotation(_osso[&"Colonna"], colonna)
	_ossa.set_bone_pose_rotation(_osso[&"Petto"], petto)
	var resta: float = clampf(giro - b_giro, -COLLO_GIRO, COLLO_GIRO)
	_ossa.set_bone_pose_position(_osso[&"Collo"], _ossa.get_bone_rest(_osso[&"Collo"]).origin + Vector3(0.0, trema - clampf((g - 1.0) * 0.004, 0.0, 0.02), 0.0))
	# la testa punta dove guarda, comunque stia il busto; un terzo della strada la fa il collo. Prima si gira e poi si alza: nell'altro
	# ordine, guardando di lato, alzarla vorrebbe dire piegarla sulla spalla. Oltre la spalla si inclina un poco, come fa chiunque
	var sguardo_vero: Quaternion = _giro(Vector3(alza - peso, b_giro + resta, -resta * INCLINA), EULER_ORDER_YXZ)
	var dal_busto: Quaternion = (colonna * petto).inverse() * sguardo_vero
	var collo: Quaternion = Quaternion.IDENTITY.slerp(dal_busto, 0.38)
	_ossa.set_bone_pose_rotation(_osso[&"Collo"], collo)
	_ossa.set_bone_pose_rotation(_osso[&"Testa"], collo.inverse() * dal_busto)
	_ossa.set_bone_pose_scale(_osso[&"Testa"], Vector3.ONE)

	var gas: float = 1.0 if c.emergenza else (0.0 if c.freno else c.manetta)
	var fermo: float = 0.0 if mani_ferme else 1.0
	var dx: float = _cloche_x.verso(piega * CLOCHE.x * fermo, 12.0, passo)
	var dz: float = _cloche_z.verso(clampf(tira * CLOCHE.y + (g - 1.0) * 0.008, -0.06, 0.06) * fermo, 12.0, passo)
	var sz: float = _manetta.verso(-(gas - 0.6) * MANETTA * fermo, 5.0, passo)
	_tendi(_destro, _destro.riposo_polso + Vector3(dx, -absf(dx) * 0.2, dz), Quaternion.from_euler(Vector3(dz * 4.0, 0.0, -dx * 5.0)))
	_tendi(_sinistro, _sinistro.riposo_polso + Vector3(0.0, 0.0, sz), Quaternion.IDENTITY)


## quanto le mani hanno spostato i comandi dal riposo, in metri: cloche di lato, cloche avanti (−) e indietro, manetta
func mani() -> Vector3:
	return Vector3(_cloche_x.x, _cloche_z.x, _manetta.x)


## m dalla camera: da lontano si muovono solo testa e busto, e oltre la fine non si calcola niente
func _distanza() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera.global_position.distance_to(global_position) if camera != null else 0.0


## dove sta un osso adesso, in metri dagli occhi (per camere, effetti e prove)
func posto(osso: StringName) -> Vector3:
	return _ossa.transform * _ossa.get_bone_global_pose(_osso[osso]).origin + OCCHI_TESTA


## x = quanto gira la testa a sinistra, y = quanto la alza, in radianti
func _dove_guarda(a: Aereo, piega: float, tira: float) -> Vector2:
	var dietro: Vector3 = _scegli(a)
	var dove: Vector2 = Vector2(-piega * 0.65, clampf(tira * 0.2, -0.25, 0.3))
	if _nemico.is_finite():
		dove = _verso(a, _nemico)
	var giro: float = dove.x
	var alza: float = dove.y
	if not _nemico.is_finite() or dietro.is_finite():
		# ogni cinque secondi circa un'occhiata: a chi lo insegue, se c'è, se no di lato, alle spalle o agli strumenti
		var t: float = _tempo + _seme
		var quale: float = floorf(t / OCCHIATA)
		var u: float = t - quale * OCCHIATA
		var inizio: float = 0.6 + _sorte(quale * 3.7 + _seme) * 2.2
		var k: float = smoothstep(inizio, inizio + 0.25, u) * (1.0 - smoothstep(inizio + 1.25, inizio + 1.6, u))
		var s: float = _sorte(quale + _seme * 31.0)
		var occhiata: Vector2 = Vector2(0.1, -0.55)
		if s < 0.6:
			occhiata = Vector2(1.25 if s < 0.3 else -1.25, 0.18)
		elif s < 0.9:
			occhiata = Vector2(2.1 if s < 0.75 else -2.1, 0.1)
		if dietro.is_finite():
			occhiata = _verso(a, dietro)
		giro = lerpf(giro, occhiata.x, k)
		alza = lerpf(alza, occhiata.y, k)
	return Vector2(clampf(giro, -TESTA_GIRO, TESTA_GIRO), clampf(alza, deg_to_rad(-38.0), deg_to_rad(52.0)))


## decide chi seguire con la testa (_nemico) e, se intanto un altro lo insegue, lo restituisce: gli toccherà un'occhiata ogni tanto
func _scegli(a: Aereo) -> Vector3:
	_nemico = bersaglio
	var ia: PilotaIA = a.pilota as PilotaIA
	if bersaglio.is_finite() or ia == null:
		return Vector3.INF
	var preda: bool = _in_vista(a, ia.bers)
	var cacciatore: bool = _in_vista(a, ia.minac)
	if preda:
		_nemico = ia.bers.pos
	elif cacciatore:
		_nemico = ia.minac.pos
	return ia.minac.pos if preda and cacciatore else Vector3.INF


func _in_vista(a: Aereo, chi: Aereo) -> bool:
	return chi != null and chi.vivo and chi.pos.distance_squared_to(a.pos) < NEMICO_VISTO * NEMICO_VISTO


## giro e alzata per guardare un punto della simulazione
func _verso(a: Aereo, punto: Vector3) -> Vector2:
	var d: Vector3 = (a.assetto.inverse() * (punto - a.pos)).normalized()
	var giro: float = wrapf(atan2(-d.x, -d.z) - rotation.y, -PI, PI)          # il mitragliere è seduto al contrario
	# proprio dietro: resta girato dal lato dove guarda già, senza scattare da una spalla all'altra
	if absf(giro) > 2.6 and _testa_giro.x * giro < 0.0:
		giro = signf(_testa_giro.x) * 2.6
	return Vector2(giro, asin(clampf(d.y, -1.0, 1.0)))


## la mano va in `meta` (assi dell'aereo, dal centro della testa) girata di `mano`; il gomito sta in basso e in fuori, dov'era
func _tendi(b: Braccio, meta: Vector3, mano: Quaternion) -> void:
	var petto: Transform3D = _ossa.get_bone_global_pose(_ossa.get_bone_parent(b.spalla))
	var qp: Quaternion = petto.basis.get_rotation_quaternion()
	var spalla: Vector3 = petto * _ossa.get_bone_rest(b.spalla).origin
	var su: Vector3 = b.riposo_gomito - b.riposo_spalla
	var giu: Vector3 = b.riposo_polso - b.riposo_gomito
	var l1: float = su.length()
	var l2: float = giu.length()
	var via: Vector3 = meta - spalla
	var d: float = clampf(via.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.998)
	via = via.normalized()
	var polo: Vector3 = qp * su
	polo = (polo - via * polo.dot(via)).normalized()
	var x: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var gomito: Vector3 = via * x + polo * sqrt(maxf(0.0, l1 * l1 - x * x))
	var q1: Quaternion = Quaternion((qp * su).normalized(), gomito.normalized()) * qp
	var q2: Quaternion = Quaternion((q1 * giu).normalized(), (via * d - gomito).normalized()) * q1
	_ossa.set_bone_pose_rotation(b.spalla, qp.inverse() * q1)
	_ossa.set_bone_pose_rotation(b.gomito, q1.inverse() * q2)
	_ossa.set_bone_pose_rotation(b.polso, q2.inverse() * mano)


func _giro(angoli: Vector3, ordine: EulerOrder) -> Quaternion:
	return Basis.from_euler(angoli, ordine).get_rotation_quaternion()


func _sorte(n: float) -> float:
	return fposmod(sin(n * 127.1 + 311.7) * 43758.5453, 1.0)


func _monta(via: String, gambe: bool) -> void:
	var scena: Node3D = (load(via) as PackedScene).instantiate() as Node3D
	scena.position = OCCHI_TESTA
	add_child(scena)
	_ossa = scena.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i: int in _ossa.get_bone_count():
		_osso[StringName(_ossa.get_bone_name(i))] = i
	_destro = _braccio(&"BraccioDx", &"AvambraccioDx", &"ManoDx")
	_sinistro = _braccio(&"BraccioSx", &"AvambraccioSx", &"ManoSx")
	var corta: bool = not gambe and _ossa.has_node(NodePath(CORTO))
	for n: Node in _ossa.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		if String(m.name).begins_with(CORTO) != corta:      # delle due maglie ne resta una, con la sua per gli occhi
			m.free()
			continue
		m.visible = not String(m.name).ends_with(OCCHI_SOLI)
		_vicini.append(m)
		# si muove poco e sta dentro la cabina: un riquadro fisso costa meno che ricalcolarlo
		m.custom_aabb = INGOMBRO


## Dagli occhi del pilota non si disegna ciò che sta a meno di una spanna da loro: testa, casco, colletto, cuffie e cinghie (22/12,
## visuali dalla cabina). L'osso della testa non si stringe: stirava il colletto in schegge davanti a chi guarda in basso (23/12)
func _vicino_agli_occhi(sparisce: bool) -> void:
	var due: bool = _vicini.any(func(x: MeshInstance3D) -> bool: return String(x.name).ends_with(OCCHI_SOLI))
	for m: MeshInstance3D in _vicini:
		if due:
			m.visible = String(m.name).ends_with(OCCHI_SOLI) == sparisce
		if sparisce != m.has_meta(&"pelle"):
			if sparisce:
				m.set_meta(&"pelle", m.skin)
				m.skin = _senza_busto(m.skin)
			else:
				m.skin = m.get_meta(&"pelle")
				m.remove_meta(&"pelle")
		for i: int in m.mesh.get_surface_count():
			var suo: BaseMaterial3D = _casco if _casco != null else m.mesh.surface_get_material(i) as BaseMaterial3D
			if suo == null:
				continue
			if not _da_dentro.has(suo):
				var mt: BaseMaterial3D = suo.duplicate() as BaseMaterial3D
				mt.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				mt.distance_fade_min_distance = SPANNA
				mt.distance_fade_max_distance = SPANNA + 0.01
				_da_dentro[suo] = mt
			m.set_surface_override_material(i, _da_dentro[suo] if sparisce else _casco)


func _senza_busto(intera: Skin) -> Skin:
	var p: Skin = intera.duplicate() as Skin
	for i: int in p.get_bind_count():
		var osso: StringName = p.get_bind_name(i)
		if osso == &"":
			osso = _ossa.get_bone_name(p.get_bind_bone(i))
		if VIA_DAGLI_OCCHI.has(osso):
			p.set_bind_name(i, VIA_DAGLI_OCCHI[osso])
			p.set_bind_bone(i, _osso[VIA_DAGLI_OCCHI[osso]])
			p.set_bind_pose(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
	return p


## il casco del colore scelto (solo chi gioca); un nome che non c'è, o «cuoio», lascia quello di serie
func casco(nome: StringName) -> void:
	_casco = null
	if CASCHI.has(nome) and not _vicini.is_empty():
		var suo: BaseMaterial3D = _vicini[0].mesh.surface_get_material(0) as BaseMaterial3D
		if suo != null:
			var colore: Color = CASCHI[nome]
			var tinta: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
			tinta.fill(Color(colore.r, colore.g, colore.b, COPRE))
			var mt: BaseMaterial3D = suo.duplicate() as BaseMaterial3D
			mt.detail_enabled = true
			mt.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			mt.detail_mask = load(MASCHERE[_squadra]) as Texture2D
			mt.detail_albedo = ImageTexture.create_from_image(tinta)
			mt.detail_normal = mt.normal_texture          # il rilievo resta il suo
			_casco = mt
	_vicino_agli_occhi(in_soggettiva)


func _monta_lontano(squadra: int) -> void:
	var scena: Node = (load(LONTANI[squadra]) as PackedScene).instantiate()
	_lontano = scena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_lontano.get_parent().remove_child(_lontano)
	_lontano.owner = null
	scena.free()
	if not _materiali.has(squadra):
		var mt: ShaderMaterial = ShaderMaterial.new()
		mt.shader = preload("res://personaggi/pilota_lontano.gdshader")
		mt.set_shader_parameter(&"colore", (_lontano.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
		_materiali[squadra] = mt
	_lontano.name = "Lontano"
	_lontano.material_override = _materiali[squadra]
	_lontano.position = OCCHI_TESTA
	_lontano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lontano.custom_aabb = INGOMBRO
	add_child(_lontano)


func _distanze() -> void:
	for m: MeshInstance3D in _vicini:
		m.visibility_range_end = _stacco
	_lontano.visibility_range_begin = _stacco
	_lontano.visibility_range_end = _fine


func _braccio(spalla: StringName, gomito: StringName, polso: StringName) -> Braccio:
	var b: Braccio = Braccio.new()
	b.spalla = _osso[spalla]
	b.gomito = _osso[gomito]
	b.polso = _osso[polso]
	b.riposo_spalla = _ossa.get_bone_global_rest(b.spalla).origin
	b.riposo_gomito = _ossa.get_bone_global_rest(b.gomito).origin
	b.riposo_polso = _ossa.get_bone_global_rest(b.polso).origin
	return b
