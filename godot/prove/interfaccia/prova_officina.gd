extends Prova
## L'officina del pilota (R13-R17): catalogo completo, sblocchi di campagna, punti, unione fra dispositivi, ciò che va in partita.

const Comune: GDScript = preload("res://prove/interfaccia/comune_conto.gd")


func _ricco() -> Dictionary:
	var c: Dictionary = DocumentoCarriera.vuoto()
	c["punti"] = 100000
	return c


func prova_catalogo_completo() -> void:
	var cat: Dictionary = RegoleOfficina.catalogo()
	var missioni: Array[StringName] = SceltaVolo.campagna()
	for id: StringName in CatalogoHangar.tutti():
		verifica(cat["gratis"].has(String(id)) or cat["aerei"].has(String(id)), "%s non ha un prezzo né è gratis" % id)
		verifica(ScritteAereo.posti().has(String(id)), "%s non ha i posti per le scritte (strumenti/interfaccia/posti_scritte.gd)" % id)
	for id: String in cat["aerei"]:
		var v: Dictionary = cat["aerei"][id]
		verifica(CatalogoHangar.scheda(StringName(id)) != null, "in vendita un aereo senza modello: " + id)
		if v.has("dopo"):
			verifica(missioni.has(StringName(v["dopo"])), "%s si sblocca con una missione che non c'è: %s" % [id, v["dopo"]])
		else:
			verifica(v.has("operazione"), "%s senza condizione di campagna" % id)
	for e: String in cat["emblemi"]:
		verifica(ResourceLoader.exists(ScritteAereo.EMBLEMI % e), "emblema senza disegno: " + e)
		verifica(OfficinaRighe.NOMI_EMBLEMA.has(e), "emblema senza nome: " + e)
	for n: String in cat["nastri"]:
		verifica(OfficinaRighe.NOMI_NASTRO.has(n) and OfficinaRighe.SPIEGA_NASTRO.has(n), "nastro senza nome: " + n)
	for n: String in cat["piloti"]:
		verifica(OfficinaRighe.NOMI_PILOTA.has(n) and OfficinaRighe.SPIEGA_PILOTA.has(n), "pilota senza nome: " + n)
	for n: String in cat["caschi"]:
		verifica(n == cat["caschi"][0] or PilotaInCabina.CASCHI.has(StringName(n)), "casco senza colore: " + n)
	for n: String in cat["fasce"]:
		verifica(ScritteAereo.FASCE.has(n), "fascia senza colore: " + n)


func prova_si_sblocca_con_la_campagna_e_si_paga_coi_punti() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	verifica(RegoleOfficina.posseduto(c, "f4f") and RegoleOfficina.posseduto(c, "a6m"), "i due di partenza")
	uguale(RegoleOfficina.perche_no(c, "aereo:f4f"), "gia", "il caccia di partenza non si presenta chiuso")
	uguale(RegoleOfficina.perche_no(c, "aereo:p40"), "campagna", "il P-40 prima della sua missione")
	var rapporto: Dictionary = RegoleCarriera.fine_missione(c, Comune.volo("op1-m1", {"partita": RefCounted.new()}))
	verifica(RegoleOfficina.condizione(c, "p40"), "vinta la missione, si può comprare")
	verifica((rapporto["aerei"] as Array).has("p40"), "il rapporto dice che ora è in officina: %s" % [rapporto["aerei"]])
	verifica(not RegoleOfficina.posseduto(c, "p40"), "non si regala")
	c["punti"] = 100
	uguale(RegoleOfficina.perche_no(c, "aereo:p40"), "punti", "senza punti")
	c["punti"] = 2000
	verifica(RegoleOfficina.compra(c, "aereo:p40"), "si compra")
	verifica(RegoleOfficina.posseduto(c, "p40"), "ed è suo")
	uguale(RegoleOfficina.saldo(c), 500, "punti rimasti")
	uguale(int(c["punti"]), 2000, "la classifica non scende")
	verifica(not RegoleOfficina.compra(c, "aereo:p40"), "non si paga due volte")


func prova_potenziamenti_nastro_e_pilota_vanno_in_partita() -> void:
	var c: Dictionary = _ricco()
	uguale(RegoleOfficina.dotazione(c, "f4f"), {}, "di serie niente cambia: le missioni restano quelle tarate")
	uguale(RegoleOfficina.perche_no(c, "p:f4f:mun:2"), "livello", "prima il primo livello")
	uguale(RegoleOfficina.perche_no(c, "p:p38:mun:1"), "aereo", "prima l'aereo")
	for k: String in ["p:f4f:mun:1", "p:f4f:mun:2", "p:f4f:corazza:1", "p:f4f:serbatoio:1"]:
		verifica(RegoleOfficina.compra(c, k), "comprato " + k)
	var d: Dictionary = RegoleOfficina.dotazione(c, "f4f")
	verifica(d["danno"] > 1.0 and d["fuoco"] > 1.0 and d["corazza"] < 1.0 and d["perdite"] < 1.0, "i numeri migliorano: %s" % d)
	verifica(RegoleOfficina.monta(c, "f4f", "nastro", "senza", 1), "nastro senza traccianti")
	verifica(RegoleOfficina.scegli_pilota(c, "tiratore", 2), "pilota tiratore")
	var e: Dictionary = RegoleOfficina.dotazione(c, "f4f")
	uguale(e["tracce"], 0, "niente traccianti")
	verifica(e["danno"] > d["danno"], "nastro e tiratore si sommano: %s poi %s" % [d["danno"], e["danno"]])
	var missione: Dictionary = {"id": "op3-m1", "giocatore": {"tipo": "f4f"}}
	RegoleOfficina.in_missione(c, missione)
	uguale(missione["giocatore"]["serbatoio"], 1.25, "serbatoio più grande")
	uguale(missione["giocatore"]["dotazione"], e, "la dotazione nei dati della missione")
	var sfida: Dictionary = {"id": "sopravvivenza", "scelte": {"giorno": "2026-12-23"}, "giocatore": {"tipo": "f4f", "dotazione": e, "serbatoio": 1.25}}
	RegoleOfficina.in_missione(c, sfida)
	verifica(not sfida["giocatore"].has("dotazione") and not sfida["giocatore"].has("serbatoio"), "nella sfida del giorno si vola tutti uguali")
	verifica(sfida["giocatore"].has("scritte"), "ma le scritte restano")
	var prestato: Dictionary = {"giocatore": {"tipo": "p38"}}
	RegoleOfficina.in_missione(c, prestato)
	verifica(not (prestato["giocatore"]["dotazione"] as Dictionary).has("corazza"), "un aereo non proprio è di serie")


func prova_scritte_emblemi_e_casco() -> void:
	var c: Dictionary = _ricco()
	c["vittorie"] = 45
	verifica(RegoleOfficina.monta(c, "f4f", "nome", "  <Dolce>   Lina  ", 1), "nome dell'aereo")
	uguale(RegoleOfficina.scelta(c, "f4f")["nome"], "DOLCE LINA", "ripulito")
	verifica(not RegoleOfficina.monta(c, "f4f", "emblema", "squalo", 2), "uno squalo non pagato non si monta")
	verifica(RegoleOfficina.compra(c, "emblema:squalo"), "comprato")
	verifica(RegoleOfficina.monta(c, "f4f", "emblema", "squalo", 3), "montato")
	verifica(not RegoleOfficina.monta(c, "f4f", "fascia", "arcobaleno", 4), "fascia che non c'è")
	verifica(RegoleOfficina.cambia_casco(c, "rosso", 5), "casco")
	RegoleOfficina.cambia_firma(c, "davide", 6)
	var s: Dictionary = RegoleOfficina.scritte(c, "f4f")
	uguale([s["pilota"], s["emblema"], s["casco"], s["bandierine"]], ["DAVIDE", "squalo", "rosso", 30], "ciò che si legge sull'aereo")


func prova_due_dispositivi_non_perdono_niente() -> void:
	var a: Dictionary = _ricco()
	var b: Dictionary = _ricco()
	verifica(RegoleOfficina.compra(a, "emblema:asso"), "sul telefono")
	verifica(RegoleOfficina.compra(b, "emblema:ancora"), "sul computer")
	RegoleOfficina.monta(a, "f4f", "numero", "7", 10)
	RegoleOfficina.monta(b, "f4f", "numero", "9", 20)
	var u: Dictionary = DocumentoCarriera.unisci(a, b)
	var v: Dictionary = DocumentoCarriera.unisci(b, a)
	uguale(RegoleOfficina.blocco(u)["comprati"].keys().size(), 2, "tutti gli acquisti")
	uguale([RegoleOfficina.scelta(u, "f4f")["numero"], RegoleOfficina.scelta(v, "f4f")["numero"]], ["9", "9"], "vince l'ultima scelta, in qualunque ordine")


func prova_tutto_sbloccato_solo_in_prova() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	RegoleOfficina.prova_tutto = true
	verifica(RegoleOfficina.posseduto(c, "b29"), "tutto libero")
	verifica(RegoleOfficina.compra(c, "p:b29:motore:1"), "anche senza punti")
	uguale(RegoleOfficina.livello(c, "b29", "motore"), 1, "montato")
	RegoleOfficina.prova_tutto = false
	verifica(not RegoleOfficina.posseduto(c, "b29"), "spento, tornano i blocchi")
	uguale(RegoleOfficina.livello(c, "b29", "motore"), 0, "e ciò che era preso in prova sparisce")
	uguale(RegoleOfficina.spesi(c), 0, "senza aver speso punti veri")


## le scritte vanno sull'aereo vero: la tela coi due lati e la sovrapposizione sulle maglie della fusoliera, e si tolgono
func prova_scritte_sul_modello() -> void:
	var s: SchedaMezzo = CatalogoHangar.scheda(&"f4f")
	var modello: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
	radice.add_child(modello)
	var scritte: Dictionary = {"pilota": "DAVIDE", "nome": "LINA", "dedica": "", "numero": "7", "emblema": "squalo", "fascia": "rossa", "casco": "rosso", "bandierine": 3}
	ScritteAereo.metti(modello, s, scritte, Mezzo.USA)
	var vestite: int = Vestito._maglie(modello).filter(func(m: MeshInstance3D) -> bool: return m.material_overlay != null).size()
	verifica(vestite > 0 and modello.has_node("Scritte"), "le scritte sono sull'aereo (%d maglie)" % vestite)
	for m: MeshInstance3D in Vestito._maglie(modello):
		if String(m.name).begins_with("Elica"):
			verifica(m.material_overlay == null, "niente scritte sull'elica")
	ScritteAereo.togli(modello)
	verifica(not modello.has_node("Scritte"), "e si tolgono")
	var casco: PilotaInCabina = PilotaInCabina.per_squadra(Mezzo.GIAPPONE)
	radice.add_child(casco)
	casco.casco(&"rosso")
	verifica(casco._casco != null, "il casco prende il colore")
	casco.in_soggettiva = true
	casco.in_soggettiva = false
	verifica(casco._casco != null, "e lo tiene anche dopo la visuale dalla cabina")
