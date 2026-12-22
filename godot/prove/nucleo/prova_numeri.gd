extends Prova
## I numeri di Godot devono coincidere bit per bit con quelli del gioco di oggi (strumenti/oro-numeri.mjs scrive il campione).


func prova_uguali_a_javascript() -> void:
	var oro: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/nucleo/oro/numeri.json"))
	var v: PackedFloat64Array = PackedFloat64Array()
	var x: float = -12.0
	while x < 12.0:
		v.append(Numeri.sen(x))
		v.append(Numeri.coseno(x))
		v.append(Numeri.arcotan2(x, 1.7 - x * 0.3))
		x += 0.0625
	verifica("%08x" % Numeri.impronta(v) == oro["trig"], "seno, coseno, arcotangente: impronta diversa")
	var c: Caso = Caso.new(int(oro["seme"]))
	v = PackedFloat64Array()
	for i: int in 500:
		v.append(c.numero())
	verifica("%08x" % Numeri.impronta(v) == oro["caso"], "mulberry32: impronta diversa")
	v = PackedFloat64Array()
	for i: int in 500:
		v.append(Numeri.hash2(i * 37 - 900, i * 101 - 7000, i))
	verifica("%08x" % Numeri.impronta(v) == oro["hash"], "hash2: impronta diversa")


func prova_esponenziale_e_atmosfera() -> void:
	for i: int in range(-40, 41):
		var x: float = i * 0.1
		vicino(Numeri.espo(x) / exp(x), 1.0, 1e-11, "espo(%s)" % x)
	vicino(MondoSim.densita_relativa(0.0), 1.0, 1e-9, "densità a 0 m")
	vicino(MondoSim.densita_relativa(3000.0), 0.7423, 0.001, "densità a 3000 m (atmosfera standard)")
	vicino(MondoSim.densita_relativa(6000.0), 0.5389, 0.001, "densità a 6000 m (atmosfera standard)")
