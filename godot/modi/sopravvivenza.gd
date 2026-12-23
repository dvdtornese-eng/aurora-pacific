class_name ModoSopravvivenza
extends RefCounted
## Ondate una dopo l'altra sopra la nostra portaerei, sempre più grosse e di tipo diverso; ogni quinta è un capo. Fra un'ondata e
## l'altra l'aereo torna nuovo, dopo il capo anche la nave. Finisce quando si cade o la portaerei affonda; chi arriva in fondo ha vinto.

const ONDATE: int = 20
const NAVE: String = "portaerei"
const CICLO: Array[String] = ["caccia", "siluranti", "bombardieri", "assi"]
const OGNI_CAPO: int = 5
const RESPIRO: float = 7.0           ## s fra un'ondata e la prossima
const TROPPO: float = 85.0           ## s: chi non ha finito si trova addosso anche la prossima
const SCHIVA: float = 2500.0         ## m: chi porta siluri o bombe sotto questa distanza la fa virare
const REGGE: int = 9                 ## bombe che affondano la portaerei; un siluro vale tre
## di quanto cresce ogni ondata: [base, a ondata, massimo]
const QUANTI: Dictionary[String, Array] = {"caccia": [2, 0.6, 7], "siluranti": [2, 0.5, 7], "bombardieri": [3, 0.45, 8], "assi": [1, 0.3, 4], "scorta": [1, 0.4, 4]}
const STELLE: Array[int] = [5, 10, ONDATE]     ## quante ondate per ogni stella
## da che ondata i nemici sono più esperti
const ESPERTI: Dictionary[int, String] = {1: "novellino", 3: "normale", 6: "veterano", 11: "asso"}
## la sfida del giorno: la stessa battaglia per tutti, scritta dalla data (UTC), con una difficoltà in più che moltiplica i punti
const SFIDE: Dictionary[String, float] = {"notte": 1.25, "tempesta": 1.25, "assi": 1.5}
const CIELI: Dictionary[String, Dictionary] = {"notte": {"ora": 22.5, "livello": 0.2, "foschia": 0.1}, "tempesta": {"livello": 0.85, "foschia": 0.6, "rovesci": 4}}
const PIU_ESPERTI: int = 5           ## con «assi» ogni ondata ha i piloti di quella che verrebbe tante ondate dopo
## aerei di chi attacca, per parte: caccia, silurante, bombardiere e il suo carico
const AEREI: Dictionary[String, Dictionary] = {
	"giappone": {"caccia": "a6m", "siluranti": "b5n", "bombardieri": "g4m", "siluro": "siluro_91", "bombe": "bombe_250_250"},
	"usa": {"caccia": "f6f", "siluranti": "tbf", "bombardieri": "b25", "siluro": "siluro_mk13", "bombe": "bombe_500_x4"},
}
## la nostra flotta: portaerei, scorta, cannoni
const FLOTTA: Dictionary[String, Array] = {"usa": ["yorktown", "fletcher"], "giappone": ["hiryu", "fubuki"]}


static func tema(n: int) -> String:
	return "capo" if n % OGNI_CAPO == 0 else CICLO[(n - n / OGNI_CAPO - 1) % CICLO.size()]


static func quanti(cosa: String, n: int, difficolta: String) -> int:
	var q: Array = QUANTI[cosa]
	var piu: int = {"facile": -1, "difficile": 1}.get(difficolta, 0)
	return clampi(int(float(q[0]) + float(q[1]) * n) + piu, 1, int(q[2]))


static func esperienza(n: int, sfida: String = "") -> String:
	var conta: int = n + (PIU_ESPERTI if sfida == "assi" else 0)
	var e: String = "novellino"
	for da: int in ESPERTI:
		if conta >= da:
			e = ESPERTI[da]
	return e


static func oggi() -> String:
	return Time.get_date_string_from_system(true)


## un numero da 1 a `quanti`, sempre lo stesso per la stessa data (lo stesso conto del gioco di prima)
static func dal_giorno(data: String, quanti_sono: int) -> int:
	var h: int = 2166136261
	for i: int in data.length():
		h = ((h ^ data.unicode_at(i)) * 16777619) & 0xffffffff
	return h % quanti_sono + 1


static func sfida_di(data: String) -> String:
	return SFIDE.keys()[dal_giorno(data, SFIDE.size()) - 1]


## le scelte di chi vola la sfida del giorno: l'aereo è il suo, il resto è uguale per tutti
static func scelte_del_giorno(s: Dictionary) -> void:
	s["seme"] = dal_giorno(s["giorno"], 0x7fffffff)
	s["sfida"] = sfida_di(s["giorno"])
	s["difficolta"] = "medio"


static func scrivi(s: Dictionary, caso: Caso) -> Dictionary:
	var parte: String = ScritturaModi.parte_di(s["aereo"])
	var loro: String = ScritturaModi.contro(parte)
	var a: Dictionary = AEREI[loro]
	var liv: String = s.get("difficolta", "medio")
	var sfida: String = s.get("sfida", "")
	var rotta: float = 100.0
	var gruppi: Array = [ScritturaModi.compagno(s, parte)]
	var inneschi: Array = [ScritturaModi.innesco("via", {"tipo": "tempo", "secondi": 1.0}, [ScritturaModi.radio("sopravvivenza", "via", "gregario")])]
	var tutti: Array = []
	var prima: String = "via"
	for n: int in range(1, ONDATE + 1):
		var miei: Array = _ondata(n, a, loro, liv, caso, gruppi, sfida)
		var id: String = "onda%d" % n
		var arrivano: Array = [ScritturaModi.radio("sopravvivenza", tema(n), "gregario", true)]
		for x: Array in miei:
			arrivano.append(x[1])
		inneschi.append(ScritturaModi.innesco(id, ScritturaModi.passati(prima, RESPIRO if n > 1 else 3.0), arrivano))
		var nomi: Array = miei.map(func(x: Array) -> String: return x[0])
		tutti.append_array(nomi)
		arrivano.append(ScritturaModi.addosso(nomi))
		for x: String in nomi:
			if not (x.begins_with("b") or x.begins_with("s")):
				inneschi.append(ScritturaModi.fuga(x, id, "fuori_n"))
		prima = "fine%d" % n
		var dopo: Array = [{"tipo": "ripara", "chi": "giocatore"}, ScritturaModi.in_ala()]
		if n % OGNI_CAPO == 0:
			dopo.append({"tipo": "ripara", "chi": NAVE})
			dopo.append(ScritturaModi.radio("sopravvivenza", "riparata", "gregario"))
		else:
			dopo.append(ScritturaModi.radio("sopravvivenza", "respiro_%d" % (n % 3 + 1), "gregario"))
		inneschi.append(ScritturaModi.innesco(prima, ScritturaModi.una([ScritturaModi.tutte([ScritturaModi.passati(id, 1.0), ScritturaModi.finiti(nomi),
			{"tipo": "ordigni", "gruppo": nomi, "al_massimo": 0}]), ScritturaModi.passati(id, TROPPO)]), dopo))
	inneschi.append(ScritturaModi.innesco("nave_presa", {"tipo": "evento", "evento": "NAVE_COLPITA", "chi": NAVE, "almeno": 1}, [ScritturaModi.radio("sopravvivenza", "nave_presa", "gregario", true)]))
	inneschi.append(ScritturaModi.innesco("nave_male", {"tipo": "salute", "chi": NAVE, "al_massimo": 0.4}, [ScritturaModi.radio("sopravvivenza", "nave_male", "gregario", true)]))
	var perso: Dictionary = ScritturaModi.una([ScritturaModi.caduto("giocatore"), ScritturaModi.caduto(NAVE)])
	var amb: Dictionary = ScritturaModi.ambiente(ScritturaModi.uno([&"op3-m4", &"op2-m4", &"op1-m4", &"op4-m1"], caso))
	if sfida in ["notte", "tempesta"]:
		amb.merge(CIELI[sfida], true)
	return {
		"teatro": "mare", "ambiente": amb, "durata_prevista_s": [120, 1500],
		"area": {"centro": [0, 0], "raggio_m": 16000, "tetto_m": 5000, "richiamo": "sopravvivenza.radio.torna"},
		"regole": {"attaccanti_sul_giocatore_max": 2},
		"punti": {"fuori_n": [0, 1500, -19000], "fuori_s": [0, 1500, 19000]},
		"giocatore": ScritturaModi.giocatore(s, ScritturaModi.in_chiaro(amb, [-900, 1500, 1200], rotta, Vector3.ZERO), rotta),
		"gruppi": gruppi,
		"navi": [
			{"id": NAVE, "tipo": FLOTTA[parte][0], "classe": "portaerei", "parte": parte, "pos": [0, 0, 0], "rotta": rotta, "nodi": 16, "resiste": REGGE, "compito": {"tipo": "naviga", "schiva_m": SCHIVA}},
			{"id": "scorta_a", "tipo": FLOTTA[parte][1], "classe": "cacciatorpediniere", "parte": parte, "pos": [500, 0, -900], "rotta": rotta, "nodi": 16, "compito": {"tipo": "naviga", "schiva_m": 0}},
			{"id": "scorta_b", "tipo": FLOTTA[parte][1], "classe": "cacciatorpediniere", "parte": parte, "pos": [300, 0, 1000], "rotta": rotta, "nodi": 16, "compito": {"tipo": "naviga", "schiva_m": 0}}],
		"bersagli": [],
		"contraerea": [
			{"id": "fuoco_nave", "parte": parte, "nave": NAVE, "arma": "cannone_navale_127", "portata_m": 4500, "efficacia": 0.05},
			{"id": "fuoco_a", "parte": parte, "nave": "scorta_a", "arma": "cannone_navale_127", "portata_m": 4000, "efficacia": 0.03}],
		"obiettivi": [{"id": "resisti", "genere": "principale", "testo": "sopravvivenza.obiettivo.resisti", "segna": tutti,
			"riesce": ScritturaModi.passati(prima, 0.0), "fallisce": perso}],
		"esito": {"vittoria": {"se": {"tipo": "obiettivo", "id": "resisti", "stato": "riuscito"}, "attesa_s": 7}, "sconfitta": {"se": perso, "attesa_s": 7}},
		"stelle": [
			{"testo": "sopravvivenza.stella.1", "se": ScritturaModi.passati("fine%d" % STELLE[0], 0.0)},
			{"testo": "sopravvivenza.stella.2", "se": ScritturaModi.passati("fine%d" % STELLE[1], 0.0)},
			{"testo": "sopravvivenza.stella.3", "se": {"tipo": "obiettivo", "id": "resisti", "stato": "riuscito"}}],
		"inneschi": inneschi,
	}


## chi arriva nell'ondata n: aggiunge i gruppi e restituisce [nome, azione che lo fa entrare] per ognuno
static func _ondata(n: int, a: Dictionary, loro: String, liv: String, caso: Caso, gruppi: Array, sfida: String) -> Array:
	var r: Array = []
	var da: float = roundf(caso.tra(-180.0, 180.0))
	var t: String = tema(n)
	var esperti: String = esperienza(n, sfida)
	if t == "siluranti" or (t == "capo" and n % (OGNI_CAPO * 2) == 0):
		_attacco(r, gruppi, "s%d" % n, "siluranti", a, loro, n, liv, esperti, da)
	elif t == "bombardieri" or t == "capo":
		_attacco(r, gruppi, "b%d" % n, "bombardieri", a, loro, n, liv, esperti, da)
	if t == "caccia":
		_caccia(r, gruppi, "c%d" % n, quanti("caccia", n, liv), a, loro, esperti, caso.tra(-60.0, 60.0), caso.tra(0.0, 500.0))
	if t in ["assi", "capo"]:
		_caccia(r, gruppi, "a%d" % n, quanti("assi", n, liv), a, loro, "asso", caso.tra(-50.0, 50.0), 600.0)
	return r


## caccia: arrivano addosso a chi gioca
static func _caccia(r: Array, gruppi: Array, id: String, quanti_sono: int, a: Dictionary, loro: String, esperti: String, gradi: float, su: float) -> void:
	gruppi.append(ScritturaModi.gruppo(id, a["caccia"], loro, quanti_sono, {"tipo": "attacca", "gruppi": ["giocatore", "gregario"], "stile": "duello"},
		ScritturaModi.dopo({"esperienza": esperti}, [0, 0], 98)))
	r.append([id, ScritturaModi.entra(id, "giocatore", 3400.0, gradi, su)])


## chi porta bombe o siluri punta la portaerei, con la scorta sopra
static func _attacco(r: Array, gruppi: Array, id: String, cosa: String, a: Dictionary, loro: String, n: int, liv: String, esperti: String, da: float) -> void:
	var siluri: bool = cosa == "siluranti"
	var q: int = quanti(cosa, n, liv)
	var compito: Dictionary = {"tipo": "silura" if siluri else "bombarda", "bersagli": [NAVE], "aerei_per_bersaglio": q, "separa_a_m": 3200 if siluri else 0, "uscita": "fuori_n" if absf(da) > 90.0 else "fuori_s"}
	if not siluri:
		compito["errore_m"] = maxi(60, 190 - 8 * n)
	gruppi.append(ScritturaModi.gruppo(id, a[cosa], loro, q, compito, ScritturaModi.dopo({"ruolo": "silurante" if siluri else "bombardiere",
		"formazione": "siluranti_linea" if siluri else "chutai", "esperienza": esperti, "carico": a["siluro"] if siluri else a["bombe"]}, [0, 0], 82 if siluri else 88)))
	r.append([id, ScritturaModi.entra(id, NAVE, 6200.0 if siluri else 6800.0, da, 500.0 if siluri else 1900.0)])
	if n < 3:
		return
	var scorta: String = "z%d" % n
	gruppi.append(ScritturaModi.gruppo(scorta, a["caccia"], loro, quanti("scorta", n, liv), {"tipo": "scorta", "gruppo": id, "scarto": [-200, 90, 220], "ingaggia_m": 2400},
		ScritturaModi.dopo({"esperienza": esperti}, [0, 0], 95)))
	r.append([scorta, ScritturaModi.entra(scorta, NAVE, 6500.0 if siluri else 7100.0, da + 2.0, 800.0 if siluri else 2200.0)])


## quante ondate ha vinto chi gioca, dagli inneschi scattati
static func vinte(scattati: Dictionary) -> int:
	var n: int = 0
	while scattati.has("fine%d" % (n + 1)):
		n += 1
	return n


static func stelle(ondate: int) -> Array:
	return STELLE.map(func(n: int) -> bool: return ondate >= n)


## i punti della sopravvivenza: gli stessi numeri del gioco di prima; la sfida del giorno li moltiplica
static func punti(resoconto: Dictionary, ondate: int, sfida: String = "") -> int:
	var capi: int = ondate / OGNI_CAPO
	var somma: int = int(resoconto.get("abbattuti", 0)) * 100 + int(resoconto.get("bombardieri", 0)) * 20 + ondate * 300 + capi * 1000
	return roundi(somma * SFIDE.get(sfida, 1.0))
