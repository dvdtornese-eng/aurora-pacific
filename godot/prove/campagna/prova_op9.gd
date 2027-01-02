extends "res://prove/nucleo/base_giocate.gd"
## Operazione 9, il Golfo di Leyte: ogni missione si vince giocando e non si vince a mani ferme.

const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")


## op9-g2: due gruppi di Avenger arrivano insieme. Chi va dagli hangar li tiene in piedi, i parcheggi no, e la radio lo sa
func prova_op9_g2_gli_hangar() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-g2", 0.5, 3)
	_risponde(b, [&"agli_hangar", &"in_piedi_hangar", &"fine_hangar"], [&"dai_ragazzi", &"in_piedi_file", &"fine_ragazzi"])
	uguale(_gioca(&"op9-g2", 0.0, 7, "medio", true).esito, &"sconfitta", "op9-g2: i compagni e la contraerea non bastano da soli")


## la stessa mano, dall'altra parte: si vince anche così, e alla fine parla l'aviere dei parcheggi
func prova_op9_g2_i_ragazzi() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-g2").duplicate(true), 3)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-g2", 3)
	chi.bravura = 0.5
	for p: Dictionary in chi._copione:
		if p.get("chi") == ["nord"]:
			p["chi"] = ["sud"]
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	uguale(b.esito, &"vittoria", "op9-g2: chi va dai parcheggi vince")
	_risponde(b, [&"dai_ragazzi", &"in_piedi_file", &"fine_ragazzi"], [&"agli_hangar", &"in_piedi_hangar", &"fine_hangar"])


func _risponde(b: Battaglia, si: Array[StringName], no: Array[StringName]) -> void:
	for id: StringName in si:
		verifica(b.storia.scattati.has(id), "op9-g2: si passa da «%s»" % id)
	for id: StringName in no:
		verifica(not b.storia.scattati.has(id), "op9-g2: non si passa da «%s»" % id)


## op9-s2: tre volte uno di troppo, e chi va a guardare lo trova prima che arrivi alle navi
func prova_op9_s2_uno_di_troppo() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-s2", 0.5, 1)
	for id: StringName in [&"cinque", &"primo_visto", &"dietro_di_noi", &"betty_visto", &"al_suo_posto", &"terzo_visto", &"fanno_quattro"]:
		verifica(b.storia.scattati.has(id), "op9-s2: si passa da «%s»" % id)
	for g: String in ["blu", "gialli", "verdi", "rossi"]:
		verifica(b.gruppi[StringName(g)].membri.all(func(a: Aereo) -> bool: return a.vivo), "op9-s2: i %s tornano tutti a casa" % g)


## il gesto: finché nessuno lo guarda, il quinto sta in fila con i quattro e porta il segno degli amici. Chi resta sopra le navi lo vede
## solo quando si butta, e se non fa niente la nave viene colpita
func prova_op9_s2_chi_non_guarda() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-s2").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-s2", 1) as PilotaMissione
	chi._copione = [{"fai": "vai", "dove": "banjo", "quota": 1500.0}]
	var lui: Aereo = b.primo_di(&"senza_biglietto")
	var capo: Aereo = b.primo_di(&"blu")
	var lontano_m: float = 0.0
	var in_fila: int = 0
	while b.secondi() < 110.0 and b.per_nave[&"mercy"].integrita >= 1.0:
		if not b.storia.scattati.has(&"primo_giu"):
			if b.passo_n % 600 == 0:
				verifica(not lui.pare_nemico(b.giocatore), "op9-s2: a %.0f s il quinto ha ancora il segno degli amici" % b.secondi())
			lontano_m = maxf(lontano_m, lui.pos.distance_to(capo.pos))
			in_fila = b.aerei.filter(func(a: Aereo) -> bool: return a.vivo and not a.pare_nemico(b.giocatore) and a.pos.distance_to(capo.pos) < 420.0).size()
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	nota("in fila %d, il quinto mai oltre %.0f m dal capo dei Blu; la Mercy colpita a %.0f s" % [in_fila, lontano_m, b.secondi()])
	uguale(in_fila, 5, "op9-s2: sono partiti in quattro, se ne contano cinque")
	verifica(lontano_m < 420.0, "op9-s2: resta nascosto fra loro (%.0f m)" % lontano_m)
	verifica(b.storia.scattati.has(&"primo_giu") and not b.storia.scattati.has(&"primo_visto"), "op9-s2: chi non va a guardare lo vede solo quando si butta")
	verifica(lui.pare_nemico(b.giocatore), "op9-s2: da lì in poi è un nemico")
	verifica(b.per_nave[&"mercy"].integrita < 1.0, "op9-s2: se nessuno lo ferma la nave viene colpita")


## chi vola senza sapere dove sono: sente solo la torre. «Acqua» vira, «fuochino» vira piano, «fuoco» va dritto; se lo perde, torna indietro
class Orecchio extends PilotaMissione:
	const DA_TROVARE: Dictionary[StringName, StringName] = {&"primi": &"primi_visto", &"due_posti": &"val_visto", &"terzi": &"terzi_visto"}
	var detto: String = ""
	var lato: float = -1.0
	var alla_quota: float = 150.0

	func senti(battuta: String) -> void:
		for parola: String in ["acqua", "fuochino", "fuoco"]:
			if battuta.contains("radio.%s_" % parola) or battuta.contains("radio.uno_%s_" % parola) or battuta.ends_with("sento_%s" % parola):
				if detto == "fuoco" and parola == "fuochino":
					lato = -lato
				detto = parola

	func decidi(b: Battaglia) -> ComandiVolo:
		var cerca: bool = false
		for da: StringName in DA_TROVARE:
			if b.storia.scattati.has(da):
				cerca = not b.storia.scattati.has(DA_TROVARE[da])
				alla_quota = 850.0 if da == &"due_posti" else 150.0
		if not cerca or detto == "":
			return super.decidi(b)
		comandi.azzera()
		var io: Aereo = b.giocatore
		var f: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
		var gradi: float = {"acqua": 80.0, "fuochino": 35.0, "fuoco": 0.0}[detto]
		comandi.emergenza = detto == "fuoco"
		return _in_piano(b, io, comandi, io.pos + f.rotated(Vector3.UP, -lato * deg_to_rad(gradi)) * 800.0, maxf(alla_quota, io.pos.y - 200.0))


func _a_orecchio(seme: int) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-s1").duplicate(true), seme)
	var chi: Orecchio = Orecchio.new()
	chi._copione = JSON.parse_string(FileAccess.get_file_as_string(PilotaMissione.CARTELLA % "op9-s1"))["passi"]
	chi._caso = Caso.new(4242 + seme)
	chi.bravura = 0.5
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.RADIO:
				chi.senti(String(e.nome))
	return b


## op9-s1: chi arriva raso terra non ha segno, né davanti né sulla carta. Con la sola voce della torre («acqua, fuochino, fuoco») si trovano
## tutti e tre i gruppi, e si vince
func prova_op9_s1_acqua_fuochino_fuoco() -> void:
	_si_vince_e_si_perde(&"op9-s1", 0.5, 1)
	for seme: int in [1, 2]:
		var b: Battaglia = _a_orecchio(seme)
		nota("a orecchio, seme %d: %s a %.0f s, trovati a %s" % [seme, b.esito, b.secondi(), ["primi_visto", "val_visto", "terzi_visto"].map(func(x: String) -> float: return b.storia.scattati.get(StringName(x), -1.0))])
		uguale(b.esito, &"vittoria", "op9-s1, seme %d: si vince ascoltando la torre" % seme)


## chi non ascolta e gira al largo: i Val sganciano, la benzina copre la torre, che guida a orecchio finché la colpiscono; poi nessuno parla più
func prova_op9_s1_chi_non_ascolta() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-s1").duplicate(true), 2)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-s1", 2) as PilotaMissione
	var dopo: Array = chi._copione.filter(func(p: Dictionary) -> bool: return p.get("dopo", "") != "due_posti")
	chi._copione = [{"dopo": "due_posti", "finche": "davanti_al_fuoco", "fai": "vai", "dove": "nord", "quota": 3000.0}] + dopo
	chi.bravura = 0.5
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	nota("al largo: %s a %.0f s" % [b.esito, b.secondi()])
	for id: StringName in [&"benzina_brucia", &"li_sento", &"torre_giu", &"nessuno_parla", &"davanti_al_fuoco"]:
		verifica(b.storia.scattati.has(id), "op9-s1: si passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"trovati_tutti"), "op9-s1: caduta la torre, non è più lei a dire che sono finiti")


## op9-m1: il gesto è non fare niente. Chi aspetta sopra il cerchio non viene toccato, e il cerchio si rompe da solo
func prova_op9_m1_una_sigaretta() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-m1", 0.5, 1)
	verifica(not b.storia.scattati.has(&"dentro"), "op9-m1: il pilota di prova resta sopra")
	uguale(_gioca(&"op9-m1", 0.0, 1, "medio", true).esito, &"sconfitta", "op9-m1: senza di lui i tre arrivano sulla nave")


## la stessa attesa da sopra e da dentro: chi entra allunga il cerchio, e il cerchio è un cerchio
func prova_op9_m1_il_cerchio() -> void:
	var sopra: Battaglia = _nel_cerchio([{"dopo": "cerchio", "fai": "vai", "dove": "attesa", "quota": 3700}])
	var dentro: Battaglia = _nel_cerchio([{"dopo": "cerchio", "fai": "caccia", "chi": ["cer_a", "cer_b", "cer_c"]}])
	nota("si rompe a %.0f s dopo se si aspetta (salute %.2f), a %.0f s se si entra (salute %.2f)" % [
		_attesa(sopra), sopra.giocatore.salute, _attesa(dentro), dentro.giocatore.salute])
	verifica(sopra.storia.scattati.has(&"da_sopra") and not sopra.storia.scattati.has(&"dentro"), "op9-m1: chi aspetta è sopra e fuori")
	verifica(dentro.storia.scattati.has(&"dentro"), "op9-m1: chi entra viene richiamato")
	verifica(_attesa(sopra) + 15.0 < _attesa(dentro), "op9-m1: aspettando, il cerchio si rompe prima")
	var buco: float = _buco(sopra, sopra.luogo(&"cerchio"))
	verifica(buco < 200.0, "op9-m1: le tre file fanno un cerchio, non un mucchio (il vuoto più largo è di %.0f gradi)" % buco)


## il vuoto più largo, in gradi, fra uno Zero e il successivo visti dal centro
func _buco(b: Battaglia, centro: Vector3) -> float:
	var gradi: Array[float] = []
	for g: StringName in [&"cer_a", &"cer_b", &"cer_c"]:
		for a: Aereo in b.gruppi[g].membri:
			if a.vivo:
				gradi.append(fposmod(rad_to_deg(atan2(a.pos.x - centro.x, a.pos.z - centro.z)), 360.0))
	gradi.sort()
	var largo: float = gradi[0] + 360.0 - gradi[-1]
	for i: int in range(1, gradi.size()):
		largo = maxf(largo, gradi[i] - gradi[i - 1])
	return largo


func _attesa(b: Battaglia) -> float:
	return b.storia.scattati.get(&"rompe", b.secondi()) - b.storia.scattati[&"cerchio"]


func _nel_cerchio(passi: Array) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-m1").duplicate(true), 2)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-m1", 2) as PilotaMissione
	chi._copione = chi._copione.slice(0, 1) + passi
	chi.bravura = 0.5
	while not b.finita and not b.storia.scattati.has(&"rompe") and b.secondi() < 300.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	return b


## op9-g1: l'esca. Chi insegue «male» il ricognitore senza colpirlo lo vede tornare a casa a raccontarlo; senza nessuno la Zuikaku si ferma
func prova_op9_g1_lo_racconta() -> void:
	# semi 3-5: coi colpi di striscio a segno (24/12) i semi 1 e 2 si perdono; su otto semi se ne vincono 6, il minimo di una missione
	var b: Battaglia = _si_vince_e_si_perde(&"op9-g1", 0.5, 3)
	for id: StringName in [&"addosso", &"ci_crede", &"racconta", &"se_ne_va", &"tutti", &"silenzio", &"visti", &"nessun_ponte", &"scelto"]:
		verifica(b.storia.scattati.has(id), "op9-g1: si passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"chi_glielo_dice"), "op9-g1: il ricognitore torna a casa")
	verifica(not (b.storia.scattati.has(&"a_luzon") and b.storia.scattati.has(&"resto")), "op9-g1: o Luzon o le navi, non tutti e due")


func prova_op9_g1_senza_nessuno() -> void:
	uguale(_gioca(&"op9-g1", 0.0, 1, "medio", true).esito, &"sconfitta", "op9-g1: senza di lui la Zuikaku si ferma")


## chi abbatte il ricognitore: la nave si rivela da sola e l'attacco arriva lo stesso. Dopo «silenzio» la nave non dice più una parola,
## e il gruppo che arriva basso non ha segno finché qualcuno non lo vede
func prova_op9_g1_chi_lo_abbatte() -> void:
	var testi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/testi/op9-g1.json"))["testi"]
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-g1").duplicate(true), 2)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-g1", 2) as PilotaMissione
	chi._copione = [{"fai": "vai", "dove": "zuikaku", "quota": 1500}]
	var dopo_il_silenzio: int = 0
	var senza_segno: int = 0
	verifica(not b.primo_di(&"ricognitore").pare_nemico(b.giocatore), "op9-g1: la mira e lo sparo automatico non prendono da soli il ricognitore")
	while not b.finita and b.secondi() < 330.0:
		b.eventi.clear()
		if b.storia.scattati.has(&"male") and not b.storia.scattati.has(&"chi_glielo_dice"):
			b.abbatti(&"ricognitore", 1, true)
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		if b.storia.scattati.has(&"silenzio"):
			for e: Evento in b.eventi:
				if e.tipo == Evento.Tipo.RADIO:
					dopo_il_silenzio += int(testi[String(e.nome)]["voce"] == "nave")
			if b.primo_di(&"sole") != null and not b.storia.scattati.has(&"visti"):
				senza_segno += int(not b.primo_di(&"sole").pare_nemico(b.giocatore))
	for id: StringName in [&"chi_glielo_dice", &"lo_diciamo_noi", &"tutti", &"silenzio", &"visti"]:
		verifica(b.storia.scattati.has(id), "op9-g1: chi lo abbatte passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"racconta"), "op9-g1: chi è caduto non racconta")
	uguale(dopo_il_silenzio, 0, "op9-g1: dopo il silenzio la nave non parla più")
	verifica(senza_segno > 0, "op9-g1: chi arriva basso non ha segno finché non lo si vede")


## op9-m2: due corse contro la stessa nave. Lei gira verso uno, l'altro la prende sul lato lungo; alla seconda la prua è bassa
func prova_op9_m2_la_tenaglia() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-m2", 0.5, 1)
	for id: StringName in [&"io_a_destra", &"sganciato_1", &"due_ore_dopo", &"eccola", &"sganciato_2", &"mia_2", &"non_spara_piu"]:
		verifica(b.storia.scattati.has(id), "op9-m2: si passa da «%s»" % id)
	verifica(b.storia.scattati[&"due_ore_dopo"] < 150.0, "op9-m2: la prima corsa non si trascina")
	var lei: Nave = b.per_nave[&"musashi_b"]
	verifica(lei.vivo and not lei.affonda, "op9-m2: in scena non affonda")
	verifica(absf(lei.appruata - lei.appruata_voluta) < 0.01 and lei.appruata > 0.04, "op9-m2: la prua è scesa (%.3f rad)" % lei.appruata)
	verifica((lei.assetto * Vector3(0.0, 0.0, -100.0)).y < -3.0, "op9-m2: e si vede")
	verifica(lei.nodi < 7.0, "op9-m2: va piano (%.1f nodi)" % lei.nodi)


## op9-m2: chi non sgancia mai ha comunque la seconda corsa, e perde solo alla fine
func prova_op9_m2_chi_non_si_decide() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-m2").duplicate(true), 2)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-m2", 2) as PilotaMissione
	chi.bravura = 0.5
	chi._copione = chi._copione.filter(func(p: Dictionary) -> bool: return p.get("su") != ["musashi"])
	chi._copione.push_front({"finche": "due_ore_dopo", "fai": "vai", "dove": "alto_1", "quota": 900.0})
	while not b.finita and b.secondi() < 500.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	uguale(b.esito, &"vittoria", "op9-m2: la seconda corsa basta")
	verifica(b.storia.scattati.has(&"mai_1") and not b.storia.scattati.has(&"mancata_1"), "op9-m2: la radio sa che non ha sganciato")


## op9-m3, il gesto: finché l'Akizuki spara non si passa. Con le mitragliatrici la si fa tacere, e da lì alla Zuiho non spara più nessuno
func prova_op9_m3_la_porta() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-m3", 0.5, 1)
	for id: StringName in [&"prima_lui", &"varco", &"bomba_via", &"fuori_uso", &"salta", &"dal_sole", &"vanno_via"]:
		verifica(b.storia.scattati.has(id), "op9-m3: si passa da «%s»" % id)
	# il siluro arriva entro 88 s dallo sgancio: chi finisce prima non lo vede
	verifica(b.storia.scattati.has(&"colpita") or b.secondi() - float(b.storia.scattati[&"siluri"]) < 90.0, "op9-m3: gli Avenger colpiscono")
	verifica(not b.storia.scattati.has(&"il_terzo"), "op9-m3: se la scorta tace gli Avenger passano tutti e tre")
	verifica(b.storia.dati["obiettivi"][0]["segna"].any(func(v: Variant) -> bool: return v is Dictionary and v.get("dopo", "") == "tutto_qui"), "op9-m3: finiti gli Zero resta un segno da seguire (22/12: 17 s senza)")
	var tace: Battaglia = _op9_m3_fino_a(&"varco", [])
	var accese: Array = tace.batterie.filter(func(x: Batteria) -> bool: return x.accesa and String(x.nome).begins_with("akizuki"))
	verifica(tace.storia.scattati.has(&"varco") and accese.is_empty(), "op9-m3: dopo il varco l'Akizuki tace (ancora accese: %d)" % accese.size())
	verifica(tace.storia.scattati.get(&"varco", 999.0) - tace.storia.scattati.get(&"prima_lui", 0.0) >= 3.0, "op9-m3: farla tacere è un lavoro, non un lampo")


## chi va dritto alla portaerei con l'Akizuki sveglia: il fuoco raddoppia, gli Avenger aspettano, partono lo stesso e uno non torna
func prova_op9_m3_chi_salta_la_scorta() -> void:
	var b: Battaglia = _op9_m3_fino_a(&"", [1])
	nota("senza passare dalla scorta: %s a %.0f s, salute %.2f" % [b.esito, b.secondi(), b.giocatore.salute])
	for id: StringName in [&"punisce", &"senza_varco", &"il_terzo"]:
		verifica(b.storia.scattati.has(id), "op9-m3: chi salta la scorta passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"varco"), "op9-m3: l'Akizuki non ha mai taciuto")
	var giu: int = b.gruppi[&"avenger"].membri.filter(func(a: Aereo) -> bool: return not a.vivo).size()
	verifica(giu >= 1, "op9-m3: un Avenger almeno non torna (giù %d)" % giu)


## la seconda occasione: le bombe buttate prima del tempo non chiudono la missione. Si tengono giù i serventi e colpisce l'altra coppia
func prova_op9_m3_bombe_buttate() -> void:
	var b: Battaglia = _op9_m3_fino_a(&"", [], 30.0)
	nota("bombe in mare a 30 s: %s a %.0f s" % [b.esito, b.secondi()])
	for id: StringName in [&"finite", &"apri_tu", &"aperta", &"presa_da_loro"]:
		verifica(b.storia.scattati.has(id), "op9-m3: si passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"sul_ponte"), "op9-m3: la bomba non è sua")
	verifica(b.storia.scattati.get(&"aperta", 0.0) - b.storia.scattati.get(&"apri_tu", 0.0) >= 3.0, "op9-m3: «apri» non riesce appena compare")
	uguale(b.esito, &"vittoria", "op9-m3: senza bombe si vince ancora")


## le nuvole stanno ferme sulla mappa: chi sposta le navi rischia di metterle sotto un banco e nessuno vede più il bersaglio
func prova_op9_m3_si_vedono_le_navi() -> void:
	var m: Dictionary = Campagna.missione(&"op9-m3")
	var ambiente: Dictionary = m["ambiente"]
	var vento: Vector3 = _vettore(ambiente["vento"])
	var meteo: Object = (load("res://nuvole/meteo.gd") as GDScript).new()
	meteo.call(&"genera", ambiente["livello"], Vector2(vento.x, vento.z))
	for nave: Dictionary in m["navi"]:
		if nave["id"] not in ["zuiho", "akizuki"]:
			continue
		var va: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(nave["rotta"])) * float(nave["nodi"]) * 0.5144
		for t: float in [50.0, 80.0, 110.0, 140.0, 170.0]:
			var ponte: Vector3 = _vettore(nave["pos"]) + Vector3.UP * 30.0 + (va - vento) * t
			for da: Vector3 in [Vector3(-1900, 1300, 1900), Vector3(-1500, 900, 2300), Vector3(-2300, 1100, 300), Vector3(0, 1500, 0)]:
				var nuvola: float = 0.0
				for k: int in 40:
					var p: Vector3 = ponte + da * (k / 40.0)
					nuvola = maxf(nuvola, float(meteo.call(&"densita_meteo", p.x, p.y, p.z)))
				verifica(nuvola < 0.3, "op9-m3: a %.0f s niente nuvole fra la %s e chi arriva da %s (%.2f)" % [t, nave["id"], da, nuvola])


static func _vettore(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## op9-m3 giocata con la mano di prova: senza i passi del copione indicati, e se si vuole con le bombe buttate via a `butta` secondi
func _op9_m3_fino_a(innesco: StringName, senza: Array[int], butta: float = INF) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-m3").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-m3", 1) as PilotaMissione
	chi.bravura = 0.5
	var tolti: int = 0
	for i: int in senza:
		chi._copione.remove_at(i - tolti)
		tolti += 1
	while not b.finita and b.secondi() < 600.0 and not (innesco != &"" and b.storia.scattati.has(innesco)):
		var c: ComandiVolo = chi.decidi(b)
		if b.secondi() >= butta and b.giocatore.carico_rimasto > 0:
			c.sgancio = b.passo_n % 60 < 10
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
	return b


## op9-m4: chi va basso e dritto sulle navi le fa girare, anche con la stiva vuota, e alla fine la flotta se ne va
func prova_op9_m4_tenerli_occupati() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-m4", 0.5, 1)
	for id: StringName in [&"finta_1", &"finta_2", &"finta_3", &"due_lancia", &"se_ne_vanno"]:
		verifica(b.storia.scattati.has(id), "op9-m4: si passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"tardi_1"), "op9-m4: chi finge in tempo salva la portaerei dalle cannonate")


## il gesto: la nave gira per chi arriva basso, e mentre gira i suoi cannoni tacciono. A chi passa alto non crede nessuno
func prova_op9_m4_la_finta() -> void:
	for alto: bool in [false, true]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op9-m4").duplicate(true), 1)
		var chi: PilotaMissione = PilotaMissione.per(&"op9-m4", 1) as PilotaMissione
		chi._copione = [{"finche": "sganciato", "alt": "vuoto", "fai": "silura", "su": ["chikuma"]}, {"fai": "vai", "dove": "haguro", "quota": 260.0 if alto else 45.0}]
		var lei: Nave = b.per_nave[&"haguro"]
		var sparava: bool = false
		while b.secondi() < 125.0 and not b.finita and not b.storia.scattati.has(&"finta_1"):
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
			sparava = sparava or lei.tira_a >= 0
		verifica(sparava, "op9-m4: prima l'incrociatore spara sulle portaerei")
		uguale(b.storia.scattati.has(&"finta_1"), not alto, "op9-m4: %s" % ("chi passa alto non fa girare nessuno" if alto else "chi arriva basso la fa girare"))
		if not alto:
			uguale(lei.tira_a, -1, "op9-m4: mentre gira non spara")
			var prima: float = lei.rotta
			for i: int in 20 * 60:
				b.eventi.clear()
				b.passo(chi.decidi(b))
				b.passo_n += 1
			verifica(absf(wrapf(lei.rotta - prima, -PI, PI)) > 0.25, "op9-m4: in venti secondi la nave ha girato davvero (%.0f gradi)" % rad_to_deg(wrapf(lei.rotta - prima, -PI, PI)))


## i cannoni delle navi: la vampa, poi le colonne d'acqua attorno al bersaglio dopo il tempo di volo. Da soli non fanno danno
func prova_op9_m4_le_cannonate() -> void:
	_cannonate(false)
	_cannonate(true)


## `in_aria`: la missione vera, dove all'inizio le salve già partite cadono subito; senza, la prima acqua aspetta il volo della prima salva
func _cannonate(in_aria: bool) -> void:
	var b: Battaglia = Battaglia.new()
	var m: Dictionary = Campagna.missione(&"op9-m4").duplicate(true)
	if not in_aria:
		for i: Dictionary in m["inneschi"]:
			for a: Dictionary in i["allora"]:
				a.erase("in_aria")
	b.prepara(m, 2)
	var nostra: Nave = b.per_nave[&"nostra"]
	var kongo: Nave = b.per_nave[&"kongo"]
	var prima_vampa: float = -1.0
	var prima_acqua: float = -1.0
	var vampe: int = 0
	var colonne: int = 0
	while b.secondi() < 50.0:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.SALVA_NAVE and e.chi == kongo.id:
				vampe += 1
				prima_vampa = b.secondi() if prima_vampa < 0.0 else prima_vampa
				verifica(e.verso.dot((nostra.pos - kongo.pos).normalized()) > 0.9, "la vampa guarda il bersaglio")
			elif e.tipo == Evento.Tipo.SCOPPIO_BOMBA and e.da == kongo.id:
				colonne += 1
				prima_acqua = b.secondi() if prima_acqua < 0.0 else prima_acqua
				var lontano: float = Compiti.piano(e.pos, nostra.pos)
				verifica(lontano < 700.0, "la colonna cade attorno alla portaerei (%.0f m)" % lontano)
				verifica(absf(nostra.dentro(e.pos).x) > nostra.larga() * 0.5 or absf(nostra.dentro(e.pos).z) > nostra.lunga() * 0.5, "mai sul ponte")
	nota("in_aria %s, in 50 s: %d salve della Kongo, %d colonne d'acqua, la prima vampa a %.1f s, la prima acqua a %.1f s" % [in_aria, vampe, colonne, prima_vampa, prima_acqua])
	verifica(vampe >= 5 and vampe <= 9, "una salva ogni sette secondi circa (%d)" % vampe)
	verifica(colonne >= 4 * (vampe - 3), "quattro colonne a salva (%d)" % colonne)
	if in_aria:
		verifica(prima_acqua < 3.0, "la prima colonna si vede già nell'apertura")
	else:
		verifica(prima_acqua - prima_vampa > 9.0, "le granate ci mettono il loro tempo")
	uguale(nostra.bombe, 0, "le cannonate da sole non fanno danno")


## il primo nemico entro un minuto e nessun tratto di oltre un minuto e mezzo senza niente entro 2500 m (anche a terra)
func prova_op9_il_primo_nemico_entro_un_minuto() -> void:
	for id: StringName in [&"op9-g1"]:
		var t: Array[float] = preload("res://prove/campagna/prova_op6.gd").nemici_e_vuoti(id)
		verifica(t[0] <= 60.0, "%s: il primo nemico entro un minuto (a %.0f s)" % [id, t[0]])
		verifica(t[1] <= 90.0, "%s: mai un minuto e mezzo senza nemici (%.0f s)" % [id, t[1]])


## op9-g1: il ricognitore ha un segno da quando la radio lo annuncia. Senza, il segno andava sulla Zuikaku («torna») e chi
## giocava col pollice faceva due minuti senza vedere un nemico
func prova_op9_g1_il_ricognitore_ha_un_segno() -> void:
	var b: Battaglia = Battaglia.new()
	var dati: Dictionary = Campagna.missione(&"op9-g1").duplicate(true)
	b.prepara(dati, 1)
	b.passo(ComandiVolo.new())
	var o: Obiettivi = Obiettivi.new()
	o.stati["esca"] = 0
	uguale(Array(o.luoghi(b, dati, false)), [b.primo_di(&"ricognitore").pos], "si segna il ricognitore, non la portaerei")
