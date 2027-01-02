extends Prova
## Nessuno scoppio e nessuno schizzo dal nulla. Nella Battaglia aperta le colonne d'acqua dei cannoni di bordo erano la gran parte di ciò
## che «scoppiava» in mare: centinaia al minuto, da navi a chilometri, senza un proiettile che si vedesse, disegnate come bombe e con un
## boato. Qui si prova che ognuna ha la sua granata in volo, che alza solo acqua, e che ogni effetto risale a un evento.

const SECONDI: float = 150.0
const VISTI: Array[Evento.Tipo] = [Evento.Tipo.GRANATA, Evento.Tipo.SALVA_NAVE, Evento.Tipo.SCOPPIO_BOMBA, Evento.Tipo.COLPO_MARE,
	Evento.Tipo.COLPO_NAVE, Evento.Tipo.SILURO_IN_ACQUA, Evento.Tipo.SILURO_A_SEGNO, Evento.Tipo.RIMBALZO, Evento.Tipo.SCHIANTO_MARE,
	Evento.Tipo.ESPLOSIONE, Evento.Tipo.NAVE_AFFONDA, Evento.Tipo.COLPO_TERRA]


func _effetti() -> Effetti:
	var fx: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(fx)
	fx.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	var camera := Camera3D.new()
	fx.add_child(camera)
	fx.imposta_camera(camera)
	Mondo.scorre = false
	Mondo.tempo = 100.0
	return fx


func prova_ogni_colonna_d_acqua_ha_la_sua_granata() -> void:
	var b := Battaglia.new()
	b.prepara(Modi.missione(&"atollo", {"aereo": "f6f", "seme": 21, "computer": false}), 21)
	var fx: Effetti = _effetti()
	fx._batterie = b.batterie
	var viste: Dictionary[int, VistaMezzo] = {}
	for n: Nave in b.navi:
		var v := VistaNave.new()
		radice.add_child(v)
		v.prepara(n, load("res://profili/mobile.tres") as ProfiloGrafico)
		viste[n.id] = v
	fx.metti_viste(viste)
	var in_volo: Dictionary = {}          # nave -> [[ora d'arrivo, dove]]
	var colonne: int = 0
	var senza_granata: Array[String] = []
	var come_bombe: int = 0
	var t: float = 0.0
	while t < SECONDI:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		t = b.secondi()
		Mondo.tempo += Partita.DT
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.GRANATA:
				if not in_volo.has(e.da):
					in_volo[e.da] = []
				(in_volo[e.da] as Array).append([t + e.forza, e.pos + e.vel * e.forza])
			var di_bordo: bool = String(e.arma).begins_with("granata") and (e.tipo == Evento.Tipo.COLPO_MARE or e.tipo == Evento.Tipo.SCOPPIO_BOMBA and e.nome == &"mare")
			if di_bordo:
				colonne += 1
				var trovata: bool = false
				var sue: Array = in_volo.get(e.da, [])
				for i: int in sue.size():
					if absf(float(sue[i][0]) - t) < 0.2 and (sue[i][1] as Vector3).distance_to(e.pos) < 5.0:
						sue.remove_at(i)
						trovata = true
						break
				if not trovata and senza_granata.size() < 5:
					senza_granata.append("%.1f s, nave %d" % [t, e.da])
			if not e.tipo in VISTI:
				continue
			var nati: int = fx.registro.nati
			fx.evento(e)
			if di_bordo:
				for v: Dictionary in fx.registro.voci().slice(-(fx.registro.nati - nati)) if fx.registro.nati > nati else []:
					come_bombe += int(not v["ricetta"] in [&"granata_mare", &"tuffo", &"mare", &"nebbia_mare"])
		if b.passo_n % 4 == 0:
			fx.fotogramma(4.0 * Partita.DT)
	nota("%d colonne d'acqua di cannoni, %d granate viste, %d effetti nati" % [colonne, fx.traccianti.granate_partite(), fx.registro.nati])
	verifica(colonne > 100, "nella Battaglia aperta le navi tirano davvero (%d)" % colonne)
	uguale(senza_granata, [] as Array[String], "nessuna colonna d'acqua senza la granata che ci arriva")
	verifica(fx.traccianti.granate_partite() >= colonne, "e ogni granata si disegna (%d)" % fx.traccianti.granate_partite())
	uguale(come_bombe, 0, "un colpo di cannone in mare alza solo acqua")
	uguale(fx.registro.senza_causa, 0, "ogni effetto risale a un evento o al suo seguito (%s)" % [fx.registro.orfani])
	uguale(fx.registro.scartati, 0, "nessun evento in un punto che non esiste")
	fx.queue_free()
	for v: VistaMezzo in viste.values():
		v.queue_free()


func prova_niente_dal_nulla() -> void:
	var fx: Effetti = _effetti()
	var e := Evento.new(Evento.Tipo.SCOPPIO_BOMBA, Vector3(0.0, 0.0, -300.0))
	e.nome = &"mare"
	e.forza = 0.0
	e.arma = &"fine_corsa"
	fx.evento(e)
	uguale(fx.registro.nati, 0, "un siluro a fine corsa affonda senza schizzi")
	e = Evento.new(Evento.Tipo.SCOPPIO_BOMBA, Vector3(NAN, 0.0, -300.0))
	e.nome = &"mare"
	fx.evento(e)
	uguale([fx.registro.nati, fx.registro.scartati], [0, 1], "un punto che non esiste non disegna niente")
	e = Evento.new(Evento.Tipo.SCOPPIO_BOMBA, Vector3(0.0, 0.0, -300.0))
	e.nome = &"mare"
	e.forza = 1.0
	e.da = 7
	e.arma = &"bomba_250"
	fx.evento(e)
	var v: Dictionary = fx.registro.voci()[-1]
	uguale([v["ricetta"], v["evento"], v["da"], v["arma"]], [&"bomba_mare", &"SCOPPIO_BOMBA", 7, &"bomba_250"], "una bomba resta una bomba, e si sa di chi è")
	uguale(RegistroEffetti.stato(v, fx.scoppi), &"acceso", "e il registro sa se è ancora acceso")
	fx.scoppi.lancia(&"bomba_mare", Vector3(0.0, 0.0, -300.0))
	uguale(fx.registro.senza_causa, 1, "uno scoppio lanciato senza evento si vede nel registro")
	fx.queue_free()


func prova_da_lontano_uno_schizzo_non_tuona() -> void:
	var tabella: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/suoni.json"))
	var riga: Dictionary = tabella["eventi"]["SCOPPIO_BOMBA"]
	uguale((riga.get("lontano_per_nome", {}) as Dictionary).get("mare"), [], "oltre %d m uno schizzo non suona come un'esplosione" % int(riga["da_metri"]))
