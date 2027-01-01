extends Prova
## Richiesta di Davide (23/12): col bel tempo nuvole solo sullo sfondo, al largo, nessuna dove si gioca; col brutto tempo lo
## stesso, con cielo coperto, pioggia e goccioline sulla visuale in cabina e fuori. Restano vicine solo nelle missioni in cui
## ci si nasconde.

const Meteo := preload("res://nuvole/meteo.gd")
const Sagome := preload("res://nuvole/sagome/sagome.gd")


func _ripristina() -> void:
	Meteo.nascondiglio = false
	Mondo.tempo = 0.0
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.imposta(11.0, 0.0)


## le nuvole montate come sul telefono, con la camera che guarda da `qui` verso `verso`
func _monta(qui: Vector3, verso: Vector3) -> Array:
	var n := (load("res://nuvole/nuvole.tscn") as PackedScene).instantiate() as Nuvole
	radice.add_child(n)
	n.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	var c := Camera3D.new()
	radice.add_child(c)
	c.current = true
	n.imposta_camera(c)
	c.look_at_from_position(Mondo.in_scena(qui), Mondo.in_scena(qui + verso * 1000.0), Vector3.UP)
	var sagome: Node = n.get(&"_sagome")
	sagome.call(&"_aggiorna")
	return [n, c, sagome]


## la distanza in piano dell'orlo più vicino fra tutte le nuvole che hanno un cartello, m
func _piu_vicina(sagome: Node, qui: Vector3) -> float:
	var spinta: Vector2 = Mondo.vento * Mondo.tempo
	var minima: float = INF
	for v: Array in sagome.call(&"voci"):
		var p: Vector3 = v[0]
		minima = minf(minima, Vector2(p.x + spinta.x - qui.x, p.z + spinta.y - qui.z).length() - float(v[1]))
	return minima


func prova_dove_si_gioca_nessuna_nuvola_in_ogni_tempo() -> void:
	var qui := Vector3(-5300.0, 1500.0, -7100.0)
	for livello: float in [0.0, 0.4, 1.5, 2.0, 3.0]:
		for k: int in 4:
			Meteo.nascondiglio = false
			Mondo.imposta(11.0, livello)
			var m: Array = _monta(qui, Vector3(sin(k * 1.57), -0.15, cos(k * 1.57)).normalized())
			var sagome: Node = m[2]
			var vicina: float = _piu_vicina(sagome, qui)
			verifica(vicina >= Meteo.SGOMBRO_DA - Sagome.SPOSTATA * 3.0 - 1.0,
					"livello %.1f: nessun cartello entro %.0f m (il più vicino a %.0f)" % [livello, Meteo.SGOMBRO_DA, vicina])
			if livello == 0.0:
				verifica(int(sagome.get(&"disegnati")) > 20, "al largo le nuvole ci sono (%d)" % int(sagome.get(&"disegnati")))
			(m[0] as Node).free()
			(m[1] as Node).free()
	_ripristina()


func prova_dove_ci_si_nasconde_le_nuvole_restano() -> void:
	var qui := Vector3(-5300.0, 1500.0, -7100.0)
	Mondo.imposta(11.0, 0.0)
	Meteo.nascondiglio = true
	var m: Array = _monta(qui, Vector3(0.0, -0.15, 1.0).normalized())
	verifica(_piu_vicina(m[2], qui) < 6000.0, "nelle missioni di nascondiglio le nuvole vicine ci sono ancora")
	_ripristina()


func prova_solo_le_missioni_col_nascondiglio_tengono_le_nuvole_vicine() -> void:
	var con: PackedStringArray = []
	var senza: int = 0
	for file: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if not file.ends_with(".json"):
			continue
		var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + file))
		var motore := MotoreMissione.new()
		motore.prepara(dati, MondoSim.new())
		if Meteo.nascondiglio:
			con.append(file.get_basename())
		else:
			senza += 1
	con.sort()
	uguale(", ".join(con), "op1-g2, op10-g1, op2-s2, op3-m2, op3-s1, op4-s2, op8-m3", "le missioni che usano le nuvole per nascondersi")
	verifica(senza > 60, "tutte le altre hanno il cielo sgombro (%d)" % senza)
	_ripristina()


func prova_senza_nuvole_sopra_niente_ombre_a_chiazze_ne_bianco() -> void:
	var m := Meteo.new()
	m.genera(0.0, Mondo.vento)
	Meteo.nascondiglio = true
	Mondo.imposta(10.0, 0.0)
	var n := _monta(Vector3(0.0, 900.0, 0.0), Vector3.FORWARD)
	var nube: Vector4 = (n[0] as Nuvole).nubi_vicine(Vector3(0.0, 900.0, 0.0), 6000.0)[0]
	var dentro := Vector3(nube.x, nube.y, nube.z)
	verifica((n[0] as Nuvole).densita(dentro) > 0.3, "lì c'è una nuvola")
	Meteo.nascondiglio = false
	(n[0] as Nuvole).call(&"_segui")
	(n[1] as Camera3D).position = Mondo.in_scena(dentro)
	(n[2] as Node).call(&"_aggiorna")
	uguale((n[0] as Nuvole).densita(dentro), 0.0, "col cielo sgombro lì non c'è niente (né bianco né sole coperto)")
	verifica(not ((n[2] as Node).get(&"_dentro") as MeshInstance3D).visible, "nessun velo bianco davanti")
	var ombra: Image = (n[0] as Nuvole).call(&"_disegna_ombra")
	var scuri: int = 0
	for y: int in ombra.get_height():
		for x: int in ombra.get_width():
			scuri += 1 if ombra.get_pixel(x, y).r < 0.98 else 0
	uguale(scuri, 0, "col sereno nessuna chiazza d'ombra a terra")
	_ripristina()


## le formule che il disegno usa davvero (le immagini si guardano a parte)
func prova_il_raggio_sgombro_arriva_a_tutti_i_disegni() -> void:
	for via: String in ["res://nuvole/sagome/sagoma.gdshader", "res://nuvole/sagome/velo.gdshader"]:
		verifica((load(via) as Shader).code.contains("smoothstep(sgombro.x, sgombro.y"), via.get_file() + " si spegne vicino a chi guarda")
	var marcia: String = FileAccess.get_file_as_string("res://nuvole/volume/marcia.comp")
	verifica(marcia.is_empty() or marcia.contains("u.sole.w"), "anche le nuvole del computer")


func prova_le_goccioline_sulla_visuale_in_cabina_e_fuori() -> void:
	var pioggia := Pioggia.new()
	radice.add_child(pioggia)
	var c := Camera3D.new()
	radice.add_child(c)
	c.current = true
	pioggia.camera = c
	var vista: CanvasLayer = pioggia.get(&"_vista")
	for in_cabina: bool in [false, true]:
		pioggia.gocce = not in_cabina
		c.position = Vector3(0.0, 300.0, 0.0)
		pioggia.aggiorna(0.016, 5.0, 2.0, Mondo.vento, Color.WHITE)
		verifica(vista.visible, "col temporale ci sono le gocce, %s" % ("in cabina" if in_cabina else "fuori"))
		pioggia.aggiorna(0.016, 5.0, 0.4, Mondo.vento, Color.WHITE)
		verifica(not vista.visible, "col bel tempo no")
	c.position = Vector3(0.0, 2500.0, 0.0)
	pioggia.aggiorna(0.016, 5.0, 2.0, Mondo.vento, Color.WHITE)
	verifica(not vista.visible, "sopra la pioggia il vetro è asciutto")
	_ripristina()


## scena campione (30/12): le nuvole al largo fanno ombra sul mare (nel verde, letto solo dal mare oltre il raggio sgombro),
## e a terra e vicino restano senza chiazze (nel rosso: prova qui sopra)
func prova_le_nuvole_al_largo_ombreggiano_solo_il_mare_lontano() -> void:
	Mondo.imposta(11.0, 0.0)
	Mondo.tempo = 410.0
	var n: Array = _monta(Vector3(0.0, 800.0, 0.0), Vector3.FORWARD)
	var ombra: Image = (n[0] as Nuvole).call(&"_disegna_ombra")
	var scuri: int = 0
	for y: int in ombra.get_height():
		for x: int in ombra.get_width():
			scuri += 1 if ombra.get_pixel(x, y).g < 0.9 else 0
	verifica(scuri > ombra.get_width(), "nel verde ci sono le ombre delle nuvole al largo (%d punti)" % scuri)
	var mare: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	verifica(mare.contains("const vec2 AL_LARGO = vec2(%.1f, %.1f);" % [Meteo.SGOMBRO_DA, Meteo.SGOMBRO_A]), "il mare le usa solo dove le nuvole si vedono")
	_ripristina()
