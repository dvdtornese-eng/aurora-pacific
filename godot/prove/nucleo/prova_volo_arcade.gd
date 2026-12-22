extends Prova
## VoloArcade deve ripetere bit per bit il volo del gioco di oggi (campione: strumenti/oro-volo-arcade.mjs).


func _double(h: String) -> float:
	return h.hex_decode().decode_double(0)


func _prepara(seq: Dictionary) -> VoloArcade:
	var i: Dictionary = seq["inizio"]
	var v: VoloArcade = VoloArcade.new()
	v.imposta_aereo(StringName(seq["aereo"]))
	v.arena = seq["arena"]
	v.inizia_in_rotta(_double(i["pos"][0]), _double(i["pos"][1]), _double(i["pos"][2]), _double(i["rotta"]))
	v.vento_x = _double(i["vento"][0])
	v.vento_z = _double(i["vento"][1])
	v.carb = _double(i["carb"])
	v.imposta_ali(_double(i["ali"][0]), _double(i["ali"][1]))
	return v


func _sequenze() -> Array:
	var oro: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/nucleo/oro/volo-arcade.json"))
	return oro["sequenze"]


func prova_uguale_a_javascript() -> void:
	var nomi: PackedStringArray = ["px", "py", "pz", "qw", "qx", "qy", "qz", "qvw", "qvx", "qvy", "qvz", "dirx", "diry", "dirz", "vel", "wR", "wP", "wY", "rol"]
	var sequenze: Array = _sequenze()
	verifica(sequenze.size() >= 6, "servono almeno 6 sequenze")
	var ora: PackedFloat64Array = PackedFloat64Array()
	for seq: Dictionary in sequenze:
		var v: VoloArcade = _prepara(seq)
		var tracce: Array = seq["tracce"]
		var stati: Array = seq["stati"]
		var h: int = 2166136261
		var n: int = 0
		var prossimo_stato: int = 0
		var errore: String = ""
		for c: Array in seq["comandi"]:
			for k: int in int(c[0]):
				v.passo_grezzo(int(c[1]), int(c[2]), int(c[3]))
				n += 1
				v.stato_in(ora)
				h = Numeri.impronta(ora, h)
				if errore != "":
					continue
				if prossimo_stato < stati.size() and int(stati[prossimo_stato]["passo"]) == n:
					var atteso: Array = stati[prossimo_stato]["v"]
					for j: int in ora.size():
						var d: float = _double(atteso[j])
						if ora.slice(j, j + 1).to_byte_array() != (atteso[j] as String).hex_decode():
							errore = "passo %d, %s: %s invece di %s (byte %s invece di %s)" % [n, nomi[j], ora[j], d, ora.slice(j, j + 1).to_byte_array().hex_encode(), atteso[j]]
							break
					prossimo_stato += 1
				if errore == "" and n % 60 == 0 and "%08x" % h != tracce[n / 60 - 1]:
					errore = "impronta diversa fra il passo %d e il %d" % [n - 59, n]
		verifica(n == int(seq["passi"]), "%s: passi %d" % [seq["nome"], n])
		verifica(errore == "", "%s: %s" % [seq["nome"], errore])
		verifica("%08x" % h == seq["impronta"], "%s: impronta finale %08x invece di %s" % [seq["nome"], h, seq["impronta"]])
	nota("%d sequenze di 60 s confrontate" % sequenze.size())


## passo() con ComandiVolo deve dare lo stesso volo di passo_grezzo e riempire l'Aereo
func prova_interfaccia_aereo() -> void:
	var a: Aereo = Aereo.new()
	a.metti(Vector3(-2000.0, 1500.0, -700.0), Vector3.FORWARD, 82.0)
	var v: VoloArcade = VoloArcade.new()
	var w: VoloArcade = VoloArcade.new()
	v.inizia(a)
	w.inizia(a)
	var mondo: MondoSim = MondoSim.new()
	a.comandi.rollio = 0.6
	a.comandi.beccheggio = 0.25
	a.comandi.emergenza = true
	for i: int in 180:
		v.passo(a, VoloArcade.PASSO, mondo)
		w.passo_grezzo(60, 25, VoloArcade.TURBO)
	verifica(v.px == w.px and v.py == w.py and v.vel == w.vel and v.qw == w.qw, "passo() e passo_grezzo() divergono")
	vicino(a.pos.y, v.py, 0.01, "quota copiata nell'Aereo")
	verifica(a.bancata > 0.3, "virando a destra l'ala destra è giù: bancata %f" % a.bancata)
	verifica(a.omega.y < 0.0, "virando a destra il muso va a destra: omega.y %f" % a.omega.y)
	verifica(a.carico > 1.2, "in virata tirata il carico cresce: %f" % a.carico)
	verifica(not v.urto, "a 1500 m non si urta")


func prova_costo() -> void:
	var a: Aereo = Aereo.new()
	a.metti(Vector3(-2000.0, 1500.0, -700.0), Vector3.FORWARD, 82.0)
	var v: VoloArcade = VoloArcade.new()
	v.arena = true
	v.inizia(a)
	var mondo: MondoSim = MondoSim.new()
	a.comandi.rollio = 0.4
	const N: int = 30000
	var t0: int = Time.get_ticks_usec()
	for i: int in N:
		v.passo_grezzo(40, 0, 0)
	var t1: int = Time.get_ticks_usec()
	for i: int in N:
		v.passo(a, VoloArcade.PASSO, mondo)
	var t2: int = Time.get_ticks_usec()
	nota("un passo di un aereo: %.2f µs il solo volo, %.2f µs con comandi e copia nell'Aereo" % [float(t1 - t0) / N, float(t2 - t1) / N])
	verifica(float(t2 - t1) / N < 200.0, "passo troppo lento")
