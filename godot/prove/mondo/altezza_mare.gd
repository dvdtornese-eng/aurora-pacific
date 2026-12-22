extends Node
## `Oceano.altezza(x, z)` (processore) contro la superficie dello shader (scheda). La scheda calcola con le stesse funzioni
## di onde.gdshaderinc dove finisce un punto del mare; il processore deve ritrovare quella quota. Mare calmo, mosso e
## temporale, in mare aperto e sopra una laguna finta, con l'origine della scena in due posti.
## Non è una prova di prove.sh (serve disegnare: con --headless non gira). Si lancia con entrambi i renderer:
##   cd godot; xvfb-run -a godot --path . --rendering-method forward_plus res://prove/mondo/altezza_mare.tscn
##   cd godot; xvfb-run -a godot --path . --rendering-method mobile res://prove/mondo/altezza_mare.tscn

const PUNTI := 128
const TETTO_CALMO := 0.06      # errore massimo ammesso in metri
const TETTO_AGITATO := 0.30
## centro e raggio della laguna finta (dentro, 3 m d'acqua; fuori, 60)
const LAGUNA := Vector2(3000.0, -2500.0)
const RAGGIO := 700.0
const CODICE := """
shader_type canvas_item;
render_mode blend_disabled;
#include "res://comune/aria.gdshaderinc"
#include "res://oceano/onde.gdshaderinc"
uniform vec2 punti[128];
uniform vec2 occhio;

void fragment() {
	vec2 p = punti[int(UV.x * 128.0)];
	float dist = length(p - occhio);
	vec3 s = onda_totale(p, dist, ampiezze(max(-leggi_fondale(p).x, 0.0), dist));
	int riga = int(UV.y * 3.0);
	float val = riga == 0 ? s.y : (riga == 1 ? s.x : s.z);
	float v = floor(clamp((val + 16.0) / 32.0, 0.0, 1.0) * 65535.0 + 0.5);
	COLOR = vec4(floor(v / 256.0) / 255.0, mod(v, 256.0) / 255.0, 0.0, 1.0);
}
"""


func _ready() -> void:
	Mondo.scorre = false
	_fondale_finto()
	var oceano := (load("res://oceano/oceano.tscn") as PackedScene).instantiate() as Oceano
	add_child(oceano)
	var camera := Camera3D.new()
	add_child(camera)
	oceano.imposta_camera(camera)
	await get_tree().process_frame

	var vista := SubViewport.new()
	vista.size = Vector2i(PUNTI, 3)
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	var rett := ColorRect.new()
	rett.size = Vector2(PUNTI, 3)
	var sh := Shader.new()
	sh.code = CODICE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rett.material = mat
	vista.add_child(rett)

	var dadi := RandomNumberGenerator.new()
	dadi.seed = 7
	var esito: int = 0
	for origine: Vector3 in [Vector3.ZERO, Vector3(4096.0, 0.0, -3072.0)]:
		for caso: Dictionary in [{"livello": 0.0, "tempo": 3.7, "centro": Vector2.ZERO}, {"livello": 3.0, "tempo": 41.3, "centro": Vector2.ZERO},
				{"livello": 2.0, "tempo": 123.4, "centro": LAGUNA + Vector2(RAGGIO, 0.0)}]:
			var centro: Vector2 = caso["centro"]
			Mondo.metti_origine(origine)
			Mondo.tempo = caso["tempo"]
			Mondo.imposta(11.0, caso["livello"])
			camera.position = Mondo.in_scena(Vector3(centro.x, 20.0, centro.y))
			var punti := PackedVector2Array()
			for i: int in PUNTI:
				# metà vicino (dove galleggiano le cose che si guardano), metà lontano
				var r: float = dadi.randf_range(5.0, 120.0) if i < PUNTI / 2 else dadi.randf_range(120.0, 1800.0)
				punti.append(centro + Vector2.from_angle(dadi.randf() * TAU) * r)
			for k: StringName in [&"spost0", &"spost1", &"onde_lato", &"onde_periodo", &"raggio_calmo", &"raggio_agitato", &"maglia_passo", &"maglia_m", &"maglia_raggio"]:
				mat.set_shader_parameter(k, oceano._mat.get_shader_parameter(k))
			mat.set_shader_parameter(&"punti", punti)
			mat.set_shader_parameter(&"occhio", centro)
			for i: int in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img: Image = vista.get_texture().get_image()
			var peggio: float = 0.0
			var somma: float = 0.0
			var alto: float = 0.0
			for i: int in PUNTI:
				var v := Vector3(_valore(img, i, 0), _valore(img, i, 1), _valore(img, i, 2))
				var cpu: float = oceano.altezza(punti[i].x + v.y, punti[i].y + v.z)
				var errore: float = absf(cpu - v.x)
				peggio = maxf(peggio, errore)
				somma += errore
				alto = maxf(alto, absf(v.x))
			var tetto: float = lerpf(TETTO_CALMO, TETTO_AGITATO, Mondo.tempesta())
			var bene: bool = peggio <= tetto and alto >= 0.2
			print("ALTEZZA %s origine %s livello %.0f: onda più alta %.2f m, errore medio %.3f m, massimo %.3f m (tetto %.2f) %s" % [
				RenderingServer.get_current_rendering_method(), origine, caso["livello"], alto, somma / PUNTI, peggio, tetto, "OK" if bene else "FALLITA"])
			if not bene:
				esito = 1
	Mondo.metti_origine(Vector3.ZERO)
	print("ALTEZZA: %s" % ("PASS" if esito == 0 else "FAIL"))
	get_tree().quit(esito)


## una laguna bassa nella mappa del progetto, per provare anche dove le onde si spengono
func _fondale_finto() -> void:
	var rett: Vector4 = ProjectSettings.get_setting("shader_globals/fondale_rettangolo")["value"]
	var quote: Vector2 = ProjectSettings.get_setting("shader_globals/fondale_quote")["value"]
	const N := 512
	var img := Image.create_empty(N, N, false, Image.FORMAT_RGBAH)
	for y: int in N:
		for x: int in N:
			var p := Vector2(rett.x + (x + 0.5) / N * rett.z, rett.y + (y + 0.5) / N * rett.w)
			var h: float = -3.0 if p.distance_to(LAGUNA) < RAGGIO else quote.x
			img.set_pixel(x, y, Color((h - quote.x) / (quote.y - quote.x), 1.0, 0.0, 1.0))
	Mondo.mappa(&"fondale_mappa", ImageTexture.create_from_image(img))


func _valore(img: Image, x: int, riga: int) -> float:
	var c: Color = img.get_pixel(x, riga)
	return float(roundi(c.r * 255.0) * 256 + roundi(c.g * 255.0)) / 65535.0 * 32.0 - 16.0
