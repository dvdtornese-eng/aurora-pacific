class_name DanniVisibili
extends RefCounted
## I danni che si vedono sull'aereo: fori, squarci, graffi, olio, bruciature a zone, ali e coda che mancano. Non decide niente: scrive
## quello che la simulazione ha già deciso. Chi non è mai stato colpito resta col materiale dei mezzi e non costa niente.
##   colpo(v, locale, verso, grosso)      un proiettile, coordinate del modello che si vede
##   olio(v), brucia(v, zona, quanto)     zone: motore, ala_sx, ala_dx, fusoliera, coda. Il fuoco si allarga da solo in BRUCIA_IN secondi
##   non_brucia(v)                        il fuoco si è spento: resta quello che è già annerito
##   perdi(v, pezzi) -> maschera          toglie dei pezzi: l'aereo diventa la maglia dei rottami senza di loro
##   restano(chi, tipo), fotogramma(), svuota()
## I numeri stanno in una tessitura comune a tutti gli aerei, una riga ciascuno: si riscrive solo quando arriva un colpo.
## È a virgola mobile CORTA (16 bit) apposta: con quella lunga, dove il telefono usa OpenGL e non la sa sfumare, Godot converte l'immagine sotto
## il naso; al secondo aggiornamento il formato non torna più e i danni restano fermi. Corta vuol dire interi esatti solo fino a 2048: per questo le
## maschere sono a pezzi di 8 bit e i tempi in due parti.

const FERITA: Shader = preload("res://effetti/danni/ferita.gdshader")     ## presi con lo script, non al primo colpo (vedi Rottami.SHADER)
const MONCO: Shader = preload("res://effetti/rottami/monco.gdshader")
const COLPI_MAX: int = 24
const RIGHE: int = 64
const LARGO: int = 88                     ## 48 punti dei colpi, 32 celle, 8 delle bruciature: vedi danni.gdshaderinc
const CELLE: int = COLPI_MAX * 2
const ZONE_DA: int = CELLE + 32
const GIRO: float = 16.0                  ## s: i tempi sono «quanti giri» più il resto
const BRUCIA_IN: float = 7.0              ## s, come in danni.gdshaderinc
enum Segno { FORO, SQUARCIO, GRAFFIO, OLIO }
const ZONE: Array[StringName] = [&"motore", &"ala_sx", &"ala_dx", &"fusoliera", &"coda"]
## parti del modello che prendono il materiale dei danni; le altre (elica, vetro, carrello) restano com'erano
const PELLE: Array[String] = ["Corpo", "Alettone_sx", "Alettone_dx", "Flap_sx", "Flap_dx", "Freno_sx", "Freno_dx", "Equilibratore", "Timone", "Timone_2"]

class Ferito:
	extends RefCounted
	var vista: VistaMezzo
	var tipo: Rottami.Tipo
	var riga: int = -1
	var colpi: Array[Dictionary] = []
	var quanti: int = 0
	var da: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	var a: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	var quando: PackedFloat32Array = [-1000.0, -1000.0, -1000.0, -1000.0, -1000.0]
	var vestiti: Array[MeshInstance3D] = []
	var prima: Array[Material] = []
	var nascosti: Array[Node3D] = []
	var monco: MeshInstance3D
	var restano: int = 0

var _feriti: Dictionary[int, Ferito] = {}
var _immagine: Image = Image.create_empty(LARGO, RIGHE, false, Image.FORMAT_RGBAH)
var _tessitura: ImageTexture
var _libere: Array[int] = []
var _materiali: Dictionary[String, ShaderMaterial] = {}
var _da_caricare: bool = false
## le maglie su cui si cercano i punti colpiti, per percorso. Sono di tutti: costano 30-60 ms l'una (tre o quattro volte tanto sul
## telefono), si fanno all'inizio della missione e restano per quella dopo
static var _triangoli: Dictionary[String, TriangleMesh] = {}


func _init() -> void:
	_tessitura = ImageTexture.create_from_image(_immagine)
	for i: int in RIGHE:
		_libere.append(RIGHE - 1 - i)


func imposta_profilo(_p: ProfiloGrafico) -> void:
	svuota()
	_materiali.clear()


func svuota() -> void:
	for chi: int in _feriti.keys():
		_guarisci(chi)


func quanti() -> int:
	return _feriti.size()


## una volta per fotogramma: dimentica gli aerei che non ci sono più e manda alla scheda i numeri nuovi
func fotogramma() -> void:
	for chi: int in _feriti.keys():
		if not is_instance_valid(_feriti[chi].vista) or _feriti[chi].vista.is_queued_for_deletion():
			_guarisci(chi)
	if _da_caricare:
		_da_caricare = false
		_tessitura.update(_immagine)


## prepara la maglia su cui si cercano i punti colpiti: si chiama quando l'aereo compare, se non l'ha già fatto `prepara_maglie`
func conosci(t: Rottami.Tipo) -> void:
	if t != null and not _triangoli.has(t.maglia.resource_path):
		_triangoli[t.maglia.resource_path] = t.maglia.generate_triangle_mesh()


## tutte le maglie di una missione, anche quelle delle ondate che arrivano dopo; quelle che non servono più si lasciano andare
static func prepara_maglie(vie: PackedStringArray) -> void:
	for via: String in _triangoli.keys():
		if not via in vie:
			_triangoli.erase(via)
	for via: String in vie:
		if not _triangoli.has(via) and ResourceLoader.exists(via):
			_triangoli[via] = (load(via) as ArrayMesh).generate_triangle_mesh()


static func pronta(via: String) -> bool:
	return _triangoli.has(via)


func colpo(v: VistaMezzo, t: Rottami.Tipo, locale: Vector3, verso: Vector3, grosso: bool) -> bool:
	var f: Ferito = _ferito(v, t)
	if f == null:
		return false
	var preso: Dictionary = trova_pelle(t, locale, verso)
	if preso.is_empty():
		return false
	var p: Vector3 = preso["punto"]
	var n: Vector3 = preso["normale"]
	var s: float = _caso(p, f.quanti)
	if grosso:
		_segna(f, p, n, lerpf(0.17, 0.27, s), Segno.SQUARCIO)
	elif absf(n.dot(verso)) < 0.3:
		_segna(f, p, n, lerpf(0.06, 0.09, s), Segno.GRAFFIO)
	else:
		_segna(f, p, n, lerpf(0.045, 0.07, s), Segno.FORO)
		# un colpo dei conti ne vale più d'uno vero: ne arriva un altro lì accanto
		var fianco: Vector3 = verso.cross(Vector3.UP if absf(verso.y) < 0.9 else Vector3.RIGHT).normalized().rotated(verso, s * TAU)
		var altro: Dictionary = trova_pelle(t, locale + fianco * lerpf(0.18, 0.5, _caso(p, f.quanti + 7)), verso)
		if not altro.is_empty():
			_segna(f, altro["punto"], altro["normale"], lerpf(0.04, 0.06, s), Segno.FORO)
	_scrivi_colpi(f)
	return true


## l'olio che esce dal cofano e il vento stende all'indietro, sui due fianchi
func olio(v: VistaMezzo, t: Rottami.Tipo, qui: Vector3 = Vector3.ZERO) -> void:
	var f: Ferito = _ferito(v, t)
	if f == null or f.colpi.any(func(c: Dictionary) -> bool: return c["tipo"] == Segno.OLIO):
		return
	var motore: Vector3 = SulModello.motore(v, qui)
	var gondola: float = 0.0
	for i: int in v.scheda.punti.get(&"eliche", []).size():
		var elica: float = v.scheda.punto(&"eliche", i).x
		if absf(elica - motore.x) < absf(gondola - motore.x):
			gondola = elica
	var su: bool = absf(gondola) > 1.0          # un bimotore: si sporca la gondola, da sopra
	for lato: float in [0.0] if su else [-1.0, 1.0]:
		var preso: Dictionary = trova_pelle(t, Vector3(gondola + lato * 0.7, motore.y + 0.35, motore.z + 0.25), Vector3(-lato, -1.0 if su else -0.35, 0.0).normalized())
		if not preso.is_empty():
			_segna(f, preso["punto"], preso["normale"], 0.11, Segno.OLIO)
	_scrivi_colpi(f)


func brucia(v: VistaMezzo, t: Rottami.Tipo, zona: StringName, quanto: float) -> void:
	var i: int = ZONE.find(zona)
	var f: Ferito = _ferito(v, t)
	if f == null or i < 0 or quanto <= f.a[i] + 0.01:
		return
	f.da[i] = _ora(f, i)
	f.a[i] = clampf(quanto, 0.0, 1.0)
	f.quando[i] = Mondo.tempo
	_scrivi_zone(f)


func non_brucia(v: VistaMezzo) -> void:
	var f: Ferito = _feriti.get(v.mezzo.id) if v != null else null
	if f == null:
		return
	for i: int in ZONE.size():
		f.da[i] = _ora(f, i)
		f.a[i] = f.da[i]
	_scrivi_zone(f)


## quanto è bruciata una zona adesso (la stessa curva dello shader)
func _ora(f: Ferito, i: int) -> float:
	return lerpf(f.da[i], f.a[i], smoothstep(0.0, BRUCIA_IN, Mondo.tempo - f.quando[i]))


func bruciato(chi: int, zona: StringName) -> float:
	return _ora(_feriti[chi], ZONE.find(zona)) if _feriti.has(chi) else 0.0


## i pezzi ancora attaccati a un aereo
func restano(chi: int, t: Rottami.Tipo) -> int:
	return _feriti[chi].restano if _feriti.has(chi) and _feriti[chi].monco != null else t.tutti()


func perdi(v: VistaMezzo, t: Rottami.Tipo, pezzi: PackedStringArray) -> int:
	var f: Ferito = _ferito(v, t)
	if f == null:
		return 0
	var via: int = t.maschera(pezzi) & restano(v.mezzo.id, t)
	if via == 0:
		return 0
	if f.monco == null:
		_fai_monco(f)
	f.restano &= ~via
	f.monco.set_instance_shader_parameter(&"restano", f.restano)
	for lato: String in ["sx", "dx"]:
		if pezzi.has("radice_" + lato):          # se ne va anche la gamba del carrello che ci stava dentro
			_nascondi(f, ["Carrello_" + lato, "Portello_" + lato])
	return via


func _fai_monco(f: Ferito) -> void:
	f.monco = MeshInstance3D.new()
	f.monco.name = "Monco"
	f.monco.mesh = f.tipo.maglia
	f.monco.material_override = _materiale(f.tipo, &"monco", f.tipo.vernice, Transform3D.IDENTITY)
	f.restano = f.tipo.tutti() & ~f.tipo.maschera(["elica"])         # l'elica vera continua a girare
	f.vista.add_child(f.monco)
	f.monco.set_instance_shader_parameter(&"riga", f.riga)
	_nascondi(f, PELLE)
	for n: Node in f.vista.find_children("*", "MeshInstance3D", true, false):   # canne, cupole di metallo e portelli del vano sono nella maglia tagliata
		var nome: String = n.name
		if (nome.begins_with("Canne_") or nome.ends_with("_ferro") or nome.begins_with("Vano")) and (n as Node3D).visible:
			(n as Node3D).visible = false
			f.nascosti.append(n as Node3D)
	var lontano: Node = f.vista.find_child("Lontano", true, false)
	if lontano is Node3D:
		(lontano as Node3D).visible = false
		f.nascosti.append(lontano as Node3D)


func _nascondi(f: Ferito, nomi: Array) -> void:
	for nome: String in nomi:
		var n: Node3D = f.vista.find_child(nome, true, false) as Node3D
		if n != null and n.visible:
			n.visible = false
			f.nascosti.append(n)


## il punto della pelle preso da un colpo che va in `verso`: {punto, normale}, vuoto se non prende niente
func trova_pelle(t: Rottami.Tipo, locale: Vector3, verso: Vector3) -> Dictionary:
	conosci(t)
	var r: Dictionary = _triangoli[t.maglia.resource_path].intersect_ray(locale - verso * 4.0, verso)
	if r.is_empty():
		return {}
	var n: Vector3 = (r["normal"] as Vector3).normalized()
	return {"punto": r["position"], "normale": n if n.dot(verso) < 0.0 else -n}


# ---------------------------------------------------------------- dentro

func _ferito(v: VistaMezzo, t: Rottami.Tipo) -> Ferito:
	if v == null or t == null:
		return null
	if _feriti.has(v.mezzo.id):
		return _feriti[v.mezzo.id]
	if _libere.is_empty():
		return null
	var f: Ferito = Ferito.new()
	f.vista = v
	f.tipo = t
	f.riga = _libere.pop_back()
	for x: int in LARGO:
		_immagine.set_pixel(x, f.riga, Color(0.0, 0.0, 0.0, 0.0))
	_feriti[v.mezzo.id] = f
	for quale: String in ["Vicino", "Lontano"]:
		var radice: Node = v.find_child(quale, true, false)
		if radice == null:
			continue
		for n: Node in radice.find_children("*", "MeshInstance3D", true, false):
			if quale == "Lontano" or String(n.name) in PELLE:
				_vesti(f, n as MeshInstance3D)
	_da_caricare = true
	return f


func _vesti(f: Ferito, n: MeshInstance3D) -> void:
	var suo: ShaderMaterial = n.get_surface_override_material(0) as ShaderMaterial
	if suo == null:
		return
	f.vestiti.append(n)
	f.prima.append(suo)
	n.set_surface_override_material(0, _materiale(f.tipo, n.name, suo, f.tipo.riposi.get(n.name, Transform3D.IDENTITY)))
	n.set_instance_shader_parameter(&"riga", f.riga)


## uno per parte e per modello: tutti gli aerei uguali lo dividono
func _materiale(t: Rottami.Tipo, parte: StringName, suo: ShaderMaterial, posa: Transform3D) -> ShaderMaterial:
	var chiave: String = "%s|%s|%d" % [t.id, parte, suo.get_instance_id()]
	if not _materiali.has(chiave):
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = MONCO if parte == &"monco" else FERITA
		Rottami.copia_vernice(suo, m)
		m.set_shader_parameter(&"aereo_da_maglia", Projection(posa))
		m.set_shader_parameter(&"dati", _tessitura)
		m.set_shader_parameter(&"zone", zone_di(t))
		_materiali[chiave] = m
	return _materiali[chiave]


## dove finisce il motore, dove cominciano le ali e la coda, dove prende fuoco un'ala: dai pezzi del modello
static func zone_di(t: Rottami.Tipo) -> Vector4:
	var ala: Vector3 = t.perni[t.nomi.find("radice_dx")]
	return Vector4((t.perni[t.nomi.find("motore_dx")].z + t.perni[t.nomi.find("muso")].z) * 0.5, ala.x * 0.6,
		(t.perni[t.nomi.find("fusoliera_dietro")].z + t.perni[t.nomi.find("tronco_di_coda")].z) * 0.5, ala.z + 0.4)


func _guarisci(chi: int) -> void:
	var f: Ferito = _feriti[chi]
	_feriti.erase(chi)
	_libere.append(f.riga)
	if not is_instance_valid(f.vista):
		return
	for i: int in f.vestiti.size():
		f.vestiti[i].set_surface_override_material(0, f.prima[i])
	for n: Node3D in f.nascosti:
		n.visible = true
	if f.monco != null:
		f.monco.queue_free()


static func _caso(p: Vector3, n: int) -> float:
	return clampf(fposmod(p.x * 12.9898 + p.y * 78.233 + p.z * 37.719 + float(n) * 0.6180339, 1.0), 0.001, 0.998)


func _segna(f: Ferito, p: Vector3, n: Vector3, raggio: float, tipo: Segno) -> void:
	var c: Dictionary = {"p": p, "n": n, "r": raggio, "tipo": tipo, "seme": _caso(p, f.quanti)}
	if f.colpi.size() < COLPI_MAX:
		f.colpi.append(c)
	else:
		f.colpi[f.quanti % COLPI_MAX] = c
	f.quanti += 1


## i colpi e le maschere delle celle: ogni punto dello schermo guarda solo i colpi della sua cella
func _scrivi_colpi(f: Ferito) -> void:
	var maschere: PackedInt32Array = []
	maschere.resize(32)
	for i: int in f.colpi.size():
		var c: Dictionary = f.colpi[i]
		var p: Vector3 = c["p"]
		var n: Vector3 = c["n"]
		var r: float = c["r"]
		_immagine.set_pixel(i * 2, f.riga, Color(p.x, p.y, p.z, r))
		_immagine.set_pixel(i * 2 + 1, f.riga, Color(n.x, n.y, n.z, float(c["tipo"]) + float(c["seme"])))
		var e: float = r * 7.5
		var dietro: float = r * 18.0 if c["tipo"] == Segno.OLIO else e
		for cz: int in range(clampi(int((p.z - e + 3.5) / 3.0), 0, 3), clampi(int((p.z + dietro + 3.5) / 3.0), 0, 3) + 1):
			for cx: int in range(clampi(int((p.x - e + 7.0) / 1.75), 0, 7), clampi(int((p.x + e + 7.0) / 1.75), 0, 7) + 1):
				maschere[cz * 8 + cx] |= 1 << i
	for k: int in 32:
		_immagine.set_pixel(CELLE + k, f.riga, Color(maschere[k] & 255, (maschere[k] >> 8) & 255, (maschere[k] >> 16) & 255, 0.0))
	_da_caricare = true


func _scrivi_zone(f: Ferito) -> void:
	var giri: PackedFloat32Array = []
	var resto: PackedFloat32Array = []
	for t: float in f.quando:
		giri.append(floorf(t / GIRO))
		resto.append(fposmod(t, GIRO))
	for k: int in 4:
		var v: PackedFloat32Array = [f.a, giri, resto, f.da][k]
		_immagine.set_pixel(ZONE_DA + k * 2, f.riga, Color(v[0], v[1], v[2], v[3]))
		_immagine.set_pixel(ZONE_DA + k * 2 + 1, f.riga, Color(v[4], 0.0, 0.0, 0.0))
	_da_caricare = true
