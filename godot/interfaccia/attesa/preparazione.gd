class_name Preparazione
extends Node
## Prepara, un passo per fotogramma, ciò che altrimenti si caricherebbe e compilerebbe giocando: risorse (in sottofondo), ombre
## degli aerei dell'hangar (in un altro filo), poi materiali ed effetti disegnati uno alla volta in piccole viste nascoste, con
## le stesse impostazioni dello schermo vero. L'elenco non si scrive a mano: scene del percorso, pezzi di ScenaVolo, mezzi della
## missione vera (Battaglia), catalogo dell'hangar, personaggi, ricette degli effetti e ogni shader del progetto.

signal avanzata(frazione: float, gruppo: StringName)
signal finita

const LATO: Vector2i = Vector2i(128, 72)     ## le pipeline non dipendono dalla misura: piccola costa meno
## cartelle che non entrano nel gioco: prove, attrezzi e le scene che cuociono i dati
const FUORI: Array[String] = ["prove", "strumenti", "cuoci", "addons", "android", "uscite"]
## le scene che di proposito non si preparano, col motivo (la prova controlla che non ne resti fuori nessun'altra)
const ESCLUSE: Dictionary = {
	"res://avvio/principale.tscn": "è già caricata: è lei che mostra l'attesa",
	"res://interfaccia/attesa/attesa.tscn": "è la schermata d'attesa stessa",
	"res://effetti/trailer/trailer.tscn": "il trailer si filma con strumenti/effetti/trailer.sh, nel gioco non compare",
	"res://interfaccia/conto/conto.tscn": "l'account si apre a richiesta: solo pulsanti e testi",
	"res://mezzi/edifici/torre_controllo/torre_controllo.tscn": "nessuna missione la usa ancora; quando una la userà entrerà da sola",
	"res://mezzi/navi/petroliera/petroliera.tscn": "nessuna missione la usa ancora; quando una la userà entrerà da sola",
	"res://mezzi/aerei/pby/acqua.tscn": "controfigura del PBM, che ora ha il modello suo: nessuna missione la usa",
	"res://mezzi/navi/mezzo_da_sbarco/mezzo_da_sbarco.tscn": "controfigura degli LVT, che ora hanno il modello loro: nessuna missione la usa",
	"res://mezzi/navi/casablanca/casablanca.tscn": "la porterà la missione di Samar (op9-m4); quando una la userà entrerà da sola",
}
## peso di un passo mai misurato, in millisecondi
const PESO: Dictionary = {&"carica": 60.0, &"hangar": 500.0, &"volo": 500.0, &"armi": 250.0}
const INSIEME: int = 4       ## esplosioni preparate in un colpo solo

## ciò che resta in memoria per tutto il gioco: una pipeline vive finché vive il suo shader. Solo shader e materiali senza immagini:
## tenere anche modelli e texture costava 20 MB ad aereo, e sul telefono la memoria serve al volo
static var tenute: Array[Resource] = []
static var ultimi_tempi: Dictionary = {}  ## `tempi` dell'ultima preparazione finita: li legge la prova nel browser
static var _sorvegliata: bool = false
static var _armi_pronte: bool = false   ## le esplosioni sono le stesse per ogni missione: una volta basta

## mare, nuvole, effetti, mezzi e piloti già disegnati da quando il gioco è aperto: gli shader sono in `tenute`, e la missione dopo
## prepara solo ciò che ha di suo. Il cielo (da cui viene la luce) e le isole (ogni mappa ha le sue) si rifanno sempre
static var gia_visti: Dictionary[String, bool] = {}
## vero = si prepara anche ciò che questa missione non ha: serve a raccogliere tutti i programmi grafici (strumenti/web/registra-programmi.mjs)
static var _tutto: bool = OS.get_cmdline_user_args().has("--prepara=tutto")

## IL CODICE DELLA BATTAGLIA NON SI LEGGE ALL'APERTURA. Godot legge uno script insieme a tutti quelli che nomina: scrivere qui `Effetti` portava
## nel menu anche battaglia, piloti ed effetti, metà di tutto il codice, e prima della barra si aspettava il doppio (22/12). Perciò effetti e
## ricette qui si chiamano per percorso, e nel browser questi si leggono a menu aperto, uno ogni pochi fotogrammi (leggi_il_volo). L'ordine
## conta: prima chi non ha bisogno degli altri, così nessuno si sente. Il resto (nucleo/battaglia.gd) arriva con la prima missione.
const BATTAGLIA: PackedStringArray = ["effetti/scoppi/ricette.gd", "effetti/armi_viste.gd", "effetti/sedici_bit.gd", "effetti/bagliori.gd", "effetti/scoppi/scoppi.gd", "effetti/traccianti/traccianti.gd",
	"effetti/nastri/nastri.gd", "effetti/sul_modello.gd", "effetti/notte/luci_notte.gd", "effetti/aerei.gd", "effetti/luci.gd",
	"effetti/chiazze/chiazze.gd", "effetti/scie/scie_mare.gd", "effetti/navi.gd", "effetti/colonne/colonne.gd", "nucleo/ia/formazione.gd",
	"nucleo/ia/squadriglia.gd"]
const RICETTE: String = "res://effetti/scoppi/ricette.gd"
const PARACADUTISTA: String = "res://personaggi/paracadutista.gd"   ## per percorso, come BATTAGLIA
const RESPIRO: int = 6                   ## fotogrammi fra uno script e l'altro
static var _letti: Array[Script] = []    ## se no Godot li dimentica

var passi: Array[Dictionary] = []        ## {chiave, gruppo, fai: Callable, fatto: Callable -> bool}
var tempi: Dictionary = {}               ## chiave -> ms misurati (l'ultima volta, o in questa)
var frazione: float = 0.0

var _provvisorie: Array[Resource] = []   ## scene e modelli già letti: servono finché non si vede il menu, poi se ne vanno con l'attesa
var _visti: Dictionary[Material, bool] = {}   ## i materiali di cui si è già messo via lo shader
var _profilo: ProfiloGrafico
var _missione: Dictionary = {}
var _partita: Partita
var _viste: Dictionary[StringName, SubViewport] = {}
var _hangar: HangarScena
var _solo_menu: bool = false
var _palco: PalcoBriefing
var _effetti: Node3D                     ## Effetti: il nome della classe qui non si scrive, vedi BATTAGLIA
var _mezzi: Dictionary[int, VistaMezzo] = {}


## tutte le risorse (scene, shader) che il percorso caricherà, ricavate dai dati. `p` è la partita di prova della missione
static func risorse(missione: Dictionary, p: Partita) -> PackedStringArray:
	var r: PackedStringArray = []
	r.append_array(shader_del_gioco())
	var vie: Array[String] = []
	vie.assign(Principale.SCENE.values())
	for nome: StringName in ScenaVolo.PEZZI_MONDO + ScenaVolo.PEZZI_ALTRI:
		vie.append("res://%s/%s.tscn" % [nome, nome])
	vie.append(SchermataPalco.PALCO)
	vie.append("res://personaggi/paracadute/calotta.tscn")      # si apre a metà battaglia: non deve compilarsi lì
	# schermate, pannelli e sale dell'interfaccia: tutte, così una nuova entra da sola
	for via: String in file_del_gioco(".tscn", "res://interfaccia"):
		if not ESCLUSE.has(via):
			vie.append(via)
	for chi: StringName in personaggi():
		vie.append("res://personaggi/%s/%s.tscn" % [chi, chi])
	var prima: Dictionary = SchedaMezzo.ripieghi
	SchedaMezzo.ripieghi = missione.get("ripiego_modelli", {})
	for m: Mezzo in mezzi_da_preparare(p):
		var s: SchedaMezzo = _scheda_di(m)
		if s != null:
			vie.append(s.scena)
	for tipo: StringName in ordigni_da_preparare(p):
		vie.append(SchedaMezzo.di(tipo, &"ordigno").scena)
	SchedaMezzo.ripieghi = prima
	for id: StringName in CatalogoHangar.aerei():
		vie.append(CatalogoHangar.scheda(id).scena)
	for via: String in vie:
		if ResourceLoader.exists(via) and not r.has(via):
			r.append(via)
	return r


## ciò che serve alla prima schermata e basta: caricare qui mare, cielo e isole allungava l'apertura e riempiva la memoria per niente
static func del_menu() -> PackedStringArray:
	var r: PackedStringArray = file_del_gioco(".gdshader", "res://interfaccia")
	for id: StringName in CatalogoHangar.aerei():
		r.append(CatalogoHangar.scheda(id).scena)
	return r


static func shader_del_gioco() -> PackedStringArray:
	return file_del_gioco(".gdshader")


## i file con quell'estensione in tutto il progetto, anche dentro il pacchetto esportato (lì DirAccess non basta)
static func file_del_gioco(estensione: String, cartella: String = "res://") -> PackedStringArray:
	var trovati: PackedStringArray = []
	for voce: String in ResourceLoader.list_directory(cartella):
		if voce.ends_with("/"):
			if not FUORI.has(voce.trim_suffix("/")) and not voce.begins_with("."):
				trovati.append_array(file_del_gioco(estensione, cartella.path_join(voce.trim_suffix("/"))))
		elif voce.ends_with(estensione) and ResourceLoader.exists(cartella.path_join(voce)):
			# (l'elenco riporta anche i file di cui resta solo il «.uid»)
			trovati.append(cartella.path_join(voce))
	return trovati


## le scene che non sono né nell'elenco, né dentro una di quelle dell'elenco, né escluse con un motivo
static func scoperte(scene: PackedStringArray, elenco: PackedStringArray) -> PackedStringArray:
	var coperte: Dictionary[String, bool] = {}
	var coda: Array[String] = []
	coda.assign(elenco)
	while not coda.is_empty():
		var via: String = coda.pop_back()
		if coperte.has(via):
			continue
		coperte[via] = true
		for d: String in ResourceLoader.get_dependencies(via):
			var dove: String = d.get_slice("::", 2) if d.contains("::") else d
			if dove.ends_with(".tscn"):
				coda.append(dove)
	var fuori: PackedStringArray = []
	for via: String in scene:
		if not coperte.has(via) and not ESCLUSE.has(via):
			fuori.append(via)
	return fuori


## chi compare in primo piano o in cabina: le cartelle di personaggi/ con la loro scena
static func personaggi() -> Array[StringName]:
	var chi: Array[StringName] = []
	for voce: String in ResourceLoader.list_directory("res://personaggi/"):
		var nome: String = voce.trim_suffix("/")
		if voce.ends_with("/") and nome != "palco" and ResourceLoader.exists("res://personaggi/%s/%s.tscn" % [nome, nome]):
			chi.append(StringName(nome))
	return chi


## un mezzo per ogni modello e livrea della partita: bastano quelli, gli altri sono copie
static func mezzi_da_preparare(p: Partita) -> Array[Mezzo]:
	var uno: Array[Mezzo] = []
	var visti: Dictionary[String, bool] = {}
	if p != null:
		for m: Mezzo in ScenaVolo._tutti(p):
			var chiave: String = "%s|%s" % [m.tipo, m.livrea]
			if not visti.has(chiave):
				visti[chiave] = true
				uno.append(m)
	return uno


## le squadre che hanno un aereo con il posto del pilota
static func squadre_con_pilota(missione: Dictionary, p: Partita) -> Array[int]:
	var squadre: Array[int] = []
	var prima: Dictionary = SchedaMezzo.ripieghi
	SchedaMezzo.ripieghi = missione.get("ripiego_modelli", {})
	for m: Mezzo in mezzi_da_preparare(p):
		var s: SchedaMezzo = _scheda_di(m) if m is Aereo else null
		if s != null and s.punti.has(&"occhi") and not squadre.has(m.squadra):
			squadre.append(m.squadra)
	SchedaMezzo.ripieghi = prima
	return squadre


## bombe e siluri con un modello che qualcuno porta: chi li tiene nella stiva li mostra solo allo sgancio, e lì non deve fermarsi niente
static func ordigni_da_preparare(p: Partita) -> Array[StringName]:
	var tipi: Array[StringName] = []
	for a: Aereo in (p.aerei if p != null else [] as Array[Aereo]):
		for t: StringName in a.portati:
			var s: SchedaMezzo = SchedaMezzo.di(t, &"ordigno") if not tipi.has(t) else null
			if s != null and ResourceLoader.exists(s.scena):
				tipi.append(t)
	return tipi


## la partita vera della missione, solo per sapere che mezzi ci sono
static func partita_di(missione: Dictionary) -> Partita:
	if missione.is_empty() or not ResourceLoader.exists(Principale.PARTITA_VERA):
		return null
	var p: Partita = (load(Principale.PARTITA_VERA) as GDScript).new() as Partita
	var dati: Dictionary = missione.duplicate(true)
	dati["volo"] = {"profilo": Impostazioni.leggi("volo/profilo"), "aiuti": Impostazioni.leggi("volo/aiuti")}
	if not dati.has("difficolta"):
		dati["difficolta"] = Impostazioni.leggi("gioco/difficolta")
	FaseProva.metti(dati)
	p.seme = 1
	p.prepara(dati, 1)
	return p


static func _scheda_di(m: Mezzo) -> SchedaMezzo:
	for cat: StringName in ([&"aereo"] if m is Aereo else ([&"nave"] if m is Nave else [&"edificio", &"terra"])):
		var s: SchedaMezzo = SchedaMezzo.di(m.tipo, cat)
		if s != null and ResourceLoader.exists(s.scena):
			return s
	return null


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## costruisce i passi per questa missione. Nel browser mappa e mezzi arrivano dopo l'apertura: prima si prepara solo il menu (`volo`
## falso), poi, quando i pacchetti della missione sono montati, solo il volo (`menu` falso: vedi Scarico.prepara)
func elenca(id_missione: StringName, menu: bool = true, volo: bool = true) -> void:
	_profilo = Impostazioni.profilo_grafico()
	_missione = Campagna.missione(id_missione) if volo else {}
	_partita = partita_di(_missione)
	passi.clear()
	# i volti si vedono solo al briefing: nel browser, dove tenerli costa secondi, ognuno aspetta la prima missione in cui parla
	var volti: Array[StringName] = []
	if volo:
		if menu or _tutto:
			volti = personaggi()
		elif not gia_visti.has("volto:" + Scorta.volto(_missione)):
			volti = [Scorta.volto(_missione)]
		# un volto che arriva a volo cominciato (battaglie libere sul telefono) non si chiama adesso: si scaricherebbe prima del decollo
		volti = volti.filter(func(c: StringName) -> bool: return not Pacchetti.deve_arrivare("res://personaggi/%s/%s.tscn" % [c, c]))
	var da_caricare: PackedStringArray = Scorta.elenco(_missione, _profilo) if not menu else (risorse(_missione, _partita) if volo else del_menu())
	_solo_menu = menu and not volo
	for chi: StringName in personaggi():
		var via: String = "res://personaggi/%s/%s.tscn" % [chi, chi]
		if not volti.has(chi) and da_caricare.has(via):
			da_caricare.remove_at(da_caricare.find(via))
		elif volti.has(chi) and not da_caricare.has(via):
			da_caricare.append(via)
	for via: String in da_caricare:
		# sul telefono una parte arriva a volo cominciato: chiederla adesso fallirebbe, e Godot ricorderebbe il fallimento
		if Pacchetti.deve_arrivare(via):
			continue
		_passo("carica:" + via, &"carica", func() -> void: ResourceLoader.load_threaded_request(via), _caricata.bind(via))
	if menu:
		_passi_hangar()
	if volo:
		_passi_volo(menu or not _armi_pronte, COSE_DEL_TEMPO if menu or _tutto else tempo_di(_missione))
	for chi: StringName in volti:
		_passo("volto:" + chi, &"hangar" if menu else &"volo", _sul_palco.bind(chi))


## esegue i passi, uno alla volta: il passo conta come fatto solo dopo che il suo fotogramma è stato disegnato.
## `limite` in secondi, 0 = nessuno: passato quello si saltano volo e armi. Vale dalla seconda apertura, quando ciò che la prima ha
## compilato sta già sul disco e rifare tutto a ogni avvio farebbe solo aspettare
func esegui(limite: float = 0.0) -> void:
	var inizio: int = Time.get_ticks_msec()
	_lascia_all_uscita(get_tree())
	var mondo: Array = [Mondo.ora, Mondo.livello, Mondo.foschia, Mondo.azimut, Mondo.vento]
	var ripieghi: Dictionary = SchedaMezzo.ripieghi
	var totale: float = 0.0
	for p: Dictionary in passi:
		totale += _peso(p)
	var fatto: float = 0.0
	for p: Dictionary in passi:
		var peso: float = _peso(p)
		if limite > 0.0 and p["gruppo"] in [&"volo", &"armi"] and Time.get_ticks_msec() - inizio > limite * 1000.0:
			fatto += peso
			continue
		var da: int = Time.get_ticks_usec()
		(p["fai"] as Callable).call()
		var pronto: Callable = p["fatto"]
		while pronto.is_valid() and not pronto.call():
			await get_tree().process_frame
		for i: int in _fotogrammi(p):   # disegnato: qui si compila
			await get_tree().process_frame
		if not is_inside_tree():
			return
		if p["gruppo"] == &"hangar" or p["chiave"].begins_with("volto:"):   # aerei dell'hangar e volti si danno il cambio: alla fine ne resterebbe uno solo
			_raccogli_tutto()
		_togli_di_mezzo()
		if p["gruppo"] in [&"volo", &"armi"]:
			gia_visti[p["chiave"]] = true
		tempi[p["chiave"]] = (Time.get_ticks_usec() - da) / 1000.0
		fatto += peso
		frazione = fatto / totale
		avanzata.emit(frazione, p["gruppo"])
	if _solo_menu and _hangar != null:   # il menu viene subito dopo: riceve questo hangar, non ne costruisce un altro uguale
		_hangar.get_parent().remove_child(_hangar)
		HangarScena.pronto = _hangar
		_hangar = null
	_raccogli_tutto()
	for v: SubViewport in _viste.values():
		v.queue_free()
	_viste.clear()
	_mezzi.clear()
	SchedaMezzo.ripieghi = ripieghi
	Mondo.vento = mondo[4]
	Mondo.mare_aperto()
	Mondo.imposta(mondo[0], mondo[1], mondo[2], mondo[3])
	await get_tree().process_frame
	ultimi_tempi = tempi
	if OS.has_feature("web"):   # nel registro della pagina: le prove su Safari vero leggono da qui dove se ne va l'attesa
		print("ATTESA ", riassunto(tempi))
	frazione = 1.0
	avanzata.emit(1.0, &"fine")
	finita.emit()


## un modello si vede nel fotogramma stesso in cui lo si aggiunge; particelle, mare e nuvole si muovono solo da quello dopo
static func _fotogrammi(p: Dictionary) -> int:
	if p["gruppo"] == &"carica":
		return 0
	return 1 if ["mezzo:", "ordigno:", "pilota:"].any(func(c: String) -> bool: return (p["chiave"] as String).begins_with(c)) else 2


## quanto è durata un'attesa e i passi che sono costati di più, in una riga
static func riassunto(t: Dictionary, quanti: int = 24) -> String:
	var chiavi: Array = t.keys()
	chiavi.sort_custom(func(a: Variant, b: Variant) -> bool: return float(t[a]) > float(t[b]))
	var totale: float = 0.0
	for k: Variant in chiavi:
		totale += float(t[k])
	return "%d ms in %d passi: %s" % [roundi(totale), chiavi.size(),
		", ".join(chiavi.slice(0, quanti).map(func(k: Variant) -> String: return "%s %d" % [k, roundi(float(t[k]))]))]


## Ciò che si tiene vivo va lasciato quando il gioco si chiude, prima del motore grafico: se restano materiali e shader
## in una variabile statica, Godot 4.8 (Mobile, seconda apertura) non esce più.
static func _lascia_all_uscita(albero: SceneTree) -> void:
	if not _sorvegliata:
		_sorvegliata = true
		albero.root.tree_exiting.connect(_lascia, CONNECT_ONE_SHOT)


static func _lascia() -> void:
	tenute.clear()
	if is_instance_valid(HangarScena.pronto):
		HangarScena.pronto.free()


func _passo(chiave: String, gruppo: StringName, fai: Callable, fatto: Callable = Callable()) -> void:
	passi.append({"chiave": chiave, "gruppo": gruppo, "fai": fai, "fatto": fatto})


func _peso(p: Dictionary) -> float:
	return maxf(10.0, float(tempi.get(p["chiave"], PESO[p["gruppo"]])))


func _caricata(via: String) -> bool:
	match ResourceLoader.load_threaded_get_status(via):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		ResourceLoader.THREAD_LOAD_LOADED:
			_metti_via(ResourceLoader.load_threaded_get(via))
		_:   # in sottofondo non è andata: si libera la richiesta, se no il caricamento dopo riceve lo stesso errore, e si carica qui
			ResourceLoader.load_threaded_get(via)
			_metti_via(load(via))
	return true


func _metti_via(r: Resource) -> void:
	if r is Shader:
		tenute.append(r)
	else:
		_provvisorie.append(r)


## una vista nascosta con il suo mondo, impostata come lo schermo vero
func _vista(nome: StringName) -> SubViewport:
	if not _viste.has(nome):
		var v: SubViewport = SubViewport.new()
		v.name = String(nome)
		v.size = LATO
		v.own_world_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		ScenaVolo.applica_profilo(v, _profilo)
		add_child(v)
		_viste[nome] = v
	return _viste[nome]


# ---------------------------------------------------------------- hangar e volti

func _passi_hangar() -> void:
	var lavori: Dictionary[StringName, bool] = {}
	_passo("hangar:sala", &"hangar", func() -> void:
		for id: StringName in CatalogoHangar.aerei():   # le ombre si calcolano in un altro filo, intanto si va avanti
			var s: SchedaMezzo = CatalogoHangar.scheda(id)
			AereoHangar.prepara_posa(self, s, load(s.scena) as PackedScene, HangarScena.MUSO)
		_hangar = (load(MenuPrincipale.SCENA_HANGAR) as PackedScene).instantiate() as HangarScena
		_vista(&"hangar").add_child(_hangar)
		_hangar.imposta_profilo(_profilo))
	for id: StringName in CatalogoHangar.aerei():
		lavori[id] = true
		var s: SchedaMezzo = CatalogoHangar.scheda(id)
		_passo("hangar:" + id, &"hangar", func() -> void: pass, func() -> bool:
			if not AereoHangar.posa_pronta(s, HangarScena.MUSO):
				return false
			if lavori[id]:
				lavori[id] = false
				_hangar.mostra(id)
			return true)


func _sul_palco(chi: StringName) -> void:
	if _palco == null:
		_palco = (load(SchermataPalco.PALCO) as PackedScene).instantiate() as PalcoBriefing
		_vista(&"palco").add_child(_palco)
		_palco.imposta_profilo(_profilo)
	_palco.metti(chi)


# ---------------------------------------------------------------- volo

func _passi_volo(armi: bool, del_tempo: Array[StringName]) -> void:
	_passo("volo:partita", &"volo", func() -> void:
		SchedaMezzo.ripieghi = _missione.get("ripiego_modelli", {})
		AmbienteMissione.applica(_missione)
		var camera: Camera3D = Camera3D.new()
		camera.name = "Camera"
		camera.far = 40000.0
		camera.position = Vector3(0.0, 60.0, 0.0)
		_vista(&"volo").add_child(camera)
		camera.current = true)
	for nome: StringName in ScenaVolo.PEZZI_MONDO + [&"effetti"]:
		var serve: bool = armi or nome in [&"cielo", &"isole"] or not gia_visti.has("volo:" + nome)
		if serve and ResourceLoader.exists("res://%s/%s.tscn" % [nome, nome]):
			_passo("volo:" + nome, &"volo", _monta.bind(nome))
	for m: Mezzo in mezzi_da_preparare(_partita):
		if armi or not gia_visti.has("mezzo:%s|%s" % [m.tipo, m.livrea]):
			_passo("mezzo:%s|%s" % [m.tipo, m.livrea], &"volo", _mezzo.bind(m))
	for squadra: int in squadre_con_pilota(_missione, _partita):
		if armi or not gia_visti.has("pilota:%d" % squadra):
			_passo("pilota:%d" % squadra, &"volo", _pilota.bind(squadra))
	# chi si lancia nasce a metà battaglia: il suo programma grafico si compilava lì, e di nuovo al lancio dopo (Safari, 23/12)
	if armi or not gia_visti.has("volo:paracadute"):
		_passo("volo:paracadute", &"volo", _paracadute)
	for tipo: StringName in ordigni_da_preparare(_partita):
		if not armi and gia_visti.has("ordigno:" + tipo):
			continue
		_passo("ordigno:" + tipo, &"volo", func() -> void:
			var n: Node3D = VistaOrdigno.modello(tipo, _profilo)
			n.position = _davanti(0.0, 20.0)
			_vista(&"volo").add_child(n))
	if armi and ResourceLoader.exists("res://effetti/effetti.tscn"):
		var scoppi: Array = (_costante(RICETTE, "TUTTE") as Dictionary).keys()
		for i: int in range(0, scoppi.size(), INSIEME):
			_passo("scoppio:" + scoppi[i], &"armi", _scoppi.bind(scoppi.slice(i, i + INSIEME)))
		_passo("colpetti", &"armi", func() -> void:
			for tipo: StringName in _costante(RICETTE, "COLPETTI"):
				_effetti.lancia(tipo, _davanti(0.0, 60.0), Vector3.UP, 1.0))
		_passo("fumo", &"armi", _fumo_e_traccianti)
	if ResourceLoader.exists("res://effetti/effetti.tscn"):
		for cosa: StringName in _costante("res://effetti/effetti.gd", "DA_MOSTRARE"):
			if (armi and not cosa in COSE_DEL_TEMPO) or (cosa in del_tempo and (armi or not gia_visti.has("effetto:" + cosa))):
				_passo("effetto:" + cosa, &"armi", func() -> void: _effetti.mostra(cosa, _davanti(0.0, 60.0)))
	_passo("volo:insieme", &"volo", func() -> void:
		_tutto_insieme()
		_armi_pronte = true)
	if &"pioggia" in del_tempo and (armi or not gia_visti.has("volo:pioggia")):   # righe, tende e nuvole grosse si vedono solo col brutto tempo
		_passo("volo:pioggia", &"volo", func() -> void:
			Mondo.imposta(Mondo.ora, 3.0, Mondo.foschia, Mondo.azimut)
			_tutto_insieme())


## ciò che una missione può non avere: prepararlo sempre erano due secondi di attesa su dieci in Safari (22/12), e su 51 missioni piove in cinque.
## Con margine: chi manca qui si compila in volo, ed è uno scatto. Una missione che non dice il suo tempo prepara tutto
const COSE_DEL_TEMPO: Array[StringName] = [&"pioggia", &"rovescio", &"notte"]


static func tempo_di(missione: Dictionary) -> Array[StringName]:
	var a: Dictionary = missione.get("ambiente", {})
	if a.is_empty():
		return COSE_DEL_TEMPO
	var r: Array[StringName] = []
	var rovesci: Variant = a.get("rovesci", 0)
	if float(a.get("livello", 0.0)) > 0.85 or (not (rovesci as Array).is_empty() if rovesci is Array else int(rovesci) > 0):
		r.append_array([&"pioggia", &"rovescio"])
	var ora: float = AmbienteMissione.ora(missione)
	if ora > 17.5 or ora < 6.5:             # le luci si accendono quando Mondo.buio() lascia lo zero: 18 e 6
		r.append(&"notte")
	return r


func _monta(nome: StringName) -> void:
	var camera: Camera3D = _vista(&"volo").get_node(^"Camera") as Camera3D
	var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
	if nome == &"isole":
		var mappa: String = AmbienteMissione.mappa(_missione)
		if mappa == "":
			n.free()
			return
		n.call(&"imposta_mappa", mappa)
	_vista(&"volo").add_child(n)
	if nome == &"effetti":
		_effetti = n as Node3D
		_effetti.metti_viste(_mezzi)
	for m: StringName in [&"imposta_profilo", &"imposta_camera"]:
		if n.has_method(m):
			n.call(m, _profilo if m == &"imposta_profilo" else camera)
	if nome == &"cielo":
		accendi_ombre_aerei(n, RenderingServer.get_current_rendering_method())


## le ombre degli aerei nascono solo a partita montata e si vedono col primo aereo basso: il loro programma si compilava lì,
## a battaglia in corso (Safari, 23/12). Qui se ne disegna una, vuota; dove il sole fa le ombre vere non nasce niente
static func accendi_ombre_aerei(cielo: Node, metodo: String) -> MultiMeshInstance3D:
	if not cielo.has_method(&"prepara_ombre_aerei"):
		return null
	cielo.call(&"prepara_ombre_aerei", metodo)
	var ombre := cielo.get_node_or_null(^"OmbreAerei") as MultiMeshInstance3D
	if ombre != null:
		ombre.multimesh.visible_instance_count = 1
		ombre.visible = true
	return ombre


## ciò che è già stato disegnato si nasconde: se no ogni passo ridisegna mare, isole e mezzi di tutti quelli prima, e aspetta loro.
## Restano la luce e il cielo, da cui dipendono gli shader degli altri, e gli effetti
func _togli_di_mezzo() -> void:
	if _viste.has(&"volo"):
		for n: Node in _viste[&"volo"].get_children():
			if n is Node3D and not n is Camera3D and n != _effetti and n.name != &"Cielo":
				(n as Node3D).visible = false


## alla fine tutto insieme, come in battaglia: uno scoppio accanto a un aereo, sopra il mare
func _tutto_insieme() -> void:
	for n: Node in _viste[&"volo"].get_children():
		if n is Node3D:
			(n as Node3D).visible = true
	if _effetti != null:
		_effetti.lancia(&"aereo", _davanti(0.0, 45.0), Vector3.UP, 0.5)


func _davanti(x: float, lontano: float, su: float = 0.0) -> Vector3:
	return Vector3(x, 60.0 + su, -lontano)


## un mezzo della partita di prova, messo davanti alla camera
func _mezzo(m: Mezzo) -> void:
	var v: VistaMezzo = ScenaVolo._vista_per(m)          # la stessa vista della battaglia: carri e jeep non hanno un modello loro
	m.pos = _davanti((_mezzi.size() % 5 - 2) * 14.0, 40.0 if m is Aereo else 260.0, -8.0)
	_vista(&"volo").add_child(v)
	v.prepara(m, _profilo)
	v.disegna(0.0, 0.0)
	_mezzi[m.id] = v
	if m is Aereo:      # la tinta degli aerei lontani (VistaAereo.da_lontano) si prepara qui, non al primo nemico che si vede
		var quadro: MeshInstance3D = MeshInstance3D.new()
		quadro.mesh = QuadMesh.new()
		quadro.material_overlay = VistaAereo.scuro(1)
		v.add_child(quadro)


## il pilota da vicino ha le ossa e un materiale suo: gli aerei qui sopra sono troppo lontani per mostrarlo. Uno accanto e uno oltre lo stacco
func _pilota(squadra: int) -> void:
	for lontano: float in [4.0, PilotaInCabina.VICINO_FINO_A + 10.0]:
		var p: PilotaInCabina = PilotaInCabina.per_squadra(squadra)
		_vista(&"volo").add_child(p)
		p.siedi(_davanti(0.0, lontano))


## chi si lancia col paracadute, a calotta aperta: uno per squadra da vicino e uno oltre lo stacco, dove la figura è un'altra
func _paracadute() -> void:
	var stacco: float = maxf(35.0, float(_costante(PARACADUTISTA, "LONTANO_DA")) * _profilo.mezzi_dettaglio)
	for squadra: int in [Mezzo.USA, Mezzo.GIAPPONE]:
		for lontano: float in [22.0, stacco + 30.0]:
			var p: Node3D = (load(PARACADUTISTA) as GDScript).new() as Node3D
			_vista(&"volo").add_child(p)
			p.set(&"aperta", 1.0)
			p.call(&"prepara", squadra, _davanti(-6.0 + 4.0 * squadra, lontano, -4.0), Vector3.ZERO, _profilo)


static func _costante(via: String, nome: String) -> Variant:
	return (load(via) as GDScript).get_script_constant_map()[nome]


## a menu aperto, mentre si guarda: vedi BATTAGLIA
static func leggi_il_volo(albero: SceneTree) -> void:
	if not _letti.is_empty():
		return
	for via: String in BATTAGLIA:
		for i: int in RESPIRO:
			await albero.process_frame
		_letti.append(load("res://" + via) as Script)


## scoppi diversi nello stesso fotogramma: lo shader è uno solo, e ogni fotogramma in più è attesa
func _scoppi(tipi: Array) -> void:
	_effetti.scoppi.svuota()   # quelli di prima sono già stati visti
	for i: int in tipi.size():
		_effetti.lancia(tipi[i], _davanti((i - 1.5) * 12.0, 90.0), Vector3.UP, 0.4)


func _fumo_e_traccianti() -> void:
	for m: VistaMezzo in _mezzi.values():
		if m is VistaAereo:
			for t: Evento.Tipo in [Evento.Tipo.SPARO, Evento.Tipo.FUMO, Evento.Tipo.INCENDIO]:
				var e: Evento = Evento.new(t, m.mezzo.pos)
				e.chi = m.mezzo.id
				e.da = m.mezzo.id
				e.nome = &"m2_50" if t == Evento.Tipo.SPARO else (&"nero" if t == Evento.Tipo.FUMO else &"motore")
				e.verso = Vector3.FORWARD
				_effetti.evento(e)
			return


# ---------------------------------------------------------------- tenere in memoria

## i materiali disegnati nelle viste: con loro restano vivi gli shader che Godot scrive da sé (StandardMaterial3D, cielo…)
func _raccogli_tutto() -> void:
	for v: SubViewport in _viste.values():
		for n: Node in v.find_children("*", "", true, false):
			for m: Material in materiali_di(n):
				if m != null and not _visti.has(m):
					_visti[m] = true
					var leggera: Resource = _senza_immagini(m)
					if not tenute.has(leggera):
						tenute.append(leggera)


## di un materiale basta lo shader. Quello di un BaseMaterial3D lo scrive Godot dalle sue opzioni, non dalle immagini: lo tiene vivo una
## copia con le stesse opzioni e nessuna immagine
static func _senza_immagini(m: Material) -> Resource:
	if m is ShaderMaterial:
		return (m as ShaderMaterial).shader
	if m is BaseMaterial3D:
		var c: BaseMaterial3D = m.duplicate() as BaseMaterial3D
		for i: int in BaseMaterial3D.TEXTURE_MAX:
			c.set_texture(i, null)
		c.get_rid()   # Godot scrive lo shader solo quando qualcuno usa il materiale: senza questa riga la copia non tiene vivo niente
		return c
	return m


static func materiali_di(n: Node) -> Array[Material]:
	var r: Array[Material] = []
	var maglia: Mesh = null
	if n is GeometryInstance3D:
		r.append((n as GeometryInstance3D).material_override)
		r.append((n as GeometryInstance3D).material_overlay)
	if n is MeshInstance3D:
		maglia = (n as MeshInstance3D).mesh
		if maglia != null:
			for i: int in maglia.get_surface_count():
				r.append((n as MeshInstance3D).get_active_material(i))
				r.append(maglia.surface_get_material(i))   # quello del modello, sotto il vestito: Godot prepara anche lui
	elif n is MultiMeshInstance3D:
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		maglia = mm.mesh if mm != null else null
		if maglia != null:
			for i: int in maglia.get_surface_count():
				r.append(maglia.surface_get_material(i))
	elif n is GPUParticles3D:
		var g: GPUParticles3D = n as GPUParticles3D
		r.append(g.process_material)
		for i: int in g.draw_passes:
			maglia = g.get_draw_pass_mesh(i)
			if maglia != null:
				for k: int in maglia.get_surface_count():
					r.append(maglia.surface_get_material(k))
	elif n is WorldEnvironment:
		var a: Environment = (n as WorldEnvironment).environment
		if a != null and a.sky != null:
			r.append(a.sky.sky_material)
	elif n is CanvasItem:
		r.append((n as CanvasItem).material)
	return r
