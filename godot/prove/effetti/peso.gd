extends "res://prove/effetti/battaglia.gd"
## Quanto costano gli effetti nei momenti più pieni di una missione (G3: 30 al secondo su iPhone).
##   godot --headless --path . res://prove/effetti/peso.tscn -- --missione=op3-m3 [--modo=atollo] [--fino=240] [--seme=7]
##   … --rendering-method gl_compatibility --rendering-driver opengl3_es (con xvfb) … -- --missione=op3-m3 --scheda=1 [--ogni=10]
## Con --scheda si disegna davvero, ogni tanti secondi, dalla camera di chi gioca: quanto prende il fotogramma con gli effetti e senza,
## e dove pesano di più quanto vale ogni famiglia (la si nasconde). Senza scheda grafica i millisecondi sono altissimi: vale la quota.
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
	if _opzioni.has("scheda"):
		await _scheda(volo, effetti)
		return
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


func _scheda(volo: ScenaVolo, effetti: Effetti) -> void:
	volo.pezzi[&"interfaccia"].set(&"visible", false)
	var famiglie: Array[String] = ["scoppi", "nastri", "traccianti", "aerei", "navi", "terra", "chiazze", "scie", "luci", "notte", "rovesci", "rottami", "veicoli"]
	var ogni: int = int(_opzioni.get("ogni", "10"))
	var fino: int = mini(_registrata.passi(), int(_opzioni["quale"]) * 60)
	var da: int = int(_opzioni.get("da", str(ogni)))
	while Sessione.partita.passo_n < fino and not Sessione.partita.finita:
		_un_passo(volo, effetti)
		var passo: int = Sessione.partita.passo_n
		if passo % (ogni * 60) != 0 or passo < da * 60:
			continue
		for i: int in 3:
			await get_tree().process_frame
		# il mondo (mare, cielo, isole) si nasconde: resta ciò che è mezzo o effetto, così la differenza non affoga nel rumore
		var nascosti: Array[Node3D] = []
		for chiave: StringName in volo.pezzi:
			var pezzo: Node3D = volo.pezzi[chiave] as Node3D
			if chiave != &"effetti" and pezzo != null and pezzo.visible:
				pezzo.visible = false
				nascosti.append(pezzo)
		_misura()
		var con: float = _misura()
		effetti.visible = false
		var senza: float = _misura()
		effetti.visible = true
		con = minf(con, _misura())
		var riga: String = "SCHEDA %3d s: effetti %4.0f ms su %4.0f senza il mondo, chiamate %d, scoppi %d" % [passo / 60, con - senza, con,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), effetti.scoppi.vivi()]
		if con - senza > float(_opzioni.get("soglia", "60")):
			var voci: PackedStringArray = []
			for f: String in famiglie:
				var n: Node3D = effetti.get(f) as Node3D
				if n == null or not n.visible:
					continue
				n.visible = false
				var d: float = con - _misura()
				n.visible = true
				if d > 15.0:
					voci.append("%s %.0f" % [f, d])
			riga += " · " + ", ".join(voci)
		if _opzioni.has("foto"):
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_jpg("%s/scheda-%03d.jpg" % [_opzioni["foto"], passo / 60], 0.85)
		for n: Node3D in nascosti:
			n.visible = true
		print(riga)
	get_tree().quit()


# il più veloce di tre disegni interi: la lettura dell'immagine aspetta che la scheda abbia finito
func _misura() -> float:
	var meglio: float = INF
	for i: int in 3:
		var t0: int = Time.get_ticks_usec()
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image()
		meglio = minf(meglio, (Time.get_ticks_usec() - t0) / 1000.0)
	return meglio
