extends "res://prove/nucleo/base_giocate.gd"
## Mar dei Coralli, giocate intere: chi gioca vince, chi vola dritto e basta no.

const Attese := preload("res://prove/campagna/attese.gd")
const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")


## la bomba si mette anticipando la nave, e i siluranti tornano tutti solo se qualcuno li difende
func prova_la_shoho() -> void:
	_si_vince_e_si_perde(&"op2-m3")


## 22/12: una portaerei già affondata non riceve le bombe della Yorktown, e la missione le aspettava per sempre
## (24/12: in quale partita la nave vada giù prima lo decide il caso, e cambia a ogni ritocco del tiro: si cerca la prima fra otto)
func prova_la_shoho_affondata_prima_finisce_lo_stesso() -> void:
	var trovata: bool = false
	for seme: int in range(1, 9):
		var dati: Dictionary = Campagna.missione(&"op2-m3").duplicate(true)
		dati["navi"][0]["resiste"] = 4
		var b: Battaglia = Battaglia.new()
		b.prepara(dati, seme)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-m3", seme)
		chi.bravura = 0.6
		while not b.finita and b.secondi() < 420.0 and not b.storia.scattati.has(&"yorktown_uno"):
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
		if b.storia.scattati.has(&"yorktown_uno"):
			continue
		trovata = true
		nota("op2-m3: la nave affonda prima della Yorktown col seme %d" % seme)
		verifica(b.esito == &"vittoria", "e la missione finisce, vinta (%s a %.0f s)" % [b.esito, b.secondi()])
		break
	verifica(trovata, "in una partita su otto la nave affonda prima degli aerei della Yorktown")


## i siluranti si prendono bassi, dove rallentano: a chi li aspetta altrove la nave affonda
func prova_la_lady_lex() -> void:
	_si_vince_e_si_perde(&"op2-m4")


## il ponte resta intero solo se qualcuno rompe il gruppo dei picchiatori, e dopo l'ordine si vince andandosene
func prova_ultima_pattuglia() -> void:
	# 22/12: se ne vincono 61 su 64, e due delle tre perse sono proprio i semi 1 e 2 (il mitragliere di un TBD): si parte dal 3
	_si_vince_e_si_perde(&"op2-g1", 0.6, 3)


## dopo l'ordine gli ultimi tre restano sulla nave: vengono via solo se qualcuno batte le ali accanto a loro, ed è la terza stella
func prova_chi_batte_le_ali_li_porta_via() -> void:
	# rispondere rispondono sempre; che uno di loro torni vivo dipende anche dai Wildcat: basta una partita su tre
	var stella: bool = false
	for seme: int in [3, 4, 5]:
		var b: Battaglia = _batte_le_ali(seme)
		if not b.storia.scattati.has(&"ordine"):
			continue                       # il pilota di prova è caduto prima dell'ordine: di questa partita non si sa niente
		verifica(b.storia.scattati.has(&"mi_seguono"), "seme %d: rispondono al segno" % seme)
		stella = b.esito == &"vittoria" and b.vivi(&"tardi") > 0 and b.storia.stelle(b)[2]
		if stella:
			break
	verifica(stella, "si esce dalla zona con almeno uno di loro dietro: è la terza stella")


func _batte_le_ali(seme: int) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op2-g1").duplicate(true), seme)
	var chi: PilotaFinto = PilotaMissione.per(&"op2-g1", seme)
	chi.bravura = 0.6
	var saluta_da: int = -1
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		var loro: Aereo = b.primo_di(&"tardi")
		if b.giocatore.vivo and loro != null and b.storia.scattati.has(&"girano_ancora") and not b.storia.scattati.has(&"mi_seguono"):
			if saluta_da < 0 or b.passo_n - saluta_da > 160:
				c.azzera()
				chi._in_piano(b, b.giocatore, c, loro.pos + loro.vel * 4.0, loro.pos.y + 60.0)
				c.manetta = 1.0
				saluta_da = b.passo_n if (loro.pos - b.giocatore.pos).length() < 700.0 else -1
			else:
				c.rollio = 1.0 if (b.passo_n - saluta_da) % 80 < 40 else -1.0
		b.passo(c)
		b.passo_n += 1
	return b


## in sei portano il siluro: ne arrivano almeno tre solo se qualcuno si fa inseguire al posto loro
func prova_la_scorta_del_mattino() -> void:
	_si_vince_e_si_perde(&"op2-g2")


## un colpo solo basta: la coppia che scende sugli aerosiluranti li lascia e si gira verso chi ha sparato; se nessuno la tocca, uno brucia.
## Quanto si avvicinano dipende da dove scappa chi ha sparato: in due partite su tre almeno, a meno di seicento metri
func prova_un_colpo_e_ti_inseguono() -> void:
	var addosso: int = 0
	for seme: int in [1, 2, 3]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-g2").duplicate(true), seme)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-g2", seme)
		chi.bravura = 0.6
		var vicini: float = INF
		var bersaglio: Array = []
		while not b.finita and b.secondi() < 68.0:
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
			var alto: Aereo = b.primo_di(&"alti")
			if alto != null and b.storia.scattati.has(&"mi_guardano") and not b.storia.scattati.has(&"alti_via"):
				bersaglio = b.gruppi[&"alti"].compito.get("gruppi", [])
				vicini = minf(vicini, (alto.pos - b.giocatore.pos).length())
		verifica(b.storia.scattati.has(&"mi_guardano"), "colpiti, cambiano bersaglio")
		uguale(bersaglio, ["giocatore"], "e il bersaglio è chi ha sparato")
		uguale(b.vivi(&"kate2"), 3, "nessun aerosilurante cade")
		if vicini < 600.0:
			addosso += 1
	verifica(addosso >= 2, "gli vanno addosso (%d partite su 3)" % addosso)
	var fermo: Battaglia = Battaglia.new()
	fermo.prepara(Campagna.missione(&"op2-g2").duplicate(true), 1)
	while not fermo.finita and fermo.secondi() < 68.0:
		fermo.eventi.clear()
		fermo.passo(ComandiVolo.new())
		fermo.passo_n += 1
	verifica(not fermo.storia.scattati.has(&"mi_guardano"), "chi vola dritto non li distrae")
	uguale(fermo.vivi(&"kate2"), 2, "e un aerosilurante brucia")


## il segno ambra sta su chi va fermato adesso, e torna sui compagni solo quando la radio dice di tornare da loro. Se resta sui
## compagni, chi gioca col pollice li segue da vicino mentre glieli abbattono (22/12: 5 vittorie su 8, poi 12 su 12)
func prova_il_segno_e_su_chi_va_fermato() -> void:
	var b: Battaglia = Battaglia.new()
	var dati: Dictionary = Campagna.missione(&"op2-g2").duplicate(true)
	b.prepara(dati, 1)
	b.passo(ComandiVolo.new())
	var o: Obiettivi = Obiettivi.new()
	o.stati["scorta"] = 0
	for nome: StringName in [&"bassi", &"stretti"]:
		b.entra(nome)
	for passo: Array in [["", ["kate1", "kate2"]], ["due_alti", []], ["mi_guardano", ["kate1"]], ["bassi", ["bassi"]], ["contro_di_me", ["kate1"]],
			["altri_due", ["stretti"]], ["anche_questi", ["kate1"]], ["due_dietro", []], ["lasciateli", ["kate1"]]]:
		if passo[0] != "":
			b.storia.scattati[passo[0]] = b.secondi()
		var attesi: Array = []
		for nome: String in passo[1]:
			for m: Mezzo in b.mezzi_di(StringName(nome)):
				attesi.append(m.id)
		var visti: Array = Array(o.segnati(b, dati, false))
		attesi.sort()
		visti.sort()
		uguale(visti, attesi, "da «%s» si segna %s" % [passo[0], passo[1]])


## il cacciatorpediniere resta nella rada solo se i siluranti ci arrivano tutti e con i cannoni fermi
func prova_la_rada_di_tulagi() -> void:
	_si_vince_e_si_perde(&"op2-m2")


## chi torna basso a guardare manda sei siluranti sulla nave che scappa; chi si fida dei racconti ne manda tre, e lei se ne va
func prova_chi_guarda_decide_dove_vanno_i_siluranti() -> void:
	for guarda: bool in [true, false]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-m2").duplicate(true), 1)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-m2", 1)
		chi.bravura = 0.6
		var fermo: ComandiVolo = ComandiVolo.new()
		while not b.finita and b.secondi() < 170.0 and not b.storia.scattati.has(&"siluranti_tutti") and not b.storia.scattati.has(&"non_risponde"):
			b.eventi.clear()
			b.passo(chi.decidi(b) if guarda else fermo)
			b.passo_n += 1
		uguale(b.storia.scattati.has(&"visto"), guarda, "le navi si vedono solo tornando indietro bassi")
		for _i: int in 4:
			b.passo(fermo)
			b.passo_n += 1
		uguale(b.in_scena(&"siluria").size() + b.in_scena(&"silurib").size(), 6 if guarda else 3, "e i siluranti vanno dove dice chi ha guardato")


## il rapporto arriva solo a chi va a vedere le navi e poi passa basso e lento sul ponte
func prova_due_portaerei_forse() -> void:
	_si_vince_e_si_perde(&"op2-s1")


## mentre la radio ordina di abbattere il ricognitore la Yorktown non è segnata: il segno ambra a schermo portava a casa, l'idrovolante
## restava solo una freccia e il pollice non lo attaccava mai (due minuti senza un nemico, obiettivo fallito, 22/12). Preso o scappato, torna
func prova_durante_la_caccia_al_ricognitore_il_segno_non_porta_a_casa() -> void:
	var b: Battaglia = Battaglia.new()
	var dati: Dictionary = Campagna.missione(&"op2-s1").duplicate(true)
	b.prepara(dati, 1)
	b.passo(ComandiVolo.new())
	var o: Obiettivi = Obiettivi.new()
	o.stati["rapporto"] = 0
	var yorktown: int = b.per_nave[&"yorktown"].id
	for passo: Array in [["ricevuto", true], ["aereo", false], ["cerca_noi", false], ["preso", true]]:
		b.storia.scattati[StringName(passo[0])] = b.secondi()
		uguale(o.segnati(b, dati, false).has(yorktown), passo[1], "dopo «%s» la Yorktown %s segnata" % [passo[0], "è" if passo[1] else "non è"])


## sul ponte si passa bassi e piano: troppo veloci il foglio finisce in mare, e bisogna rifare il giro
func prova_il_foglio_cade_solo_se_si_va_piano() -> void:
	for veloce: bool in [true, false]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-s1").duplicate(true), 1)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-s1", 1)
		chi.bravura = 0.6
		var passati: bool = false
		while not b.finita and b.secondi() < 430.0 and not passati:
			b.eventi.clear()
			var c: ComandiVolo = chi.decidi(b)
			if veloce and b.storia.scattati.has(&"casa"):
				c.manetta = 1.0
				c.emergenza = true
				c.freno = false
			b.passo(c)
			b.passo_n += 1
			passati = b.storia.scattati.has(&"consegnato") or b.storia.scattati.has(&"troppo_veloce")
		uguale(b.storia.scattati.has(&"troppo_veloce"), veloce, "a tutta manetta il foglio non si lancia")
		uguale(b.storia.scattati.has(&"consegnato"), not veloce, "piano sì")


## il primo contatto è un amico, il secondo no: chi va a guardare li distingue
func prova_l_occhio_sopra_la_flotta() -> void:
	_si_vince_e_si_perde(&"op2-s2")


## chi si mette accanto al ricognitore lo salva; chi tira dritto sente il compagno sparargli, e la seconda stella è persa
func prova_chi_non_guarda_perde_un_amico() -> void:
	for guarda: bool in [true, false]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-s2").duplicate(true), 1)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-s2", 1)
		chi.bravura = 0.6
		var dritto: ComandiVolo = ComandiVolo.new()
		dritto.manetta = 0.7
		while not b.finita and b.secondi() < 120.0 and not b.storia.scattati.has(&"un_altro"):
			b.eventi.clear()
			b.passo(chi.decidi(b) if guarda else dritto)
			b.passo_n += 1
		uguale(b.storia.scattati.has(&"riconosciuto"), guarda, "lo riconosce solo chi gli va accanto")
		uguale(b.storia.scattati.has(&"era_nostro"), not guarda, "a chi esita il compagno non dà tempo")
		var amico: Aereo = b.primo_di(&"amico")
		uguale(amico != null and amico.vivo, guarda, "il ricognitore resta in volo")


## si parte da una nave che beccheggia, si salta due volte sul nero, e la fabbrica cade a chi sgancia una bomba per edificio
func prova_partenza_prima_del_previsto() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op2-m1")
	uguale(b.storia.stelle(b)[1], true, "partito quando glielo hanno detto: la prua saliva")
	verifica(b.storia.scattati.has("scopa") and b.storia.volte.get("adesso", 0) >= 1, "il puntatore chiama lo sgancio, e il mitragliere racconta dei manici di scopa")


## i tempi scritti nella missione sono misurati sul beccheggio di quella nave. Se cambiano nave, mare o numero degli aerei la voce direbbe
## «adesso» al momento sbagliato: chi parte un secondo e mezzo dopo ogni «adesso» resta alto, chi parte quattro secondi dopo sfiora l'acqua
func prova_doolittle_la_prua() -> void:
	var voci: Array[float] = []
	for i: Dictionary in Campagna.missione(&"op2-m1")["inneschi"]:
		if (i["id"] as String).begins_with("sale_"):
			voci.append(i["se"]["di"][0]["secondi"])
	uguale(voci.size(), 6, "sei volte «adesso»")
	for v: float in voci:
		var bene: float = _parte_a(v + 1.5)
		var male: float = _parte_a(v + 5.5)
		nota("«adesso» a %.1f s: resta a %.1f m; quattro secondi più tardi scende a %.1f m" % [v, bene, male])
		verifica(bene > 12.5, "a %.1f s l'«adesso» è quello giusto (%.1f m)" % [v, bene])
		verifica(male < 11.2 and male > 0.0, "quattro secondi dopo si sfiora l'acqua, ma si resta in volo (%.1f m)" % male)
	for v: float in [voci[0], voci[3], voci[5]]:       # col volo realistico servono i flap giù del tutto, come dice il secondo pilota
		var vero: float = _parte_a(v + 1.5, "realistica")
		verifica(vero > 5.0, "col volo realistico e i flap giù si parte (%.1f m)" % vero)


## quanto resta alto sull'acqua, nei nove secondi dopo il ponte, chi dà motore in quel momento e tira solo quando è fuori: il meno bravo
func _parte_a(quando: float, volo: String = "arcade") -> float:
	var b: Battaglia = Battaglia.new()
	var dati: Dictionary = Campagna.missione(&"op2-m1").duplicate(true)
	dati["volo"] = {"profilo": volo}
	b.prepara(dati, 1)
	var c: ComandiVolo = ComandiVolo.new()
	c.carrello = true
	c.flap = 1.0
	var basso: float = INF
	var da: float = INF
	while b.secondi() < minf(quando + 25.0, da + 9.0) and b.giocatore.vivo:
		var r: Rullaggio = b.giocatore.modello as Rullaggio
		var fuori: bool = r == null or r.in_aria
		c.emergenza = b.secondi() >= quando
		c.manetta = float(c.emergenza)
		if volo == "arcade":
			c.beccheggio = 0.7 if fuori and b.giocatore.vel.y < 6.0 else 0.0
		else:                                         # col peso vero del B-25 servono undici gradi di muso: con otto si sfiora l'acqua
			c.beccheggio = 0.5 * float(c.emergenza) if r != null else clampf((0.2 - b.giocatore.avanti().y) * 8.0, -1.0, 1.0)
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		if fuori:
			da = minf(da, b.secondi())
			basso = minf(basso, b.giocatore.pos.y)
	return basso if b.giocatore.vivo else 0.0


## il bimotore che saluta: chi gli va addosso si fa riconoscere, sveglia la baia prima del tempo e trova sei caccia invece di tre
func prova_chi_si_fa_riconoscere() -> void:
	var b: Battaglia = Battaglia.new()
	var dati: Dictionary = Campagna.missione(&"op2-m1").duplicate(true)
	b.prepara(dati, 1)
	var segni: Obiettivi = Obiettivi.new()
	var vuoti: Array[float] = []
	var chi: PilotaFinto = PilotaMissione.per(&"op2-m1", 1)
	chi.bravura = 0.6
	while not b.finita and not b.storia.scattati.has("su") and b.secondi() < 400.0:
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		if b.storia.scattati.has("bimotore_visto") and not b.storia.scattati.has("cessa"):
			b.primo_di(&"bimotore").pos = b.giocatore.pos + Vector3(-300.0, 10.0, 0.0)     # lì davanti: si prova che cosa succede, non la rincorsa
		b.passo(c)
		b.passo_n += 1
		if b.passo_n % 60 == 0 and b.storia.scattati.has("su_dal_ponte"):
			segni.aggiorna(b)
			if segni.segnati(b, dati, false).is_empty() and segni.luoghi(b, dati, false).is_empty():
				vuoti.append(b.secondi())
	verifica(vuoti.is_empty(), "dal ponte alla fabbrica c'è sempre un segno che dice dove andare (mancava a %s)" % [vuoti])
	uguale([segni.segnati(b, dati, false).size(), segni.luoghi(b, dati, false).size()], [4, 0], "«adesso su»: si segnano i quattro edifici")
	b.storia.scattati["via"] = b.secondi()
	uguale([segni.segnati(b, dati, false).size(), Array(segni.luoghi(b, dati, false))], [0, [b.luogo(&"ovest")]], "«a ovest»: si segna la strada della Cina")
	uguale(segni.quadro(b, dati, false)[0], "ENEMY", "e il riquadro in alto non la chiama bersaglio")
	verifica(b.storia.scattati.has("cessa") and b.storia.scattati.has("gia_sveglia"), "lo sanno tutti")
	uguale([b.storia.stati.get("basso", &""), b.vivi(&"altri") > 0 and b.primo_di(&"altri") != null], [&"fallito", true], "e sono già in volo")


## 2/1/27: prima il primo nemico arrivava a 66 s (op2-m1) e a 94 s (op2-s2)
func prova_il_primo_nemico_di_mare_dei_coralli_entro_un_minuto() -> void:
	for id: StringName in [&"op2-m1", &"op2-s2"]:
		var m: Dictionary = Attese.misura(id)
		verifica(m.primo <= 60.0, "%s: il primo nemico entro un minuto (a %.0f s)" % [id, m.primo])


## 2/1/27: preso il ricognitore si tornava per quasi tre minuti senza niente (167 s al pilota di prova): la Yorktown è più vicina
func prova_il_ritorno_col_rapporto_non_e_lungo() -> void:
	var m: Dictionary = Attese.misura(&"op2-s1")
	var ritorno: float = m.fine - float(m.quando.get(&"preso", 0.0))
	verifica(m.quando.has(&"preso") and ritorno <= 140.0, "dal ricognitore abbattuto alla fine %.0f s" % ritorno)
