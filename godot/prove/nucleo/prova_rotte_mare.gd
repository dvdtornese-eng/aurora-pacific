extends Prova
## Le strade delle navi attorno alle isole (nucleo/agenti/rotte_mare.gd): sempre in acqua larga, non troppo lunghe, trovate in un attimo.


func prova_attorno_all_atollo() -> void:
	var mondo: MondoSim = MondoSim.new()
	mondo.apri("midway")
	var r: RotteMare = RotteMare.di(mondo, Vector3(-300.0, 0.0, -5200.0), 17500.0)
	var peggio: float = 0.0
	for v: Array in [[Vector3(-9000.0, 0.0, 0.0), Vector3(9000.0, 0.0, 0.0)], [Vector3(0.0, 0.0, 9000.0), Vector3(0.0, 0.0, -12000.0)], [Vector3(-4300.0, 0.0, 2350.0), Vector3(6000.0, 0.0, -3000.0)]]:
		var a: Vector3 = v[0]
		var c: Vector3 = v[1]
		var quando: int = Time.get_ticks_usec()
		var strada: PackedVector3Array = r.via(a, c)
		peggio = maxf(peggio, (Time.get_ticks_usec() - quando) / 1000.0)
		var lunga: float = 0.0
		var secchi: int = 0
		for i: int in range(1, strada.size()):
			var passo: float = Compiti.piano(strada[i - 1], strada[i])
			lunga += passo
			secchi += int(not r.acqua(strada[i]) or passo > RotteMare.PASSO * 1.5)
		uguale(secchi, 0, "da %s a %s: tutta in acqua, una casella dopo l'altra" % [a, c])
		verifica(strada.size() > 2 and Compiti.piano(strada[-1], c) < RotteMare.PASSO * 2.0, "e arriva")
		verifica(lunga < Compiti.piano(a, c) * 1.6, "senza giri inutili (%.1f km invece di %.1f)" % [lunga / 1000.0, Compiti.piano(a, c) / 1000.0])
	nota("la ricerca più lunga: %.1f ms" % peggio)
	verifica(peggio < 60.0, "in un attimo (%.1f ms)" % peggio)


## guasto voluto: chiusa in una pozza la nave non passa sulla terra, va verso il punto più vicino
func prova_dove_non_si_passa() -> void:
	var r: RotteMare = RotteMare.new()
	r._lato = 12
	r._chiusa.resize(144)
	r._terra.resize(144)
	for i: int in 12:
		r._chiusa[i * 12 + 6] = 1
	var strada: Array[Vector2i] = r._cerca(Vector2i(1, 5), Vector2i(10, 5))
	uguale(strada[-1], Vector2i(5, 5), "si ferma davanti al muro")
	r._chiusa[0 * 12 + 6] = 0
	strada = r._cerca(Vector2i(1, 5), Vector2i(10, 5))
	uguale(strada[-1], Vector2i(10, 5), "col varco passa")
	verifica(strada.has(Vector2i(6, 0)), "e dal varco")
	uguale(strada.size(), 13, "per la strada più corta")
