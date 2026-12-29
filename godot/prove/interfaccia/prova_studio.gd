extends Prova
## Il tasto «Studio» del menu contro un sito finto: le missioni pubblicate, per campagna, e quella che si tocca arriva com'è scritta.
## (Che si voli e non salvi niente lo provano prove/base/prova_bozza.gd.)

const Comune: GDScript = preload("res://prove/interfaccia/comune_conto.gd")
const Finto: GDScript = preload("res://prove/interfaccia/server_finto.gd")
const NUOVA: String = "res://prove/base/bozza_nuova_op3-g1.json"

var sito: RefCounted
var servizio: ServizioTornil
var cartella: String
var segreta: String = "parola di prova %d" % randi()


func _apri() -> void:
	sito = Finto.new()
	var base: String = sito.apri()
	sito.utenti = {"anna": segreta}
	cartella = Comune.cartella("studio")
	servizio = ServizioTornil.new(cartella, base)
	servizio.chiamate.scadenza_s = 5.0


func _chiudi() -> void:
	servizio.chiudi()
	Comune.svuota(cartella)
	sito.chiudi()


func _capo(id: int, titolo: String, campagna: String = "", capitolo: String = "", numero: int = 0) -> Dictionary:
	return {"id": id, "titolo": titolo, "campagna": campagna, "capitolo": capitolo, "numero": numero, "versione": 1}


func _scritte(s: SchermoStudio) -> String:
	var tutte: PackedStringArray = []
	for n: Node in s.find_children("*", "", true, false):
		if n is Label:
			tutte.append((n as Label).text)
		elif n is Button:
			tutte.append((n as Button).text)
	return " | ".join(tutte)


func prova_le_missioni_pubblicate_si_vedono_per_campagna_e_si_scelgono() -> void:
	_apri()
	var testo: String = FileAccess.get_file_as_string(NUOVA)
	sito.studio.assign([
		{"capo": _capo(4, "Alba su Midway", "Guerra mia", "Primo", 1), "documento": testo},
		{"capo": _capo(9, "Partita veloce"), "documento": "{\"base\": \"op3-m1\"}"},
	])
	await servizio.accedi("anna", segreta)
	var s: SchermoStudio = SchermoStudio.new(servizio.chiamate)
	var scelte: Array[String] = []
	s.scelta.connect(func(d: String) -> void: scelte.append(d))
	radice.add_child(s)
	s.impagina(Rect2(0, 0, 420, 700), 1.0)
	verifica(await Comune.aspetta(func() -> bool: return not s.esito.is_empty()), "il sito non risponde")
	await fotogrammi(3)
	uguale((s.esito["missioni"] as Array).size(), 2, "le pubblicate")
	var scritte: String = _scritte(s)
	for che: String in ["Guerra mia · Primo", "Alba su Midway", "Partita veloce"]:
		verifica(scritte.contains(che), "manca «%s» in: %s" % [che, scritte])
	verifica(s.find_child("Mia4", true, false) is Button and s.find_child("Mia9", true, false) is Button, "manca il tasto di una missione")

	await s.prendi(9)                        # un documento che il gioco non sa leggere
	uguale(scelte.size(), 0, "parte una missione guasta")
	await fotogrammi(3)
	verifica(_scritte(s).contains(Traduzioni.t("This mission does not open: publish it again from the studio.")), "non dice che non si apre")
	await s.prendi(4)
	uguale(scelte, [testo] as Array[String], "arriva il documento com'è scritto")
	s.free()
	_chiudi()


func prova_se_il_sito_non_risponde_si_riprova() -> void:
	_apri()
	await servizio.accedi("anna", segreta)
	sito.forza("studio.pubblicate", 500, 1)
	var s: SchermoStudio = SchermoStudio.new(servizio.chiamate)
	radice.add_child(s)
	s.impagina(Rect2(0, 0, 420, 700), 1.0)
	await Comune.aspetta(func() -> bool: return not s.esito.is_empty())
	uguale(s.esito["codice"], 500, "l'errore del sito")
	await s.chiedi()
	uguale(s.esito.get("codice"), 200, "riprovando arriva l'elenco")
	await fotogrammi(3)
	verifica(_scritte(s).contains(Traduzioni.t("Nothing published yet: press «Pubblica» in the studio.")), "non dice che non c'è ancora niente")
	s.free()
	_chiudi()


## la Battaglia aperta salvata nella Regia e pubblicata dalla repo: arriva a chi gioca, e tolta torna quella del gioco
func prova_le_scene_pubblicate_dalla_repo_si_leggono_e_si_tolgono() -> void:
	_apri()
	await servizio.accedi("anna", segreta)
	sito.scene = {"midway": {"ambiente": {"ora": 12}}}
	await SceneSalvate.aggiorna(servizio.chiamate)
	uguale(ModoAtollo.scenario("midway")["ambiente"]["ora"], 12.0, "la scena pubblicata si gioca")
	sito.scene = {}
	await SceneSalvate.aggiorna(servizio.chiamate)
	uguale(SceneSalvate.cambi, {}, "senza file non resta niente di salvato")
	DirAccess.remove_absolute(SceneSalvate.FILE)
	SceneSalvate._pronti.clear()
	_chiudi()
