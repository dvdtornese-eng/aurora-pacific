extends Node3D
## Prova dei frantumi: F4U e Zero che esplodono, foto a 0,1 · 0,4 · 1,0 · 2,0 secondi, e i numeri:
##  - ogni triangolo della maglia appartiene a un solo pezzo e nessuno si è perso;
##  - la posizione calcolata in GDScript è la stessa della scheda (formula riletta bit per bit, e perni ritrovati
##    nella foto di un'esplosione vera, coi dati per istanza, anche dopo più di un'ora di gioco);
##  - un aereo (e cinque aerei) esplosi costano UNA chiamata di disegno.
## Esce con errore se qualcosa non torna.
##   CHI=danni strumenti/scatta.sh --res 960x540 --scena res://prove/rottami.tscn --profilo=high --foto=/tmp/fx-danni-foto
## Opzioni: --tipi=f4u,zero,fletcher   --senza-numeri

const ISTANTI: Array[float] = [0.1, 0.4, 1.0, 2.0]

var _opzioni: Dictionary[String, String] = {}
var _profilo: ProfiloGrafico
var _camera: Camera3D
var _palco: Palco
var _rottami: Rottami
var _errori: int = 0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	_palco = Palco.new()
	add_child(_palco)
	_palco.imposta_profilo(_profilo)
	_camera = Camera3D.new()
	_camera.far = 30000.0
	add_child(_camera)
	_camera.make_current()
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = _profilo.scala_3d
	vp.msaa_3d = Viewport.MSAA_2X if _profilo.antialias == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _profilo.antialias in [1, 3] else Viewport.SCREEN_SPACE_AA_DISABLED
	Mondo.scorre = false
	Mondo.tempo = 30.0
	Mondo.imposta(10.0, 0.0)
	_palco.imposta_suolo(Palco.Suolo.MARE)
	_rottami = Rottami.new()
	add_child(_rottami)
	_rottami.imposta_profilo(_profilo)
	print("RENDERER ", RenderingServer.get_current_rendering_method(), "  maglia ", "leggera" if _rottami.leggera else "piena")
	var tipi: PackedStringArray = _opzioni.get("tipi", "f4u,zero").split(",")
	if not _opzioni.has("senza-numeri"):
		for tipo: String in ["f4u", "zero", "fletcher"]:
			_triangoli(tipo)
		await _formula()
		await _perni_nella_foto()
		await _chiamate_di_disegno()
	for tipo: String in tipi:
		await _foto_esplosione(StringName(tipo))
	print("ERRORI ", _errori)
	get_tree().quit(1 if _errori > 0 else 0)


func _assetto() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(6), deg_to_rad(20), deg_to_rad(-14))), Vector3(0, 120, 0))


func _aspetta(quanti: int = 3) -> Image:
	for i: int in quanti:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _salva(nome: String) -> void:
	var img: Image = await _aspetta()
	if _opzioni.has("foto"):
		var via: String = _opzioni["foto"].path_join("%s-%s.png" % [nome, _profilo.nome])
		img.save_png(via)
		print("FOTO ", via)


func _controlla(cosa: String, va: bool) -> void:
	print("PROVA ", "ok    " if va else "ERRORE", "  ", cosa)
	if not va:
		_errori += 1


func _foto_esplosione(tipo: StringName) -> void:
	_rottami.svuota()
	Mondo.tempo = 30.0
	var tr: Transform3D = _assetto()
	if tipo == &"fletcher":
		tr = Transform3D(Basis(Vector3.UP, deg_to_rad(75)), Vector3(0, 4, 0))
	var vel: Vector3 = Vector3.ZERO if tipo == &"fletcher" else tr.basis * Vector3(0, 0, -12)
	_rottami.esplodi(tipo, tr, vel, 7)
	for t: float in ISTANTI:
		Mondo.tempo = 30.0 + t
		# la camera accompagna i pezzi
		var centro := Vector3.ZERO
		var n: int = _rottami.quanti_pezzi(tipo)
		var id: int = _rottami._prossimo - 1
		for i: int in n:
			centro += _rottami.posizione_pezzo(id, i, Mondo.tempo)
		centro /= float(n)
		var lontano: float = 0.0
		for i: int in n:
			lontano = maxf(lontano, _rottami.posizione_pezzo(id, i, Mondo.tempo).distance_to(centro))
		var d: float = clampf(lontano * 1.45, 17.0, 70.0)
		if tipo == &"fletcher":
			d = 130.0
		_camera.fov = 42.0
		_camera.look_at_from_position(centro + Vector3(-0.55, 0.45, 0.7).normalized() * d, centro, Vector3.UP)
		await _salva("%s-frantumi-%.1fs" % [tipo, t])


## ogni triangolo ha un pezzo (lo stesso nei tre vertici) e non se ne perde nessuno
func _triangoli(tipo: String) -> void:
	var scena: Node = (load("res://modelli/%s.glb" % tipo) as PackedScene).instantiate()
	var originali: int = ((scena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	scena.free()
	for coda: String in ["", "_leggero"]:
		var m := load(Rottami.MAGLIE % [tipo, coda]) as ArrayMesh
		var a: Array = m.surface_get_arrays(0)
		var c0: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var quanti: int = (m.get_meta("perni") as PackedVector3Array).size()
		var senza: int = 0
		var usati: Dictionary = {}
		for f: int in idx.size() / 3:
			var p: float = c0[idx[f * 3] * 4 + 3]
			if p != c0[idx[f * 3 + 1] * 4 + 3] or p != c0[idx[f * 3 + 2] * 4 + 3] or p < 0.0 or p >= quanti or p != floorf(p):
				senza += 1
			usati[int(p)] = true
		var tri: int = idx.size() / 3
		# la suddivisione aggiunge triangoli: l'area dei pezzi deve restare quella del modello (nessuna faccia persa)
		var interi: bool = tipo == "fletcher" or (coda == "_leggero" and tri > 2000) or (tri >= originali and tri == int(m.get_meta("triangoli_scelti")))
		_controlla("%s%s: %d pezzi, %d triangoli (modello %d), senza pezzo %d" % [tipo, coda, quanti, tri, originali, senza],
			senza == 0 and usati.size() == quanti and interi and quanti >= 12 and quanti <= 20)


## la stessa formula eseguita dalla scheda e da GDScript
func _formula() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(32, 3)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.transparent_bg = true
	add_child(sv)
	var tela := ColorRect.new()
	tela.size = Vector2(32, 3)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://prove/rottami_formula.gdshader")
	tela.material = mat
	sv.add_child(tela)
	var peggio: float = 0.0
	for giro: Array in [[0.1, 7], [0.4, 7], [1.0, 1999], [2.0, 523], [8.5, 64]]:
		var t: float = giro[0]
		var seme: int = giro[1]
		var perni := PackedVector3Array()
		var fuori := PackedVector3Array()
		var raggi := PackedFloat32Array()
		for i: int in 32:
			perni.append(Vector3(sin(i * 1.7) * 5.0, 100.0 + cos(i) * 2.0, sin(i * 0.9) * 4.0))
			fuori.append(Vector3(cos(i * 2.3), sin(i * 3.1) * 0.5, sin(i * 1.3)) * 3.0)
			raggi.append(0.3 + float(i % 7) * 0.35)
		var vel := Vector3(12.0, -3.0, -90.0)
		for k: Array in [["perni", perni], ["fuori", fuori], ["raggi", raggi], ["vel", vel], ["t", t], ["seme", seme], ["spinta", 1.0]]:
			mat.set_shader_parameter(k[0], k[1])
		for i: int in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = sv.get_texture().get_image()
		for i: int in 32:
			var cpu: Vector3 = perni[i] + Rottami.moto_pezzo(Rottami.seme_pezzo(seme, i), fuori[i], raggi[i], vel, 1.0, t)
			for c: int in 3:
				var col: Color = img.get_pixel(i, c)
				var byte: PackedByteArray = [col.r8, col.g8, col.b8, col.a8]
				peggio = maxf(peggio, absf(byte.decode_float(0) - cpu[c]))
	_controlla("formula GDScript = formula della scheda: scarto massimo %.5f m" % peggio, peggio < 0.02)
	sv.queue_free()


## esplosione vera (MultiMesh e dati per istanza), ogni pezzo ridotto a un puntino: si cercano i puntini nella foto
func _perni_nella_foto() -> void:
	var mondo := SubViewport.new()
	mondo.size = Vector2i(800, 800)
	mondo.own_world_3d = true
	mondo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(mondo)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	amb.environment = env
	mondo.add_child(amb)
	var r := Rottami.new()
	mondo.add_child(r)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 120.0
	cam.far = 2000.0
	mondo.add_child(cam)
	cam.make_current()
	# molto avanti nel tempo: se i dati per istanza perdessero precisione qui si vedrebbe
	var t0: float = 4321.37
	Mondo.tempo = t0
	var tr := Transform3D(Basis.from_euler(Vector3(0.1, 0.7, -0.3)), Vector3(300, 200, -450))
	var vel := Vector3(20, 2, -35)
	var id: int = r.esplodi(&"f4u", tr, vel, 1234)
	var seconda: int = r.esplodi(&"f4u", tr.translated(Vector3(25, 0, 10)), vel, 1999)
	var mat := (r._gruppi[&"f4u"]["nodo"] as MultiMeshInstance3D).material_override as ShaderMaterial
	mat.set_shader_parameter(&"solo_perni", 0.3)
	var piatto := Shader.new()
	piatto.code = mat.shader.code.replace("cull_disabled,", "cull_disabled, unshaded,").replace("	ALBEDO = alb;", "	ALBEDO = vec3(1.0);\n	alb = vec3(0.0);").replace("	FOG = v_aria;", "")
	mat.shader = piatto
	Mondo.tempo = t0 + 1.3
	var centro := Vector3.ZERO
	var n: int = r.quanti_pezzi(&"f4u")
	for i: int in n:
		centro += r.posizione_pezzo(id, i, Mondo.tempo)
	centro /= float(n)
	cam.look_at_from_position(centro + Vector3(0, 500, 0), centro, Vector3.FORWARD)
	for i: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = mondo.get_texture().get_image()
	var accesi: Array[Vector2] = []
	for y: int in img.get_height():
		for x: int in img.get_width():
			if img.get_pixel(x, y).r > 0.3:
				accesi.append(Vector2(x + 0.5, y + 0.5))
	var peggio: float = 0.0
	var visti: int = 0
	var fuori_quadro: int = 0
	for e: int in [id, seconda]:
		for i: int in n:
			var s: Vector2 = cam.unproject_position(r.posizione_pezzo(e, i, Mondo.tempo))
			if not Rect2(10, 10, 780, 780).has_point(s):
				fuori_quadro += 1
				continue
			var vicino: float = INF
			for p: Vector2 in accesi:
				vicino = minf(vicino, p.distance_to(s))
			# il puntino rimpicciolito è largo circa 0,3 volte il pezzo vero: oltre quello è errore
			var raggio: float = (r._gruppi[&"f4u"]["raggi"] as PackedFloat32Array)[i]
			peggio = maxf(peggio, vicino * cam.size / 800.0 - raggio * 0.3)
			visti += 1
	_controlla("perni ritrovati nella foto a t0 + 1,3 s (t0 = %.0f s): %d su %d, scarto oltre la sagoma %.2f m" % [t0, visti, visti + fuori_quadro, maxf(peggio, 0.0)],
		visti >= n and accesi.size() > 10 and peggio < 0.5)
	mondo.queue_free()
	Mondo.tempo = 30.0


func _chiamate_di_disegno() -> void:
	Mondo.tempo = 30.0
	_camera.look_at_from_position(Vector3(-30, 140, 45), Vector3(0, 115, 0), Vector3.UP)
	_rottami.svuota()
	await _aspetta()
	var base: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var tri_base: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	_rottami.esplodi(&"f4u", _assetto(), Vector3.ZERO, 1)
	Mondo.tempo = 30.5
	await _aspetta()
	var una: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var tri_una: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	for i: int in 3:
		_rottami.esplodi(&"f4u", _assetto().translated(Vector3(i * 6 - 6, 0, -8)), Vector3.ZERO, 2 + i)
	Mondo.tempo = 31.0
	await _aspetta()
	var quattro: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_controlla("chiamate di disegno: senza %d, un'esplosione %d, quattro %d; triangoli di un'esplosione %d" % [base, una, quattro, tri_una - tri_base],
		una == base + 1 and quattro == base + 1)
	Mondo.tempo = 30.0 + 60.0
	await _aspetta()
	_controlla("dopo la vita dei pezzi non si disegna più niente", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)) == base)
	_rottami.svuota()
