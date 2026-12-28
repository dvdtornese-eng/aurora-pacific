class_name Chiazze
extends Node3D
## Ciò che uno scoppio lascia sul mare e sulla terra: schiuma che si apre e svanisce, carburante, suolo bruciato.
## Due disegni soli (uno per il mare, uno per la terra), ognuno un anello di posti: la chiazza nuova prende il posto della più vecchia.
##   sul_mare(pos, raggio, secondi, olio)     olio 0..1: quanto è carburante e non solo schiuma
##   sulla_terra(pos, raggio, forza, isole)   isole sa dire la quota del suolo: la chiazza si appoggia lì
##   metti_oceano(oceano), svuota(), imposta_profilo(p)
##   prendi_onde(materiale)                   dà a un altro disegno che galleggia (le scie) le onde del mare che si vede
## Posizioni in coordinate VERE.

## tenuto in memoria con lo script: liberato alla chiusura della scena, il programma della scheda si rifà in volo
const SHADER_MARE: Shader = preload("res://effetti/chiazze/chiazze_mare.gdshader")
const SHADER_TERRA: Shader = preload("res://effetti/chiazze/chiazze_terra.gdshader")
const MARE_PC: int = 20
const MARE_TELEFONO: int = 10
const TERRA_PC: int = 40
const TERRA_TELEFONO: int = 20
const RESTA: float = 1200.0              ## s: la terra bruciata resta per tutta la missione, finché c'è posto
const PENDENZA: float = 0.9              ## oltre, il fianco è troppo ripido per appoggiarci un piano
const DALLE_ONDE: Array[StringName] = [&"spost0", &"spost1", &"onde_lato", &"onde_periodo", &"raggio_calmo", &"raggio_agitato",
	&"maglia_passo", &"maglia_m", &"maglia_raggio", &"schiuma_trama"]

class Disegno:
	var nodo: MultiMeshInstance3D
	var mm: MultiMesh
	var materiale: ShaderMaterial
	var prossima: int = 0
	var vive: PackedFloat64Array = []     ## ora del mondo in cui ogni posto torna vuoto

var mare: Disegno
var terra: Disegno
var _oceano: Node


func _init() -> void:
	mare = _disegno(SHADER_MARE, MARE_PC, 24, -1)
	terra = _disegno(SHADER_TERRA, TERRA_PC, 1, -2)
	var trama: Texture2D = load("res://oceano/dati/schiuma.png")
	mare.materiale.set_shader_parameter(&"schiuma_trama", trama)
	terra.materiale.set_shader_parameter(&"trama", trama)


func imposta_profilo(p: ProfiloGrafico) -> void:
	var telefono: bool = p.leggero()
	_posti(mare, MARE_TELEFONO if telefono else MARE_PC)
	_posti(terra, TERRA_TELEFONO if telefono else TERRA_PC)


func metti_oceano(oceano: Node) -> void:
	_oceano = oceano


# le onde sono quelle del mare che si vede: stesse tabelle, stessi numeri. Si rileggono a ogni chiazza, perché cambiando profilo
# grafico il mare rifà i suoi materiali. Senza mare le chiazze stanno piatte
func prendi_onde(materiale: ShaderMaterial) -> void:
	materiale.set_shader_parameter(&"onde", false)
	if _oceano == null or not is_instance_valid(_oceano):
		return
	for n: Node in _oceano.get_children():
		var m: ShaderMaterial = (n as MeshInstance3D).material_override as ShaderMaterial if n is MeshInstance3D else null
		if m != null and m.get_shader_parameter(&"spost0") != null:
			for nome: StringName in DALLE_ONDE:
				materiale.set_shader_parameter(nome, m.get_shader_parameter(nome))
			materiale.set_shader_parameter(&"onde", true)
			return


func svuota() -> void:
	for d: Disegno in [mare, terra]:
		_posti(d, d.mm.instance_count)


func quante() -> int:
	var n: int = 0
	for d: Disegno in [mare, terra]:
		for fine: float in d.vive:
			n += int(fine > Mondo.tempo)
	return n


func sul_mare(pos: Vector3, raggio: float, secondi: float, olio: float = 0.0) -> void:
	prendi_onde(mare.materiale)
	_scrivi(mare, Transform3D(Basis.from_scale(Vector3.ONE * raggio), Vector3(pos.x, 0.0, pos.z)), secondi, clampf(olio, 0.0, 1.0))


func sulla_terra(pos: Vector3, raggio: float, forza: float, isole: Node = null) -> void:
	var base: Basis = Basis.IDENTITY
	var centro: Vector3 = pos
	if isole != null and isole.has_method(&"quota"):
		# il piano che passa per il suolo ai quattro lati: su una pista è piatto, su una duna segue la duna
		var e: float = float(isole.call(&"quota", pos.x + raggio * 0.7, pos.z))
		var o: float = float(isole.call(&"quota", pos.x - raggio * 0.7, pos.z))
		var n: float = float(isole.call(&"quota", pos.x, pos.z - raggio * 0.7))
		var s: float = float(isole.call(&"quota", pos.x, pos.z + raggio * 0.7))
		var qui: float = float(isole.call(&"quota", pos.x, pos.z))
		if minf(minf(e, o), minf(n, s)) < -0.3 or maxf(absf(e - o), absf(n - s)) > PENDENZA * 1.4 * raggio:
			raggio *= 0.45                    # riva o scarpata: una macchia piccola non resta sospesa
		centro.y = maxf(qui, (e + o + n + s) * 0.25)
		var x := Vector3(1.4 * raggio, e - o, 0.0).normalized()
		var z := Vector3(0.0, s - n, 1.4 * raggio).normalized()
		base = Basis(x, z.cross(x).normalized(), z)
	_scrivi(terra, Transform3D(base.scaled_local(Vector3.ONE * raggio), centro), RESTA, clampf(forza, 0.0, 1.0))


func _scrivi(d: Disegno, posa: Transform3D, secondi: float, quanto: float) -> void:
	var i: int = d.prossima
	d.prossima = (i + 1) % d.mm.instance_count
	d.vive[i] = Mondo.tempo + secondi
	d.mm.set_instance_transform(i, posa)
	d.mm.set_instance_custom_data(i, liberi(Mondo.tempo, secondi, quanto))
	d.nodo.visible = true


## i dati liberi di una chiazza, come li leggono i due shader
static func liberi(nata: float, secondi: float, quanto: float) -> Color:
	var ora: Vector2 = SediciBit.ora(nata)
	return Color(ora.x, ora.y, secondi, quanto)


func _process(_delta: float) -> void:
	# niente di vivo, niente chiamata di disegno
	for d: Disegno in [mare, terra]:
		if d.nodo.visible:
			var viva: bool = false
			for fine: float in d.vive:
				viva = viva or fine > Mondo.tempo
			d.nodo.visible = viva


func _posti(d: Disegno, quanti: int) -> void:
	d.mm.instance_count = 0
	d.mm.instance_count = quanti
	d.vive.resize(quanti)
	d.vive.fill(-1.0)
	d.prossima = 0
	for i: int in quanti:
		d.mm.set_instance_transform(i, Traccianti.NIENTE)
		d.mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	d.nodo.visible = false


func _disegno(shader: Shader, quanti: int, passi: int, ordine: int) -> Disegno:
	var d := Disegno.new()
	d.materiale = ShaderMaterial.new()
	d.materiale.shader = shader
	d.materiale.render_priority = ordine       # prima del fumo e del fuoco, che ci stanno sopra
	var maglia := PlaneMesh.new()
	maglia.size = Vector2(2.0, 2.0)
	maglia.subdivide_width = passi - 1
	maglia.subdivide_depth = passi - 1
	d.mm = MultiMesh.new()
	d.mm.transform_format = MultiMesh.TRANSFORM_3D
	d.mm.use_custom_data = true
	d.mm.mesh = maglia
	d.nodo = MultiMeshInstance3D.new()
	d.nodo.multimesh = d.mm
	d.nodo.material_override = d.materiale
	d.nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# i vertici li sposta lo shader: la scatola è tutto il teatro
	d.nodo.custom_aabb = AABB(Vector3(-60000.0, -500.0, -60000.0), Vector3(120000.0, 4000.0, 120000.0))
	add_child(d.nodo)
	_posti(d, quanti)
	return d
