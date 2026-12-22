extends Prova
## Mare, cielo e nuvole senza scheda grafica: i conti che il processore fa per il gioco, e l'origine mobile.
## Le stesse cose viste nelle immagini si provano con strumenti/mondo/scatta.sh --scatto (serve disegnare).


func _monta(nome: String) -> Node:
	var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
	radice.add_child(n)
	return n


func _camera(vero: Vector3) -> Camera3D:
	var c := Camera3D.new()
	radice.add_child(c)
	c.position = Mondo.in_scena(vero)
	return c


func prova_altezza_non_dipende_dall_origine() -> void:
	var mare := _monta("oceano") as Oceano
	mare.imposta_profilo(load("res://profili/high.tres") as ProfiloGrafico)
	Mondo.imposta(11.0, 3.0)
	Mondo.tempo = 41.3
	var alto: float = 0.0
	var qui := Vector3(20300.0, 30.0, -9100.0)
	var quote: Array[PackedFloat32Array] = []
	for scarto: Vector3 in [Vector3.ZERO, Vector3(1100.0, 0.0, -1100.0)]:
		Mondo.metti_origine(qui + scarto)
		mare.imposta_camera(_camera(qui))
		var q := PackedFloat32Array()
		for i: int in 60:
			q.append(mare.altezza(qui.x + i * 7.3, qui.z - i * 4.1))
			alto = maxf(alto, absf(q[i]))
		quote.append(q)
	var peggio: float = 0.0
	for i: int in 60:
		peggio = maxf(peggio, absf(quote[0][i] - quote[1][i]))
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.imposta(11.0, 0.0)
	verifica(alto > 0.8, "col temporale il mare si muove (onda più alta %.2f m)" % alto)
	verifica(peggio < 0.02, "la quota del mare è la stessa prima e dopo lo scatto dell'origine (%.3f m)" % peggio)
	nota("onda più alta %.2f m, differenza allo scatto %.4f m" % [alto, peggio])


func prova_ombra_delle_nuvole_sta_attorno_alla_camera() -> void:
	var nuvole := _monta("nuvole") as Nuvole
	nuvole.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	Mondo.imposta(10.0, 0.0)
	for vero: Vector3 in [Vector3.ZERO, Vector3(-29000.0, 800.0, 27000.0), Vector3(15900.0, 200.0, -16100.0)]:
		for tempo: float in [0.0, 900.0, 3600.0]:
			Mondo.tempo = tempo
			Mondo.metti_origine(vero)
			var c: Camera3D = _camera(vero)
			nuvole.imposta_camera(c)
			var r: Vector4 = nuvole.rettangolo_ombra()
			var margine: float = minf(minf(vero.x - r.x, r.x + r.z - vero.x), minf(vero.z - r.y, r.y + r.w - vero.z))
			verifica(margine > 7000.0, "a %s dopo %.0f s l'ombra arriva oltre 7 km dalla camera (%.0f m)" % [vero, tempo, margine])
			c.free()
	Mondo.tempo = 0.0
	Mondo.metti_origine(Vector3.ZERO)


func prova_densita_dove_ci_sono_le_nuvole() -> void:
	var nuvole := _monta("nuvole") as Nuvole
	nuvole.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	Mondo.imposta(10.0, 0.7)
	Mondo.tempo = 30.0
	var s: Vector2 = nuvole.spostamento()
	var vuote: int = 0
	for n: Dictionary in nuvole.meteo.nuvole:
		# nel cuore della nuvola si trova nebbia almeno in un punto della colonna
		var c: Vector2 = (n["centro"] as Vector2) + s
		var piu_fitta: float = 0.0
		for k: int in 12:
			piu_fitta = maxf(piu_fitta, nuvole.densita(Vector3(c.x, lerpf(720.0, float(n["cima"]), k / 12.0), c.y)))
		vuote += 1 if piu_fitta < 0.2 else 0
		verifica(nuvole.densita(Vector3(c.x, 400.0, c.y)) == 0.0, "sotto la base non c'è nuvola")
	verifica(nuvole.meteo.nuvole.size() >= 10, "ci sono nuvole (%d)" % nuvole.meteo.nuvole.size())
	verifica(vuote <= nuvole.meteo.nuvole.size() / 10, "%d nuvole su %d sono vuote al centro" % [vuote, nuvole.meteo.nuvole.size()])
	Mondo.tempo = 0.0
	Mondo.imposta(11.0, 0.0)


func prova_il_mare_non_sposta_le_navi_della_partita() -> void:
	var mare := _monta("oceano") as Oceano
	mare.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	var nave := Node3D.new()
	radice.add_child(nave)
	nave.position = Vector3(50.0, 1.25, -80.0)
	mare.imposta_camera(_camera(Vector3(0.0, 20.0, 0.0)))
	mare.aggiungi_scafo(nave, 114.7, 12.0, 25.0)
	Mondo.imposta(11.0, 3.0)
	await fotogrammi(3)
	verifica(nave.position == Vector3(50.0, 1.25, -80.0) and nave.rotation == Vector3.ZERO, "la posa della nave resta quella della simulazione")
	Mondo.imposta(11.0, 0.0)


class VistaFinta extends VistaNave:
	func misure() -> Vector3:
		return Vector3(11.0, 4.4, 10.3)


## il Kingfisher del salvataggio di Truk stava sospeso mezzo metro sopra l'acqua: la posa della partita non conosce le onde disegnate
func prova_l_idrovolante_galleggia_sulle_onde_che_si_vedono() -> void:
	var mare := _monta("oceano") as Oceano
	mare.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	var scena := ScenaVolo.new()
	var viste: Array[VistaFinta] = []
	for classe: StringName in [&"idrovolante", &"dd"]:
		var v := VistaFinta.new()
		var n := Nave.new()
		n.classe = classe
		v.mezzo = n
		radice.add_child(v)
		scena.viste[viste.size()] = v
		viste.append(v)
	mare.imposta_scena(scena)
	Mondo.metti_origine(Vector3(20300.0, 0.0, -9100.0))
	Mondo.imposta(11.0, 2.2)
	Mondo.tempo = 41.3
	var peggio: float = 0.0
	var alto: float = 0.0
	var ferma: bool = true
	for i: int in 12:
		var vero := Vector3(20300.0 + i * 37.0, 0.0, -9100.0 + i * 53.0)       # al largo: vicino all'origine un'altra prova può aver lasciato un atollo
		mare.imposta_camera(_camera(vero + Vector3(18.0, 5.0, 12.0)))
		for v: VistaFinta in viste:
			v.transform = Transform3D(Basis.IDENTITY, Mondo.in_scena(vero))
		await fotogrammi(1)
		var onda: float = mare.altezza(vero.x, vero.z)
		alto = maxf(alto, absf(onda))
		peggio = maxf(peggio, absf(viste[0].position.y + Oceano.PESCA_IDRO - onda))
		ferma = ferma and viste[1].position.y == Mondo.in_scena(vero).y
	verifica(alto > 0.5, "le onde della prova sono vere (%.2f m)" % alto)
	verifica(peggio < 0.45, "l'idrovolante resta sull'acqua disegnata (al massimo %.2f m di scarto)" % peggio)
	verifica(ferma, "le altre navi restano dove le mette la partita")
	nota("onda più alta %.2f m, scarto più grande %.2f m" % [alto, peggio])
	mare.imposta_scena(null)
	scena.free()
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.tempo = 0.0
	Mondo.imposta(11.0, 0.0)


func prova_cielo_di_ogni_ora() -> void:
	var cielo := _monta("cielo") as Cielo
	cielo.imposta_camera(_camera(Vector3(0.0, 300.0, 0.0)))
	for profilo: String in ["high", "mobile"]:
		cielo.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
		for ora: float in [0.0, 5.0, 6.17, 12.0, 17.9, 21.0]:
			for livello: float in [0.0, 1.5, 3.0]:
				Mondo.imposta(ora, livello, 0.2)
				Mondo.tempo += 0.5
				await fotogrammi(1)
				verifica(absf(Mondo.direzione_sole().length() - 1.0) < 1e-4, "alle %.1f la direzione del sole è un versore" % ora)
	Mondo.tempo = 0.0
	Mondo.imposta(11.0, 0.0)
