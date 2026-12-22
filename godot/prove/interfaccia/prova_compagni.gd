extends Prova
## I compagni che la carriera ricorda: chi vola, chi si ferisce, chi non torna. E ciò che ne vede il giocatore.

const Comune: GDScript = preload("res://prove/interfaccia/comune_conto.gd")
## i primi piloti che arrivano nel gioco web (assegna() di src/squadriglia.js, carriera vuota): i due giochi condividono la squadriglia
const NOMI_WEB: Array[String] = ["J. NOVAK", "R. WHITLOCK", "W. SANTORO", "T. PARISH", "B. HALE", "C. RYAN", "D. VARGA", "H. THORNE", "M. DRAKE", "E. KOWALSKI", "F. DELANEY", "G. MCCABE", "L. ORTIZ", "P. BRANDT", "S. TANAKA", "A. BECKER", "J. KEMP", "R. MORENO", "W. COSTA", "T. PRUITT", "B. GALLO", "C. DUNN", "D. LINDQVIST", "H. HOLLIS"]


## un volo vinto a op3-m1, con la sorte dei due compagni: &"torna", &"ferito", &"caduto"
static func _vinci(c: Dictionary, tre: StringName, quattro: StringName = &"torna", abbattuti: int = 0, id: StringName = &"op3-m1") -> Dictionary:
	var volati: Array[Dictionary] = []
	var sorti: Array[StringName] = [tre, quattro]
	var posti: Array[Array] = Compagni.posti(Campagna.missione(id))
	for i: int in posti.size():
		var sorte: StringName = sorti[i] if i < 2 else &"torna"
		volati.append({"gruppo": posti[i][0], "posto": posti[i][1], "abbattuti": abbattuti, "vivo": sorte == &"torna", "salvo": sorte == &"ferito"})
	return RegoleCarriera.fine_missione(c, Comune.volo(String(id), {"dati_missione": Campagna.missione(id), "compagni": volati}))


static func _nomi(piloti: Array) -> Array:
	return piloti.map(func(p: Dictionary) -> String: return p["n"])


func prova_i_nomi_sono_quelli_del_gioco_web() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	for i: int in NOMI_WEB.size():
		Compagni._nuovo(c, false)
	uguale(_nomi(c["squadra"]), Array(NOMI_WEB), "stessi nomi nello stesso ordine")


func prova_chi_vola_in_ogni_missione() -> void:
	uguale(Compagni.posti(Campagna.missione(&"op3-m1")), [["rosso3", 0], ["rosso4", 0]] as Array[Array], "a Midway volano Rosso Tre e Rosso Quattro, non il capo")
	uguale(Compagni.posti({}), [] as Array[Array], "senza missione nessuno")
	var con: int = 0
	for id: StringName in Campagna.giocabili():
		var dati: Dictionary = Campagna.missione(id)
		var posti: Array[Array] = Compagni.posti(dati)
		verifica(posti.size() <= Compagni.INSIEME, "%s: al massimo tre" % id)
		con += int(not posti.is_empty())
		for p: Array in posti:
			var g: Dictionary = Campagna.gruppo(dati, StringName(p[0]))
			verifica(g["tipo"] == dati["giocatore"]["tipo"] and g["parte"] == dati["giocatore"]["parte"], "%s: %s vola col giocatore" % [id, p[0]])
	verifica(con >= 20, "quasi tutte le missioni hanno compagni: %d" % con)


func prova_chi_cade_non_torna_e_chi_si_lancia_si() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	var previsti: Array = _nomi(Compagni.assegna(c.duplicate(true), Campagna.missione(&"op3-m1")))
	uguale(previsti, NOMI_WEB.slice(0, 2), "i primi due")
	uguale(c["squadra"], [], "guardare chi vola non cambia la carriera")
	var r: Dictionary = _vinci(c, &"caduto", &"ferito")
	uguale(r["compagni"], [{"tipo": "caduto", "nome": previsti[0], "grado": 0}, {"tipo": "ferito", "nome": previsti[1], "grado": 0}] as Array[Dictionary], "le notizie")
	uguale(c["squadra"].map(func(p: Dictionary) -> int: return p["s"]), [2, 1], "uno caduto, uno ferito")
	for volo: int in 2:
		var chi: Array = _nomi(Compagni.assegna(c.duplicate(true), Campagna.missione(&"op3-m1")))
		verifica(not chi.has(previsti[0]) and not chi.has(previsti[1]), "volo %d: due facce nuove" % volo)
		_vinci(c, &"torna")
	var dopo: Array = _nomi(Compagni.assegna(c.duplicate(true), Campagna.missione(&"op3-m1")))
	verifica(dopo.has(previsti[1]) and not dopo.has(previsti[0]), "dopo due voli torna il ferito, il caduto mai: %s" % [dopo])
	uguale(_nomi(Compagni.elenco(c, "usa")["caduti"]), [previsti[0]], "resta nel ricordo")


func prova_contano_solo_i_voli_vinti() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	_vinci(c, &"torna")
	var prima: Array = c["squadra"].duplicate(true)
	var dati: Dictionary = Campagna.missione(&"op3-m1")
	var persi: Array = [{"gruppo": "rosso3", "posto": 0, "abbattuti": 1, "vivo": false, "salvo": false}]
	for e: Dictionary in [{"vinta": false}, {"vinta": false, "finito": false}, {"missione": ""}]:
		e.merge({"dati_missione": dati, "compagni": persi})
		uguale(RegoleCarriera.fine_missione(c, Comune.volo("op3-m1", e))["compagni"], [] as Array[Dictionary], "nessuna notizia: %s" % e.get("vinta"))
	uguale(c["squadra"], prima, "una missione persa si rigioca con gli stessi compagni")


func prova_si_sale_di_grado_e_volano_i_piu_esperti() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	uguale(_vinci(c, &"torna", &"torna", 2)["compagni"], [] as Array[Dictionary], "due abbattuti non bastano")
	var r: Array = _vinci(c, &"torna", &"torna", 2)["compagni"]
	uguale(r.map(func(n: Dictionary) -> Array: return [n["tipo"], n["grado"]]), [["promosso", 1], ["promosso", 1]], "al terzo il primo grado")
	c["squadra"].append({"id": 40, "n": "Z. ZORN", "a": 9, "v": 9, "s": 0, "r": 0})
	uguale(Compagni.assegna(c.duplicate(true), Campagna.missione(&"op3-m1"))[0]["n"], "Z. ZORN", "il più esperto per primo")


func prova_la_squadriglia_non_cresce_all_infinito() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	for i: int in 40:
		_vinci(c, [&"caduto", &"ferito", &"torna"][i % 3], [&"torna", &"ferito"][i % 2], i % 2)
		var tutti: Dictionary = Compagni.elenco(c, "usa")
		verifica(tutti["vivi"].size() <= Compagni.VIVI_MAX and tutti["caduti"].size() <= Compagni.CADUTI_MAX, "volo %d: %d e %d" % [i, tutti["vivi"].size(), tutti["caduti"].size()])
	uguale(DocumentoCarriera.pulisci(c)["squadra"], c["squadra"], "scrivere e rileggere non cambia nessuno")


## i giapponesi stanno nel blocco che il gioco web non conosce: devono passare da disco, dal web che lo toglie e da due dispositivi
func prova_i_giapponesi_sono_un_altra_squadriglia() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	_vinci(c, &"caduto", &"torna", 1, &"op3-g2")
	uguale(c["squadra"], [], "gli americani non ne sanno niente")
	var suoi: Dictionary = Compagni.elenco(c, Compagni.GIAPPONE)
	uguale(suoi["caduti"].size(), 1, "un caduto giapponese")
	verifica(suoi["vivi"].size() >= 1, "gli altri restano")
	var letta: Dictionary = DocumentoCarriera.pulisci(JSON.parse_string(Carriera.testo_json(c)))
	uguale(letta["godot"]["giappone"], c["godot"]["giappone"], "su disco e indietro")
	var dal_web: Dictionary = Carriera.pulisci(c)
	uguale(DocumentoCarriera.unisci(letta, dal_web)["godot"]["giappone"], c["godot"]["giappone"], "il web riscrive l'account e non li perde")
	var altro: Dictionary = letta.duplicate(true)
	_vinci(altro, &"torna", &"torna", 1, &"op3-g2")
	for x: Array in [[letta, altro], [altro, letta]]:
		var insieme: Dictionary = DocumentoCarriera.unisci(x[0], x[1])
		uguale(insieme["godot"]["giappone"], DocumentoCarriera.pulisci(altro)["godot"]["giappone"], "fra due dispositivi vince chi ha volato di più")
	verifica(DocumentoCarriera.pulisci({"v": 1, "godot": {"giappone": "rotto"}}) != null, "un valore rovinato non fa danni")


## la battaglia vera dice com'è andata a ognuno
func prova_dal_motore_al_debriefing() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op3-m1"), 3)
	var pilota: PilotaFinto = PilotaFinto.new()
	var aperti: Dictionary[int, bool] = {}
	while not b.finita and b.passo_n < 60 * 600:
		b.eventi.clear()
		b.passo(pilota.decidi(b))
		b.passo_n += 1
		if b.passo_n == 1200:                         # uno viene giù apposta, col paracadute
			b.abbatti(&"rosso4", 1, true)
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.PARACADUTE:
				aperti[e.chi] = true
	var volati: Array = b.resoconto()["compagni"]
	nota("%s, %s" % [b.esito, volati])
	uguale(volati.map(func(v: Dictionary) -> String: return v["gruppo"]), ["rosso1", "rosso3", "rosso4"], "i tre Wildcat")
	for v: Dictionary in volati:
		var a: Aereo = b.gruppi[StringName(v["gruppo"])].membri[v["posto"]]
		uguale(v["vivo"], a.vivo, "%s: vivo o no" % v["gruppo"])
		uguale(v["salvo"], aperti.has(a.id), "%s: il paracadute" % v["gruppo"])
	verifica(not volati[2]["vivo"] and volati[2]["salvo"], "Rosso Quattro si è lanciato")
