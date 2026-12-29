extends Prova
## Raggi crepuscolari e striscia anamorfica (cielo/raggi.gd): un solo disegno di quattro triangoli, solo col sole. I raggi
## solo verso il sole e dove ci sono nuvole; la striscia anche a cielo sgombro.

const Meteo := preload("res://nuvole/meteo.gd")


## gruppetti di nuvole a `metri` dalla camera, nella direzione del sole girata di `gradi`
func _nuvole(metri: float, gradi: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: int in [-2, 0, 2]:
		var verso: Vector2 = Mondo.verso_sole().rotated(deg_to_rad(gradi + k * 6.0))
		out.append({"centro": verso * metri, "raggio": 700.0, "alta": 900.0, "densa": 1.0})
	return out


func prova_un_disegno_solo_e_solo_dove_ci_sono_nuvole_verso_il_sole() -> void:
	Mondo.imposta(17.0, 0.0, 0.0, 285.0)
	var camera := Camera3D.new()
	radice.add_child(camera)
	camera.position = Vector3(0, 300, 0)
	var r := Raggi.new()
	r.meteo = Meteo.new()
	r.camera = camera
	radice.add_child(r)
	verifica(r.get_child_count() == 0 and r.multimesh.mesh is QuadMesh and r.multimesh.instance_count == 2, "due quadrati, un solo disegno")

	r.aggiorna()
	verifica(r.forza == 0.0, "senza nuvole niente raggi")
	verifica(r.visible and r.striscia > 0.05, "la striscia c'è anche senza nuvole (%.2f)" % r.striscia)
	r.meteo.nuvole = _nuvole(22000.0, 0.0)
	r.rigenera()
	r.aggiorna()
	verifica(r.visible and r.forza > 0.05, "con le nuvole verso il sole i raggi ci sono (forza %.2f)" % r.forza)
	var prima: PackedFloat32Array = r.luce.duplicate()
	camera.rotate_y(2.0)
	r.rigenera()
	r.aggiorna()
	verifica(r.luce == prima, "girare lo sguardo non li cambia")
	r.meteo.nuvole = _nuvole(22000.0, 180.0)
	r.rigenera()
	r.aggiorna()
	verifica(r.forza == 0.0, "con le nuvole solo alle spalle del sole niente raggi")

	r.meteo.nuvole = _nuvole(22000.0, 0.0)
	for caso: Array in [[23.0, 0.0, "di notte"], [17.0, 3.0, "in tempesta"], [17.0, 2.0, "col coperto"]]:
		Mondo.imposta(caso[0], caso[1], 0.0, 285.0)
		r.rigenera()
		r.aggiorna()
		verifica(not r.visible and Raggi.quanto() == 0.0, "%s niente raggi né striscia" % caso[2])
	Mondo.imposta(11.0, 0.0)
	r.free()
	camera.free()
