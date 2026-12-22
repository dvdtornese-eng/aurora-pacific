extends Prova
## Il percorso del giocatore: volo, fine, ritorno; il sipario; i comandi fermi durante i filmati.


func _principale() -> Principale:
	var p: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	p.nuova_partita = func() -> Partita: return PartitaFinta.new()
	p.nuovi_comandi = func() -> SorgenteComandi: return ComandiFinti.new()
	return p


func prova_volo_fine_e_ritorno() -> void:
	var g: Principale = _principale()
	radice.add_child(g)
	if g.scena != &"volo":
		g.vai(&"volo")
		await g.scena_cambiata
	uguale(g.scena, &"volo", "si vola")
	var p: Partita = Sessione.partita
	verifica(p is PartitaFinta and p.seme > 0, "la partita è partita, con un seme")
	verifica((g.attuale as ScenaVolo).regia.soggetto != null, "la camera ha il suo aereo")
	var dette: Array[StringName] = []
	var ascolta: Callable = func(e: StringName) -> void: dette.append(e)
	Sessione.partita_finita.connect(ascolta)
	p.esito = &"vittoria"
	p.finita = true
	var prima: int = p.passo_n
	for i: int in 30:
		Sessione.un_passo()
	Sessione.partita_finita.disconnect(ascolta)
	uguale(dette, [&"vittoria"] as Array[StringName], "l'esito si dice una volta sola")
	verifica(p.passo_n >= prima + 30, "dopo l'esito l'aereo vola ancora")
	g.vai(&"volo")   # riprova
	await g.scena_cambiata
	verifica(Sessione.partita != p and Sessione.partita != null, "riprovando comincia una partita nuova")
	Sessione.chiudi()


## 22/12, visto su Android: «riprova» cambia ora e tempo mentre la scena vecchia, già tolta, li ascolta ancora
func prova_riprova_una_missione_vera() -> void:
	var g: Principale = _principale()
	g.missione = Campagna.missione(&"op3-m1")
	radice.add_child(g)
	for i: int in 2:
		g.vai(&"volo")
		await g.scena_cambiata
		uguale(g.scena, &"volo", "volo numero %d" % (i + 1))
	Mondo.imposta(12.0, 0.0, 0.0)
	Sessione.chiudi()


func prova_comandi_fermi_nei_filmati() -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	Sessione.inizia(PartitaFinta.new(), {}, 7, ComandiFinti.new())
	s.regia.proietta(Filmato.da_dizionario({ "id": "x", "comandi_fermi": true, "inquadrature": [{ "dura": 5.0, "camera": "legata", "chi": "giocatore", "da": [14, 2, -6] }] }))
	Sessione.un_passo()
	uguale(Sessione.comandi.rollio, 0.0, "durante l'apertura chi gioca non tocca l'aereo")
	s.regia.salta()
	Sessione.un_passo()
	verifica(Sessione.comandi.rollio != 0.0, "saltando, i comandi tornano subito")
	Sessione.chiudi()
	Mondo.metti_origine(Vector3.ZERO)


func prova_schermate() -> void:
	var g: Principale = _principale()
	radice.add_child(g)
	var finta: SchermataFinta = SchermataFinta.new()
	g.add_child(finta)
	finta.chiede.connect(g._chiede)
	finta.premi(&"gioca", { "missione": "non-esiste", "difficolta": "facile" })
	await g.scena_cambiata
	uguale(g.missione.get("id"), "non-esiste", "la missione scelta arriva")
	uguale(g.missione.get("difficolta"), "facile", "con le sue opzioni")
	verifica(g.scena in [&"briefing", &"volo"], "dal menu si va al briefing, o in volo se non c'è ancora")
	Sessione.chiudi()


## chiudere il gioco mentre una scena si sta aprendo non deve dare errori (22/12: li dava nelle foto automatiche)
func prova_chiudere_mentre_si_apre() -> void:
	var g: Principale = _principale()
	radice.add_child(g)
	radice.remove_child(g)
	for i: int in 4:
		await radice.get_tree().process_frame
	verifica(not g.is_inside_tree() and g.scena != &"", "si è chiuso durante l'apertura")
	g.free()
	Sessione.chiudi()


## «riprendi»: si ricomincia dal punto scelto dalla missione, con la registrazione tagliata lì
func prova_riprendi_dal_punto_di_ripresa() -> void:
	var g: Principale = _principale()
	g.nuova_partita = func() -> Partita: return Battaglia.new()
	g.missione = VoloLibero.dati({})
	(g.missione["inneschi"] as Array).append({"id": "qui", "se": {"tipo": "tempo", "secondi": 1}, "allora": [{"tipo": "ripresa"}]})
	radice.add_child(g)
	if g.scena != &"volo":
		g.vai(&"volo")
		await g.scena_cambiata
	Sessione.set_physics_process(false)
	for i: int in 200:
		Sessione.un_passo()
	verifica(Sessione.ripresa != null, "il ritratto c'è")
	var quando: int = Sessione.ripresa.passo_n
	verifica(quando > 0 and quando < 80, "fatto dopo un secondo: passo %d" % quando)
	for i: int in 2:                             # quante volte si vuole
		var prima: Partita = Sessione.partita
		g._chiede(&"riprendi")
		await g.scena_cambiata
		verifica(Sessione.partita != prima and Sessione.partita.passo_n >= quando and Sessione.partita.passo_n < quando + 10, "si riparte da lì: passo %d" % Sessione.partita.passo_n)
		uguale(Sessione.registrazione.passi(), Sessione.partita.passo_n, "la registrazione segue")
		for j: int in 60:
			Sessione.un_passo()
	Sessione.set_physics_process(true)
	Sessione.chiudi()


## una scena tolta non ascolta più: la partita nuova parte nello stesso fotogramma in cui la vecchia aspetta di essere cancellata
func prova_la_scena_tolta_tace() -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	radice.remove_child(s)
	for segnale: Signal in [Sessione.evento, Sessione.passo_fatto, Sessione.partita_iniziata, Sessione.partita_chiusa, Mondo.origine_spostata]:
		for c: Dictionary in segnale.get_connections():
			verifica((c["callable"] as Callable).get_object() != s, "%s chiama ancora la scena tolta" % segnale.get_name())
	verifica(true, "")
	s.free()
