extends AiutoMenu
## Sull'iPad l'elica dell'aereo di sfondo usciva dal bordo: l'inquadratura guardava l'aereo senza le pale (collaudo del 23/12).
## Qui si proiettano i vertici veri delle eliche, per ogni aereo del gioco, mentre la camera dondola.

const PASSI: int = 20        ## di 1,7 secondi: un dondolio intero della camera


func prova_le_eliche_stanno_nello_schermo_su_ipad() -> void:
	await _guarda(["820x1180", "1180x820"], true)


func prova_le_eliche_stanno_nello_schermo_su_telefono_e_computer() -> void:
	await _guarda(["390x844", "844x390", "1440x900"], false)


func _guarda(formati: Array, tutti: bool) -> void:
	var v: Dictionary = prima()
	CatalogoHangar.cartella_aerei = "res://mezzi/aerei/"
	CatalogoHangar.cartella_dati = "res://dati/aerei/"
	for formato: String in formati:
		var vista: SubViewport = schermo(formato)
		var m: MenuPrincipale = await menu_in(vista)
		var h: HangarScena = m.hangar
		h.vai_vicino(false, true)
		var elenco: Array[StringName] = h.elenco.duplicate()
		if not tutti:
			elenco = [h.id_aereo()]
		for id: StringName in elenco:
			h.mostra(id)
			await fotogrammi(1)
			var pale: PackedVector3Array = _vertici_eliche(h.aereo)
			verifica(not pale.is_empty(), "%s %s: l'aereo ha un'elica da guardare" % [formato, id])
			var basso: Vector2 = Vector2(INF, INF)
			var alto: Vector2 = Vector2(-INF, -INF)
			var largo_aereo: float = 0.0
			for t: int in PASSI:
				h.avanza(1.7)
				for q: Vector3 in pale:
					var u: Vector2 = h.camera.unproject_position(h.aereo.global_transform * q) / Vector2(vista.size)
					basso = basso.min(u)
					alto = alto.max(u)
				var x0: float = INF
				var x1: float = -INF
				for q: Vector3 in h.aereo.punti:
					var x: float = h.camera.unproject_position(h.aereo.global_position + q).x / vista.size.x
					x0 = minf(x0, x)
					x1 = maxf(x1, x)
				largo_aereo = maxf(largo_aereo, x1 - x0)
			verifica(basso.x > 0.0 and basso.y > 0.0 and alto.x < 1.0 and alto.y < 1.0,
				"%s %s: l'elica esce dal bordo (x %.3f..%.3f, y %.3f..%.3f)" % [formato, id, basso.x, alto.x, basso.y, alto.y])
			# e per farcela stare l'aereo non è diventato piccolo: in piedi riempie ancora quasi tutta la larghezza
			if vista.size.x < vista.size.y:
				verifica(largo_aereo > 0.84, "%s %s: aereo rimpicciolito (largo %.3f dello schermo)" % [formato, id, largo_aereo])
		m.get_parent().free()
		vista.free()
	dopo(v)


## i vertici delle eliche ferme, nelle coordinate dell'aereo: presi dalle maglie, non da ciò che usa la camera
func _vertici_eliche(a: AereoHangar) -> PackedVector3Array:
	var esito: PackedVector3Array = PackedVector3Array()
	for n: Node in a.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		if m.mesh == null or not m.visible or m.visibility_range_begin > 0.0:
			continue
		var di_elica: bool = false
		var su: Node = m
		while su != a:
			di_elica = di_elica or String(su.name).begins_with("Elica")
			su = su.get_parent()
		if di_elica:
			esito.append_array(a.global_transform.affine_inverse() * m.global_transform * m.mesh.get_faces())
	return esito
