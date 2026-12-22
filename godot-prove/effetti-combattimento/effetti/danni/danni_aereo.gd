class_name DanniAereo
extends Node
## I danni che si vedono su un aereo: fori, squarci, graffi, olio, bruciature a zone, ali e coda staccate.
## Uno per aereo (si aggiunge dove si vuole nell'albero), poi `prepara(aereo)`. Il processore lavora solo quando arriva
## un colpo: si riscrive una riga di una tessitura comune a tutti gli aerei e lo shader fa il resto dal tempo del mondo.
##
## Riferimento dei punti: quello LOCALE del nodo passato a `prepara`, in metri. Le zone e i tagli funzionano anche se il
## nodo ha la prua su un altro asse (lo si riconosce dal modello: F4U prua -Z, Zero prua -X).

const COLPI_MAX := 24
const RIGHE := 64
const LARGO := 64
## metri: di quanto può volare un pezzo staccato prima di sparire, e per quanti secondi
const VITA_PEZZO := 9.0
const TIPI: Dictionary[StringName, int] = {&"foro": 0, &"squarcio": 1, &"graffio": 2, &"olio": 3}
const ZONE: Array[StringName] = [&"motore", &"ala_sx", &"ala_dx", &"fusoliera", &"coda"]
const BIT: Dictionary[StringName, int] = {&"motore": 1, &"ala_sx": 2, &"ala_dx": 4, &"coda": 8}
## per modello: dove guarda la prua nella maglia; zone (z motore, |x| ali, z coda); tagli (z motore, |x| ali, z coda,
## inclinazione del taglio dell'ala); quota di fusoliera dietro e muso (centro dei pezzi). Metri, riferimento dell'aereo.
const MODELLI: Dictionary[String, Dictionary] = {
	"f4u": {"prua": Vector3(0, 0, -1), "zone": Vector4(-2.9, 1.2, 2.6, 0), "taglio": Vector4(-3.3, 2.55, 2.3, 0.0), "quote": Vector2(0.9, 0.7)},
	"zero": {"prua": Vector3(-1, 0, 0), "zone": Vector4(-3.0, 1.1, 2.7, 0), "taglio": Vector4(-3.3, 2.2, 2.5, 0.0), "quote": Vector2(-0.45, 0.4)},
}

static var _immagine: Image
static var _tessitura: ImageTexture
static var _rumore: ImageTexture3D
static var _libere: Array[int] = []
static var _materiali: Dictionary[String, ShaderMaterial] = {}
static var _triangoli: Dictionary[Mesh, TriangleMesh] = {}
static var _da_caricare: bool = false

var _aereo: Node3D
var _parti: Array[Dictionary] = []        # per ogni maglia: nodo, materiali originali, da_maglia, relativa
var _verso_aereo: Basis = Basis.IDENTITY  # dal riferimento del nodo a quello «prua -Z»
var _modello: String = "f4u"
var _riga: int = -1
var _colpi: Array[Dictionary] = []
var _quanti: int = 0
var _bruciato: PackedFloat32Array = [0, 0, 0, 0, 0]
var _quando: PackedFloat32Array = [-1000, -1000, -1000, -1000, -1000]
var _tagli: int = 0
var _pezzi: Dictionary[StringName, Dictionary] = {}


func _ready() -> void:
	set_process(not _pezzi.is_empty())


## Mette il materiale dei danni su tutte le maglie dell'aereo. Intatto si vede come col materiale del .glb.
func prepara(aereo: Node3D) -> void:
	ripara()
	_parti.clear()
	_aereo = aereo
	_prepara_comuni()
	var maglie: Array[Node] = aereo.find_children("*", "MeshInstance3D", true, false)
	if aereo is MeshInstance3D:
		maglie.append(aereo)
	for nodo: Node in maglie:
		var mi := nodo as MeshInstance3D
		if mi.mesh == null:
			continue
		var originali: Array[Material] = []
		for s: int in mi.mesh.get_surface_count():
			originali.append(mi.get_active_material(s))
		if originali.is_empty() or not originali[0] is BaseMaterial3D:
			continue
		var relativa: Transform3D = _relativa(aereo, mi)
		_modello = _riconosci(mi, originali[0] as BaseMaterial3D)
		var prua: Vector3 = (relativa.basis * (MODELLI[_modello]["prua"] as Vector3)).normalized()
		_verso_aereo = Basis(Vector3.UP, prua.signed_angle_to(Vector3.FORWARD, Vector3.UP))
		var parte: Dictionary = {"nodo": mi, "originali": originali, "relativa": relativa,
			"da_maglia": Transform3D(_verso_aereo, Vector3.ZERO) * relativa, "modello": _modello}
		_parti.append(parte)
		_vesti(mi, parte, false)


## Un colpo. punto e normale nel riferimento dell'aereo, raggio in metri (apertura del foro: 0,07-0,12 le mitragliatrici,
## 0,25-0,4 il cannone; per l'olio è la larghezza della chiazza). tipo: foro, squarcio, graffio, olio.
func foro(punto_locale: Vector3, normale_locale: Vector3, raggio: float, tipo: StringName = &"foro") -> void:
	if _parti.is_empty() or not _serve_riga():
		return
	var p: Vector3 = _verso_aereo * punto_locale
	var n: Vector3 = (_verso_aereo * normale_locale).normalized()
	var seme: float = fposmod(p.x * 12.9898 + p.y * 78.233 + p.z * 37.719 + float(_quanti) * 0.6180339, 1.0)
	var c: Dictionary = {"p": p, "n": n, "r": raggio, "tipo": TIPI.get(tipo, 0), "seme": clampf(seme, 0.001, 0.998)}
	if _colpi.size() < COLPI_MAX:
		_colpi.append(c)
	else:
		_colpi[_quanti % COLPI_MAX] = c
	_quanti += 1
	_scrivi_colpi()


## Quanto è bruciata una zona, da 0 a 1 (motore, ala_sx, ala_dx, fusoliera, coda). Se cresce si riaccende la brace.
func zona(nome: StringName, bruciato: float) -> void:
	var i: int = ZONE.find(nome)
	if i < 0 or _parti.is_empty() or not _serve_riga():
		return
	var v: float = clampf(bruciato, 0.0, 1.0)
	if v > _bruciato[i] + 0.001:
		_quando[i] = Mondo.tempo
	_bruciato[i] = v
	_scrivi_zone()


## Stacca un pezzo (motore, ala_sx, ala_dx, coda). `vel` = velocità dell'aereo nel mondo: il pezzo la eredita e poi
## l'aria lo frena. L'aereo passa al materiale col discard; il pezzo è lo stesso modello disegnato una seconda volta.
func taglia(nome: StringName, vel: Vector3 = Vector3.ZERO) -> void:
	if not BIT.has(nome) or _parti.is_empty() or _tagli & BIT[nome] or not is_instance_valid(_aereo):
		return
	_tagli |= BIT[nome]
	var ora: float = Mondo.tempo
	var taglio: Vector4 = MODELLI[_modello]["taglio"]
	var quote: Vector2 = MODELLI[_modello]["quote"]
	# centro del pezzo, spinta e asse di rotazione (riferimento dell'aereo)
	var centro := Vector3.ZERO
	var spinta := Vector3.ZERO
	var asse := Vector3.RIGHT
	var giri: float = 4.0
	match nome:
		&"ala_sx":
			centro = Vector3(-taglio.y - 1.6, 0.0, -1.4)
			spinta = Vector3(-3.5, 1.5, 2.0)
			asse = Vector3(0.85, 0.2, 0.45)
			giri = 5.0
		&"ala_dx":
			centro = Vector3(taglio.y + 1.6, 0.0, -1.4)
			spinta = Vector3(3.5, 1.5, 2.0)
			asse = Vector3(0.85, -0.2, -0.45)
			giri = -5.0
		&"coda":
			centro = Vector3(0.0, quote.x, taglio.z + 1.4)
			spinta = Vector3(1.0, 2.5, 4.0)
			asse = Vector3(0.9, 0.3, 0.3)
			giri = 3.5
		&"motore":
			centro = Vector3(0.0, quote.y, taglio.x - 0.8)
			spinta = Vector3(-1.0, 0.5, -5.0)
			asse = Vector3(0.3, 0.3, 0.9)
			giri = 6.0
	var mondo: Basis = (_aereo.global_basis * _verso_aereo.inverse()).orthonormalized()
	var partenza: Vector3 = vel + mondo * spinta
	var asse_mondo: Vector3 = (mondo * asse).normalized()
	var nodi: Array[MeshInstance3D] = []
	for parte: Dictionary in _parti:
		var mi := parte["nodo"] as MeshInstance3D
		_vesti(mi, parte, true)
		var copia := MeshInstance3D.new()
		copia.mesh = mi.mesh
		add_child(copia)
		copia.global_transform = mi.global_transform
		copia.layers = mi.layers
		# il pezzo si muove nello shader: la scatola per lo scarto deve coprire tutta la caduta
		var k: float = 1.0 / maxf(copia.global_basis.get_scale().x, 0.001)
		copia.custom_aabb = AABB(Vector3.ONE * -700.0 * k, Vector3.ONE * 1400.0 * k)
		for s: int in copia.mesh.get_surface_count():
			copia.set_surface_override_material(s, mi.get_surface_override_material(s))
		copia.set_instance_shader_parameter(&"riga", _riga)
		copia.set_instance_shader_parameter(&"tagli", _tagli)
		copia.set_instance_shader_parameter(&"pezzo", BIT[nome])
		copia.set_instance_shader_parameter(&"t_taglio", ora)
		copia.set_instance_shader_parameter(&"v0", partenza)
		copia.set_instance_shader_parameter(&"giro", Vector4(asse_mondo.x, asse_mondo.y, asse_mondo.z, giri))
		copia.set_instance_shader_parameter(&"perno", centro)
		nodi.append(copia)
		mi.set_instance_shader_parameter(&"tagli", _tagli)
		mi.set_instance_shader_parameter(&"pezzo", 0)
		mi.set_instance_shader_parameter(&"t_taglio", ora)
	_pezzi[nome] = {"t0": ora, "v0": partenza, "da": _aereo.global_transform * (_verso_aereo.inverse() * centro), "nodi": nodi}
	set_process(true)


## Dove sta (nel mondo) il centro di un pezzo staccato al tempo del mondo dato: per attaccarci fumo o fiamme.
func posizione_staccato(nome: StringName, tempo: float) -> Vector3:
	if not _pezzi.has(nome):
		return Vector3.INF
	var d: Dictionary = _pezzi[nome]
	return (d["da"] as Vector3) + Rottami.moto_spostamento(d["v0"], 0.35, maxf(tempo - float(d["t0"]), 0.0))


## Toglie tutto: aereo come nuovo, pezzi staccati cancellati.
func ripara() -> void:
	for d: Dictionary in _pezzi.values():
		for n: MeshInstance3D in d["nodi"]:
			n.queue_free()
	_pezzi.clear()
	_tagli = 0
	_colpi.clear()
	_quanti = 0
	_bruciato.fill(0.0)
	_quando.fill(-1000.0)
	_libera_riga()
	for parte: Dictionary in _parti:
		var mi := parte["nodo"] as MeshInstance3D
		if is_instance_valid(mi):
			_vesti(mi, parte, false)
	set_process(false)


## Il punto della pelle colpito da una retta (riferimento dell'aereo): {punto, normale} oppure vuoto. Serve a chi conosce
## solo la direzione del colpo. Usa la maglia vera.
func trova_pelle(da_locale: Vector3, verso_locale: Vector3) -> Dictionary:
	var meglio: Dictionary = {}
	var vicino: float = INF
	for parte: Dictionary in _parti:
		var mi := parte["nodo"] as MeshInstance3D
		if not _triangoli.has(mi.mesh):
			_triangoli[mi.mesh] = mi.mesh.generate_triangle_mesh()
		var rel: Transform3D = parte["relativa"]
		var inv: Transform3D = rel.affine_inverse()
		var r: Dictionary = _triangoli[mi.mesh].intersect_ray(inv * da_locale, (inv.basis * verso_locale).normalized())
		if r.is_empty():
			continue
		var p: Vector3 = rel * (r["position"] as Vector3)
		if p.distance_to(da_locale) < vicino:
			vicino = p.distance_to(da_locale)
			var n: Vector3 = (rel.basis * (r["normal"] as Vector3)).normalized()
			meglio = {"punto": p, "normale": n if n.dot(verso_locale) < 0.0 else -n}
	return meglio


func _process(_delta: float) -> void:
	for nome: StringName in _pezzi:
		var d: Dictionary = _pezzi[nome]
		var t: float = Mondo.tempo - float(d["t0"])
		for n: MeshInstance3D in d["nodi"]:
			n.visible = t >= 0.0 and t < VITA_PEZZO


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PREDELETE:
		_libera_riga()


# ---------------------------------------------------------------- dentro

func _vesti(mi: MeshInstance3D, parte: Dictionary, tagliato: bool) -> void:
	var originali: Array[Material] = parte["originali"]
	for s: int in mi.mesh.get_surface_count():
		mi.set_surface_override_material(s, _materiale(originali[s] as BaseMaterial3D, parte["da_maglia"], parte["modello"], tagliato))
	mi.set_instance_shader_parameter(&"riga", _riga)
	if not tagliato:
		mi.set_instance_shader_parameter(&"tagli", 0)


## un materiale per (materiale del .glb, posizione della maglia, tagliato sì/no): tutti gli aerei uguali lo dividono
static func _materiale(o: BaseMaterial3D, da_maglia: Transform3D, modello: String, tagliato: bool) -> ShaderMaterial:
	var chiave: String = "%d|%s|%s" % [o.get_instance_id(), str(da_maglia), tagliato]
	if _materiali.has(chiave):
		return _materiali[chiave]
	var m := ShaderMaterial.new()
	var via: String = "res://effetti/danni/aereo_taglio.gdshader"
	if not tagliato:
		via = "res://effetti/danni/aereo_due_facce.gdshader" if o.cull_mode == BaseMaterial3D.CULL_DISABLED else "res://effetti/danni/aereo.gdshader"
	m.shader = load(via)
	copia_materiale(o, m)
	m.set_shader_parameter(&"aereo_da_maglia", Projection(da_maglia))
	m.set_shader_parameter(&"maglia_da_aereo", da_maglia.basis.orthonormalized().inverse())
	m.set_shader_parameter(&"dati", _tessitura)
	m.set_shader_parameter(&"rumore", _rumore)
	m.set_shader_parameter(&"zone", MODELLI[modello]["zone"])
	if tagliato:
		m.set_shader_parameter(&"taglio", MODELLI[modello]["taglio"])
	_materiali[chiave] = m
	return m


## porta nello shader quello che conta del materiale del .glb (lo usano anche i rottami)
static func copia_materiale(o: BaseMaterial3D, m: ShaderMaterial) -> void:
	m.set_shader_parameter(&"colore", o.albedo_color)
	m.set_shader_parameter(&"tex_colore", o.albedo_texture)
	m.set_shader_parameter(&"ruvidita", o.roughness)
	m.set_shader_parameter(&"metallicita", o.metallic)
	m.set_shader_parameter(&"specolare", o.metallic_specular)
	if o.normal_enabled and o.normal_texture:
		m.set_shader_parameter(&"tex_normali", o.normal_texture)
		m.set_shader_parameter(&"forza_normali", o.normal_scale)
	if o.roughness_texture:
		m.set_shader_parameter(&"tex_ruvido", o.roughness_texture)
		m.set_shader_parameter(&"canale_ruvido", _canale(o.roughness_texture_channel))
	if o.metallic_texture:
		m.set_shader_parameter(&"tex_metallo", o.metallic_texture)
		m.set_shader_parameter(&"canale_metallo", _canale(o.metallic_texture_channel))


static func _canale(c: BaseMaterial3D.TextureChannel) -> Vector4:
	match c:
		BaseMaterial3D.TEXTURE_CHANNEL_GREEN:
			return Vector4(0, 1, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_BLUE:
			return Vector4(0, 0, 1, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_ALPHA:
			return Vector4(0, 0, 0, 1)
		BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE:
			return Vector4(0.333333, 0.333333, 0.333333, 0)
	return Vector4(1, 0, 0, 0)


func _riconosci(mi: MeshInstance3D, o: BaseMaterial3D) -> String:
	var indizi: String = mi.mesh.resource_path
	if o.albedo_texture:
		indizi += o.albedo_texture.resource_path
	for k: String in MODELLI:
		if indizi.contains("/%s" % k):
			return k
	push_warning("DanniAereo: modello non riconosciuto, lo tratto come il Corsair: " + indizi)
	return "f4u"


static func _relativa(radice: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node3D = n
	while p != radice and p != null:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t


func _serve_riga() -> bool:
	if _riga >= 0:
		return true
	if _libere.is_empty():
		push_warning("DanniAereo: finite le %d righe" % RIGHE)
		return false
	_riga = _libere.pop_back()
	for x: int in LARGO:
		_immagine.set_pixel(x, _riga, Color(0, 0, 0, 0))
	for parte: Dictionary in _parti:
		(parte["nodo"] as MeshInstance3D).set_instance_shader_parameter(&"riga", _riga)
	for d: Dictionary in _pezzi.values():
		for n: MeshInstance3D in d["nodi"]:
			n.set_instance_shader_parameter(&"riga", _riga)
	_scrivi_zone()
	return true


func _libera_riga() -> void:
	if _riga < 0:
		return
	_libere.append(_riga)
	_riga = -1


## riscrive i colpi e le maschere delle celle: ogni frammento guarda solo i colpi della sua cella
func _scrivi_colpi() -> void:
	var maschere: PackedInt32Array = []
	maschere.resize(32)
	for i: int in _colpi.size():
		var c: Dictionary = _colpi[i]
		var p: Vector3 = c["p"]
		var n: Vector3 = c["n"]
		var r: float = c["r"]
		_immagine.set_pixel(i * 2, _riga, Color(p.x, p.y, p.z, r))
		_immagine.set_pixel(i * 2 + 1, _riga, Color(n.x, n.y, n.z, float(c["tipo"]) + float(c["seme"])))
		var e: float = r * 7.5
		var dietro: float = r * 18.0 if int(c["tipo"]) == 3 else e
		for cz: int in range(clampi(int((p.z - e + 6.0) / 3.0), 0, 3), clampi(int((p.z + dietro + 6.0) / 3.0), 0, 3) + 1):
			for cx: int in range(clampi(int((p.x - e + 7.0) / 1.75), 0, 7), clampi(int((p.x + e + 7.0) / 1.75), 0, 7) + 1):
				maschere[cz * 8 + cx] |= 1 << i
	for k: int in 8:
		_immagine.set_pixel(48 + k, _riga, Color(maschere[k * 4], maschere[k * 4 + 1], maschere[k * 4 + 2], maschere[k * 4 + 3]))
	_segna_da_caricare()


func _scrivi_zone() -> void:
	_immagine.set_pixel(56, _riga, Color(_bruciato[0], _bruciato[1], _bruciato[2], _bruciato[3]))
	_immagine.set_pixel(57, _riga, Color(_bruciato[4], 0, 0, 0))
	_immagine.set_pixel(58, _riga, Color(_quando[0], _quando[1], _quando[2], _quando[3]))
	_immagine.set_pixel(59, _riga, Color(_quando[4], 0, 0, 0))
	_segna_da_caricare()


## più colpi nello stesso fotogramma = un solo invio alla scheda
static func _segna_da_caricare() -> void:
	if _da_caricare:
		return
	_da_caricare = true
	(func() -> void:
		_da_caricare = false
		_tessitura.update(_immagine)).call_deferred()


static func _prepara_comuni() -> void:
	if _immagine != null:
		return
	_immagine = Image.create_empty(LARGO, RIGHE, false, Image.FORMAT_RGBAF)
	_tessitura = ImageTexture.create_from_image(_immagine)
	for i: int in RIGHE:
		_libere.append(RIGHE - 1 - i)
	_rumore = rumore_3d()


## Rumore 3D che si ripete, 32x32x32, quattro finezze in quattro canali, con seme fisso. Lo usano anche i rottami.
static func rumore_3d() -> ImageTexture3D:
	if _rumore != null:
		return _rumore
	const N := 32
	var caso := RandomNumberGenerator.new()
	caso.seed = 1942
	var dati_: PackedByteArray = []
	dati_.resize(N * N * N * 4)
	for canale: int in 4:
		var lato: int = 4 << canale
		var reticolo: PackedFloat32Array = []
		reticolo.resize(lato * lato * lato)
		for i: int in reticolo.size():
			reticolo[i] = caso.randf()
		var passo_: int = N / lato
		# pesi e nodi precalcolati per ascissa
		var i0: PackedInt32Array = []
		var i1: PackedInt32Array = []
		var peso: PackedFloat32Array = []
		for x: int in N:
			var f: float = float(x % passo_) / float(passo_)
			i0.append(x / passo_)
			i1.append((x / passo_ + 1) % lato)
			peso.append(f * f * (3.0 - 2.0 * f))
		for z: int in N:
			for y: int in N:
				var a: int = (i0[z] * lato + i0[y]) * lato
				var b: int = (i0[z] * lato + i1[y]) * lato
				var c: int = (i1[z] * lato + i0[y]) * lato
				var d: int = (i1[z] * lato + i1[y]) * lato
				var py: float = peso[y]
				var pz: float = peso[z]
				var dove: int = (z * N + y) * N * 4 + canale
				for x: int in N:
					var px: float = peso[x]
					var x0: int = i0[x]
					var x1: int = i1[x]
					var sotto: float = lerpf(lerpf(reticolo[a + x0], reticolo[a + x1], px), lerpf(reticolo[b + x0], reticolo[b + x1], px), py)
					var sopra: float = lerpf(lerpf(reticolo[c + x0], reticolo[c + x1], px), lerpf(reticolo[d + x0], reticolo[d + x1], px), py)
					dati_[dove + x * 4] = int(lerpf(sotto, sopra, pz) * 255.0)
	# fette e livelli ridotti
	var fette: Array[Image] = []
	var lato_: int = N
	var livello: PackedByteArray = dati_
	while true:
		for z: int in lato_:
			fette.append(Image.create_from_data(lato_, lato_, false, Image.FORMAT_RGBA8, livello.slice(z * lato_ * lato_ * 4, (z + 1) * lato_ * lato_ * 4)))
		if lato_ == 1:
			break
		var m: int = lato_ / 2
		var ridotto: PackedByteArray = []
		ridotto.resize(m * m * m * 4)
		for z: int in m:
			for y: int in m:
				for x: int in m:
					for c: int in 4:
						var s: int = 0
						for k: int in 8:
							s += livello[(((z * 2 + (k >> 2)) * lato_ + y * 2 + ((k >> 1) & 1)) * lato_ + x * 2 + (k & 1)) * 4 + c]
						ridotto[((z * m + y) * m + x) * 4 + c] = s / 8
		livello = ridotto
		lato_ = m
	_rumore = ImageTexture3D.new()
	_rumore.create(Image.FORMAT_RGBA8, N, N, N, true, fette)
	return _rumore
