extends "res://prove/effetti/battaglia.gd"
## Quanto costano gli effetti nei momenti più pieni di una missione (G3: 30 al secondo su iPhone).
##   godot --headless --path . res://prove/effetti/peso.tscn -- --missione=op3-m3 [--modo=atollo] [--fino=240] [--seme=7]
## Si gioca la missione col pilota finto, la si rivede a 30 fotogrammi al secondo e si stampano i millisecondi di processore che
## prendono gli effetti (media, peggiore su venti, massimo) e il carico nel momento più pieno. I millisecondi sono di questo computer:
## sul telefono sono di più, vale il confronto fra prima e dopo.


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_opzioni["cosa"] = "ORA"
	_opzioni["quale"] = _opzioni.get("fino", "240")
	_opzioni["tempi"] = "0"
	_dati_missione()
	_gioca(int(_opzioni.get("seme", "7")))
	var gioco: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	add_child(gioco)
	if gioco.scena != &"volo":
		await gioco.vai(&"volo")
	if not Sessione.rivedi(Battaglia.new(), _dati, _registrata):
		push_error("la partita registrata non si può rivedere")
		get_tree().quit(2)
		return
	Sessione.set_physics_process(false)
	Mondo.scorre = false
	var volo: ScenaVolo = gioco.attuale as ScenaVolo
	volo.regia.salta()
	var effetti: Effetti = volo.pezzi[&"effetti"] as Effetti
	volo.pezzi.erase(&"effetti")                 # li chiamiamo noi, per cronometrarli
	var eventi_us: Array[int] = [0]
	var lenti: Dictionary[String, int] = {}       # per tipo di evento, il più lento
	Sessione.evento.connect(func(e: Evento) -> void:
		var t0: int = Time.get_ticks_usec()
		effetti.evento(e)
		var us: int = Time.get_ticks_usec() - t0
		eventi_us[0] += us
		var tipo: String = Evento.Tipo.find_key(e.tipo)
		if us > lenti.get(tipo, 0):
			lenti[tipo] = us)
	var processi: Array[Node] = [effetti.scoppi, effetti.nastri, effetti.chiazze, effetti.veicoli]
	var parti: Dictionary[String, PackedInt32Array] = {"eventi": [], "fotogramma": [], "processi": [], "tutto": []}
	var carico: Array[Array] = []
	var passi: int = mini(_registrata.passi(), int(_opzioni["quale"]) * 60)
	var da: int = int(_opzioni.get("traccia", "-1"))
	while Sessione.partita.passo_n + 2 <= passi and not Sessione.partita.finita:
		eventi_us[0] = 0
		volo.regia.salta()
		for i: int in 2:
			Sessione.un_passo()
			Mondo.segna(Sessione.partita.passo_n / 60.0)
			if Sessione.partita.giocatore != null:
				Mondo.segui(Sessione.partita.giocatore.pos)
		for v: VistaMezzo in volo.viste.values():
			v.disegna(1.0, 1.0 / 30.0)
		volo.regia.aggiorna(1.0 / 30.0)
		var t0: int = Time.get_ticks_usec()
		if da >= 0 and absf(Sessione.partita.passo_n / 60.0 - da) < 0.6:
			for coppia: Array in [["aerei", effetti.aerei.fotogramma], ["navi", effetti.navi.fotogramma], ["terra", effetti.terra.fotogramma], ["luci", effetti.luci.fotogramma],
					["notte", effetti.notte.fotogramma], ["rovesci", effetti.rovesci.fotogramma], ["rottami", effetti.rottami.fotogramma], ["danni", effetti.danni.fotogramma]]:
				var a0: int = Time.get_ticks_usec()
				(coppia[1] as Callable).call()
				if Time.get_ticks_usec() - a0 > 3000:
					print("TRACCIA %.2f s %s %.1f ms" % [Sessione.partita.passo_n / 60.0, coppia[0], (Time.get_ticks_usec() - a0) / 1000.0])
			var a1: int = Time.get_ticks_usec()
			effetti.fotogramma(1.0 / 30.0)
			if Time.get_ticks_usec() - a1 > 3000:
				print("TRACCIA %.2f s il resto %.1f ms" % [Sessione.partita.passo_n / 60.0, (Time.get_ticks_usec() - a1) / 1000.0])
		else:
			effetti.fotogramma(1.0 / 30.0)
		var t1: int = Time.get_ticks_usec()
		for n: Node in processi:
			n.call(&"_process", 1.0 / 30.0)
		var t2: int = Time.get_ticks_usec()
		parti["eventi"].append(eventi_us[0])
		parti["fotogramma"].append(t1 - t0)
		parti["processi"].append(t2 - t1)
		parti["tutto"].append(eventi_us[0] + t2 - t0)
		carico.append([eventi_us[0] + t2 - t0, Sessione.partita.passo_n / 60.0, effetti.scoppi.vivi(), effetti.traccianti.in_volo(),
			effetti.aerei.quanti(), effetti.nastri.vive(), effetti.luci.accesi_ora(), effetti.rottami.vivi()])
	print("PESO %s: %d fotogrammi fino a %.0f s" % [_opzioni.get("missione", _opzioni.get("modo", "")), carico.size(), Sessione.partita.passo_n / 60.0])
	for nome: String in parti:
		var v: PackedInt32Array = parti[nome].duplicate()
		v.sort()
		var somma: int = 0
		for x: int in v:
			somma += x
		print("  %-10s media %.2f ms, 95%% %.2f ms, massimo %.2f ms" % [nome, somma / 1000.0 / maxi(1, v.size()), v[int(v.size() * 0.95)] / 1000.0, v[v.size() - 1] / 1000.0])
	var tipi: Array = lenti.keys()
	tipi.sort_custom(func(x: String, y: String) -> bool: return lenti[x] > lenti[y])
	for t: String in tipi.slice(0, 4):
		print("  evento più lento: %s %.2f ms" % [t, lenti[t] / 1000.0])
	carico.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in carico.slice(0, 4):
		print("  peggiore: %.2f ms a %.1f s · scoppi %d, traccianti %d, aerei che fumano %d, scie %d, luci %d, rottami %d" % [r[0] / 1000.0, r[1], r[2], r[3], r[4], r[5], r[6], r[7]])
	get_tree().quit()
