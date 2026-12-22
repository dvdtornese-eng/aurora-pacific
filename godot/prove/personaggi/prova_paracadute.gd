extends Prova
## Chi si lancia: peso dei modelli, caduta, apertura, discesa e pendolo. La calotta è di Meshy.

const SQUADRE: Array[int] = [Mezzo.USA, Mezzo.GIAPPONE]
const OSSA: Array[StringName] = [&"Bacino", &"Petto", &"Testa", &"BraccioDx", &"AvambraccioDx", &"BraccioSx", &"AvambraccioSx", &"CosciaDx", &"GambaDx", &"CosciaSx", &"GambaSx"]


func prova_peso_dei_modelli() -> void:
	for squadra: int in SQUADRE:
		for via: String in [Paracadutista.MODELLI[squadra], Paracadutista.LONTANI[squadra]] as Array[String]:
			var lontano: bool = via.contains("lontano")
			var n: Node = (load(via) as PackedScene).instantiate()
			var maglie: Array[Node] = n.find_children("*", "MeshInstance3D", true, false)
			uguale(maglie.size(), 1, via + ": un pezzo solo")
			var m: MeshInstance3D = maglie[0] as MeshInstance3D
			uguale(m.mesh.get_surface_count(), 1, via + ": un materiale solo")
			var triangoli: int = (m.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
			verifica(triangoli <= (299 if lontano else 4600), "%s: %d triangoli" % [via, triangoli])
			var mt: BaseMaterial3D = m.mesh.surface_get_material(0) as BaseMaterial3D
			uguale(mt.cull_mode, BaseMaterial3D.CULL_BACK, via + ": a una faccia sola (a due facce Godot lo mette in ombra tutto intero)")
			for t: Texture2D in [mt.albedo_texture, mt.normal_texture] as Array[Texture2D]:
				if t != null:
					verifica(t.get_image().is_compressed() and t.get_width() <= (256 if lontano else 1024), "%s: %s compressa e piccola" % [via, t.resource_path])
			var ingombro: AABB = m.mesh.get_aabb()
			verifica(ingombro.end.y < 0.1 and ingombro.position.y > -2.05 and ingombro.position.y < -1.8, "%s: lo zero è fra le mani e i piedi stanno 1,9 m sotto (%.2f, %.2f)" % [via, ingombro.end.y, ingombro.position.y])
			if lontano:
				uguale(n.find_children("*", "Skeleton3D", true, false).size(), 0, via + ": niente ossa")
			else:
				var ossa: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
				uguale(ossa.get_bone_count(), OSSA.size(), via + ": undici ossa")
				for o: StringName in OSSA:
					verifica(ossa.find_bone(o) >= 0 and ossa.get_bone_global_rest(ossa.find_bone(o)).basis.is_equal_approx(Basis.IDENTITY), "%s: l'osso %s c'è ed è dritto" % [via, o])
				vicino(ossa.get_bone_global_rest(ossa.find_bone(&"AvambraccioDx")).origin.x, 0.38, 0.12, via + ": il braccio destro è a destra")
			n.free()


## la calotta: leggera, bianca, larga 24 piedi, a facce singole, e con le funi che arrivano alle mani
func prova_calotta() -> void:
	var n: Node3D = (load(Paracadutista.CALOTTA) as PackedScene).instantiate() as Node3D
	var cupola: MeshInstance3D = n.get_node(^"Cupola") as MeshInstance3D
	var funi: MeshInstance3D = n.get_node(^"Funi") as MeshInstance3D
	var triangoli: int = 0
	for m: MeshInstance3D in [cupola, funi] as Array[MeshInstance3D]:
		uguale(m.mesh.get_surface_count(), 1, "%s: un materiale solo" % m.name)
		uguale(m.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: niente ombra, se no l'interno diventa nero" % m.name)
		triangoli += (m.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	verifica(triangoli <= 6000, "%d triangoli" % triangoli)
	var seta: BaseMaterial3D = cupola.material_override as BaseMaterial3D
	uguale(seta.cull_mode, BaseMaterial3D.CULL_BACK, "la seta è a una faccia sola")
	for t: Texture2D in [seta.albedo_texture, seta.normal_texture] as Array[Texture2D]:
		verifica(t.get_image().is_compressed() and t.get_image().has_mipmaps() and t.get_width() <= 1024, t.resource_path + ": compressa, piccola e con le mipmap")
	var a: AABB = cupola.mesh.get_aabb()
	vicino(a.size.x, 7.3, 0.4, "larga 24 piedi")
	vicino(a.position.y, 0.0, 0.1, "lo zero è alla bocca")
	verifica(a.end.y > 2.0 and a.end.y < 4.0, "alta %.1f m" % a.end.y)
	vicino(funi.mesh.get_aabb().position.y, -Paracadutista.FUNI, 0.1, "le funi arrivano alle mani")
	verifica(funi.mesh.get_aabb().end.y < 0.6, "e partono dall'orlo")
	n.free()


## mentre si apre e mentre scende le funi stanno fra l'orlo e le mani; quando tocca l'acqua la calotta scende senza salti e si posa
func prova_funi_e_atterraggio() -> void:
	var p: Paracadutista = _lancia(Mezzo.USA, Vector3(0.0, 300.0, 0.0), Vector3(0.0, 0.0, -90.0))
	var prima: float = 0.0
	var salto: float = 0.0
	while not p.finito():
		p.avanza(1.0 / 60.0, Vector3.ZERO, 0.0)
		var alta: float = p._perno.position.y
		if p.fase != Paracadutista.Fase.ARRIVATO:
			vicino(p._funi.scale.y * Paracadutista.FUNI, maxf(alta, 0.07), 0.01, "le funi finiscono nelle mani")
		if p.fase == Paracadutista.Fase.ARRIVATO:
			salto = maxf(salto, absf(alta - prima))
		prima = alta
	verifica(salto < 0.12, "la calotta scende senza salti (%.2f m)" % salto)
	verifica(prima + p.position.y < 0.3 and p._cupola.scale.y < 0.1, "alla fine è stesa sull'acqua")
	p.queue_free()


## da 2.000 m a 110 m/s: cade, si apre, frena senza strappi impossibili, scende piano, arriva sull'acqua e poi sparisce
func prova_tutta_la_discesa() -> void:
	var p: Paracadutista = _lancia(Mezzo.USA, Vector3(1000.0, 900.0, -500.0), Vector3(0.0, 5.0, -110.0))
	var vento: Vector3 = Vector3(4.0, 0.0, 3.0)
	var arrivi: Array[Vector3] = []
	p.arrivato.connect(func(dove: Vector3) -> void: arrivi.append(dove))
	var prima: Vector3 = p.vel
	var strappo: float = 0.0
	var t: float = 0.0
	var a_dieci: Vector3 = Vector3.ZERO
	while p.fase != Paracadutista.Fase.ARRIVATO and t < 300.0:
		p.avanza(1.0 / 60.0, vento, 0.0)
		t += 1.0 / 60.0
		if p.fase != Paracadutista.Fase.ARRIVATO:
			strappo = maxf(strappo, (p.vel - prima).length() * 60.0)
			prima = p.vel
		if absf(t - 10.0) < 0.009:
			a_dieci = p.vel
	nota("da 900 m: %.0f s, strappo %.1f g, a dieci secondi scende a %.1f m/s" % [t, strappo / Paracadutista.G, -a_dieci.y])
	vicino(-a_dieci.y, Paracadutista.V_CALOTTA, 0.4, "sotto la calotta scende alla sua velocità")
	vicino(a_dieci.x, vento.x, 0.6, "il vento lo porta (x)")
	vicino(a_dieci.z, vento.z, 0.8, "il vento lo porta (z)")
	verifica(strappo < 8.0 * Paracadutista.G, "l'apertura dà %.1f g: più di 8 non la regge nessuno" % (strappo / Paracadutista.G))
	verifica(t > 110.0 and t < 150.0, "da 900 m arriva in un paio di minuti (%.0f s)" % t)
	uguale(arrivi.size(), 1, "avvisa una volta quando tocca l'acqua")
	if not arrivi.is_empty():
		vicino(arrivi[0].y, 0.0, 0.001, "tocca l'acqua a quota zero")
	verifica(not p.finito(), "appena arrivato la calotta è ancora lì")
	p.avanza(0.5, vento, 0.0)
	for i: int in 12:
		p.avanza(0.5, vento, 0.0)
	verifica(p.finito(), "dopo qualche secondo si può togliere")
	p.queue_free()


## appeso oscilla come un pendolo: si vede, ma non fa l'altalena; i piedi stanno sotto le mani e le mani sotto la calotta
func prova_oscilla() -> void:
	for squadra: int in SQUADRE:
		var p: Paracadutista = _lancia(squadra, Vector3(200.0 * squadra, 3000.0, 0.0), Vector3(0.0, 0.0, -100.0))
		var massimo: float = 0.0
		var minimo_dopo: float = 9.0
		var massimo_dopo: float = 0.0
		var giri: int = 0
		var segno: float = 0.0
		for i: int in 60 * 60:
			p.avanza(1.0 / 60.0, Vector3.ZERO, -1000.0)
			var quanto: float = rad_to_deg(p.dondolo.length())
			massimo = maxf(massimo, quanto)
			if i > 60 * 20:
				massimo_dopo = maxf(massimo_dopo, quanto)
				minimo_dopo = minf(minimo_dopo, quanto)
				if signf(p.dondolo.y) != segno and p.dondolo.y != 0.0:
					giri += 1
					segno = signf(p.dondolo.y)
		var chi: String = "squadra %d: " % squadra
		nota(chi + "all'apertura %.0f°, poi fino a %.0f°, %d mezzi dondolii in 40 s" % [massimo, massimo_dopo, giri])
		verifica(massimo > 12.0 and massimo <= rad_to_deg(Paracadutista.DONDOLO_MAX) + 0.1, chi + "all'apertura l'uomo passa davanti alla calotta (%.0f°)" % massimo)
		verifica(massimo_dopo > 2.5 and massimo_dopo < 15.0, chi + "in discesa oscilla ancora, piano (%.1f°)" % massimo_dopo)
		verifica(giri >= 6 and giri <= 24, chi + "un dondolio ogni cinque o sei secondi (%d mezzi in 40 s)" % giri)
		verifica(p.posto(&"GambaDx").y < p.posto(&"Testa").y - 0.8, chi + "appeso a testa in su")
		verifica(p.posto(&"BraccioDx").x > p.posto(&"BraccioSx").x, chi + "il braccio destro è a destra")
		p.queue_free()


## in caduta braccia e gambe si allargano: da appeso le mani stanno sopra la testa, cadendo no
func prova_annaspa_cadendo() -> void:
	for squadra: int in SQUADRE:
		var p: Paracadutista = _lancia(squadra, Vector3(0.0, 3000.0, 0.0), Vector3(0.0, 0.0, -100.0))
		p.avanza(0.5, Vector3.ZERO, 0.0)
		var largo: float = p.posto(&"AvambraccioDx").distance_to(p.posto(&"AvambraccioSx"))
		for i: int in 20:
			p.avanza(0.5, Vector3.ZERO, 0.0)
		var stretto: float = p.posto(&"AvambraccioDx").distance_to(p.posto(&"AvambraccioSx"))
		verifica(largo > 0.6 and stretto > 0.6, "squadra %d: i gomiti restano ai due lati (%.2f cadendo, %.2f appeso)" % [squadra, largo, stretto])
		p.queue_free()


## a 30 e a 120 fotogrammi la stessa discesa
func prova_uguale_a_ogni_ritmo() -> void:
	var dove: Array[Vector3] = []
	var piega: Array[Vector2] = []
	for ritmo: int in [30, 120]:
		var p: Paracadutista = _lancia(Mezzo.USA, Vector3(0.0, 3000.0, 0.0), Vector3(20.0, 0.0, -100.0))
		for i: int in ritmo * 12:
			p.avanza(1.0 / ritmo, Vector3(3.0, 0.0, 0.0), 0.0)
		dove.append(p.position)
		piega.append(p.dondolo)
		p.queue_free()
	verifica(dove[0].distance_to(dove[1]) < 1.5, "dopo 12 s lo stesso posto entro un metro e mezzo (%.2f)" % dove[0].distance_to(dove[1]))
	verifica(piega[0].distance_to(piega[1]) < 0.03, "dopo 12 s la stessa inclinazione")


## nel volo: l'evento della partita lo fa nascere; in pausa sta fermo; sono sei al massimo
func prova_nel_volo() -> void:
	var pezzo: PersonaggiInScena = (load("res://personaggi/personaggi.tscn") as PackedScene).instantiate() as PersonaggiInScena
	var scena: ScenaVolo = ScenaVolo.new()
	scena.palcoscenico = Node3D.new()
	radice.add_child(scena.palcoscenico)
	radice.add_child(pezzo)
	pezzo._scena = scena
	var e: Evento = Evento.new(Evento.Tipo.PARACADUTE, Vector3(0.0, 1000.0, 0.0))
	e.vel = Vector3(0.0, 0.0, -100.0)
	pezzo.evento(Evento.new(Evento.Tipo.ABBATTUTO, Vector3.ZERO))
	uguale(pezzo.paracadutisti.size(), 0, "solo l'evento PARACADUTE")
	for i: int in 9:
		pezzo.evento(e)
	uguale(pezzo.paracadutisti.size(), PersonaggiInScena.QUANTI, "mai più di sei insieme")
	pezzo.svuota()
	var camera: Camera3D = Camera3D.new()
	radice.add_child(camera)
	camera.global_position = Mondo.in_scena(Vector3(0.0, 1000.0, 0.0))
	pezzo.imposta_camera(camera)
	e.pos = Vector3(PersonaggiInScena.VISTO + 100.0, 1000.0, 0.0)
	pezzo.evento(e)
	uguale(pezzo.paracadutisti.size(), 0, "chi si lancia troppo lontano per vederlo non nasce")
	for x: float in [500.0, 3000.0, 100.0, 200.0, 300.0, 400.0, 50.0]:
		e.pos = Vector3(x, 1000.0, 0.0)
		pezzo.evento(e)
	verifica(pezzo.paracadutisti.all(func(p: Paracadutista) -> bool: return p.position.x < 1000.0), "a lasciare il posto è il più lontano")
	uguale(pezzo.paracadutisti.size(), PersonaggiInScena.QUANTI, "e restano in sei")
	camera.queue_free()
	pezzo.svuota()
	uguale(pezzo.paracadutisti.size(), 0, "con una partita nuova non resta nessuno")
	pezzo.queue_free()
	scena.palcoscenico.queue_free()
	scena.free()


func _lancia(squadra: int, pos: Vector3, vel: Vector3) -> Paracadutista:
	var p: Paracadutista = Paracadutista.new()
	radice.add_child(p)
	p.prepara(squadra, pos, vel, ProfiloGrafico.new())
	return p
