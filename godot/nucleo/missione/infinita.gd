class_name Infinita
extends RefCounted
## La regia di una battaglia che non finisce (chiave `infinita` della missione, docs/godot/g1/modi/BATTAGLIA-INFINITA.md). Non comanda chi
## combatte: gli aerei, le navi e i cannoni decidono da soli. Qui si decide chi arriva, da dove e quando, che cosa chiedere a chi gioca, e chi torna.
##  - strati: gruppi che ci sono sempre; caduti, dopo una pausa tornano con aerei nuovi;
##  - navi e bersagli a terra: girano sulla loro rotta; affondate o distrutti, tornano dove nessuno guarda;
##  - episodi: ogni pista (difesa, attacco) ne tiene aperto uno per volta, pescato da un mazzo che non ripete gli ultimi; il suo obiettivo si
##    apre con lo stesso nome fra gli obiettivi della missione, e così segni, radio e guida lo mostrano come in ogni altro volo;
##  - nessun momento vuoto: se attorno a chi gioca non c'è un nemico per qualche secondo, qualcuno viene a cercarlo;
##  - equilibrio: chi sta perdendo riceve di più. I punti si contano qui.
## Lo stato sta tutto nei campi con un tipo: un ritratto della partita (Copia) riparte identico. `dati` viene dalla missione e non si tocca.

const OGNI: int = 6                    ## passi fra uno sguardo e l'altro
const NAVI_OGNI: int = 30
const ARIA_MAX: int = 17               ## aerei in volo tutti insieme, chi gioca compreso: oltre, l'iPhone rallenta
const VUOTO_ENTRO: float = 2400.0      ## m: più lontano un nemico è un puntino
const VUOTO_S: float = 0.5             ## s senza nessuno prima che qualcuno venga a cercare chi gioca
const RINCALZO_S: float = 3.0          ## s con un nemico solo: i prossimi partono già, così arrivano prima che finisca
const POSTI_CACCIA: int = 3            ## aerei tenuti da parte per chi viene a cercare chi gioca
const FRA_RADIO: float = 5.0           ## s
const RESPIRO: Vector2 = Vector2(4.0, 8.0)      ## s fra un episodio e il prossimo della stessa pista
const EPISODI_A_GRADO: int = 3         ## quanti episodi finiti per salire di un grado
const GRADO_MAX: int = 8
const MOLT_S: float = 22.0             ## s senza un colpo riuscito prima che il moltiplicatore scenda
const MOLT_MAX: int = 5
const PUNTI: Dictionary[String, int] = {"caccia": 100, "altri": 150, "nave": 800, "portaerei": 2500, "terra": 250, "mezzo": 120, "perso": -300}
const ESPERTI: Array[String] = ["novellino", "novellino", "normale", "normale", "veterano", "veterano", "asso", "asso", "asso"]
const TAPPA: float = 450.0             ## m: la nave è arrivata al punto della sua rotta e passa al prossimo
const PORTATA_NAVI: float = 13000.0    ## m: fin qui le navi si cannoneggiano
const ULTIMI: int = 2                  ## episodi che non si ripescano subito
const FINE_MAX: int = 6

var dati: Dictionary = {}
var caso: Caso = Caso.new(1)
var punti: int = 0
var molt: int = 1
var grado: int = 1
var fatti: int = 0                              ## episodi vinti
var persi: int = 0
var vantaggio: int = 0                          ## + = chi gioca sta vincendo: decide chi riceve di più
var aperti: Dictionary[String, String] = {}     ## pista → episodio in corso
var prossimo: Dictionary[String, float] = {}    ## pista → quando si pesca
var libero_da: Dictionary[String, float] = {}   ## gruppo, nave o bersaglio → da quando non c'è più
var tappa: Dictionary[String, int] = {}         ## nave → punto della sua rotta
var giro: Dictionary[String, int] = {}          ## episodio → quante volte è già uscito
var ultimi: Array[String] = []
var fine: Array[String] = []                    ## le ultime cose riuscite, per lo schermo: «chiave|punti|secondi»

var _colpo: float = -INF                        ## s: l'ultimo punto fatto
var _visto: float = -VUOTO_S                    ## s: l'ultima volta che c'era un nemico vicino. Appena aperti gli occhi ce n'è già
var _in_tanti: float = 0.0                      ## s: l'ultima volta che ce n'erano almeno due
var _vuoto_da: float = 0.0                      ## s: da quando non ha più niente da sganciare
var _radio_al: float = -INF
var _frasi: Dictionary[String, int] = {}


func prepara(d: Dictionary, seme: int) -> void:
	dati = d
	caso = Caso.new((seme * 7919 + 101) & Numeri.M32)
	for p: String in dati["piste"]:
		prossimo[p] = float((dati["piste"] as Dictionary)[p])


func passo(b: Battaglia) -> void:
	for e: Evento in b.eventi:
		_conta(e, b)
	if b.passo_n % OGNI != 0 or not b.giocatore.vivo or b.storia.esito != &"":
		return
	var t: float = b.secondi()
	if molt > 1 and t - _colpo > MOLT_S:
		molt -= 1
		_colpo = t
	Riserve.libera(b.congedati, b.congedati_al, b.passo_n - int(Riserve.RICORDA_S / Partita.DT))
	_episodi(b, t)
	_nessun_vuoto(b, t)
	_strati(b, t)
	_riarma(b, t)
	if b.passo_n % NAVI_OGNI == 0:
		_navi(b, t)
		_terra(b, t)


## chi gioca ha detto basta: la battaglia finisce qui e i punti sono suoi
func smetti(b: Battaglia) -> void:
	if b.storia.esito == &"":
		b.smessa = true
		b.storia.esito = &"vittoria"
		b.storia._fine = 0.0


func resoconto() -> Dictionary:
	return {"punti": punti, "grado": grado, "episodi": fatti, "persi": persi}


## i punti fatti negli ultimi `s` secondi: lo schermo li mostra accanto al totale
func appena_fatti(ora: float, s: float) -> int:
	var n: int = 0
	for f: String in fine:
		if ora - f.get_slice("|", 2).to_float() < s:
			n += f.get_slice("|", 1).to_int()
	return n


# ---- chi c'è sempre ----

func _strati(b: Battaglia, t: float) -> void:
	for s: Dictionary in dati["strati"]:
		var nome: String = s["gruppo"]
		if not _finito(b, nome):
			continue
		if not libero_da.has(nome):
			libero_da[nome] = t
			continue
		var pausa: Array = s["pausa_s"]
		if t - libero_da[nome] >= lerpf(pausa[0], pausa[1], _tiro(nome)) and t >= float(s.get("dal_s", 0.0)):
			_manda(b, s)


## un numero da 0 a 1 fermo finché quel gruppo non torna: la pausa non si ritira a ogni sguardo
func _tiro(nome: String) -> float:
	return fposmod(libero_da[nome] * 0.37 + nome.length() * 0.21, 1.0)


## non ha più niente da fare e non ne resta traccia. Chi se ne sta andando esce appena nessuno lo guarda
func _finito(b: Battaglia, nome: String) -> bool:
	var g: GruppoMissione = b.gruppi[StringName(nome)]
	if g.in_volo and g.attivi() == 0:
		Riserve.congeda(b, g.nome)
	return Riserve.pronto(b, g.nome)


func in_aria(b: Battaglia) -> int:
	var n: int = 0
	for a: Aereo in b.aerei:
		n += int(a.vivo)
	return n


## quanti ne partono: [di partenza, in più a ogni grado, al massimo]. Chi sta perdendo ne ha uno in più, chi sta vincendo uno in meno
func quanti(v: Array, nostro: bool) -> int:
	var n: int = int(float(v[0]) + float(v[1]) * (grado - 1))
	if v[2] > 1:
		n += clampi(-vantaggio if nostro else vantaggio, -1, 1)
	return clampi(n, mini(1, int(v[0])), int(v[2]))


## un gruppo in volo, nuovo: `v` = { gruppo, quanti, attorno, m, su, dalla (punto da cui arriva), largo, tipi?, compito? }. Falso se adesso non c'è posto,
## o se comparirebbe davanti agli occhi (`comunque`: entra lo stesso dal posto migliore, perché un obiettivo lo sta già aspettando)
func _manda(b: Battaglia, v: Dictionary, comunque: bool = false) -> bool:
	var nome: StringName = StringName(v["gruppo"])
	var nostro: bool = b.gruppi[nome].squadra == b.giocatore.squadra
	var n: int = mini(quanti(v["quanti"], nostro), ARIA_MAX - in_aria(b) - (0 if (dati["cacciatori"]["gruppi"] as Array).has(v["gruppo"]) else POSTI_CACCIA))
	if n <= 0:
		return false
	var cambi: Dictionary = {"quanti": n}
	if not v.get("esperti", false):
		cambi["esperienza"] = "veterano" if nostro else ESPERTI[clampi(grado - 1, 0, ESPERTI.size() - 1)]
	if v.has("compito"):
		cambi["compito"] = v["compito"]
	if v.has("tipi"):
		var tipi: Array = v["tipi"]
		cambi["tipo"] = tipi[mini(int(caso.numero() * tipi.size()), tipi.size() - 1)]
	var centro: Vector3 = b.luogo(StringName(v["attorno"]))
	if is_inf(centro.x):
		centro = b.giocatore.pos
		centro.y = minf(centro.y, dati.get("quota_massima_m", INF))
	var da: Vector3 = (b.luogo(StringName(v["dalla"])) if v.has("dalla") else centro - b.giocatore.avanti() * -1000.0) - centro
	var p: Vector3 = Riserve.posto(b, centro, v["m"], rad_to_deg(Numeri.arcotan2(da.x, -da.z)), v.get("largo", 50.0), v["su"], caso, comunque)
	if is_inf(p.x):
		return false
	Riserve.rifai(b, nome, cambi)
	var verso: Vector3 = centro - p
	verso.y = 0.0
	Riserve.metti(b, nome, p, verso.normalized())
	libero_da.erase(String(nome))
	return true


# ---- nessun momento vuoto ----

func _nessun_vuoto(b: Battaglia, t: float) -> void:
	var c: Dictionary = dati["cacciatori"]
	var io: Aereo = b.giocatore
	var vicini: int = 0
	for a: Aereo in b.aerei:
		vicini += int(a.vivo and a.squadra != io.squadra and a.pos.distance_squared_to(io.pos) < VUOTO_ENTRO * VUOTO_ENTRO)
	if vicini > 0:
		_visto = t
	if vicini > 1:
		_in_tanti = t
	if t - _visto < VUOTO_S and t - _in_tanti < RINCALZO_S:
		return
	for x: String in c["gruppi"]:
		var nome: StringName = StringName(x)
		if b.gruppi[nome].in_volo:                 # ci sono ma si sono persi per strada: si richiamano da un'altra parte
			Riserve.congeda(b, nome)
		var come: Dictionary = c.merged({"gruppo": x})
		if t <= 1.0:                               # il volo si apre adesso: davanti c'è già chi affrontare, senza dieci secondi di mare
			come.merge(c.get("subito", {}), true)
		if Riserve.pronto(b, nome) and _manda(b, come):
			_visto = t
			_in_tanti = t
			if t > 1.0:
				parla(b, c.get("radio", []), t)
			return


## finite le bombe, dopo un po' ne ha altre appese: in una battaglia senza fine non si torna alla base
func _riarma(b: Battaglia, t: float) -> void:
	var carico: String = (b._dati["giocatore"] as Dictionary).get("carico", "")
	if carico == "" or b.giocatore.carico_rimasto > 0:
		_vuoto_da = t
	elif t - _vuoto_da >= float(dati["ricarica_s"]):
		b.carica(b.giocatore, StringName(carico))
		parla(b, dati.get("riarmato", []), t)


# ---- gli episodi ----

func _episodi(b: Battaglia, t: float) -> void:
	for pista: String in dati["piste"]:
		if not aperti.has(pista):
			if t >= prossimo[pista]:
				_pesca(b, pista, t)
			continue
		var e: Dictionary = episodio(aperti[pista])
		var stato: StringName = b.storia.stati.get(e["id"], &"")
		if stato != &"riuscito" and stato != &"fallito":
			continue
		aperti.erase(pista)
		prossimo[pista] = t + caso.tra(RESPIRO.x, RESPIRO.y)
		if stato == &"riuscito":
			fatti += 1
			grado = mini(1 + fatti / EPISODI_A_GRADO, GRADO_MAX)
			vantaggio = mini(vantaggio + 1, 3)
			_punti(e["id"], int(e["punti"]), t, false)
			parla(b, e.get("bene", []), t)
			for chi: String in e.get("ripara", []):
				if b.in_piedi(StringName(chi)):
					b.ripara(StringName(chi))
		else:
			persi += 1
			vantaggio = maxi(vantaggio - 1, -3)
			parla(b, e.get("male", []), t)
		for v: Dictionary in e.get("entrano", []):   # chi è rimasto torna a casa: il suo posto serve ai prossimi
			var g: GruppoMissione = b.gruppi[StringName(v["gruppo"])]
			if g.in_volo and not g.via:
				b.ordina(g.nome, {"tipo": "rientra", "verso": v["dalla"]})


func episodio(id: String) -> Dictionary:
	for e: Dictionary in dati["episodi"]:
		if e["id"] == id:
			return e
	return {}


func _pesca(b: Battaglia, pista: String, t: float) -> void:
	var somma: float = 0.0
	var buoni: Array[Dictionary] = []
	for e: Dictionary in dati["episodi"]:
		if e["pista"] == pista and grado >= int(e.get("dal_grado", 1)) and not ultimi.has(e["id"]) and _si_puo(b, e):
			buoni.append(e)
			somma += float(e["peso"])
	if buoni.is_empty():
		prossimo[pista] = t + 2.0
		if not ultimi.is_empty():                  # meglio ripetersi che lasciare il cielo vuoto
			ultimi.remove_at(0)
		return
	var tiro: float = caso.numero() * somma
	var scelto: Dictionary = buoni[-1]
	for e: Dictionary in buoni:
		tiro -= float(e["peso"])
		if tiro <= 0.0:
			scelto = e
			break
	_apri(b, scelto, t)


## i suoi gruppi sono liberi e le navi e i bersagli di cui parla ci sono
func _si_puo(b: Battaglia, e: Dictionary) -> bool:
	for v: Dictionary in e.get("entrano", []):
		if not _finito(b, v["gruppo"]):
			return false
	for chi: String in e.get("servono", []):
		if not b.in_piedi(StringName(chi)):
			return false
	if e.has("bersagli"):
		var su: int = 0
		for chi: String in e["bersagli"]["elenco"]:
			su += int(b.in_piedi(StringName(chi)))
		if su < int(e["bersagli"]["almeno"]):
			return false
	return int(e.get("posti", 0)) <= ARIA_MAX - in_aria(b)


func _apri(b: Battaglia, e: Dictionary, t: float) -> void:
	var id: String = e["id"]
	aperti[e["pista"]] = id
	giro[id] = giro.get(id, 0) + 1
	ultimi.append(id)
	if ultimi.size() > ULTIMI:
		ultimi.remove_at(0)
	for v: Dictionary in e.get("entrano", []):
		_manda(b, v, true)
	b.storia.stati.erase(id)
	b.storia.scattati[id] = t                      # le condizioni «dopo» del suo obiettivo contano da qui
	parla(b, e.get("via", []), t, true)


# ---- navi e cose a terra ----

func _navi(b: Battaglia, t: float) -> void:
	for r: Dictionary in dati["navi"]:
		var nome: StringName = StringName(r["nave"])
		var n: Nave = b.per_nave[nome]
		if not n.vivo:
			if not libero_da.has(r["nave"]):
				libero_da[r["nave"]] = t
			elif t - libero_da[r["nave"]] >= float(r["torna_s"]):
				_nave_torna(b, r)
			continue
		if n.affonda:
			continue
		_timone(b, n, r)
		if r.get("tira", false):
			_cannoneggia(b, n, t)


func _nave_torna(b: Battaglia, r: Dictionary) -> void:
	var g: Array = r["giro"]
	for k: int in g.size():
		var i: int = (int(caso.numero() * g.size()) + k) % g.size()
		var p: Vector3 = Vector3(g[i][0], 0.0, g[i][1])
		if not Riserve.fuori_vista(b, p) or b.navi.any(func(n: Nave) -> bool: return n.vivo and Compiti.piano(n.pos, p) < 500.0):
			continue
		var poi: Array = g[(i + 1) % g.size()]
		Riserve.nave(b, StringName(r["nave"]), p, rad_to_deg(Numeri.arcotan2(poi[0] - p.x, -(poi[1] - p.z))))
		tappa[r["nave"]] = (i + 1) % g.size()
		libero_da.erase(r["nave"])
		return


## la nave va al prossimo punto del suo giro; chi scorta tiene il posto accanto alla sua nave finché quella è a galla
func _timone(b: Battaglia, n: Nave, r: Dictionary) -> void:
	var g: Array = r["giro"]
	var capo: Nave = b.per_nave.get(StringName(r.get("con", "")))
	var verso: Vector3
	if capo != null and capo.vivo and not capo.affonda:
		var s: Array = r["posto"]
		var f: Vector3 = Vector3(Numeri.sen(capo.rotta), 0.0, -Numeri.coseno(capo.rotta))
		var posto: Vector3 = capo.pos + f * float(s[0]) + f.cross(Vector3.UP) * float(s[1])
		verso = posto + f * 900.0 - n.pos
		n.nodi_ordinati = clampf(capo.nodi_ordinati + (posto - n.pos).dot(f) * 0.02, 4.0, capo.nodi_ordinati + 9.0)
		tappa[r["nave"]] = tappa.get(r["con"], 0)
	else:
		var i: int = tappa.get(r["nave"], int(r.get("da", 0))) % g.size()
		if Compiti.piano(n.pos, Vector3(g[i][0], 0.0, g[i][1])) < TAPPA:
			i = (i + 1) % g.size()
		tappa[r["nave"]] = i
		verso = Vector3(g[i][0], 0.0, g[i][1]) - n.pos
	n.rotta_ordinata = Numeri.arcotan2(verso.x, -verso.z)


## le navi armate tirano sulla nemica più vicina: colonne d'acqua e vampe, i danni li decidono bombe e siluri
func _cannoneggia(b: Battaglia, n: Nave, t: float) -> void:
	var contro: Nave = null
	var lontano: float = PORTATA_NAVI
	for x: Nave in b.navi:
		if x.squadra != n.squadra and x.vivo and not x.affonda and Compiti.piano(x.pos, n.pos) < lontano:
			lontano = Compiti.piano(x.pos, n.pos)
			contro = x
	if (contro.id if contro != null else -1) != n.tira_a:
		Cannoni.ordina(n, contro, 9.0, 260.0, t, caso)


func _terra(b: Battaglia, t: float) -> void:
	var r: Dictionary = dati["terra"]
	for nome: StringName in b.installazioni:
		if b.installazioni[nome].vivo or b.installazioni[nome] is Veicolo:      # carri, jeep e cannoni autonomi li fa tornare la Schiera
			continue
		if not libero_da.has(String(nome)):
			libero_da[String(nome)] = t
		elif t - libero_da[String(nome)] >= float(r["torna_s"]) and Riserve.fuori_vista(b, b.installazioni[nome].pos):
			Riserve.terra(b, nome)
			libero_da.erase(String(nome))
			return                                 # uno per volta: un modello nuovo costa un attimo


# ---- punti e radio ----

func _conta(e: Evento, b: Battaglia) -> void:
	var mio: bool = e.da == b.giocatore.id
	var t: float = b.secondi()
	match e.tipo:
		Evento.Tipo.ABBATTUTO:
			var g: GruppoMissione = b.gruppi.get(b.gruppo_di(e.chi))
			if mio and g != null and g.squadra != b.giocatore.squadra:
				var vale: Dictionary = dati.get("valgono", {})
				_punti("asso" if vale.has(String(g.nome)) else ("caccia" if g.ruolo == &"caccia" else "bombardiere"),
						int(vale.get(String(g.nome), PUNTI["caccia" if g.ruolo == &"caccia" else "altri"])), t)
		Evento.Tipo.NAVE_AFFONDA:
			var n: Nave = b.mezzo(e.chi) as Nave
			if n == null:
				return
			vantaggio = clampi(vantaggio + (1 if n.squadra != b.giocatore.squadra else -1), -3, 3)
			if n.squadra == b.giocatore.squadra:
				punti = maxi(0, punti + PUNTI["perso"])
				parla(b, dati.get("nave_persa", []), t, true)
			elif mio:
				_punti("nave", PUNTI["portaerei" if n.classe == &"portaerei" else "nave"], t)
		Evento.Tipo.ESPLOSIONE:
			var x: Installazione = b.mezzo(e.chi) as Installazione
			if mio and x != null and x.squadra != b.giocatore.squadra:
				var cosa: String = "mezzo" if x is Veicolo else "terra"
				_punti(cosa, PUNTI[cosa], t)


func _punti(cosa: String, quanti_punti: int, t: float, per: bool = true) -> void:
	var v: int = quanti_punti * (molt if per else 1)
	punti += v
	if per:
		molt = mini(molt + 1, MOLT_MAX)
	_colpo = t
	fine.append("%s|%d|%.1f" % [cosa, v, t])
	if fine.size() > FINE_MAX:
		fine.remove_at(0)


## una frase del compagno, a turno fra quelle date. Le urgenti passano sempre, le altre aspettano che la radio taccia
func parla(b: Battaglia, frasi: Array, t: float, urgente: bool = false) -> void:
	if frasi.is_empty() or (not urgente and t - _radio_al < FRA_RADIO):
		return
	_radio_al = t
	var k: int = _frasi.get(frasi[0], 0)
	_frasi[frasi[0]] = k + 1
	var a: Dictionary = {"tipo": "radio", "battuta": frasi[k % frasi.size()], "urgente": urgente}
	if b.vivi(&"gregario") > 0:
		a["da"] = "gregario"
	b.storia._radio(a, 0, b)
