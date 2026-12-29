extends AiutoMenu
## Le missioni nuove fatte nella Regia, contro un sito finto: che cosa resta del file pubblicato, il tasto «Nuove» nella
## Campagna (c'è solo se c'è qualcosa), l'elenco e il tocco che chiede di volare. In fondo, le scene salvate.
## (Che si voli e non salvi niente lo provano prove/base/prova_bozza.gd.)

const Finto: GDScript = preload("res://prove/interfaccia/server_finto.gd")
const NUOVA: String = "res://prove/base/bozza_nuova_op3-g1.json"
const SCENARIO: String = "{\"base\": \"midway\", \"scenario\": {}}"
const BUONE: Array[String] = ["Alba su Midway", "Il secondo volo", "Partita veloce"]

var sito: RefCounted
var servizio: ServizioTornil
var cartella: String
var segreta: String = "parola di prova %d" % randi()


func _apri() -> void:
	sito = Finto.new()
	var base: String = sito.apri()
	sito.utenti = {"anna": segreta}
	cartella = ComuneConto.cartella("studio")
	servizio = ServizioTornil.new(cartella, base)
	servizio.chiamate.scadenza_s = 5.0


func _chiudi() -> void:
	servizio.chiudi()
	ComuneConto.svuota(cartella)
	sito.chiudi()


## come un gioco che non ha mai letto niente
static func _scorda() -> void:
	DirAccess.remove_absolute(MissioniSalvate.FILE)
	MissioniSalvate._letto = false
	MissioniSalvate._pubblicate = []


func _voce(n: int, titolo: String, documento: String, campagna: String = "", capitolo: String = "", numero: int = 0) -> Dictionary:
	return {"chiave": "m2026122916000%d" % n, "titolo": titolo, "campagna": campagna, "capitolo": capitolo, "numero": numero, "documento": documento}


## tre che si giocano (una missione, uno schieramento, una partita singola) e in mezzo quelle che no
func _pubblicate() -> Array:
	var missione: String = FileAccess.get_file_as_string(NUOVA)
	return [
		_voce(1, "Alba su Midway", missione, "Guerra mia", "Primo", 1),
		_voce(2, "Illeggibile", "non è json", "Guerra mia", "Primo", 2),
		_voce(3, "Il <secondo> volo", SCENARIO, "Guerra mia", "Secondo", 1),
		_voce(4, "Di una missione che non c'è", "{\"base\": \"op99-m9\", \"missione\": {}}", "Guerra mia", "Secondo", 2),
		"non è una voce",
		_voce(5, "", missione, "Guerra mia", "Secondo", 3),
		_voce(6, "Partita veloce", missione),
	]


func _titoli() -> Array:
	return MissioniSalvate.tutte().map(func(m: Dictionary) -> String: return m["titolo"])


func _scritte(s: Control) -> String:
	var tutte: PackedStringArray = []
	for n: Node in s.find_children("*", "Label", true, false):
		tutte.append((n as Label).text)
	return " | ".join(tutte)


func prova_dal_file_pubblicato_restano_le_missioni_che_si_giocano() -> void:
	_scorda()
	_apri()
	await servizio.accedi("anna", segreta)
	await MissioniSalvate.aggiorna(servizio.chiamate)
	uguale(_titoli(), [], "senza file (404) non c'è niente")
	sito.missioni = _pubblicate()
	await MissioniSalvate.aggiorna(servizio.chiamate)
	uguale(_titoli(), BUONE, "nell'ordine del file, senza le guaste e coi testi puliti")
	var prima_missione: Dictionary = MissioniSalvate.tutte()[0]
	uguale([prima_missione["campagna"], prima_missione["capitolo"], prima_missione["numero"]], ["Guerra mia", "Primo", 1], "il suo posto")
	uguale(prima_missione["documento"], FileAccess.get_file_as_string(NUOVA), "il documento com'è scritto")
	# il gioco si riapre e il sito non c'è, sbaglia, rimanda altrove o è la pagina di un wifi: vale l'ultima copia
	for guasto: int in [500, 302, 0, -1]:
		MissioniSalvate._letto = false
		MissioniSalvate._pubblicate = []
		if guasto < 0:
			sito.muto = true
			servizio.chiamate.scadenza_s = 0.3
		else:
			sito.forza("missioni.txt", guasto, 1)
		await MissioniSalvate.aggiorna(servizio.chiamate)
		uguale(_titoli(), BUONE, "guasto %d: vale l'ultima copia" % guasto)
	sito.guarisci()
	servizio.chiamate.scadenza_s = 5.0
	sito.missioni = []
	await MissioniSalvate.aggiorna(servizio.chiamate)
	uguale(_titoli(), [], "ritirate tutte, non resta niente")
	MissioniSalvate._letto = false
	uguale(_titoli(), [], "neanche nella copia")
	_scorda()
	_chiudi()


func prova_il_tasto_nuove_apre_l_elenco_e_un_tocco_chiede_di_volare() -> void:
	var v: Dictionary = prima()
	_apri()
	await servizio.accedi("anna", segreta)
	for formato: String in ["390x844", "844x390", "820x1180", "1180x820", "375x667", "667x375"]:
		_scorda()
		sito.missioni = []
		var vista: SubViewport = schermo(formato)
		var m: MenuPrincipale = await menu_in(vista)
		var chiesto: Array = []
		m.chiede.connect(func(azione: StringName, dati: Dictionary) -> void: chiesto.append([azione, dati]))
		m.apri_voce(&"campagna")
		await fotogrammi(3)
		var c: SchermoCampagna = m.sopra as SchermoCampagna
		verifica(not c.tasto_nuove.visible, "%s: senza pubblicazioni c'è il tasto" % formato)
		sito.missioni = _pubblicate()
		await m._aggiorna_missioni(servizio.chiamate)     # arrivano a Campagna già aperta
		await fotogrammi(1)
		verifica(c.tasto_nuove.visible, "%s: il tasto non compare" % formato)
		verifica(c.tasto_nuove.size.x >= 40.0 and c.tasto_nuove.size.y >= 40.0, "%s: tasto piccolo %s" % [formato, c.tasto_nuove.size])
		var male: Array[String] = []
		for lingua: String in Traduzioni.LINGUE:
			Impostazioni.scrivi("gioco/lingua", lingua)
			await fotogrammi(1)
			c.impagina(true)
			male.append_array(_difetti(c, KitMenu.area(vista)).map(func(d: String) -> String: return lingua + " campagna: " + d))
		c.tasto_nuove.pressed.emit()
		await fotogrammi(3)
		verifica(m.sopra is SchermoStudio, "%s: il tasto non apre l'elenco" % formato)
		var s: SchermoStudio = m.sopra as SchermoStudio
		for lingua: String in Traduzioni.LINGUE:
			Impostazioni.scrivi("gioco/lingua", lingua)
			await fotogrammi(1)
			s.aggiorna()
			m.impagina()
			await fotogrammi(3)
			male.append_array(_difetti(s, KitMenu.area(vista)).map(func(d: String) -> String: return lingua + " elenco: " + d))
		verifica(male.is_empty(), "%s: %s" % [formato, "; ".join(male.slice(0, 6))])
		Impostazioni.scrivi("gioco/lingua", "en")
		await fotogrammi(1)
		s.aggiorna()
		await fotogrammi(3)
		var scritte: String = _scritte(s)
		var dove: int = 0
		for che: String in ["Guerra mia · Primo", "Alba su Midway", "Guerra mia · Secondo", "Il secondo volo", Traduzioni.t("SINGLE GAMES"), "Partita veloce"]:
			var qui: int = scritte.find(che, dove)
			verifica(qui >= 0, "%s: manca o è fuori posto «%s» in: %s" % [formato, che, scritte])
			dove = maxi(dove, qui)
		(s.find_child("Mia*3", true, false) as Button).pressed.emit()
		uguale(chiesto, [[&"mia", {"testo": SCENARIO}]], "%s: un tocco chiede di volare quella" % formato)
		escape(vista)
		verifica(m.sopra is SchermoCampagna, "%s: chiudendo l'elenco non si torna alla Campagna" % formato)
		escape(vista)
		verifica(m.sopra == null, "%s: la Campagna non si chiude" % formato)
		vista.queue_free()
		await fotogrammi(1)
	_scorda()
	_chiudi()
	dopo(v)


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
