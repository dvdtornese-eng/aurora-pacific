extends Prova
## La scrematura delle navi prima di `Nave.taglia` (`Balistica._screma`) non deve far passare né mancare un colpo.


func prova_la_scrematura_non_cambia_chi_viene_preso() -> void:
	var caso: RandomNumberGenerator = RandomNumberGenerator.new()
	caso.seed = 7
	var navi: Array[Nave] = []
	for i: int in 6:
		var n: Nave = Nave.new()
		n.classe = [&"portaerei", &"cacciatorpediniere", &"incrociatore"][i % 3]
		n.squadra = i % 2
		n.allagamento = 0.9 if i == 4 else 0.0
		n.pos = Vector3(caso.randf_range(-300, 300), 0, caso.randf_range(-300, 300))
		n.assetto = Quaternion(Vector3.UP, caso.randf_range(0, TAU))
		navi.append(n)
	var colpi: Balistica = Balistica.new()
	colpi._screma(navi)
	var presi: int = 0
	var diversi: int = 0
	for giro: int in 20000:
		var verso: Vector3 = Vector3(caso.randf_range(-1, 1), caso.randf_range(-0.4, 0.1), caso.randf_range(-1, 1)).normalized()
		var largo: float = 160.0 if giro % 2 == 0 else 30.0         # metà ai bordi della portata, metà addosso
		var a: Vector3 = navi[giro % navi.size()].pos + Vector3(caso.randf_range(-largo, largo), caso.randf_range(-3, 45), caso.randf_range(-largo, largo))
		var da: Vector3 = a - verso * caso.randf_range(1, 60)
		colpi.squadra[0] = [-1, 0, 1][giro % 3]
		var atteso: int = -1
		for k: int in navi.size():
			var n: Nave = navi[k]
			if colpi.squadra[0] >= 0 and n.squadra != colpi.squadra[0] and n.allagamento <= 0.8 and n.taglia(da, a) >= 0.0:
				atteso = k
				break
		colpi.nave_quale.clear()
		colpi._su_nave(0, da, a, navi)
		var avuto: int = colpi.nave_quale[0] if not colpi.nave_quale.is_empty() else -1
		presi += 1 if atteso >= 0 else 0
		diversi += 1 if atteso != avuto else 0
	uguale(diversi, 0, "stessi colpi a segno")
	uguale(presi > 300, true, "la prova colpisce davvero (%d)" % presi)
