extends SceneTree
## Confronta comandi.gd con le letture generate da comandi.js. Tolleranza 0 su sx, sy, b.
## Uso: -s res://prove/parita.gd -- casi.json [--sabota]

var _c: Node


func _initialize() -> void:
	await process_frame
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(argomenti[0]))
	_c = root.get_node("Comandi")
	var errori: int = 0
	var letture: int = 0
	var tasto: Dictionary = dati["TASTO"]
	var mio: Dictionary = _c.TASTO
	if tasto.size() != mio.size():
		errori += 1
		printerr("TASTO: numero di bit diverso")
	for nome: String in tasto:
		if int(tasto[nome]) != int(mio.get(nome, -1)):
			errori += 1
			printerr("TASTO.%s diverso" % nome)
	for caso: Dictionary in dati["casi"]:
		var ops: Array = caso["ops"]
		var atteso: Array = caso["atteso"]
		var avuto: Array = _esegui(ops, "--sabota" in argomenti)
		letture += atteso.size()
		for i: int in atteso.size():
			var a: Array = atteso[i]
			var b: Array = avuto[i]
			var diverso: bool = int(a[0]) != b[0] or int(a[1]) != b[1] or int(a[2]) != b[2] or a[3] != b[3] or int(a[4]) != b[4] or int(a[9]) != b[9]
			for j: int in [5, 6, 7, 8]:   # posizione disegnata dello stick: non è nel contratto, 1e-6 pt
				diverso = diverso or absf(float(a[j]) - float(b[j])) > 1e-6
			if diverso:
				errori += 1
				if errori <= 8:
					printerr("DIVERSO %s lettura %d: js=%s gd=%s" % [caso["nome"], i, a, b])
				break
	print("parità: %d casi, %d letture, %d diversi" % [(dati["casi"] as Array).size(), letture, errori])
	quit(0 if errori == 0 and (dati["casi"] as Array).size() >= 200 else 1)


func _esegui(ops: Array, sabota: bool) -> Array:
	_c.azzera()
	_c.adattatore_attivo = false
	_c.larg = 390.0
	_c.alt = 844.0
	_c.in_volo = true
	_c.puntatore_bloccato = false
	_c.senza_blocco = false
	_c.grossolano = false
	_c.orologio_ms = 0.0
	_c.zona_morta = 0.061 if sabota else 0.06
	var letture: Array = []
	for o: Array in ops:
		match o[0]:
			"giu":
				_c.orologio_ms = o[6]
				_c.superficie_giu(o[1], int(o[2]), o[3], o[4], int(o[5]), o[6])
			"muovi": _c.superficie_muovi(o[1], int(o[2]), o[3], o[4], o[5], o[6])
			"su":
				_c.orologio_ms = o[4]
				_c.superficie_su(o[1], int(o[2]), int(o[3]), o[4])
			"pgiu": _c.pulsante_giu(o[1], int(o[2]), o[3])
			"psu": _c.pulsante_su(o[1], int(o[2]))
			"kgiu": _c.tasto_giu(o[1], o[2])
			"ksu": _c.tasto_su(o[1])
			"sfoca": _c.sfoca()
			"pad": _c.pad = {} if o[1] == null else o[1]
			"orient": _c.orientamento(o[1], o[2], o[3])
			"opz": _c.opzioni[o[1]] = o[2]
			"amb": _c.set({"bloccato": "puntatore_bloccato"}.get(o[1], o[1]), o[2])
			"leggi":
				_c.orologio_ms = o[2]
				var p: Dictionary = {} if o[1] == null else o[1]
				var r: Dictionary = _c.leggi(p)
				var v: bool = _c.stick_visibile
				letture.append([r["sx"], r["sy"], r["b"], _c.dispositivo, int(v), _c.tocco_ox if v else 0.0,
					_c.tocco_oy if v else 0.0, _c.pomello_x if v else 0.0, _c.pomello_y if v else 0.0, _c.vibrazioni])
	return letture
