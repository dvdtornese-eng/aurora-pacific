extends Prova
## La Battaglia aperta a Midway: va avanti da sola senza crescere, lo schieramento è quello vero e sempre uguale, ognuno ha il suo compito, le
## ondate partono da ponti e piste, chi torna lo fa dove nessuno guarda, lo scenario cambia con la data. Per tararla a mano: prove/modi/lunga.tscn.

const MINUTI: float = 3.5
const VICINE: Vector2 = Vector2(1800.0, 5000.0)  ## m fra le due navi nemiche più vicine, alla partenza: gruppi separati, le più vicine sono i convogli da sbarco
const BORDO: float = 200.0             ## m: quanto mare in più attorno alla nave più esterna
const ARRIVA_A: float = 12000.0        ## m: si parte dal centro, a circa 7 km da ognuna delle due isole; la prima portaerei nemica è entro qui
const OGNI_S: float = 35.0             ## s fra un'ondata e l'altra della stessa parte
const ATTESA_S: float = 90.0           ## s al più che un'ondata aspetta un posto in cielo
const TIPI_MIN: int = 14               ## tipi di aerei in una battaglia, oltre a quello di chi gioca
const TIPI_MAX: int = 20               ## ogni tipo in più si scarica e resta in memoria: sul telefono non si va oltre
const RICORDATI_MAX: int = 80          ## mezzi che la partita tiene a mente: chi è caduto e sostituito deve uscirne


## `da_midway`: si parte sopra l'isola, lontano dalle flotte, per guardare che cosa succede dove chi gioca non c'è
func _apri(seme: int, scelte: Dictionary = {}, da_midway: bool = false) -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": seme, "computer": false}.merged(scelte, true))
	if da_midway:
		(m["giocatore"] as Dictionary).merge({"pos": [-1500, 480, 700], "rotta": 318}, true)
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, seme)
	return b


func _passo(b: Battaglia, c: ComandiVolo) -> void:
	b.eventi.clear()
	b.passo(c)
	b.passo_n += 1


## una partita vera, dall'inizio: tutto ciò che la direttiva del 23/12 chiede alla battaglia si guarda qui dentro, in una volta sola
func prova_va_avanti_da_sola() -> void:
	# un'ondata aspetta quando in aria si è al tetto: l'attesa si conta a parte, così la prova non dipende da come va quella partita
	var b: Battaglia = _apri(1)
	var chi: PilotaFinto = PilotaFinto.new()
	var aperti: Dictionary = {}
	var noti: Dictionary[int, bool] = {}
	var in_aria: int = 0
	var comparsi: PackedStringArray = []
	var non_dal_ponte: PackedStringArray = []
	var arenate: PackedStringArray = []
	var partite: Dictionary[String, Array] = {"usa": [], "giappone": []}
	var ritardi: Dictionary[String, Array] = {"usa": [], "giappone": []}      # quanto dopo l'ora dovuta è partita ogni ondata
	var viste: Dictionary[Ondate.Volo, bool] = {}
	var siluri: Dictionary[int, bool] = {}
	var allarmi: int = 0
	var a_tiro: float = INF
	while b.secondi() < MINUTI * 60.0:
		var dovute: Dictionary = b.infinita.ondate.prossima.duplicate()
		_passo(b, chi.decidi(b))
		for e: Evento in b.eventi:
			allarmi += int(e.tipo == Evento.Tipo.ALLARME)
			if e.tipo == Evento.Tipo.SGANCIO and e.nome == &"siluro" and b.mezzo(e.chi) != null:
				siluri[b.mezzo(e.chi).squadra] = true
		for a: Aereo in b.aerei:
			if noti.has(a.id):
				continue
			noti[a.id] = true
			if b.secondi() <= 1.0:
				continue
			if not Riserve.fuori_vista(b, a.pos, Riserve.LONTANO_ARIA):
				comparsi.append("%s a %.0f s, %.0f m" % [b.gruppo_di(a.id), b.secondi(), a.pos.distance_to(b.giocatore.pos)])
			var volo: Ondate.Volo = b.infinita.ondate.ultimo.get(b.gruppo_di(a.id))
			if volo != null and volo.ponte != &"" and not a.modello is Rullaggio:      # chi viene da fuori mappa entra in volo, mai in vista (sopra)
				non_dal_ponte.append("%s a %.0f s" % [b.gruppo_di(a.id), b.secondi()])
		for v: Ondate.Volo in b.infinita.ondate.voli:
			if (v.stato == &"decolla" or v.ponte == &"" and v.stato == &"in_volo") and not viste.has(v):
				viste[v] = true
				if b.secondi() < 5.0:      # chi era già per strada quando si apre il volo non è partito adesso
					continue
				(partite[v.parte] as Array).append(b.secondi())
				(ritardi[v.parte] as Array).append(maxf(0.0, b.secondi() - float(dovute[v.parte])))
		if b.passo_n % 6 != 0:
			continue
		for p: String in b.infinita.aperti:
			aperti[b.infinita.aperti[p]] = true
		in_aria = maxi(in_aria, b.infinita.in_aria(b))
		for n: Nave in b.navi:
			if n.vivo and b.mondo.quota_suolo(n.pos.x, n.pos.z) > 0.5 and not arenate.has(n.nome):
				arenate.append(n.nome)
		if b.passo_n % 300 == 0:
			a_tiro = minf(a_tiro, _fra_le_flotte(b))
	nota("aerei %d, insieme %d; partenze usa %s, giappone %s; allarmi %d; flotte a %.1f km" % [noti.size(), in_aria, partite["usa"], partite["giappone"], allarmi, a_tiro / 1000.0])
	verifica(not b.finita and b.giocatore.vivo, "dopo %d minuti si gioca ancora" % int(MINUTI))
	verifica(aperti.size() >= 3, "le cose da fare cambiano (%s)" % [aperti.keys()])
	verifica(in_aria <= b.infinita.tetto() + Infinita.POSTI_CACCIA, "mai più di %d aerei insieme (%d)" % [b.infinita.tetto() + Infinita.POSTI_CACCIA, in_aria])
	verifica(noti.size() > in_aria + 5, "ne sono arrivati di nuovi (%d)" % noti.size())
	var grandi: int = 0                          # le formazioni di passaggio si contano a parte, non prendono il posto a nessuno
	for x: Dictionary in b.infinita.dati["traversate"]["giro"]:
		grandi += b.gruppi[StringName(x["id"])].membri.size()
	verifica(b._per_id.size() <= RICORDATI_MAX + grandi and b._gruppo_di.size() <= RICORDATI_MAX + grandi + b.navi.size() + b.batterie.size() + (b._dati["bersagli"] as Array).size() + b.schiera.veicoli.size() + 10, "chi è stato sostituito esce dagli elenchi (%d, %d)" % [b._per_id.size(), b._gruppo_di.size()])
	uguale(comparsi, PackedStringArray(), "nessun aereo compare davanti agli occhi")
	uguale(arenate, PackedStringArray(), "nessuna nave finisce sulla terra")
	# 29/12: le flotte stanno una di fronte all'altra, e ci restano: ognuna gira attorno al suo posto
	verifica(a_tiro > VICINE.x * 0.7, "le flotte non si vengono addosso (%.1f km)" % (a_tiro / 1000.0))
	# «ogni tot escono i bombardieri ambo i lati, i torpedo mi piacciono»
	uguale(non_dal_ponte, PackedStringArray(), "le ondate partono solo da ponti e piste veri")
	for parte: String in partite:
		var quando: Array = partite[parte]
		verifica(quando.size() >= 2, "%s: in %d minuti almeno due ondate (%s)" % [parte, int(MINUTI), quando])
		var tardi: Array = ritardi[parte]
		for k: int in quando.size() - 1:
			# dopo un'attesa la seguente recupera (al massimo mezzo giro): tolto questo, il passo è regolare
			var passo: float = float(quando[k + 1]) - float(quando[k]) - float(tardi[k + 1]) + minf(float(tardi[k]), OGNI_S * 0.5)
			verifica(absf(passo - OGNI_S) < 35.0, "%s: a intervalli regolari (%.0f s, di cui %.0f di attesa)" % [parte, float(quando[k + 1]) - float(quando[k]), tardi[k + 1]])
			verifica(float(tardi[k + 1]) <= ATTESA_S, "%s: nessuna ondata aspetta troppo un posto in cielo (%.0f s)" % [parte, tardi[k + 1]])
	verifica(siluri.size() >= 1, "i siluranti sganciano davvero")
	verifica(allarmi >= 1, "e quando un'ondata arriva suonano le sirene")


## m fra le due navi di superficie nemiche più vicine (i sommergibili vanno fra le flotte avversarie: è il loro mestiere)
func _fra_le_flotte(b: Battaglia) -> float:
	var m: float = INF
	for n: Nave in b.navi:
		for x: Nave in b.navi:
			if n.squadra < x.squadra and n.vivo and x.vivo and n.classe != &"sommergibile" and x.classe != &"sommergibile":
				m = minf(m, Compiti.piano(n.pos, x.pos))
	return m


## 25/12: spostata verso chi gioca, la flotta della Yorktown toccava i banchi di sabbia dell'atollo. Dal 29/12 ogni nave schierata fa il suo giro
## attorno al suo posto: lungo tutto il giro ci dev'essere acqua fonda, anche BORDO metri più in là
func prova_le_flotte_girano_solo_sul_mare() -> void:
	var b: Battaglia = _apri(1)
	var viste: int = 0
	for f: Dictionary in ModoAtollo.scenario(&"midway")["flotte"]:
		if f["compito"] != "schiera":
			continue
		viste += 1
		var v: Dictionary = {"punto": f["punto"], "rotta": f["rotta"], "posti": f["navi"].map(func(x: Dictionary) -> Array: return x["posto"])}
		var secche: PackedStringArray = []
		for i: int in f["navi"].size():
			for strada: int in range(0, 4200, 60):
				var qui: Vector3 = Flotta.posto_schierata(v, i, strada)
				for k: int in 8:
					var c: Vector3 = qui + Navigazione._prua(k * TAU / 8.0) * BORDO
					if b.mondo.fondale(c.x, c.z) > -4.0:
						secche.append("%s [%d, %d]" % [f["navi"][i]["id"], c.x, c.z])
		verifica(secche.is_empty(), "%s: acqua fonda lungo tutto il giro (%s)" % [f["id"], secche.slice(0, 3)])
	verifica(viste == 4, "le quattro flotte schierate (%d)" % viste)


## «deve essere uno scenario sempre uguale»: cambia chi arriva e quando, non lo schieramento. E sono le navi di quel giorno
## una portaerei che scansa un siluro non deve finire sulla secca che ha di fianco (la Hornet, 29/12)
func prova_chi_scansa_non_va_sulle_secche() -> void:
	var b: Battaglia = _apri(1)
	for i: int in 30:                                 # le prime ondate entrano in volo
		_passo(b, ComandiVolo.new())
	var n: Nave = b.per_nave[&"hornet"]
	n.pos = Vector3(-5350.0, 0.0, -7600.0)            # la secca è a est, a mezzo chilometro
	n.rotta = deg_to_rad(60.0)
	n.rotta_ordinata = 0.0
	var a: Aereo = b.aerei.filter(func(x: Aereo) -> bool: return x.squadra != n.squadra)[0]
	for altro: Aereo in b.aerei:
		altro.carico_rimasto = 0
	a.carico_rimasto = 1
	a.pos = n.pos + Vector3(400.0, 100.0, 0.0)
	verifica(absf(angle_difference(Navigazione._rotta(b, n), deg_to_rad(-90.0))) < 0.1, "vira dalla parte dell'acqua profonda (%.0f gradi)" % rad_to_deg(Navigazione._rotta(b, n)))


## 30/12: la Kuroshio, girandosi per offrire la prua a un siluro, passava sopra la secca che aveva di fianco. Attorno ai banchi dell'atollo,
## con un aereo carico che le gira intorno, un cacciatorpediniere scansa per un minuto e mezzo e sotto ha sempre acqua fonda
func prova_chi_vira_per_scansare_non_tocca() -> void:
	var b: Battaglia = _apri(1)
	for i: int in 30:
		_passo(b, ComandiVolo.new())
	var n: Nave = b.per_nave[&"kuroshio"]
	var acque: RotteMare = b.schiera.flotta.acque
	for altra: Nave in b.navi:
		altra.vivo = altra == n
	var a: Aereo = b.aerei.filter(func(x: Aereo) -> bool: return x.squadra != n.squadra)[0]
	for altro: Aereo in b.aerei:
		altro.carico_rimasto = int(altro == a)
	var caso: Caso = Caso.new(5)
	var secche: PackedStringArray = []
	var partenze: int = 0
	while partenze < 60:
		n.pos = Vector3(caso.tra(-5500.0, -2500.0), 0.0, caso.tra(-3600.0, -1000.0))
		n.rotta = caso.tra(-PI, PI)
		n.timone = 0.0
		n.nodi = 20.0
		n.nodi_ordinati = 20.0
		var da: Vector3 = n.pos
		var giro: float = caso.tra(-PI, PI)
		if not acque.acqua(da) or range(8).any(func(k: int) -> bool: return b.mondo.fondale(da.x, da.z) > Navigazione.SECCA or not Navigazione._profondo(b, n, k * TAU / 8.0)):
			continue
		partenze += 1
		for k: int in 90 * 15:
			if k % 8 == 0:
				giro += caso.tra(-0.25, 0.3)
				a.pos = n.pos + Navigazione._prua(giro) * 600.0
				for s: float in Flotta.SCARTI:
					if acque.libera(n.pos, n.pos + Navigazione._prua(n.rotta + s) * Flotta.MARGINE):
						n.rotta_ordinata = Navigazione._giro(n.rotta + s)
						break
			Navigazione.passo(b, n, 1.0 / 15.0, 4)
			b.passo_n += 4
			if b.mondo.fondale(n.pos.x, n.pos.z) > -4.0:
				secche.append("da [%d, %d] a [%d, %d] dopo %d s" % [da.x, da.z, n.pos.x, n.pos.z, k / 15])
				break
	verifica(secche.is_empty(), "scansando non tocca mai (%s)" % [secche])


## 30/12: con la guida ferma a sbarcare la scorta restava a 4 nodi con la prua dall'altra parte: non girava e scivolava sulla secca.
## Da più punti lì attorno raggiunge il suo posto, si ferma e ha sempre acqua fonda
func prova_la_scorta_di_chi_sbarca_non_va_alla_deriva() -> void:
	var b: Battaglia = _apri(1)
	for i: int in 30:
		_passo(b, ComandiVolo.new())
	var f: Flotta = b.schiera.flotta
	var n: Nave = b.per_nave[&"kuroshio"]
	var capo: Nave = b.per_nave[&"nankai"]
	for altro: Aereo in b.aerei:
		altro.carico_rimasto = 0
	capo.pos = Vector3(-5229.0, 0.0, 1690.0)
	capo.rotta = deg_to_rad(110.0)
	capo.nodi_ordinati = 0.0
	for caso: Array in [[-4744, 888, -20], [-5000, 1000, 0], [-5632, 747, 200], [-4900, 1300, 100]]:
		n.pos = Vector3(caso[0], 0.0, caso[1])
		n.rotta = deg_to_rad(caso[2])
		n.timone = 0.0
		n.nodi = 4.0
		var fondo: float = -INF
		for k: int in 300 * 15:
			if k % 8 == 0:
				f._accanto(b, f._di[n.nome], n, f.voci[f._di[n.nome].voce])
			Navigazione.passo(b, n, 1.0 / 15.0, 4)
			b.passo_n += 4
			fondo = maxf(fondo, b.mondo.fondale(n.pos.x, n.pos.z))
		verifica(fondo < -4.0 and n.nodi < 1.0, "da %s: fondo più basso %.0f m, dopo cinque minuti a %.1f nodi" % [caso, fondo, n.nodi])


func prova_chi_lancia_non_esce_dalla_zona() -> void:
	var b: Battaglia = _apri(1)
	var n: Nave = b.per_nave[&"akagi"]
	n.pos = Vector3(b._centro.x, 0.0, b._centro.z - b._raggio + 600.0)   # a 600 m dal confine nord
	n.rotta = 0.0
	verifica(not Flotta.puo_filare(b, n), "verso fuori non tira dritto per finire il lancio")
	n.rotta = deg_to_rad(180.0)
	n.pos.z += 2000.0
	verifica(Flotta.puo_filare(b, n), "dentro la zona sì")


func prova_lo_schieramento_e_quello_di_midway() -> void:
	var uno: Battaglia = _apri(1)
	var due: Battaglia = _apri(77, {"aereo": "a6m"})
	uguale(uno.navi.map(func(n: Nave) -> Array: return [n.nome, n.pos, n.rotta]), due.navi.map(func(n: Nave) -> Array: return [n.nome, n.pos, n.rotta]), "stesse navi negli stessi posti a ogni partita, da una parte e dall'altra")
	uguale(uno.installazioni.keys(), due.installazioni.keys(), "e stessi edifici")
	var ponti: Dictionary[int, Array] = {Mezzo.USA: [], Mezzo.GIAPPONE: []}
	for n: Nave in uno.navi:
		if n.classe == &"portaerei":
			ponti[n.squadra].append(String(n.nome))
	for v: Array in [[Mezzo.GIAPPONE, ["akagi", "hiryu", "kaga", "soryu"]], [Mezzo.USA, ["enterprise", "hornet", "yorktown"]]]:
		(ponti[v[0]] as Array).sort()
		uguale(ponti[v[0]], v[1], "le portaerei del 4 giugno 1942")
	verifica(_fra_le_flotte(uno) > VICINE.x and _fra_le_flotte(uno) < VICINE.y, "vicine fin dall'inizio (%.0f m)" % _fra_le_flotte(uno))
	for b: Battaglia in [uno, due]:
		var portaerei: float = INF
		var qualunque: float = INF
		for n: Nave in b.navi:
			if n.squadra != b.giocatore.squadra:
				qualunque = minf(qualunque, Compiti.piano(n.pos, b.giocatore.pos))
				if n.classe == &"portaerei":
					portaerei = minf(portaerei, Compiti.piano(n.pos, b.giocatore.pos))
		verifica(portaerei < ARRIVA_A, "%s: ma la prima portaerei nemica si raggiunge presto (%.1f km)" % [b.giocatore.tipo, portaerei / 1000.0])
		verifica(qualunque > 1200.0, "%s: e non si comincia addosso a una nave (%.0f m)" % [b.giocatore.tipo, qualunque])


## «più aerei, più navi, più mezzi da sbarco, più mezzi» (Davide, 29/12): le quantità approvate. Sull'iPhone gli aerei restano quanti erano
func prova_le_quantita_approvate() -> void:
	var b: Battaglia = _apri(1)
	uguale(b.navi.filter(func(n: Nave) -> bool: return n.classe != &"sommergibile").size(), 40, "navi di superficie")
	uguale(b.navi.filter(func(n: Nave) -> bool: return n.classe == &"sommergibile").size(), 4, "e i sommergibili")
	var trasporti: int = b.navi.filter(func(n: Nave) -> bool: return n.classe == &"trasporto").size()
	verifica(trasporti >= 5, "con più trasporti (%d)" % trasporti)
	var edifici: int = 0
	for x: Mezzo in b.installazioni.values():
		edifici += int(not x is Batteria and not x is Veicolo)
	uguale(edifici, 165, "edifici")
	# «gli aeroporti devono essere molto più elaborati»: ogni campo ha le sue file di aerei, i suoi hangar e il suo villaggio
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/modi/midway.json"))
	for g: Array in [["base_nord", 40], ["aeroporto", 25], ["stazioni", 18], ["base_ovest", 14], ["base_est", 11]]:
		var quanti: int = (scenario["edifici"] as Array).filter(func(e: Dictionary) -> bool: return e.get("gruppo", "") == g[0]).size()
		verifica(quanti >= g[1], "%s: %d edifici" % [g[0], quanti])
	var a_terra: int = 0
	var in_giro: int = 0
	var scialuppe: int = 0
	for v: Dictionary in b._dati["agenti"]:
		if v["cosa"] == "sbarco":
			scialuppe += int(v["quanti"])
		elif v["cosa"] != "nave" and v["cosa"] != "sommergibile":
			a_terra += int(v["quanti"])
			in_giro += int(v["quanti"]) if v["compito"] == "pattuglia" else 0
	uguale(a_terra, 60, "mezzi a terra")
	verifica(in_giro >= 12, "di cui almeno 12 in giro (%d)" % in_giro)
	uguale(scialuppe, 12, "mezzi da sbarco insieme")
	for i: int in 120:
		_passo(b, ComandiVolo.new())
	uguale(b.schiera.veicoli.filter(func(x: Veicolo) -> bool: return x.cosa == &"sbarco" and x.fase == &"corre").size(), 12, "e sono già tutti per strada quando si comincia")
	uguale(b.infinita.tetto(), 30, "aerei in volo sull'iPhone")
	uguale(_apri(1, {"computer": true}).infinita.tetto(), 42, "e sul computer")
	uguale(b._dati["contraerea"].filter(func(c: Dictionary) -> bool: return not c.has("nave")).size(), 32, "cannoni e mitragliere a terra")


## «poi deve essere tipo age of empires»: ognuno ha un compito scritto nello scenario, e ciò che nomina esiste
func prova_ogni_gruppo_ha_il_suo_compito() -> void:
	var b: Battaglia = _apri(1)
	var regia: Dictionary = b._dati["infinita"]
	var da_dove: Array = b.ponti.map(func(p: Ponte) -> String: return String(p.nome))
	var contro: Dictionary[String, bool] = {}
	for parte: String in ["usa", "giappone"]:
		var tipi: Dictionary[String, bool] = {}
		for x: Dictionary in regia["ondate"][parte]["giro"]:
			tipi[x["tipo"]] = true
			if x.has("dal_largo"):
				for nome: String in Ondate._ingressi(x):
					var qui: Vector3 = b.luogo(StringName(nome))
					verifica(b.ponti.all(func(p: Ponte) -> bool: return Compiti.piano(p.punto(0.0, 0.0), qui) > 4000.0), "%s entra dal mare aperto (%s), lontano da ogni ponte e pista" % [x["id"], nome])
			else:
				verifica((x["da"] as Array).all(func(p: String) -> bool: return da_dove.has(p)), "%s parte da ponti e piste che ci sono" % x["id"])
			contro[x["contro"]] = true
			for t: String in (x["bersagli"] if not x["compito"] in Ondate.DA_SOLI else []):
				verifica((b.per_nave as Dictionary if x["contro"] == "navi" else b.installazioni as Dictionary).has(StringName(t)), "%s: il bersaglio %s c'è" % [x["id"], t])
		verifica(tipi.size() >= 3, "%s: bombardieri, siluranti e altri (%s)" % [parte, tipi.keys()])
	verifica(contro.has_all(["navi", "stazioni", "aeroporto"]), "chi attacca le navi, chi le stazioni a terra, chi l'aeroporto (%s)" % [contro.keys()])
	# chi gioca guarda il primo ingresso: si entra dal secondo, l'ondata non resta ad aspettare che si volti
	var g: Aereo = b.giocatore
	var v: Ondate.Volo = Ondate.Volo.new()
	v.id = &"kate_siluri"
	v.parte = "giappone"
	v.bersagli = ["yorktown"]
	v.ingresso = "casa_giappone_sud"
	g.pos = b.luogo(&"casa_giappone_sud") - g.avanti() * 2000.0
	verifica(b.infinita.ondate._dal_largo(b, b.infinita, v, 0.0) and v.ingresso == "casa_giappone", "chi guarda un ingresso non ferma l'ondata: entra dall'altro (%s)" % v.ingresso)
	uguale(regia["ondate"]["usa"]["ogni_s"], regia["ondate"]["giappone"]["ogni_s"], "stesso ritmo da una parte e dall'altra")


## Davide, 25/12: «che io possa vedere sia aerei avversari che aerei miei, ma un po' tutti i tipi di aerei». In una battaglia tanti, ma non così
## tanti da riempire il telefono; in poche battaglie di fila tutti quelli del gioco, tranne i due con le ruote sempre fuori. Lo stesso volo
## riscritto ha gli stessi
func prova_si_vedono_tutti_gli_aerei() -> void:
	var del_gioco: Array[String] = []
	var solo_hangar: Array[String] = []      # prototipi e dopoguerra: li vola solo chi li sceglie, mai i bot (Davide, 28/12)
	for f: String in ResourceLoader.list_directory("res://dati/aerei/"):
		if f.ends_with(".json"):
			var id: String = f.trim_suffix(".json")
			(solo_hangar if DatiAerei.di(StringName(id)).get("solo_hangar", false) else del_gioco).append(id)
	verifica(del_gioco.size() >= 28, "gli aerei del gioco (%d)" % del_gioco.size())
	for mio: String in ["sbd", "a6m"]:
		var visti: Dictionary[String, bool] = {}
		for mano: int in 4:
			var tipi: Array[String] = _tipi(mio, mano)
			verifica(tipi.size() >= TIPI_MIN and tipi.size() <= TIPI_MAX, "%s, battaglia %d: %d tipi di aerei (%s)" % [mio, mano + 1, tipi.size(), ", ".join(tipi)])
			uguale(tipi, _tipi(mio, mano), "lo stesso volo ha gli stessi aerei")
			for t: String in tipi:
				visti[t] = true
		uguale(del_gioco.filter(func(t: String) -> bool: return visti.has(t) == RUOTE_FISSE.has(t)), [] as Array[String], "%s: in quattro battaglie si vedono tutti, mai quelli con le ruote fisse" % mio)
		uguale(solo_hangar.filter(func(t: String) -> bool: return visti.has(t)), [] as Array[String], "%s: quelli dell'hangar non li vola nessun altro" % mio)


const RUOTE_FISSE: Array[String] = ["a5m", "d3a"]


func _tipi(mio: String, mano: int) -> Array[String]:
	var r: Array[String] = []
	for g: Dictionary in Modi.missione(&"atollo", {"aereo": mio, "seme": 3, "mano": mano})["gruppi"]:
		if not r.has(g["tipo"]):
			r.append(g["tipo"])
	r.sort()
	return r


## le missioni che vanno avanti da sole, una per una: chi guarda torna a riferire, il trasporto atterra, i pesanti sganciano. Chi gioca è lontano
func prova_ogni_missione_nuova_arriva_in_fondo() -> void:
	var nuove: Dictionary[String, Array] = {"usa": [&"catalina", &"attacco_ovest", &"fortezze", &"trasporto"], "giappone": [&"ricognitore_giappone", &"bombardieri_terra"]}
	var mancano: Array = nuove["usa"] + nuove["giappone"]
	var come: PackedStringArray = []
	for seme: int in [1, 2, 3, 4, 5, 6]:             # una partita può andar male a qualcuno: la prossima è solo per chi non ce l'ha fatta
		if mancano.is_empty():
			break
		var b: Battaglia = _apri(seme, {"mano": seme}, true)
		var o: Ondate = b.infinita.ondate
		while b.secondi() < 720.0 and not mancano.all(func(id: StringName) -> bool: return o.finita(id)):
			for parte: String in nuove:              # tocca a loro, prima che a tutte le altre
				var prima: Array = nuove[parte].filter(func(id: StringName) -> bool: return mancano.has(id) and not o.ultimo.has(id))
				var giro: Array = o.dati["ondate"][parte]["giro"]
				for k: int in giro.size():
					if not prima.is_empty() and giro[k]["id"] == String(prima[0]):
						o.turno[parte] = k
			var c: ComandiVolo = ComandiVolo.new()
			b.tieni_dritto(c)
			_passo(b, c)
		for id: StringName in mancano.duplicate():
			var volo: Ondate.Volo = o.ultimo.get(id)
			come.append("%s: %s" % [id, "mai partita" if volo == null else "%s, danni %d, tornano %d" % [volo.stato, volo.danni, volo.tornano]])
			if volo != null and volo.stato == &"finita" and (volo.tornano > 0 or volo.danni > 0):
				mancano.erase(id)
	nota(" | ".join(come))
	uguale(mancano, [], "ogni missione nuova arriva in fondo almeno una volta")


## Davide, 28/12: da terra ogni tanto un mezzo da sbarco va a fondo, ma i bot non ne distruggono più di uno su tre
func prova_da_terra_qualche_mezzo_va_a_fondo() -> void:
	var giu: int = 0
	for seme: int in [1, 7, 2, 4]:                # in una partita sola può andar bene a tutti
		var b: Battaglia = _apri(seme)
		var chi: PilotaFinto = PilotaMissione.per(&"midway")
		while b.secondi() < 360.0:
			_passo(b, chi.decidi(b))
		var calati: int = 0
		for n: int in b.schiera.sbarchi._nati.values():
			calati += n
		giu = b.schiera.sbarchi.affondati
		verifica(giu * 3 <= calati, "affondati da terra %d mezzi su %d" % [giu, calati])
		if giu > 0:
			break
	verifica(giu > 0, "e ogni tanto qualcuno affonda")


## «delle isole dove ci sono delle basi avversarie»: tutto poggia sulla terra, spara, si distrugge; a sud gli americani sbarcano davvero
func prova_le_basi_sulle_isolette() -> void:
	var b: Battaglia = _apri(2)
	var in_acqua: PackedStringArray = []
	var basi: Dictionary[String, int] = {}
	for x: Dictionary in (b._dati["bersagli"] as Array) + (b._dati["contraerea"] as Array):
		if x.has("pos") and not x.has("nave") and b.mondo.quota_suolo(x["pos"][0], x["pos"][-1]) < 0.5:
			in_acqua.append(x["id"])
	for x: Dictionary in b._dati["bersagli"]:
		basi[x["gruppo"]] = basi.get(x["gruppo"], 0) + 1
	uguale(in_acqua, PackedStringArray(), "edifici e cannoni sono tutti sull'asciutto")
	for quale: String in ["base_ovest", "base_nord", "base_est"]:
		verifica(basi.get(quale, 0) >= 2, "%s c'è (%d edifici)" % [quale, basi.get(quale, 0)])
	for pista: StringName in [&"ovest", &"nord", &"nord_traversa"]:
		verifica(Portaerei.di(b, pista) != null, "la pista %s è vera" % pista)
	var prima: Dictionary[int, bool] = {}
	var a_terra: int = 0
	var c: ComandiVolo = ComandiVolo.new()
	while b.secondi() < 300.0 and a_terra < 3:
		b.tieni_dritto(c)
		_passo(b, c)
		for x: Veicolo in b.schiera.veicoli:
			if x.squadra_agenti == &"sbarcati_usa" and not prima.has(x.id):
				prima[x.id] = true
		a_terra = prima.size()
	verifica(a_terra >= 3, "i carri americani arrivano a terra (%d in %.0f s)" % [a_terra, b.secondi()])
	for x: Dictionary in b._dati["bersagli"]:
		if x["gruppo"] == "base_ovest":
			for i: int in 8:
				b.colpisci(StringName(x["id"]), b.giocatore.id)
			verifica(not b.in_piedi(StringName(x["id"])), "%s si distrugge" % x["id"])


## guasto voluto: senza ponti a galla quella parte non manda più nessuno, finché le portaerei non tornano
func prova_portaerei_affondate_non_parte_nessuno() -> void:
	var b: Battaglia = _apri(3, {}, true)
	_passo(b, ComandiVolo.new())
	for n: Nave in b.navi:
		if n.classe == &"portaerei" and n.squadra == Mezzo.GIAPPONE:
			for i: int in 12:
				b.colpisci(n.nome, b.giocatore.id)
	uguale(Ondate.ponte_vicino(b, ["akagi", "kaga", "hiryu", "soryu"], b.giocatore.pos), null, "nessun ponte")
	var partite: int = 0
	var usa: int = 0
	var viste: Dictionary[Ondate.Volo, bool] = {}
	while b.secondi() < 150.0:
		var c: ComandiVolo = ComandiVolo.new()
		b.tieni_dritto(c)
		_passo(b, c)
		for v: Ondate.Volo in b.infinita.ondate.voli:
			if not viste.has(v) and v.partita_a > 5.0:      # chi era già per strada, o già a terra coi motori accesi, non conta
				viste[v] = true
				partite += int(v.parte == "giappone" and v.ponte != &"" and Portaerei.di(b, v.ponte).nave != null)      # chi viene da una pista a terra non ha bisogno delle portaerei
				usa += int(v.parte == "usa")
	uguale(partite, 0, "senza portaerei nessuna ondata giapponese")
	verifica(usa >= 1, "le altre continuano (%d)" % usa)


## 24/12: la battaglia è la scena finale di Midway, già cominciata. Una nave sola brucia (29/12) con la colonna che si vede da lontano, le altre
## no; per aria c'è già chi attacca, dalle due parti; e la bomba di chi gioca pesa: due bastano per una portaerei già in fiamme, tre per una
## intera (Davide, 29/12)
func prova_comincia_in_piena_battaglia() -> void:
	var b: Battaglia = _apri(5)
	_passo(b, ComandiVolo.new())
	var fuochi: int = 0
	for e: Evento in b.eventi:
		fuochi += int(e.tipo == Evento.Tipo.INCENDIO and e.forza > 0.0)
	var kaga: Nave = b.per_nave[&"kaga"]
	verifica(kaga.vivo and not kaga.affonda and kaga.bombe > 0 and kaga.fumo_alto, "la Kaga è a galla e brucia")
	uguale(b.navi.filter(func(n: Nave) -> bool: return n.fumo_alto).size(), 1, "ed è la sola in fiamme")
	uguale(fuochi, Infinita.FUOCHI.size(), "coi suoi fuochi")
	for parte: String in ["usa", "giappone"]:
		verifica(b.infinita.ondate.voli.any(func(v: Ondate.Volo) -> bool: return v.parte == parte and v.stato == &"in_volo"), "%s: un'ondata è già per strada" % parte)
	var hiryu: Nave = b.per_nave[&"hiryu"]
	b._nave_presa(hiryu, 1, hiryu.pos, b.giocatore.id)
	verifica(hiryu.integrita < 0.7 and not hiryu.affonda, "una bomba di chi gioca: la Hiryu è ferita e resta a galla")
	b._nave_presa(hiryu, 1, hiryu.pos, b.giocatore.id)
	for i: int in Infinita.OGNI:
		_passo(b, ComandiVolo.new())
	verifica(hiryu.fumo_alto and not hiryu.affonda, "con la seconda fa la colonna di fumo e resta a galla")
	b.ripara(&"kaga")
	verifica(not kaga.fumo_alto, "riparata, la Kaga non fuma più")
	b = _apri(5)
	_passo(b, ComandiVolo.new())
	kaga = b.per_nave[&"kaga"]
	b._nave_presa(kaga, 1, kaga.pos, b.giocatore.id)
	verifica(not kaga.affonda, "su una portaerei già in fiamme una bomba sola non basta")
	b._nave_presa(kaga, 1, kaga.pos, b.giocatore.id)
	verifica(kaga.affonda, "la seconda l'affonda")


## il compagno c'è dal primo secondo, con ogni aereo e dalle due parti: sta un po' davanti, sente gli ordini, e se cade ne arriva un altro.
## Fino al 25/12 aspettava che si liberasse un posto in aria e arrivava dopo un minuto e mezzo
func prova_il_gregario_c_e_da_subito() -> void:
	uguale(ModoAtollo.ACCANTO, Gregario.ACCANTO, "il suo posto è quello di tutte le missioni")
	for tipo: String in ["sbd", "a6m", "b17"]:
		var b: Battaglia = _apri(5, {"aereo": tipo})
		_passo(b, ComandiVolo.new())
		var lui: Aereo = b.primo_di(&"gregario")
		verifica(lui != null and not Ordini.gregari(b).is_empty(), "%s: il gregario c'è e sente gli ordini" % tipo)
		if lui == null:
			continue
		verifica(lui.pos.distance_to(b.giocatore.pos) < 150.0, "%s: ed è accanto (%.0f m)" % [tipo, lui.pos.distance_to(b.giocatore.pos)])
		if tipo != "sbd":
			continue
		(lui.danni as Danni).schianta(lui, b._ev, b.mondo)
		var senza: int = 0
		for s: int in 60:
			for i: int in 60:
				_passo(b, ComandiVolo.new())
			if not Ordini.gregari(b).is_empty():      # è tornato: se poi abbattono anche lui è un'altra storia
				break
			senza += 1
		verifica(b.primo_di(&"gregario") != null and b.primo_di(&"gregario") != lui, "è un aereo nuovo")
		verifica(senza < 15, "caduto lui, ne arriva subito un altro (%d s senza)" % senza)


## «gregari sempre presenti» (Davide, 17/12): mandato all'attacco stava dietro a chi scappava anche per 6 km, e da lì «copri» non lo sentiva più
func prova_il_gregario_attacca_senza_sparire() -> void:
	for tipo: String in ["sbd", "f4f"]:
		var b: Battaglia = _apri(4, {"aereo": tipo})
		var attacchi: int = 0
		var accanto: int = 0
		var contati: int = 0
		var senza: int = -30 * 60               # l'ultimo istante senza gregario
		var massimo: float = 0.0
		var sordo: int = 0
		for i: int in 150 * 60:
			var c: ComandiVolo = ComandiVolo.new()
			# il tasto, e di nuovo se il gruppo attaccato è già stato abbattuto: il gregario torna e chi gioca lo rimanda
			if i == 10 * 60 or (i in [20 * 60, 35 * 60, 50 * 60] and not Ordini.attacca_per_me(b)):
				c.ordine = Ordini.TASTO
			elif i == 80 * 60:
				c.ordine = Ordini.Ordine.COPRIMI
			_passo(b, c)
			var lui: Aereo = b.primo_di(&"gregario")
			if lui == null or not lui.vivo:
				senza = i
				continue
			sordo += int(Ordini.gregari(b).is_empty())
			if i < 80 * 60:
				attacchi += int(Ordini.attacca_per_me(b))
				massimo = maxf(massimo, lui.pos.distance_to(b.giocatore.pos))
			elif i >= 100 * 60 and i - senza > 30 * 60:       # se lo abbattono, il sostituto arriva da quasi tre chilometri: gli si dà mezzo minuto
				contati += 1
				# non un istante solo: mentre si batte per chi gioca prende la rincorsa e per qualche secondo passa i due chilometri (29/12)
				accanto += int(lui.pos.distance_to(b.giocatore.pos) < 2000.0)
		verifica(contati > 10 * 60 and accanto > contati * 8 / 10, "%s: con «copri» torna accanto e ci resta (%.0f s su %.0f)" % [tipo, accanto / 60.0, contati / 60.0])
		verifica(attacchi > 5 * 60, "%s: con «attacca» attacca (%.0f s)" % [tipo, attacchi / 60.0])
		# richiamato a 3 km si deve ancora girare: se vanno in versi opposti, in sei secondi si allontanano di altri 1400 m
		verifica(massimo < Ordini.IN_VISTA + 1400.0, "%s: ma non sparisce (al massimo a %.0f m)" % [tipo, massimo])
		uguale(sordo, 0, "%s: e sente sempre gli ordini" % tipo)


## con un nemico in coda a chi gioca il gregario accanto ci va subito; se è finito lontano prima torna. Fino al 30/12 da lontano partiva lo stesso,
## sceglieva i bombardieri che aveva vicino lui e li seguiva fino a 19 km
func prova_il_gregario_lontano_prima_torna() -> void:
	for lontano: bool in [false, true]:
		var b: Battaglia = _apri(4, {"aereo": "f4f"})
		_passo(b, ComandiVolo.new())
		var g: GruppoMissione = b.gruppi[&"gregario"]
		var io: Aereo = b.giocatore
		var cattivo: Aereo = null
		for o: Aereo in b.aerei:
			if o.vivo and not o.a_terra and o.squadra != io.squadra and o.ruolo == &"caccia" and not o.modello is Rullaggio:
				cattivo = o
				break
		verifica(cattivo != null, "c'è un caccia nemico in volo")
		if cattivo == null:
			return
		var andato: bool = false
		for i: int in Compiti.GUARDA + 1:
			cattivo.metti(io.pos - io.avanti() * 500.0, io.avanti(), io.tas)
			g.primo().metti(io.pos - io.avanti() * (4000.0 if lontano else 300.0) + Vector3.UP * 60.0, io.avanti(), io.tas)
			_passo(b, ComandiVolo.new())
			andato = andato or g.sq.libero[0] == 1
		verifica(andato != lontano, "a 4 km torna invece di partire" if lontano else "accanto va su chi hai in coda")


## un obiettivo facoltativo compiuto dagli altri mentre chi gioca era altrove non è suo: niente punti, stelle né «Fatto!»
func prova_l_obiettivo_degli_altri_non_e_mio() -> void:
	for vicino: bool in [true, false]:
		var b: Battaglia = _apri(4, {"aereo": "sbd", "carico": "bombe"})
		while b.secondi() < 20.0 and b.infinita.aperti.is_empty():
			_passo(b, ComandiVolo.new())
		var inf: Infinita = b.infinita
		var pista: String = inf.aperti.keys()[0]
		var id: String = inf.aperti[pista]
		for e: Dictionary in inf.dati["episodi"]:       # chi gioca sta fermo dov'è: si sposta il posto dell'obiettivo
			if e["id"] == id:
				e.erase("dove_va")
				if vicino:
					e.erase("dove")
				else:
					e["dove"] = "partenza"
		if not vicino:
			b.inizio_giocatore += Vector3(40000.0, 0.0, 0.0)
		inf.c_era.erase(id)
		for i: int in Infinita.OGNI * 2:
			_passo(b, ComandiVolo.new())
		b.storia.stati[id] = &"riuscito"
		var prima: Array[int] = [inf.fatti, inf.punti]
		for i: int in Infinita.OGNI * 2:
			_passo(b, ComandiVolo.new())
		uguale(inf.tuo(id, b.secondi()), vicino, "%s: di chi è" % id)
		uguale(inf.fatti - prima[0], int(vicino), "%s: contato solo se c'era (vicino: %s)" % [id, vicino])
		verifica((inf.punti > prima[1]) == vicino, "%s: punti solo se c'era (vicino: %s)" % [id, vicino])


## 28/12: un siluro che manca la nave corre altri quattro minuti, e «scorta gli aerosiluranti fino alla portaerei» restava aperto mentre loro erano già
## tornati a casa. L'ondata finisce quando l'ultimo siluro ha passato la nave, non quando si ferma
func prova_la_scorta_finisce_quando_hanno_colpito() -> void:
	for seme: int in [5, 7]:                      # partite in cui un siluro va a vuoto
		var b: Battaglia = _apri(seme, {"aereo": "f4f"})
		var ultimo_lancio: float = -1.0
		while b.secondi() < 200.0 and not b.infinita.ondate.finita(&"devastator"):
			var c: ComandiVolo = ComandiVolo.new()
			b.tieni_dritto(c)
			_passo(b, c)
			for e: Evento in b.eventi:
				if e.tipo == Evento.Tipo.SGANCIO and b.gruppo_di(e.chi) == &"devastator":
					ultimo_lancio = b.secondi()
		verifica(ultimo_lancio > 0.0, "seme %d: hanno lanciato" % seme)
		verifica(b.infinita.ondate.finita(&"devastator") and b.secondi() - ultimo_lancio < 90.0, "seme %d: finito %.0f s dopo l'ultimo siluro" % [seme, b.secondi() - ultimo_lancio])


## 28/12: si gioca all'infinito «in modo che il giocatore non se ne deve accorgere». Affondata la Akagi, la portaerei che arriva al suo posto è un'altra: altro
## nome sullo schermo e altro obiettivo. E il nome è quello della nave, non del modello: la Kirishima non si chiama Haruna, la Enterprise non si chiama Yorktown
func prova_chi_torna_e_un_altra_nave() -> void:
	var b: Battaglia = _apri(3, {"aereo": "sbd", "carico": "bombe"}, true)
	_passo(b, ComandiVolo.new())
	var nomi: Dictionary[String, int] = {}
	for d: Dictionary in b._dati["navi"]:
		verifica((d["nomi"] as Array).size() >= 3 and b.per_nave[StringName(d["id"])].insegna == String(d["nomi"][0]).to_upper(), "%s si chiama col suo nome (%s)" % [d["id"], b.per_nave[StringName(d["id"])].insegna])
		for n: String in d["nomi"]:
			nomi[n] = nomi.get(n, 0) + 1
	uguale(nomi.keys().filter(func(n: String) -> bool: return nomi[n] > 1), [], "nessuna nave ha il nome di un'altra")
	var inf: Infinita = b.infinita
	var si_chiede: Callable = func() -> Array: return inf.dati["episodi"].filter(func(e: Dictionary) -> bool: return e.has("nome") and e["su"] == ["akagi"] and inf._si_puo(b, e)).map(func(e: Dictionary) -> String: return e["nome"])
	uguale(si_chiede.call(), ["Akagi"], "si chiede di affondare la Akagi")
	for i: int in 12:
		b.colpisci(&"akagi", b.giocatore.id)
	uguale(si_chiede.call(), [], "affondata, non si chiede più")
	Riserve.nave(b, &"akagi", Vector3(-13600.0, 0.0, -14200.0), 90.0)
	uguale(b.per_nave[&"akagi"].insegna, "ZUIHO", "quella che arriva ha un altro nome")
	uguale(si_chiede.call(), ["Zuiho"], "e l'obiettivo è il suo")
	var testi: Dictionary = ModoAtollo.testi_obiettivi(b._dati, JSON.parse_string(FileAccess.get_file_as_string("res://dati/modi/testi.json"))["atollo"])
	uguale(testi["atollo.obiettivo.affonda_akagi_2"]["it"], "Affonda la portaerei Zuiho", "scritto in italiano")
	for o: Dictionary in b._dati["obiettivi"]:
		if String(o["id"]).begins_with("affonda_"):
			verifica(testi.has(o["testo"]), "%s ha il suo testo" % o["id"])
	var loro: Dictionary = ModoAtollo.testi_obiettivi(_apri(3, {"aereo": "d3a", "carico": "bombe"})._dati, JSON.parse_string(FileAccess.get_file_as_string("res://dati/modi/testi.json"))["atollo"])
	uguale([loro["atollo.obiettivo.affonda_astoria"]["it"], loro["atollo.obiettivo.affonda_astoria"]["fr"], loro["atollo.obiettivo.affonda_harris"]["it"]],
		["Affonda l'Astoria", "Coule l'Astoria", "Affonda la Harris"], "l'articolo davanti a una vocale")


## 28/12: la radio non racconta che le cose tornano («ne sta arrivando un'altra», «hanno riparato la stazione»)
func prova_la_radio_non_dice_che_si_ricomincia() -> void:
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/modi/testi.json"))["atollo"]
	var dicono: PackedStringArray = []
	for k: String in t:
		for spia: String in ["riparat", "di nuovo in piedi", "funziona di nuovo", "ne sta arrivando"]:
			if k.begins_with("radio.") and (t[k]["it"] as String).to_lower().contains(spia):
				dicono.append(k)
	uguale(dicono, PackedStringArray(), "nessuna frase racconta che è stato rifatto")


## 28/12: uno sbarco a tredici chilometri non si fa in tempo a fermarlo, e quando falliva la radio diceva «questa è andata male» a chi non c'era mai stato.
## E ciò che si è appena distrutto non torna in piedi alle spalle di chi è lì a due passi
func prova_non_si_chiede_l_impossibile() -> void:
	var b: Battaglia = _apri(4, {"aereo": "f4f"})
	while b.secondi() < 20.0 and (b.schiera.sbarchi == null or b.schiera.sbarchi.in_corsa(b, &"mezzi") < 2):
		_passo(b, ComandiVolo.new())
	var inf: Infinita = b.infinita
	var sbarco: Dictionary = inf.episodio("sbarco")
	verifica(b.schiera.sbarchi.in_corsa(b, &"mezzi") >= 2, "i mezzi stanno correndo")
	b.giocatore.pos = b.luogo(&"spiaggia") + Vector3(0.0, 400.0, -14000.0)
	verifica(inf._lontano(b, sbarco) > 12000.0 and not inf._si_puo(b, sbarco), "da lontano non si chiede di fermare lo sbarco (%.0f m)" % inf._lontano(b, sbarco))
	b.giocatore.pos = b.luogo(&"spiaggia") + Vector3(3000.0, 400.0, 0.0)
	verifica(inf._si_puo(b, sbarco), "da vicino sì")
	inf.aperti["difesa"] = "sbarco"
	for vicino: bool in [false, true]:
		inf.provato["difesa"] = b.secondi()             # la pista ha appena cercato qualcosa di più vicino: non vuol dire che lui ci sia stato
		inf.c_era.erase("sbarco")
		b.giocatore.pos = b.luogo(&"spiaggia") + Vector3(3000.0 if vicino else -14000.0, 400.0, 0.0)
		inf.aperti["difesa"] = "sbarco"
		b.storia.stati["sbarco"] = &"fallito"
		inf._radio_al = -INF
		b.eventi.clear()
		inf._episodi(b, b.secondi())
		uguale(inf.persi, int(vicino), "vicino %s: perso solo se c'era" % vicino)
		uguale(b.eventi.any(func(e: Evento) -> bool: return e.tipo == Evento.Tipo.RADIO and String(e.nome).contains("male_")), vicino, "vicino %s: la radio ne parla solo se c'era" % vicino)
	var hangar: Installazione = b.installazioni[&"hangar"]
	hangar.vivo = false
	b._cade(hangar, b.giocatore.id)
	inf.libero_da["hangar"] = -1000.0
	for m: float in [3500.0, 7000.0]:
		b.giocatore.pos = hangar.pos - b.giocatore.avanti() * -m + Vector3(0.0, 300.0, 0.0)     # gli volta le spalle
		inf._terra(b, b.secondi())
		uguale(b.installazioni[&"hangar"].vivo, m > Riserve.RIFATTO, "a %d m di spalle" % m)


## gli obiettivi sono facoltativi e stanno aperti insieme, uno per lettera, come in una partita a conquista: si va dove si vuole, e chi li
## lascia perdere non perde niente e non sente la radio lamentarsi
func prova_obiettivi_facoltativi() -> void:
	for scelta: Dictionary in [{"aereo": "sbd", "carico": "bombe"}, {"aereo": "d3a", "carico": "bombe"}]:
		var b: Battaglia = _apri(4, scelta, true)
		var o := preload("res://interfaccia/hud/obiettivi.gd").new()
		var insieme: int = 0
		var lettere: Dictionary[String, bool] = {}
		var doppie: int = 0
		var senza_scelta: int = 0
		while b.secondi() < 60.0 and b.storia.esito == &"":
			var c: ComandiVolo = ComandiVolo.new()
			b.tieni_dritto(c)
			_passo(b, c)
			if b.passo_n % 30 != 0:
				continue
			o.aggiorna(b)
			o.guarda_fronti(b, b._dati, false)
			insieme = maxi(insieme, o.fronti.size())
			var ora: Dictionary[String, bool] = {}
			for f: Dictionary in o.fronti:
				doppie += int(ora.has(f["lettera"]))
				ora[f["lettera"]] = true
				lettere[f["lettera"]] = true
			senza_scelta += int(not o.fronti.is_empty() and not o.fronti.any(func(f: Dictionary) -> bool: return f["id"] == o.scelto))
		var di_chi: String = "Giappone" if scelta["aereo"] == "d3a" else "USA"
		verifica(insieme >= 3, "%s: almeno tre obiettivi aperti insieme (%d: %s)" % [di_chi, insieme, b.infinita.aperti])
		uguale(doppie, 0, "%s: ogni obiettivo ha la sua lettera" % di_chi)
		uguale(senza_scelta, 0, "%s: ce n'è sempre uno scelto" % di_chi)
		verifica(lettere.size() <= 4, "%s: lettere da A a D (%s)" % [di_chi, lettere.keys()])
		uguale(b.infinita.persi, 0, "%s: chi vola per conto suo non perde niente" % di_chi)


## la riga in alto dice sempre la cosa da fare adesso, non quella di sfondo (23/12: con un'ondata in arrivo diceva «segui il capo, combatti finché vuoi»)
func prova_la_guida_parla_di_cio_che_succede() -> void:
	var b: Battaglia = _apri(2)
	var o := preload("res://interfaccia/hud/obiettivi.gd").new()
	var dette: Dictionary[StringName, bool] = {}
	var zitta: PackedStringArray = []
	while b.secondi() < 30.0:
		var c: ComandiVolo = ComandiVolo.new()
		b.tieni_dritto(c)
		_passo(b, c)
		o.aggiorna(b)
		if b.passo_n % 30 != 0:
			continue
		var passo: Dictionary = PassoVolo.ora(b, b._dati, o, o.segnati(b, b._dati, false), false)
		dette[passo["azione"]] = true
		if (passo["id"] == "resisti") != b.infinita.aperti.is_empty():
			zitta.append("%.1f s: %s con %s aperti" % [b.secondi(), passo["id"], b.infinita.aperti])
	uguale(zitta, PackedStringArray(), "parla dell'obiettivo aperto, e della caccia libera solo quando non ce ne sono")
	verifica(not dette.has(&"segui") and not dette.has(&"esegui"), "mai «segui il capo»: qui decide chi gioca (%s)" % [dette.keys()])
	uguale(PianoVolo.tappe(b._dati).map(func(t: Dictionary) -> StringName: return t["azione"]), [&"libero"], "prima di partire nessuna finta scaletta")


## R01: «la battaglia infinita chiamala battaglia aperta»
func prova_nessun_testo_dice_infinita() -> void:
	var vietate: RegEx = RegEx.create_from_string("(?i)infinit|endless|unendlich|endlos|sans fin|interminable|sem fim|無限|エンドレス")
	var trovate: PackedStringArray = []
	for via: String in ["res://dati/modi/testi.json", "res://lingue/menu.csv"]:
		for riga: String in FileAccess.get_file_as_string(via).split("\n"):
			if vietate.search(riga) != null:
				trovate.append(riga.left(120))
	uguale(trovate, PackedStringArray(), "in nessuna lingua")


## guasto voluto: davanti e vicino si vede, dietro e lontano no
func prova_che_cosa_si_vede() -> void:
	var b: Battaglia = _apri(1)
	var io: Aereo = b.giocatore
	verifica(not Riserve.fuori_vista(b, io.pos + io.avanti() * 5000.0), "davanti a 5 km si vede")
	verifica(not Riserve.fuori_vista(b, io.pos - io.avanti() * 1000.0), "alle spalle ma addosso no: si girerebbe e lo troverebbe lì")
	verifica(Riserve.fuori_vista(b, io.pos - io.avanti() * 4000.0), "alle spalle a 4 km non si vede")
	verifica(Riserve.fuori_vista(b, io.pos + io.avanti() * 12000.0), "a 12 km non si distingue")
	verifica(not Riserve.fuori_vista(b, io.pos + io.avanti() * 3300.0, Riserve.LONTANO_ARIA) and Riserve.fuori_vista(b, io.pos + io.avanti() * 3700.0, Riserve.LONTANO_ARIA), "un aereo si vede fino a tre chilometri e mezzo")


## una nave affondata e una cosa distrutta tornano con lo stesso nome, un id nuovo e i loro cannoni, e il loro obiettivo ricomincia a valere
func prova_navi_e_basi_tornano() -> void:
	var b: Battaglia = _apri(3, {}, true)
	_passo(b, ComandiVolo.new())
	var prima: Nave = b.per_nave[&"argentina"]
	var mitragliere: Batteria = null
	for x: Batteria in b.batterie:
		if x.a_bordo == b.per_nave[&"arashio"]:
			mitragliere = x
	verifica(mitragliere != null, "il cacciatorpediniere ha i suoi cannoni")
	for i: int in 12:
		b.colpisci(&"argentina", b.giocatore.id)
		b.colpisci(&"arashio", b.giocatore.id)
	var hangar: Installazione = b.installazioni[&"hangar"]
	hangar.vivo = false
	b._cade(hangar, b.giocatore.id)
	b.passo(ComandiVolo.new())             # senza vuotare gli eventi: i colpi di sopra li deve sentire chi conta i punti
	b.passo_n += 1
	verifica(b.infinita.punti >= 800 * 2 + 250, "chi le ha colpite ha preso i suoi punti (%d)" % b.infinita.punti)
	var quante: int = b.navi.size()
	while b.secondi() < 300.0 and (b.per_nave[&"argentina"] == prima or b.installazioni[&"hangar"] == hangar or b.per_nave[&"arashio"] != mitragliere.a_bordo or not b.per_nave[&"arashio"].vivo):
		var c: ComandiVolo = ComandiVolo.new()
		b.tieni_dritto(c)
		_passo(b, c)
	verifica(b.per_nave[&"argentina"] != prima and b.per_nave[&"argentina"].vivo, "la nave da carico è tornata (%.0f s)" % b.secondi())
	verifica(b.per_nave[&"argentina"].id != prima.id, "ed è un'altra nave")
	verifica(not b.navi.has(prima) and b.navi.size() <= quante, "quella affondata non resta in elenco")
	verifica(b.installazioni[&"hangar"] != hangar and b.installazioni[&"hangar"].vivo and not b.altri.has(hangar), "l'hangar è stato ricostruito")
	verifica(mitragliere.vivo and mitragliere.a_bordo == b.per_nave[&"arashio"], "i cannoni sono sulla nave nuova (%s, a bordo %s, nave viva %s, %.0f s)" % [mitragliere.vivo, mitragliere.a_bordo == b.per_nave[&"arashio"], b.per_nave[&"arashio"].vivo, b.secondi()])


## la giocata migliore rifà la partita da un ritratto: deve venire uguale anche qui, con chi muore e torna
func prova_un_ritratto_riparte_uguale() -> void:
	var b: Battaglia = _apri(4)
	var chi: PilotaFinto = PilotaFinto.new()
	chi.mira_precisa = false
	while b.secondi() < 70.0:
		_passo(b, chi.decidi(b))
	var r: Battaglia = b.istantanea() as Battaglia
	for i: int in 60 * 25:
		var c: ComandiVolo = chi.decidi(b)
		_passo(b, c)
		_passo(r, c)
	uguale([r.infinita.punti, r.infinita.aperti, r.infinita.libero_da], [b.infinita.punti, b.infinita.aperti, b.infinita.libero_da], "stessi punti e stessi episodi")
	uguale(r.aerei.map(func(a: Aereo) -> Vector3: return a.pos), b.aerei.map(func(a: Aereo) -> Vector3: return a.pos), "e ognuno è nello stesso posto")


## Davide, 22/12: «quello scenario è più o meno sempre lo stesso, poi lo cambieremo periodicamente, magari nel periodo di Natale»
func prova_lo_scenario_cambia_con_la_data() -> void:
	var elenco: Dictionary = {"di_sempre": "midway", "occasioni": [{"scenario": "feste", "dal": "12-20", "al": "01-06"}, {"scenario": "estate", "dal": "08-01", "al": "08-20"}]}
	for v: Array in [["2026-12-19", "midway"], ["2026-12-20", "feste"], ["2027-01-06", "feste"], ["2027-01-07", "midway"], ["2027-08-10", "estate"]]:
		uguale(ModoAtollo.scenario_di(v[0], elenco), v[1], "il %s" % v[0])
	var base: Dictionary = ModoAtollo.scenario("midway")
	var sopra: Dictionary = ModoAtollo._sopra(base, {"ambiente": {"ora": 21.0}, "cieli": [{"ora": 21.0}]})
	uguale([sopra["ambiente"]["ora"], sopra["ambiente"]["mappa"], sopra["cieli"].size(), sopra["flotte"]], [21.0, base["ambiente"]["mappa"], 1, base["flotte"]], "un'occasione scrive solo ciò che cambia")
	var veri: Dictionary = ModoAtollo._leggi("scenari")
	for nome: String in [veri["di_sempre"]] + (veri["occasioni"] as Array).map(func(o: Dictionary) -> String: return o["scenario"]):
		verifica(FileAccess.file_exists(ModoAtollo.CARTELLA + nome + ".json"), "lo scenario %s c'è" % nome)
		_in_acqua(nome)


## Davide, 23/12: la variante di Natale, che si accende e si spegne per data. Le stesse flotte di Midway, di sera, con le luci e la posta
func prova_natale_si_accende_e_si_spegne() -> void:
	var feste: Dictionary = {"di_sempre": "midway", "occasioni": [{"scenario": "natale", "dal": "12-08", "al": "01-06"}]}
	for v: Array in [["2026-12-07", "midway"], ["2026-12-08", "natale"], ["2026-12-25", "natale"], ["2027-01-06", "natale"], ["2027-01-07", "midway"]]:
		uguale(ModoAtollo.scenario_di(v[0], feste), v[1], "il %s" % v[0])
	# Davide, 24/12: la battaglia aperta è quella del film «Midway». Finché non dice altro il Natale resta spento, anche a Natale
	ModoAtollo.giorno = "2026-12-25"
	uguale(ModoAtollo.di_oggi(), "midway", "anche il 25 dicembre si gioca Midway")
	uguale(SceltaVolo.spiega(&"atollo"), SceltaVolo.SPIEGA[&"atollo"], "e il menu non parla di Natale")
	uguale(ModoAtollo._leggi("natale")["testi"].has("menu"), true, "quando si riaccende, il menu lo dice")
	ModoAtollo.giorno = "2026-06-04"
	var qui: Dictionary = ModoAtollo.scenario("midway")
	var festa: Dictionary = ModoAtollo.scenario("natale")
	uguale(festa["flotte"], qui["flotte"], "le stesse flotte, allo stesso posto")
	uguale((festa["ondate"]["usa"]["giro"] as Array).slice(0, -1), qui["ondate"]["usa"]["giro"], "le stesse ondate, più la posta")
	for lingua: String in Traduzioni.LINGUE:
		for k: String in festa["testi"]:
			verifica((festa["testi"][k] as Dictionary).get(lingua, "") != "", "«%s» c'è in %s" % [k, lingua])
	for seme: int in 6:
		var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": seme + 1, "scenario": "natale"})
		var ora: float = AmbienteMissione.ora(m)
		verifica(smoothstep(18.0, 19.5, ora) > 0.2, "seme %d: a quell'ora (%.1f) le luci si vedono" % [seme + 1, ora])
	# non deve scaricare niente in più: 23/12, Davide: «111 MB sono troppi»
	var di_sempre: Array[String] = _modelli("midway")
	uguale(_modelli("natale").filter(func(t: String) -> bool: return not di_sempre.has(t)), [] as Array[String], "nessun modello in più da scaricare")


func _modelli(nome: String) -> Array[String]:
	var r: Array[String] = []
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 1, "scenario": nome})
	for v: Dictionary in (m["gruppi"] as Array) + (m["navi"] as Array) + (m["bersagli"] as Array):
		if not r.has(v["tipo"]):
			r.append(v["tipo"])
	return r


## la posta di Natale è un aereo vero col suo compito: arriva dal largo (all'inizio è già per strada), si posa sulla pista e rulla al suo posto.
## Se lo buttano giù la consegna è fallita, per chi lo scortava, e riuscita per chi lo doveva fermare
func prova_la_posta_arriva_sulla_pista() -> void:
	for giu: bool in [false, true]:
		var b: Battaglia = _apri(1, {"scenario": "natale"})
		_passo(b, ComandiVolo.new())
		var chi: StringName = &"posta"
		verifica(b.infinita.ondate.in_corso(chi), "all'inizio è già in volo")
		uguale([b.vivi(chi), b.gruppi[chi].membri[0].tipo], [1, &"tbf"], "un Avenger, da solo")
		if giu:
			b.abbatti(chi, 1, false)
		var a: Aereo = b.primo_di(chi)
		var a_terra: int = 0                         # la scorta che finisce al suolo da sola, seguendo chi atterra
		while b.secondi() < 260.0 and not b.infinita.ondate.finita(chi):
			var c: ComandiVolo = ComandiVolo.new()
			b.tieni_dritto(c)
			_passo(b, c)
			if not giu and b.vivi(chi) > 0:      # qui si prova la strada, non chi vince: gli Zero non lo toccano
				b.gruppi[chi].membri[0].salute = 1.0
			for e: Evento in b.eventi:
				a_terra += int(e.tipo == Evento.Tipo.ABBATTUTO and e.da < 0 and b.gruppo_di(e.chi) == &"scorta_posta")
		uguale(a_terra, 0, "nessuno della scorta finisce a terra dietro a chi atterra")
		verifica(b.infinita.ondate.finita(chi), "%s: finisce (%.0f s)" % ["abbattuto" if giu else "arriva", b.secondi()])
		uguale(b.infinita.ondate.ultimo[chi].tornano, 0 if giu else 1, "arrivati")
		if not giu:
			var pista: Ponte = (a.modello as Rullaggio).ponte
			uguale(pista.nome, &"nordovest", "è sulla pista che nessun altro usa")
			verifica(absf(pista.dentro(a.pos).z) < pista.poppa, "fermo dentro la pista (%s)" % pista.dentro(a.pos))
			nota("la posta è a terra dopo %.0f s" % b.secondi())


## le navi decidono da sole dove andare: le acque che lo scenario dà loro devono essere acqua, con spazio per tutta la flotta
func _in_acqua(nome: String) -> void:
	var b: Battaglia = _apri(1, {"scenario": nome})
	var secche: PackedStringArray = []
	for f: Dictionary in ModoAtollo.scenario(nome)["flotte"]:
		var dove: PackedVector2Array = []
		for p: Array in [f["inizio"], f["base"], f.get("punto", f.get("largo"))] + (f["rinascono"] as Array):
			dove.append(Vector2(p[0], p[1]))
		for k: int in (16 if f["compito"] == "pattuglia" else 0):      # chi è schierato gira attorno al suo posto: prova_le_flotte_girano_solo_sul_mare
			for quanto: float in [0.5, 1.0]:
				dove.append(Vector2(f["punto"][0], f["punto"][1]) + Vector2.from_angle(TAU * k / 16.0) * float(f["raggio_m"]) * quanto)
		for p: Vector2 in dove:
			if b.mondo.quota_suolo(p.x, p.y) > 0.0:
				secche.append("%s %s" % [f["id"], p])
	uguale(secche, PackedStringArray(), "%s: tutte in acqua" % nome)


## la finisce chi gioca: i punti restano, le stelle sono gli obiettivi riusciti
func prova_basta_cosi() -> void:
	var b: Battaglia = _apri(6)
	for i: int in 60:
		_passo(b, ComandiVolo.new())
	b.infinita.punti = 1234
	b.infinita.fatti = 9
	b.infinita.smetti(b)
	_passo(b, ComandiVolo.new())
	verifica(b.finita and b.smessa and b.esito == &"vittoria", "finisce subito")
	uguale([b.resoconto()["infinita"]["punti"], b.resoconto()["infinita"]["episodi"]], [1234, 9], "e il rapporto ha i suoi numeri")
	uguale(ModoAtollo.stelle(9), [true, true, false], "due stelle su tre")


## i punti: di più in fila, meno se si aspetta
func prova_i_punti_si_moltiplicano() -> void:
	var i: Infinita = Infinita.new()
	i._punti("caccia", 100, 10.0)
	i._punti("caccia", 100, 11.0)
	i._punti("caccia", 100, 12.0)
	uguale([i.punti, i.molt], [100 + 200 + 300, 4], "tre in fila")
	uguale([i.appena_fatti(12.5, 1.0), i.appena_fatti(20.0, 1.0)], [300, 0], "sullo schermo solo quelli appena fatti")
	i._punti("siluranti", 1200, 13.0, false)
	uguale(i.punti, 1800, "un obiettivo vale il suo, senza moltiplicatore")


## in uno stesso passo uno esce e un altro entra: il conto torna, ma chi disegna lo deve sapere, se no il nuovo resta invisibile
func prova_chi_entra_si_vede() -> void:
	var b: Battaglia = _apri(4)
	for i: int in 30:
		_passo(b, ComandiVolo.new())
	var prima: int = b.rinnovi
	Riserve.rifai(b, &"tbf_midway", {"quanti": 2})
	verifica(b.rinnovi > prima, "aerei nuovi")
	prima = b.rinnovi
	Riserve.nave(b, &"hammann", Vector3(9000.0, 0.0, -9000.0), 90.0)
	verifica(b.rinnovi > prima, "una nave nuova")
	prima = b.rinnovi
	Riserve.terra(b, &"hangar")
	verifica(b.rinnovi > prima, "un edificio nuovo")


## sulle isole si combatte da soli: carri e jeep delle due parti si muovono, si colpiscono e tornano; chi gioca li può colpire e valgono
func prova_la_guerra_sulle_isole() -> void:
	var b: Battaglia = _apri(5)
	var tutti: Array[Veicolo] = b.schiera.veicoli.duplicate()
	verifica(tutti.size() >= 50 and tutti.size() <= 56, "tanti, ma nel tetto dell'iPhone (%d): con «più mezzi a terra» (29/12) erano 26-30" % tutti.size())
	var bagnati: PackedStringArray = []
	var dove: Dictionary[int, Vector3] = {}
	for x: Veicolo in tutti:
		dove[x.id] = x.pos
		if x.pos.y < 0.5:
			bagnati.append(x.nome)
	uguale(bagnati, PackedStringArray(), "nascono tutti all'asciutto")
	var c: ComandiVolo = ComandiVolo.new()
	var mossi: int = 0
	var caduti: Dictionary[int, bool] = {}
	while b.secondi() < 90.0:
		_passo(b, c)
		for x: Veicolo in b.schiera.veicoli:
			if not x.vivo:
				caduti[x.id] = true
	for x: Veicolo in tutti:
		mossi += int(x.pos.distance_to(dove[x.id]) > 30.0)
	verifica(mossi >= 8, "si muovono (%d)" % mossi)
	verifica(caduti.size() >= 2, "e si combattono da soli (%d caduti in 90 secondi)" % caduti.size())
	var preda: Veicolo = null
	while preda == null and b.secondi() < 200.0:       # i primi sono caduti: i prossimi li portano i mezzi da sbarco
		_passo(b, c)
		for x: Veicolo in b.schiera.veicoli:
			if x.vivo and x.squadra != b.giocatore.squadra:
				preda = x
	verifica(preda != null, "altri nemici sbarcano (%.0f s)" % b.secondi())
	if preda == null:
		return
	nota("nemico a terra dopo %.0f s" % b.secondi())
	var prima: int = b.infinita.punti
	b.colpisci(preda.nome, b.giocatore.id)
	b.passo(c)
	b.passo_n += 1
	verifica(not preda.vivo and b.infinita.punti > prima, "chi gioca li colpisce, e valgono punti")


## scelta la battaglia aperta, il menu propone il Dauntless con le bombe: una volta sola, poi vale l'aereo che si è scelto
func prova_il_menu_propone_il_dauntless() -> void:
	var prima: Array = [SceltaVolo.modalita, SceltaVolo.carico, SceltaVolo._proposto]
	SceltaVolo._proposto = false
	SceltaVolo.modalita = &"dogfight"
	uguale(SceltaVolo.proposta(), &"", "negli altri voli non propone niente")
	SceltaVolo.modalita = &"atollo"
	SceltaVolo.carico = &"pulito"
	uguale(SceltaVolo.proposta(), &"sbd", "la prima volta propone il Dauntless")
	uguale(SceltaVolo.carico, &"bombe", "si parte con le bombe")
	uguale(SceltaVolo.proposta(), &"", "la seconda resta l'aereo scelto")
	uguale(SceltaVolo.aereo_libero(&"sbd"), &"sbd", "il Dauntless della battaglia lo vola chiunque")
	SceltaVolo.modalita = &"dogfight"
	verifica(SceltaVolo.aereo_libero(&"sbd") == &"sbd" or not RegoleOfficina.posseduto(Archivio.officina(), "sbd"), "negli altri voli valgono gli aerei propri")
	SceltaVolo.modalita = prima[0]
	SceltaVolo.carico = prima[1]
	SceltaVolo._proposto = prima[2]
