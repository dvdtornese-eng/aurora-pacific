extends Prova
## Il sole guardato in faccia (cielo/abbaglio.gd): un solo disegno; forte guardandolo, debole sul bordo, niente oltre i 25 gradi e
## di spalle; niente dietro un'isola, una nuvola o un'ala, di notte, col coperto e in tempesta. E `ambiente.sole_max`: il sole
## disegnato non sale oltre, ed è ancora pieno giorno.

const Meteo := preload("res://nuvole/meteo.gd")


class Finto:
	extends Node3D
	var scheda: SchedaMezzo


func _camera(gradi: float) -> Camera3D:
	var camera := Camera3D.new()
	camera.fov = 70.0
	radice.add_child(camera)
	camera.position = Vector3(0, 300, 0)
	_punta(camera, gradi)
	return camera


## la camera guarda `gradi` sotto il sole (nel suo piano verticale)
func _punta(camera: Camera3D, gradi: float) -> void:
	var sole: Vector3 = Mondo.direzione_sole()
	camera.basis = Basis.looking_at(sole.rotated(sole.cross(Vector3.UP).normalized(), -deg_to_rad(gradi)))


func _ripristina(camera: Camera3D, a: Abbaglio) -> void:
	a.free()
	camera.free()
	Mondo.imposta(11.0, 0.0)


func prova_un_disegno_solo_forte_in_faccia_e_nullo_fuori_vista() -> void:
	Mondo.imposta(SoleVero.ora_ad_altezza(30.0, true), 0.0, 0.0, 90.0)
	var camera: Camera3D = _camera(0.0)
	var a := Abbaglio.new()
	a.camera = camera
	radice.add_child(a)
	verifica(a.get_child_count() == 0 and a.multimesh.mesh is QuadMesh and a.multimesh.instance_count == 1 + Abbaglio.RIFLESSI,
			"un solo MultiMesh: un disegno")
	var centrato: ShaderMaterial = a.material_override
	a.aggiorna(1.0)
	verifica(a.visible and a.forza > 0.9 and float(centrato.get_shader_parameter(&"centrato")) > 0.99, "guardando il sole è pieno (%.2f)" % a.forza)
	verifica(float(centrato.get_shader_parameter(&"riflessi")) > 0.99, "con i riflessi dell'obiettivo")
	_punta(camera, 38.0)
	a.aggiorna(1.0)
	verifica(a.visible and float(centrato.get_shader_parameter(&"centrato")) < 0.1, "sul bordo è debole")
	_punta(camera, 47.0)
	a.aggiorna(1.0)
	verifica(a.visible and a.forza > 0.1 and a.forza < 0.9, "appena fuori restano velo e raggi (%.2f)" % a.forza)
	_punta(camera, 75.0)
	a.aggiorna(1.0)
	verifica(not a.visible and a.forza == 0.0, "oltre i 25 gradi dal bordo niente")
	_punta(camera, 180.0)
	a.aggiorna(1.0)
	verifica(not a.visible, "di spalle niente")
	_ripristina(camera, a)


func prova_niente_di_notte_col_coperto_e_in_tempesta() -> void:
	Mondo.imposta(10.0, 0.0, 0.0, 90.0)
	var camera: Camera3D = _camera(0.0)
	var a := Abbaglio.new()
	a.camera = camera
	radice.add_child(a)
	for caso: Array in [[23.0, 0.0, "di notte"], [10.0, 2.0, "col coperto"], [10.0, 3.0, "in tempesta"]]:
		Mondo.imposta(caso[0], caso[1], 0.0, 90.0)
		_punta(camera, 0.0)
		a.aggiorna(1.0)
		verifica(not a.visible, "%s niente abbaglio" % caso[2])
	_ripristina(camera, a)


func prova_niente_dietro_un_isola_una_nuvola_o_un_ala() -> void:
	Mondo.imposta(SoleVero.ora_ad_altezza(30.0, true), 0.0, 0.0, 90.0)
	var camera: Camera3D = _camera(0.0)
	var sole: Vector3 = Mondo.direzione_sole()
	var a := Abbaglio.new()
	a.camera = camera
	radice.add_child(a)
	a.aggiorna(1.0)
	verifica(a.libero == 1.0, "all'aperto è libero")

	# isola: il terreno della mappa sotto il raggio, da sotto il livello del colle
	var mondo := MondoSim.new()
	mondo.apri("midway")
	a.suolo = mondo
	var terra: Vector3 = Vector3.INF
	for k: int in 40000:
		var x: float = -8000.0 + (k % 200) * 80.0
		var z: float = -8000.0 + (k / 200) * 80.0
		if mondo.quota_suolo(x, z) > 3.0:
			terra = Vector3(x, 0.0, z)
			break
	var sotto: Vector3 = terra - Vector3(sole.x, 0.0, sole.z) * (60.0 * 1.0) - Vector3(0, -0.5, 0)
	sotto.y = mondo.quota_suolo(terra.x, terra.z) - sole.y * 60.0 - 1.0
	verifica(a.sgombro(sotto, sole) == 0.0, "dietro un'isola è coperto")
	verifica(a.sgombro(sotto + Vector3(0, 3000, 0), sole) == 1.0, "da sopra no")
	a.suolo = null

	# nuvola sul raggio
	var m := Meteo.new()
	m.genera(1.0, Mondo.vento)
	a.meteo = m
	var coperti: int = 0
	Mondo.tempo = 0.0
	Meteo.nascondiglio = true      # nelle altre missioni vicino a chi guarda non ce ne sono
	for n: Dictionary in m.nuvole:
		var c: Vector2 = n["centro"]
		var cuore := Vector3(c.x, Meteo.BASE + float(n["alta"]) * 0.3, c.y)
		if float(n["densa"]) > 0.9 and a.sgombro(cuore - sole * 2500.0, sole) < 0.05:
			coperti += 1
		if coperti >= 3:
			break
	verifica(coperti >= 3, "dietro una nuvola è coperto")
	verifica(a.sgombro(Vector3(0, 9000, 0), sole) == 1.0, "sopra le nuvole no")
	a.meteo = null
	Meteo.nascondiglio = false

	# un aereo (compreso il proprio): l'ala a 20 m sul raggio, poi di lato
	var aereo := Finto.new()
	aereo.scheda = SchedaMezzo.di(&"f4u")
	radice.add_child(aereo)
	a.viste = {1: aereo}
	var occhio: Vector3 = camera.global_position
	aereo.global_position = occhio + sole * 20.0 - aereo.scheda.punto(&"luci") + Vector3(3, 0, 0)
	verifica(a.sgombro(occhio, sole) == 0.0, "dietro un'ala è coperto")
	a.aggiorna(0.075)
	verifica(a.libero > 0.3 and a.libero < 0.7, "si spegne in circa 0,15 s, non di scatto (%.2f)" % a.libero)
	a.aggiorna(0.1)
	verifica(a.libero == 0.0 and not a.visible, "poi niente")
	aereo.global_position += Vector3(30, 0, 30)
	verifica(a.sgombro(occhio, sole) == 1.0, "l'aereo di lato non copre")
	# in cabina: il muso e i pannelli sotto il tettuccio
	aereo.global_position = occhio - aereo.scheda.punto(&"occhi")
	verifica(a.sgombro(occhio, Vector3(0, -0.3, -0.95).normalized()) == 0.0, "in cabina i pannelli coprono")
	var avanti: float = a.sgombro(occhio, Vector3(0, 0.5, -0.87).normalized())
	verifica(avanti > 0.4 and avanti < 0.9, "attraverso il tettuccio si vede, attenuato (%.2f)" % avanti)
	aereo.free()
	a.viste = {}
	_ripristina(camera, a)


func prova_il_sole_non_sale_oltre_il_massimo_ed_e_pieno_giorno() -> void:
	var amb: Dictionary = {"mappa": "midway", "data": "1942-06-04", "fuso": -12, "lat": 28.2075, "lon": -177.35, "ora": 12,
			"livello": 0.12, "foschia": 0.12, "vento": [0, 0, 0], "sole_max": 50}
	for h: float in [12.0, 10.5, 14.0]:
		amb["ora"] = h
		AmbienteMissione.applica({"ambiente": amb})
		vicino(rad_to_deg(asin(Mondo.direzione_sole().y)), 50.0, 0.3, "alle %.1f il sole sta a 50 gradi" % h)
		verifica(Mondo.buio() == 0.0 and Raggi.sereno() == 1.0, "ed è pieno giorno")
		vicino(Mondo.azimut, SoleVero.posizione(1942, 6, 4, h, -12.0, 28.2075, -177.35).y, 0.1, "l'azimut resta quello vero")
	amb["ora"] = 7.0
	var basso: float = AmbienteMissione.ora({"ambiente": amb})
	amb.erase("sole_max")
	uguale(AmbienteMissione.ora({"ambiente": amb}), basso, "sotto il massimo non cambia niente")
	vicino(SoleVero.altezza_di_tavola(AmbienteMissione.ora({"ambiente": {"ora": 12.0, "sole_max": 40.0}})), 40.0, 0.1, "anche senza data")
	var midway: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/modi/midway.json"))
	verifica(midway["ambiente"].get("sole_max", 90.0) <= 55.0, "nella Battaglia aperta il sole si può vedere")
	Mondo.imposta(11.0, 0.0)
