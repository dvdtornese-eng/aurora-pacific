extends Node
## Le insegne restano leggibili col sole sulla carlinga (23/12, Davide: «piccoli segni di riflesso»). Disegna gli aerei in virata col
## renderer del browser, coi riflessi e senza (lustro a 0), e misura sui punti dell'aereo: il contrasto di stelle, numeri e bordi che
## resta, e quanta lamiera diventa bianca. Esce con 1 se non va. Serve lo schermo, quindi non sta fra le prove di esegui.tscn:
##   SCENA=res://prove/modelli/controlla_insegne.tscn strumenti/mondo/scatta.sh --res 844x390 --profilo=web --mare=no

const AEREI: Array[StringName] = [&"p51", &"a6m", &"f4u"]
const PARTI: Array[float] = [0.0, 0.17, 0.33, 0.5, 0.67, 0.84]          ## punti della virata in cui si guarda
const CONTRASTO_MINIMO: float = 0.85                                   ## del contrasto delle scritte senza riflessi
const BIANCO_IN_PIU: float = 0.05                                      ## dei punti dell'aereo
## col sole basso davanti (op1-m4, 23/12: ali tutte bianche, stelle sparite): sugli aerei blu il chiaro resta poco
const BLU: Array[StringName] = [&"f4f", &"f4u"]
const CHIARO: float = 0.62                                             ## luminanza da cui un punto è «quasi bianco»
const CHIARO_AL_PIU: float = 0.40                                      ## dei punti dell'aereo (con le ali bianche era oltre 0,6)

var _male: int = 0


func _ready() -> void:
	var profilo: ProfiloGrafico = load("res://profili/web.tres") as ProfiloGrafico
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("grafica/profilo", String(profilo.nome))
	Mondo.scorre = false
	Risoluzione.viva = false
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	get_viewport().scaling_3d_scale = 1.0
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 38.0
	camera.far = 80000.0
	var cielo: Node = (load("res://cielo/cielo.tscn") as PackedScene).instantiate()
	add_child(cielo)
	cielo.call(&"imposta_profilo", profilo)
	cielo.call(&"imposta_camera", camera)
	Mondo.tempo = 30.0
	Mondo.imposta(9.5, 0.0, 0.0)
	for tipo: StringName in AEREI:
		await _un_aereo(tipo, profilo, camera)
	for tipo: StringName in BLU:
		await _sole_davanti(tipo, profilo, camera)
	print("INSEGNE: ", "PASS" if _male == 0 else "FAIL (%d)" % _male)
	get_tree().quit(mini(_male, 1))


func _un_aereo(tipo: StringName, profilo: ProfiloGrafico, camera: Camera3D) -> void:
	var a := Aereo.new()
	a.id = 1
	a.tipo = tipo
	a.squadra = Mezzo.USA
	var avanti: Vector3 = Vector3(0.35, 0.0, -1.0).normalized()
	a.metti(Vector3(4000.0, 900.0, -3000.0), avanti, 110.0)
	a.giri = 0.8
	Mondo.metti_origine(a.pos)
	var giro := Node3D.new()
	add_child(giro)
	var palco := Node3D.new()
	giro.add_child(palco)
	palco.position = -Mondo.origine
	var v := VistaAereo.new()
	palco.add_child(v)
	v.prepara(a, profilo)
	for i: int in 60:
		v.disegna(1.0, 1.0 / 30.0)
	var perno: Vector3 = v.global_position
	giro.position = perno
	palco.position = -Mondo.origine - perno
	var lato: Vector3 = avanti.cross(Vector3.UP).normalized()
	camera.look_at_from_position(perno - avanti * 17.0 + Vector3.UP * 6.0 + lato * 3.0, perno + avanti, Vector3.UP)
	var lustri: Dictionary[ShaderMaterial, float] = {}
	for n: Node in v.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m != null and m.get_shader_parameter(&"lustro") != null:
				lustri[m] = float(m.get_shader_parameter(&"lustro"))
	var peggio_contrasto: float = 9.0
	var peggio_bianco: float = 0.0
	for t: float in PARTI:
		giro.basis = Basis(Vector3.UP, deg_to_rad(28.0) * sin(t * TAU - PI * 0.5)) * Basis(avanti, deg_to_rad(55.0) * sin(t * TAU))
		giro.visible = false
		var cielo_solo: Image = await _scatto()
		giro.visible = true
		for m: ShaderMaterial in lustri:
			m.set_shader_parameter(&"lustro", 0.0)
		var senza: Image = await _scatto()
		for m: ShaderMaterial in lustri:
			m.set_shader_parameter(&"lustro", lustri[m])
		var con: Image = await _scatto()
		var r: Vector2 = _misura(cielo_solo, senza, con)
		peggio_contrasto = minf(peggio_contrasto, r.x)
		peggio_bianco = maxf(peggio_bianco, r.y)
	var va: bool = peggio_contrasto >= CONTRASTO_MINIMO and peggio_bianco <= BIANCO_IN_PIU
	_male += 0 if va else 1
	print("INSEGNE %s: contrasto delle scritte %.2f (almeno %.2f), bianco in più %.1f%% (al più %.0f%%) %s" % [
		tipo, peggio_contrasto, CONTRASTO_MINIMO, peggio_bianco * 100.0, BIANCO_IN_PIU * 100.0, "ok" if va else "NO"])
	giro.free()


func _sole_davanti(tipo: StringName, profilo: ProfiloGrafico, camera: Camera3D) -> void:
	Mondo.imposta(16.67, 0.4, 0.15)
	var s: Vector3 = Mondo.direzione_sole()
	var avanti: Vector3 = Vector3(s.x, 0.0, s.z).normalized()
	var a := Aereo.new()
	a.id = 1
	a.tipo = tipo
	a.squadra = Mezzo.USA
	a.metti(Vector3(4000.0, 3500.0, -3000.0), avanti, 105.0)
	a.giri = 0.8
	Mondo.metti_origine(a.pos)
	var palco := Node3D.new()
	add_child(palco)
	palco.position = -Mondo.origine
	var v := VistaAereo.new()
	palco.add_child(v)
	v.prepara(a, profilo)
	for i: int in 60:
		v.disegna(1.0, 1.0 / 30.0)
	var perno: Vector3 = v.global_position
	var peggio: float = 0.0
	for su: float in [3.0, 6.0]:
		camera.look_at_from_position(perno - avanti * 17.0 + Vector3.UP * su, perno + avanti * 6.0, Vector3.UP)
		v.visible = false
		var cielo: Image = await _scatto()
		v.visible = true
		var con: Image = await _scatto()
		var punti: int = 0
		var chiari: int = 0
		for y: int in con.get_height():
			for x: int in con.get_width():
				var c: float = con.get_pixel(x, y).get_luminance()
				if absf(c - cielo.get_pixel(x, y).get_luminance()) < 0.03:
					continue
				punti += 1
				chiari += 1 if c > CHIARO else 0
		peggio = maxf(peggio, float(chiari) / maxf(punti, 1))
	var va: bool = peggio <= CHIARO_AL_PIU
	_male += 0 if va else 1
	print("INSEGNE %s col sole davanti: quasi bianco %.1f%% (al più %.0f%%) %s" % [tipo, peggio * 100.0, CHIARO_AL_PIU * 100.0, "ok" if va else "NO"])
	palco.free()


func _scatto() -> Image:
	for i: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


## x = contrasto rimasto sui bordi delle scritte (1 = come senza riflessi), y = parte dell'aereo diventata bianca
func _misura(cielo: Image, senza: Image, con: Image) -> Vector2:
	var prima: float = 0.0
	var dopo: float = 0.0
	var punti: int = 0
	var bianchi: int = 0
	for y: int in senza.get_height():
		for x: int in senza.get_width() - 1:
			var a: float = senza.get_pixel(x, y).get_luminance()
			var b: float = senza.get_pixel(x + 1, y).get_luminance()
			# solo dentro l'aereo, tutti e due i punti: il suo contorno contro il cielo non è una scritta
			if absf(a - cielo.get_pixel(x, y).get_luminance()) < 0.03 or absf(b - cielo.get_pixel(x + 1, y).get_luminance()) < 0.03:
				continue
			var c: float = con.get_pixel(x, y).get_luminance()
			punti += 1
			bianchi += 1 if c > 0.93 and a <= 0.93 else 0
			if absf(a - b) > 0.12:
				prima += absf(a - b)
				dopo += absf(c - con.get_pixel(x + 1, y).get_luminance())
	return Vector2(dopo / maxf(prima, 1e-6), float(bianchi) / maxf(punti, 1))
