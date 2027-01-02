extends "res://prove/nucleo/base_giocate.gd"
## Operazione 6, le Salomone e Rabaul: ogni missione giocata col suo copione (prove/campagna/piloti/op6-*.json).
## Quante volte si vince su otto semi lo misura strumenti/campagna/semi.sh.


## chi disturba i bimotori prima delle navi e poi li lascia salva il porto senza prendersi il fuoco amico; chi vola dritto no
func prova_il_cielo_di_rabaul() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-g2")
	verifica(b.storia.scattati.has(&"storti_a"), "la prima coppia, colpita, sgancia larga")
	verifica(not b.storia.scattati.has(&"erano_i_nostri"), "chi lascia la preda in tempo non si prende il fuoco delle navi")
	verifica(b.vivi(&"vecchio") == 1 and b.vivi(&"tre") == 1, "i due compagni ci sono ancora per l'ultima battuta")


## non serve essere addosso a ogni ondata (col pollice finto si perdeva una volta su due il 22/12): chi si è fatto sentire trova le altre meno
## precise. Ma chi gira sopra la città e guarda perde l'incrociatore
func prova_a_rabaul_chi_guarda_e_basta_perde() -> void:
	var vinte: int = 0
	for seme: int in [2, 3]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op6-g2").duplicate(true), seme)
		var chi: PilotaMissione = PilotaMissione.per(&"op6-g2", seme) as PilotaMissione
		chi._copione = [{"fai": "vai", "dove": "citta", "quota": 1200}]
		while not b.finita and b.secondi() < 400.0:
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
		vinte += int(b.esito == &"vittoria")
		verifica(not b.storia.scattati.has(&"nervosi_c"), "nessuno ha disturbato le ondate: cadono precise")
	uguale(vinte, 0, "chi guarda e basta non salva il porto")


## a pelo d'acqua dietro al capo, poi gli Zero lontani dalla sezione d'attacco; chi vola dritto perde il capo e non torna a casa con nessuno
func prova_diciotto_aprile() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-m2")
	verifica(not b.storia.scattati.has(&"troppo_alto") and not b.storia.scattati.has(&"perso_il_capo"), "si segue il capo sotto i sessanta metri")
	verifica(b.storia.scattati.get("avvistati", 999.0) < 65.0, "gli Zero si vedono entro un minuto")
	verifica(b.storia.scattati.has(&"liberi"), "colpiti, gli Zero mollano la sezione d'attacco")
	verifica(b.vivi(&"betty_a") == 0 and b.vivi(&"betty_b") == 0, "i due bombardieri cadono")
	verifica(b.vivi(&"attacco") + b.vivi(&"quattro") >= 3, "tornano almeno tre dei quattro")


## tre tempi: i picchiatori dal sole, gli Zero sulla spiaggia, gli altri sei dal mare; Quattro finisce in acqua ma non muore
func prova_ombrello_su_torokina() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-s2")
	verifica(b.vivi(&"val") <= 2, "i picchiatori non passano quasi mai")
	verifica(b.storia.scattati.has(&"spiaggia") and b.storia.scattati.has(&"spiaggia_libera"), "gli Zero mitragliano la spiaggia, poi se ne vanno")
	verifica(b.storia.scattati.has(&"mollano") and b.vivi(&"quattro") == 1, "tre bombardieri gettano le bombe, e Quattro scende sull'acqua vivo")


## picchia sul fumo bianco giusto; quando ne nasce uno addosso a Talpa si tiene la bomba, e aspetta l'ultimo. Chi vola dritto perde gli Avenger
func prova_le_batterie_di_bibilo() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-s1")
	verifica(b.storia.scattati.has(&"sono_io") and b.storia.scattati.has(&"terzo_bianco"), "il fumo falso, poi quello vero")
	verifica(not b.storia.scattati.has(&"nostra_linea") and not b.storia.scattati.has(&"erano_nostri"), "nessuna bomba sui nostri")
	uguale(b.vivi(&"avenger"), 6, "gli Avenger passano tutti")


## chi sgancia sul fumo sbagliato colpisce Talpa, e la missione finisce lì
func prova_chi_bombarda_il_fumo_sbagliato_perde() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op6-s1").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op6-s1", 1) as PilotaMissione
	chi.bravura = 0.6
	var passi: Array = chi._copione.slice(0, 3)
	passi.append({"finche": "fumo_falso", "fai": "vai", "dove": "sopra_bibilo", "quota": 600})
	passi.append({"finche": "erano_nostri", "fai": "bombe", "su": "talpa"})
	passi.append({"fai": "vai", "dove": "largo", "quota": 400})
	chi._copione = passi
	while not b.finita and b.secondi() < 260.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"erano_nostri"), "la bomba cade su Talpa")
	uguale(String(b.storia.esito), "sconfitta", "e la missione è persa")


## una bomba a un incrociatore intero, l'altra a un altro; poi accanto a chi perde benzina, bassi, fino alla baia. Chi vola dritto li lascia uscire tutti
func prova_il_porto_di_rabaul() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-m3")
	verifica(b.storia.scattati.get("adesso", 999.0) < 60.0, "si scende sulle navi entro un minuto")
	verifica(b.storia.scattati.has(&"primo_colpo") and b.storia.scattati.has(&"liberi"), "un incrociatore colpito, poi gli Zero lontani dal gregario")
	verifica(not b.storia.scattati.has(&"preso"), "nessuno resta solo")
	uguale(b.vivi(&"due"), 1, "il gregario torna con gli altri")


## chi colpisce i suoi incrociatori e se ne va da solo perde il gregario, e con lui la missione
func prova_a_rabaul_chi_lascia_il_gregario_perde() -> void:
	var b: Battaglia = Battaglia.new()
	var m: Dictionary = Campagna.missione(&"op6-m3").duplicate(true)
	m["punti"]["via"] = [-5000, 1500, -4500]
	b.prepara(m, 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op6-m3", 1) as PilotaMissione
	chi.bravura = 0.6
	var passi: Array = chi._copione.slice(0, 3)
	passi.append({"fai": "vai", "dove": "via", "quota": 1500})
	chi._copione = passi
	while not b.finita and b.secondi() < 400.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"primo_colpo"), "la bomba va a segno")
	verifica(b.storia.scattati.has(&"preso"), "ma il gregario resta solo")
	uguale(String(b.storia.esito), "sconfitta", "e la missione è persa")


## in mezzo quando arrivano di fronte, poi gli Zero in coda portati davanti ai mitraglieri dei Liberator, poi sotto a fermare gli idrovolanti
func prova_il_giorno_di_san_valentino() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-m1")
	verifica(b.storia.scattati.get("entrano", 999.0) < 60.0, "i primi Zero arrivano entro un minuto")
	verifica(b.storia.scattati.has(&"consegna_1") and not b.storia.scattati.has(&"soli"), "chi insegue finisce davanti ai mitraglieri")
	verifica(b.storia.scattati.has(&"liberi_b") and not b.storia.scattati.has(&"presi_b"), "gli idrovolanti non arrivano alla coda")
	uguale(b.vivi(&"liberator") + b.vivi(&"ultimo"), 9, "tornano tutti e nove, e fino in fondo restano in scena")


## chi si porta via gli Zero, lontano dai bombardieri, li lascia soli: ne cadono troppi e la missione è persa
func prova_a_buin_chi_combatte_lontano_perde() -> void:
	var b: Battaglia = Battaglia.new()
	var m: Dictionary = Campagna.missione(&"op6-m1").duplicate(true)
	m["punti"]["via"] = [12000, 1500, 9000]
	b.prepara(m, 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op6-m1", 1) as PilotaMissione
	chi._copione = [{"fai": "vai", "dove": "via", "quota": 1500}]
	while not b.finita and b.secondi() < 400.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(not b.storia.scattati.has(&"consegna_1"), "nessuno porta gli Zero dai mitraglieri")
	uguale(String(b.storia.esito), "sconfitta", "e la missione è persa")


## tre gruppi di picchiatori, uno per portaerei: chi ne ferma uno salva quella nave, e la nave gli rende il favore contro i siluranti
func prova_armistice_day() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-m4", 0.5)
	verifica(b.storia.scattati.get(&"scelta", 999.0) < 45.0, "op6-m4: il primo gruppo si incontra entro tre quarti di minuto (%.0f s)" % b.storia.scattati.get(&"scelta", 999.0))
	verifica(b.storia.scattati.has(&"avviso") and b.storia.scattati.has(&"altro_lato"), "op6-m4: i siluranti arrivano dai due lati")
	var favori: Dictionary[String, StringName] = {"a": &"cannoni", "b": &"decollano", "c": &"avviso_presto"}
	for nave: String in favori:
		var p: Battaglia = _op6_m4_scegliendo(nave, 2)
		nota("op6-m4 scegliendo %s: %s in %.0f s" % [nave, p.esito, p.secondi()])
		verifica(p.storia.scattati.has(StringName("scelta_" + nave)) and p.storia.scattati.has(StringName("salva_%s_si" % nave)), "op6-m4: chi va dietro al gruppo %s sceglie quella nave e la salva" % nave)
		for x: String in favori:
			uguale(p.storia.scattati.has(favori[x]), x == nave, "op6-m4: scelta %s, il favore «%s»" % [nave, favori[x]])
		if p.esito == &"vittoria":
			verifica(p.storia.scattati.has(StringName("invito_" + nave)), "op6-m4: alla fine invita la nave salvata")


## chi se ne va, subito o dopo la prima metà, perde: all'inizio le bombe, poi i siluri dai due lati (il 22/12 una volta su due si vinceva lo stesso)
## 24/12: chi se ne va dopo le bombe vince una partita su otto (il seme 2, con l'aiuto al tiro il 3). Non si scelgono più i semi che
## perdono: si guardano i primi sei e se ne ammette una vinta
func prova_armistice_day_chi_se_ne_va_perde() -> void:
	for seme: int in [1, 3, 5]:
		var via: Battaglia = _op6_m4_scegliendo("", seme)
		uguale(String(via.esito), "sconfitta", "op6-m4: chi non sceglie nessuno perde (seme %d)" % seme)
		verifica(via.storia.scattati.has(&"deciditi"), "op6-m4: e il capo gliel'ha detto")
	var perse: int = 0
	var per_siluri: int = 0
	for seme: int in [1, 2, 3, 4, 5, 6]:
		var meta: Battaglia = _op6_m4_scegliendo("b", seme, &"finiti")
		perse += 1 if meta.esito == &"sconfitta" else 0
		per_siluri += 1 if meta.storia.scattati.has(&"siluro") else 0
	verifica(perse >= 5, "op6-m4: chi lascia le navi dopo le bombe perde (%d partite su 6)" % perse)
	# 23/12: una partita su cinquanta finisce prima, perché i picchiatori degli altri gruppi colpiscono due volte la stessa
	# portaerei. Si perde lo stesso: che a decidere siano i siluri si chiede a quattro partite su sei, non a tutte
	verifica(per_siluri >= 4, "op6-m4: per i siluri (%d partite su 6)" % per_siluri)


## l'Hellcat parte dal ponte mentre le bombe cadono, e abbatte il suo con le ruote ancora fuori
func prova_armistice_day_l_ultimo_hellcat() -> void:
	var b: Battaglia = _op6_m4_scegliendo("", 1)
	verifica(b.storia.scattati.has(&"sul_ponte") and b.storia.scattati.has(&"ruote"), "op6-m4: l'ultimo Hellcat parte e abbatte un picchiatore")


## op6-m4 con la mano di prova: `nave` a, b o c è il gruppo che prende ("" = nessuno, se ne va); da `lascia` in poi non fa più niente
func _op6_m4_scegliendo(nave: String, seme: int, lascia: StringName = &"") -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op6-m4").duplicate(true), seme)
	var chi: PilotaMissione = PilotaMissione.per(&"op6-m4", seme) as PilotaMissione
	chi.bravura = 0.5
	var lontano: Dictionary = {"fai": "vai", "dove": "a_casa", "quota": 1800}
	if nave == "":
		chi._copione = [lontano]
	elif lascia != &"":
		chi._copione = [{"finche": String(lascia), "fai": "caccia", "chi": ["val_" + nave]}, lontano]
	else:
		var passi: Array = chi._copione.duplicate(true)
		passi[0]["chi"] = ["val_" + nave]
		passi[1]["chi"] = ["val_" + nave]
		passi[1]["alt"] = "salva_%s_si" % nave
		chi._copione = passi
	while not b.finita and b.secondi() < 420.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	return b


## le nuvole stanno ferme sulla mappa: chi sposta le navi o l'inizio rischia di mettere un banco fra il giocatore e i picchiatori, o sopra le portaerei
func prova_armistice_day_si_vedono_le_navi() -> void:
	var m: Dictionary = Campagna.missione(&"op6-m4")
	var ambiente: Dictionary = m["ambiente"]
	var vento: Vector3 = Vector3(ambiente["vento"][0], 0.0, ambiente["vento"][2])
	var meteo: Object = (load("res://nuvole/meteo.gd") as GDScript).new()
	meteo.call(&"genera", ambiente["livello"], Vector2(vento.x, vento.z))
	for nave: Dictionary in m["navi"]:
		if nave["classe"] != "portaerei":
			continue
		var va: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(nave["rotta"])) * float(nave["nodi"]) * 0.5144
		for t: float in [40.0, 90.0, 130.0, 180.0, 230.0]:
			var ponte: Vector3 = Vector3(nave["pos"][0], 30.0, nave["pos"][2]) + (va - vento) * t
			for da: Vector3 in [Vector3(-900, 1800, -2400), Vector3(0, 1500, 0), Vector3(-2500, 900, 800), Vector3(2500, 900, -800)]:
				var nuvola: float = 0.0
				for k: int in 40:
					var p: Vector3 = ponte + da * (k / 40.0)
					nuvola = maxf(nuvola, float(meteo.call(&"densita_meteo", p.x, p.y, p.z)))
				verifica(nuvola < 0.3, "op6-m4: a %.0f s niente nuvole fra la %s e chi arriva da %s (%.2f)" % [t, nave["id"], da, nuvola])


## si scende accanto ai Val, il comandante non torna mai, e chi si volta contro gli ultimi tre riporta a casa Sette
func prova_operazione_i() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-g1")
	verifica(b.storia.scattati.has(&"si_tuffano") and b.storia.scattati.has(&"centrata"), "i Val si tuffano e la petroliera viene colpita")
	verifica(b.storia.scattati.has(&"accanto_giu"), "ci si tuffa insieme a loro")
	uguale(b.vivi(&"comandante"), 0, "il comandante non torna mai")
	# 24/12: una partita su otto Sette si perde (prima e dopo l'aiuto al tiro, cambia solo quale): si guarda a due su tre, non alla prima
	var torna: int = 0
	for seme: int in [1, 2, 3]:
		var p: Battaglia = _gioca(&"op6-g1", 0.6, seme)
		torna += 1 if p.storia.scattati.has(&"molla_ultimi") and p.vivi(&"sette") == 1 else 0
	verifica(torna >= 2, "gli ultimi tre mollano Sette, che torna (%d partite su 3)" % torna)
	var tornati: int = 0
	for g: StringName in [&"sette", &"prima", &"seconda", &"terza"]:
		tornati += b.vivi(g)
	verifica(tornati >= 6, "tornano almeno in sei")




## op6-m2 e op6-s1 (e, dagli altri file, op8-s1, op9-g1, op10-m1, op10-s2): il primo nemico entro un minuto e nessun tratto
## di oltre un minuto e mezzo senza niente entro 2500 m. Contano aerei, navi e postazioni a terra. [primo, tratto più lungo]
static func nemici_e_vuoti(id: StringName, fino: float = 500.0) -> Array[float]:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(id).duplicate(true), 1)
	var chi: PilotaFinto = PilotaMissione.per(id, 1)
	chi.bravura = 0.5
	var apertura: float = Campagna.missione(id).get("apertura_s", 0.0)
	var primo: float = INF
	var da: float = apertura
	var lungo: float = 0.0
	while not b.finita and b.secondi() < fino:
		b.eventi.clear()
		var c: ComandiVolo = ComandiVolo.new()
		if b.secondi() < apertura:
			b.tieni_dritto(c)
		else:
			c = chi.decidi(b)
		b.passo(c)
		b.passo_n += 1
		var nemici: Array = (b.aerei as Array) + (b.navi as Array) + (b.altri as Array)
		if nemici.any(func(x: Mezzo) -> bool: return x.vivo and x.squadra != b.giocatore.squadra and x.pos.distance_to(b.giocatore.pos) <= 2500.0):
			primo = minf(primo, b.secondi())
			da = maxf(da, b.secondi())
		elif b.secondi() > apertura:
			lungo = maxf(lungo, b.secondi() - da)
	return [primo, lungo]


func prova_il_primo_nemico_entro_un_minuto() -> void:
	for id: StringName in [&"op6-m2", &"op6-s1"]:
		var t: Array[float] = nemici_e_vuoti(id)
		verifica(t[0] <= 60.0, "%s: il primo nemico entro un minuto (a %.0f s)" % [id, t[0]])
		verifica(t[1] <= 90.0, "%s: mai un minuto e mezzo senza nemici (%.0f s)" % [id, t[1]])
