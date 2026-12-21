class_name Palco
extends Node3D
## Lo sfondo delle prove: cielo, sole, mare o terra. Serve solo a guardare gli effetti con la luce giusta: nel gioco mare,
## cielo e isole sono quelli del progetto «mondo». Legge il colore dell'aria dallo stesso file (comune/aria.gdshaderinc).

enum Suolo { MARE, TERRA, NIENTE }

@export var suolo: Suolo = Suolo.MARE

var sole: DirectionalLight3D
var ambiente: Environment
var _piano: MeshInstance3D


func _init() -> void:
	var cielo := ShaderMaterial.new()
	cielo.shader = load("res://prove/palco_cielo.gdshader")
	var volta := Sky.new()
	volta.sky_material = cielo
	volta.radiance_size = Sky.RADIANCE_SIZE_128
	volta.process_mode = Sky.PROCESS_MODE_QUALITY
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = volta
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ambiente.tonemap_mode = Environment.TONE_MAPPER_AGX
	var w := WorldEnvironment.new()
	w.environment = ambiente
	add_child(w)
	sole = DirectionalLight3D.new()
	sole.light_energy = 2.0
	add_child(sole)
	_piano = MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = Vector2(40000.0, 40000.0)
	m.subdivide_width = 40
	m.subdivide_depth = 40
	_piano.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = load("res://prove/palco_suolo.gdshader")
	_piano.material_override = mat
	add_child(_piano)


func _ready() -> void:
	Mondo.cambiato.connect(aggiorna)
	aggiorna()


func imposta_suolo(quale: Suolo) -> void:
	suolo = quale
	_piano.visible = suolo != Suolo.NIENTE
	(_piano.material_override as ShaderMaterial).set_shader_parameter(&"terra", 1.0 if suolo == Suolo.TERRA else 0.0)


func imposta_profilo(p: ProfiloGrafico) -> void:
	# bagliore sobrio: gli effetti devono reggere anche senza
	ambiente.glow_enabled = p.bagliore
	ambiente.glow_intensity = 0.55
	ambiente.glow_bloom = 0.0
	ambiente.glow_hdr_threshold = 1.0
	ambiente.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE


func aggiorna() -> void:
	var d: Vector3 = Mondo.direzione_sole()
	sole.look_at_from_position(d * 100.0, Vector3.ZERO, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
	# il colore del sole con l'altezza: bianco caldo a mezzogiorno, arancio basso, quasi niente di notte
	var alto: float = smoothstep(0.05, 0.6, d.y)
	var c := Vector3(2.6, 1.35, 0.55).lerp(Vector3(2.6, 2.45, 2.2), alto) * (1.0 - 0.985 * Mondo.buio()) * (1.0 - 0.75 * Mondo.tempesta())
	RenderingServer.global_shader_parameter_set(&"sole_colore", c)
	var forza: float = maxf(c.x, maxf(c.y, c.z))
	sole.light_color = Color(c.x / forza, c.y / forza, c.z / forza).linear_to_srgb()
	sole.light_energy = forza
