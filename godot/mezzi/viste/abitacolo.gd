class_name Abitacolo
extends RefCounted
## La cabina di chi gioca, vista da dentro (23/12, Davide: «le visuali interne della carlinga ad ora molto grezze»). Finché si guarda
## dal posto di guida, i pezzi dell'aereo attorno al pilota vestono copie sue dei materiali con accesi il disegno della cabina e gli
## strumenti veri (mezzi/materiali/abitacolo.gdshaderinc); quando si cambia vista tornano quelli di tutti. Le copie usano lo stesso
## shader: accenderle non compila niente. La comanda VistaAereo (abitacolo, _anima).

const DISEGNO: String = "res://mezzi/materiali/abitacolo_disegno.webp"
## m attorno agli occhi: i pezzi che non ci entrano non cambiano materiale
const SCATOLA: AABB = AABB(Vector3(-0.85, -1.4, -1.25), Vector3(1.7, 1.9, 2.25))
const NODI: float = 1.94384
## cabine larghe, coi due piloti affiancati e il muso lungo davanti: il disegno arriva più in là
const LARGHE: Array[String] = ["b17", "b25", "b26", "b29", "c47", "g3m", "g4m", "ki21", "pb4y", "pby"]
const GRANDE: float = 1.7
## gli shader che sanno vestire la cabina: la vernice e le due pelli ferite
const DIPINTI: Array[String] = ["res://mezzi/materiali/vernice.gdshader", "res://effetti/danni/ferita.gdshader", "res://effetti/rottami/monco.gdshader"]
const OGNI: float = 0.25                                ## s fra un controllo e l'altro di ciò che si è cambiato
## la vernice di dentro di montanti e telai: verde degli interni americani, verde-azzurro dei giapponesi
const INTERNO: Dictionary[String, Color] = {"USA": Color(0.34, 0.40, 0.24), "Giappone": Color(0.27, 0.40, 0.34)}

var accesa: bool = false

var _vista: VistaMezzo
var _messi: Array[Array] = []                           ## [maglia, superficie, materiale di prima, copia]
var _copie: Dictionary[String, ShaderMaterial] = {}
var _nostre: Dictionary[ShaderMaterial, bool] = {}
var _occhi: Vector3
var _largo: float = 1.0
var _attesa: float = 0.0
var _prua: float = INF
var _virata: float = 0.0
var _nodi: float = INF


func _init(vista: VistaMezzo) -> void:
	_vista = vista


## `occhi` nello spazio dell'aereo: quelli del pilota o del posto dove ci si siede
func accendi(occhi: Vector3) -> void:
	if accesa and occhi.is_equal_approx(_occhi):
		return
	spegni()
	accesa = true
	_occhi = occhi
	_largo = GRANDE if LARGHE.has(String(_vista.scheda.id)) else 1.0
	_scorri()


## veste ciò che sta attorno al pilota e non ha ancora la cabina. Si rifà ogni tanto: un colpo cambia la pelle di un pezzo, o
## mette al posto dell'aereo quello che ha perso un'ala, mentre si è seduti dentro
func _scorri() -> void:
	_attesa = OGNI
	var cabina: AABB = AABB(_occhi + SCATOLA.position * _largo, SCATOLA.size * _largo)
	for n: Node in _vista.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		if m.mesh == null:
			continue
		var da_qui: Transform3D = _dall_aereo(m)
		var arma: bool = String(m.name).begins_with("Canne")
		if not arma and not (da_qui * m.get_aabb()).intersects(cabina):
			continue
		var scatola: AABB = m.mesh.get_aabb()
		var canna: Vector4 = Vector4(scatola.position.z, scatola.size.z, 0.0, 1.0) if arma else Vector4.ZERO
		var occhi_qui: Vector3 = da_qui.affine_inverse() * _occhi
		if m.material_override != null:
			_vesti(m, -1, m.material_override as ShaderMaterial, occhi_qui, canna)
			continue
		for i: int in m.get_surface_override_material_count():
			_vesti(m, i, m.get_surface_override_material(i) as ShaderMaterial, occhi_qui, canna)


## la superficie `i` della maglia (-1: il materiale che le copre tutte) prende la copia con la cabina accesa
func _vesti(m: MeshInstance3D, i: int, prima: ShaderMaterial, occhi_qui: Vector3, canna: Vector4) -> void:
	if prima == null or prima.shader == null or _nostre.has(prima):
		return
	var vetro: bool = prima.shader.resource_path == Vestito.VETRO.resource_path
	if not vetro and not DIPINTI.has(prima.shader.resource_path):
		return
	var chiave: String = "%d|%s|%s" % [prima.get_instance_id(), occhi_qui.snappedf(0.001), canna.snappedf(0.001)]
	if not _copie.has(chiave):
		var c: ShaderMaterial = prima.duplicate() as ShaderMaterial
		if vetro:
			c.set_shader_parameter(&"dentro", 1.0)                 # il tettuccio si vede anche da sotto
		else:
			c.set_shader_parameter(&"abitacolo", Vector4(occhi_qui.x, occhi_qui.y, occhi_qui.z, _largo))
			c.set_shader_parameter(&"abitacolo_disegno", load(DISEGNO) as Texture2D)
			c.set_shader_parameter(&"canna", canna)
			var nazione: String = DatiAerei.di(_vista.scheda.id).get("nazione", "USA") if FileAccess.file_exists("res://dati/aerei/%s.json" % _vista.scheda.id) else "USA"
			c.set_shader_parameter(&"ab_interno", INTERNO.get(nazione, INTERNO["USA"]))
		_copie[chiave] = c
		_nostre[c] = true
	_metti(m, i, _copie[chiave])
	_messi.append([m, i, prima, _copie[chiave]])


static func _metti(m: MeshInstance3D, i: int, materiale: Material) -> void:
	if i < 0:
		m.material_override = materiale
	else:
		m.set_surface_override_material(i, materiale)


func spegni() -> void:
	if not accesa:
		return
	accesa = false
	for x: Array in _messi:
		if is_instance_valid(x[0]):
			var m: MeshInstance3D = x[0] as MeshInstance3D
			var i: int = x[1]
			var adesso: Material = m.material_override if i < 0 else m.get_surface_override_material(i)
			if adesso == x[3]:                                      # chi l'ha cambiato intanto (i danni) resta com'è
				_metti(m, i, x[2] as Material)
	# chi si fosse tenuto una copia (i danni la rimettono quando un aereo torna sano) non deve ritrovarci la cabina accesa
	for c: ShaderMaterial in _copie.values():
		c.set_shader_parameter(&"abitacolo", Vector4.ZERO)
		c.set_shader_parameter(&"dentro", 0.0)
		c.set_shader_parameter(&"canna", Vector4.ZERO)
	_messi.clear()
	_copie.clear()
	_nostre.clear()
	_prua = INF
	_nodi = INF


func _dall_aereo(m: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var n: Node = m
	while n != _vista and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## quanti materiali hanno la cabina accesa (per le prove)
func quanti() -> int:
	return _copie.size()


## gli strumenti: che cosa segnano adesso
func aggiorna(a: Aereo, delta: float) -> void:
	if not accesa:
		return
	_attesa -= delta
	if _attesa <= 0.0:
		_scorri()
	var v: Dictionary[StringName, Vector4] = valori(a, delta)
	for c: ShaderMaterial in _copie.values():
		for k: StringName in v:
			c.set_shader_parameter(k, v[k])


## volo_a: nodi, quota m, prua (0 = nord, + a destra), salita m/s. volo_b: giri, manetta, rollio, beccheggio. volo_c: benzina, virata
func valori(a: Aereo, delta: float) -> Dictionary[StringName, Vector4]:
	var f: Vector3 = a.avanti()
	var prua: float = atan2(f.x, -f.z)
	if delta > 0.0:
		var giro: float = 0.0 if _prua == INF else wrapf(prua - _prua, -PI, PI) / delta
		_virata = lerpf(_virata, clampf(giro, -0.5, 0.5), 1.0 - exp(-4.0 * delta))
		_prua = prua
	var nodi: float = a.vel.length() * NODI
	_nodi = nodi if _nodi == INF else lerpf(_nodi, nodi, 1.0 - exp(-6.0 * delta))      # le lancette hanno un peso
	var benzina: float = 1.0
	var serbatoio: Object = Sessione.partita.get(&"benzina") as Object if Sessione.partita != null else null
	if serbatoio != null and serbatoio.get(&"attiva"):
		benzina = serbatoio.get(&"livello")
	return {
		&"volo_a": Vector4(_nodi, maxf(0.0, a.pos.y), prua, a.vel.y),
		&"volo_b": Vector4(a.giri, a.comandi.manetta, a.bancata, asin(clampf(f.y, -1.0, 1.0))),
		&"volo_c": Vector4(benzina, _virata, 0.0, 0.0),
	}
