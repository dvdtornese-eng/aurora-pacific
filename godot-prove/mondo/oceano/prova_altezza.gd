extends Node
## Controllo: `Oceano.altezza(x, z)` (processore) contro la superficie dello shader (scheda). La scheda calcola con le
## stesse funzioni di onde.gdshaderinc dove finisce un punto del mare; il processore deve ritrovare quella quota.
## Si usa (serve una scheda o llvmpipe, non --headless):
##   godot --path . --rendering-method forward_plus res://oceano/prova/prova_altezza.tscn [-- --fondale-finto]

const PUNTI := 128
const TETTO_CALMO := 0.06      # errore massimo ammesso in metri
const TETTO_AGITATO := 0.30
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
	var oceano := (load("res://oceano/oceano.tscn") as PackedScene).instantiate() as Oceano
	add_child(oceano)
	var camera := Camera3D.new()
	add_child(camera)
	# col fondale inventato si prova nella laguna, dove le onde si spengono sul basso
	var centro := Vector2(660, -1620) if "--fondale-finto" in OS.get_cmdline_user_args() else Vector2.ZERO
	camera.position = Vector3(centro.x, 20, centro.y)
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
	for caso: Dictionary in [{"livello": 0.0, "tempo": 3.7}, {"livello": 3.0, "tempo": 41.3}, {"livello": 2.0, "tempo": 123.4}]:
		Mondo.tempo = caso["tempo"]
		Mondo.imposta(11.0, caso["livello"])
		var punti := PackedVector2Array()
		for i: int in PUNTI:
			# metà vicino (dove galleggiano le cose che si guardano), metà lontano
			var r: float = dadi.randf_range(5.0, 120.0) if i < PUNTI / 2 else dadi.randf_range(120.0, 1800.0)
			punti.append(centro + Vector2.from_angle(dadi.randf() * TAU) * r)
		var lato: Dictionary = {&"punti": punti, &"occhio": centro}
		var d: DatiOnde = oceano._dati
		for k: StringName in [&"spost0", &"spost1", &"onde_lato", &"onde_periodo", &"raggio_calmo", &"raggio_agitato", &"maglia_passo", &"maglia_m", &"maglia_raggio"]:
			mat.set_shader_parameter(k, oceano._mat.get_shader_parameter(k))
		for k: StringName in lato:
			mat.set_shader_parameter(k, lato[k])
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
		print("ALTEZZA livello %.0f: onda più alta %.2f m, errore medio %.3f m, massimo %.3f m (tetto %.2f) %s" % [
			caso["livello"], alto, somma / PUNTI, peggio, tetto, "OK" if peggio <= tetto else "FALLITA"])
		if peggio > tetto or alto < 0.2:
			esito = 1
	get_tree().quit(esito)


func _valore(img: Image, x: int, riga: int) -> float:
	var c: Color = img.get_pixel(x, riga)
	return float(roundi(c.r * 255.0) * 256 + roundi(c.g * 255.0)) / 65535.0 * 32.0 - 16.0
