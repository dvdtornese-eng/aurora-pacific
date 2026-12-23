class_name Armi
extends RefCounted
## Le armi (dati/armi/<id>.json), l'armamento di ogni tipo di aereo (dati/aerei/<id>.json), lo sparo (cadenza, convergenza, dispersione, munizioni),
## i mitraglieri (come src/sim/mitraglieri.js) e la mira assistita del gioco di oggi, che è un'opzione a parte.

const CARTELLA: String = "res://dati/armi/"
const PATH_TIRO: String = "res://dati/volo/tiro.json"
## i mitraglieri: errore fermo (rad) e secondi di ritardo con cui la canna rincorre chi passa. Numeri di gioco [DA VERIFICARE]
const MIRA_MITRAGLIERE: float = 0.024
const RITARDO_MITRAGLIERE: float = 0.32
const ERRORE_MANO: Array[float] = [1.5, 1.1, 0.85, 0.7]   ## per esperienza dell'equipaggio


class Arma:
	extends RefCounted
	var indice: int = 0
	var chiave: StringName = &""
	var nome: String = ""
	var velocita: float = 800.0       ## m/s alla bocca
	var massa: float = 0.01           ## kg
	var cadenza_vera: float = 800.0   ## colpi veri al minuto per canna
	var veri_per_colpo: int = 4       ## un colpo del gioco ne rappresenta tanti veri
	var cadenza_simulata: float = 200.0
	var dispersione: float = 0.005    ## rad, semiangolo del cono
	var energia: float = 0.0          ## J
	var danno: float = 1.0            ## punti per colpo vero
	var p_incendio: float = 0.0       ## per colpo vero che prende un serbatoio
	var penetrazione: float = 8.0     ## mm di acciaio equivalenti
	var resistenza: float = 0.0006    ## k in 1/m: dv/ds = -k v (a quota zero)
	var resistenza_tesa: float = 0.0006   ## la stessa per i colpi di chi gioca, che vanno dritti (tiro.json «volo_colpi»)
	var raggio_scoppio: float = 0.0   ## > 0 = proiettile esplosivo
	var vita: float = 2.2             ## s
	var tracciante_ogni: int = 2


## le canne di uno stesso tipo comandate dallo stesso tasto
class Gruppo:
	extends RefCounted
	var arma: Arma = null
	var cannone: bool = false
	var bocche: PackedVector3Array = PackedVector3Array()
	var colpi: int = 0                ## colpi veri rimasti
	var accumulo: float = 1.0         ## colpi del gioco maturati
	var prossima: int = 0
	var contatore: int = 0


class Torretta:
	extends RefCounted
	var nome: String = ""
	var arma: Arma = null
	var pos: Vector3 = Vector3.ZERO
	var asse: Vector3 = Vector3.BACK
	var coseno: float = 0.0
	var canne: int = 1
	var portata: float = 480.0
	var colpi: int = 0
	var attesa: float = 0.0           ## s prima del prossimo colpo
	var contatore: int = 0
	var bersaglio: int = -1
	var raffica: float = 0.0          ## s di fuoco della raffica in corso
	var lunga: float = 1.2            ## s: quanto dura questa raffica
	var errore_x: float = 0.0         ## da che parte sbaglia questa raffica, -1..1
	var errore_y: float = 0.0
	var verso: Vector3 = Vector3.ZERO ## dove puntano le canne, nel mondo (ZERO = a riposo): la vista le gira da qui


class Armamento:
	extends RefCounted
	var gruppi: Array[Gruppo] = []
	var torrette: Array[Torretta] = []
	var convergenza: float = 250.0    ## m, regolabile
	## tabella dei versori di tiro (assi dell'aereo) per la convergenza in uso
	var _conv_calcolata: float = -1.0
	var _versori: Array[PackedVector3Array] = []
	## canne fuori uso: bit 0 = lato sinistro, bit 1 = destro, bit 2 = centro (lo scrive Danni)
	var lati_fuori: int = 0
	var torrette_fuori: int = 0       ## bit per torretta
	var torrette_occupate: int = 0    ## bit per torretta: quella di chi gioca spara con lui (Postazioni), non da sé
	var presa: Presa = null           ## solo il giocatore: chi ha nel mirino, e quindi dove vanno i colpi

	func colpi_rimasti() -> int:
		var n: int = 0
		for g: Gruppo in gruppi:
			n += g.colpi
		return n

	## l'arma che fa più male sparando in avanti: su quella si regola il mirino. null = non c'è
	func principale() -> Arma:
		var meglio: Arma = null
		var voto: float = 0.0
		for g: Gruppo in gruppi:
			var x: float = g.arma.danno * g.arma.cadenza_vera * g.bocche.size()
			if g.colpi > 0 and x > voto:
				voto = x
				meglio = g.arma
		return meglio

	## secondi che i colpi in caccia mettono a fare `d` metri, `aria` = densità relativa. Con cannoni lenti e mitragliatrici veloci
	## insieme si mira in mezzo, più vicino a chi fa più male. 0 = non c'è niente che spari in avanti
	func tempo_di_volo(d: float, aria: float) -> float:
		var somma: float = 0.0
		var peso: float = 0.0
		for g: Gruppo in gruppi:
			if g.colpi <= 0:
				continue
			var w: float = g.arma.danno * g.arma.cadenza_vera * g.bocche.size()
			var x: float = g.arma.resistenza * aria * d
			somma += w * d / g.arma.velocita * (1.0 + x * (0.5 + x / 6.0))
			peso += w
		return somma / peso if peso > 0.0 else 0.0

	## versore di tiro di ogni canna: verso il punto di convergenza, con un filo di alzo per la caduta (chi ha i colpi tesi, no)
	func versori(teso: bool = false) -> void:
		var per: float = -convergenza if teso else convergenza
		if _conv_calcolata == per:
			return
		_conv_calcolata = per
		_versori.clear()
		for g: Gruppo in gruppi:
			var v: PackedVector3Array = PackedVector3Array()
			var t: float = 0.0 if teso else convergenza / g.arma.velocita * (1.0 + 0.5 * g.arma.resistenza * convergenza)
			for bocca: Vector3 in g.bocche:
				var meta: Vector3 = Vector3(0.0, 0.5 * Numeri.G * t * t, -convergenza)
				v.append((meta - bocca).normalized())
			_versori.append(v)


var elenco: Array[Arma] = []
var profili: Dictionary = {}
var giocatore: Dictionary = {}                  ## quanto fanno male i colpi di chi gioca (dati/volo/tiro.json)
var _indici: Dictionary = {}
var _varianti: Dictionary = {}
var _convergenza: float = 250.0


func _init() -> void:
	var tiro: Dictionary = DatiAerei.leggi_json(PATH_TIRO)
	profili = tiro["profili"]
	giocatore = tiro["giocatore"]
	_convergenza = tiro["convergenza_m"]
	for chiave: StringName in DatiAerei.elenco(CARTELLA):
		var d: Dictionary = DatiAerei.leggi_json(CARTELLA + chiave + ".json")
		var w: Arma = Arma.new()
		w.indice = elenco.size()
		w.chiave = chiave
		w.nome = d["nome"]
		w.velocita = d["velocita"]
		w.massa = d["massa"]
		w.cadenza_vera = d["cadenza_vera"]
		w.veri_per_colpo = int(d["veri_per_colpo"])
		w.cadenza_simulata = d["cadenza_simulata"]
		w.dispersione = d["dispersione"]
		w.energia = d["energia"]
		w.danno = d["danno"]
		w.p_incendio = d["p_incendio"]
		w.penetrazione = d["penetrazione"]
		w.resistenza = d["resistenza"]
		w.resistenza_tesa = w.resistenza * float(tiro["volo_colpi"]["resistenza"])
		w.raggio_scoppio = d["raggio_scoppio"]
		w.vita = d["vita"]
		w.tracciante_ogni = int(d["tracciante_ogni"])
		elenco.append(w)
		_indici[w.chiave] = w.indice


func arma(chiave: StringName) -> Arma:
	var i: int = _indici[chiave]
	return elenco[i]


## la stessa arma con altre munizioni (`tracce`: -1 = i traccianti di serie, 0 = nessuno, n = uno ogni n): sta in fondo all'elenco, col suo indice, e tiene il suo nome
## (suoni ed effetti la riconoscono). Chiesta due volte è la stessa
func variante(w: Arma, danno: float, fuoco: float, penetra: float, tracce: int) -> Arma:
	var chiave: String = "%s|%.3f|%.3f|%.3f|%s" % [w.chiave, danno, fuoco, penetra, tracce]
	if _varianti.has(chiave):
		return elenco[_varianti[chiave]]
	var v: Arma = Arma.new()
	for p: Dictionary in w.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			v.set(p["name"], w.get(p["name"]))
	v.indice = elenco.size()
	v.danno *= danno
	v.p_incendio *= fuoco
	v.penetrazione *= penetra
	if tracce >= 0:
		v.tracciante_ogni = tracce
	elenco.append(v)
	_varianti[chiave] = v.indice
	return v


## moltiplicatore di letalità del profilo: "arcade" o "realistica"
func letalita(profilo: String) -> float:
	var p: Dictionary = profili[profilo]
	return p["letalita"]


## `versione`: lo stesso aereo con altre armi (il B-25 di Doolittle), quando la missione lo dice
func armamento(tipo: StringName, versione: StringName = &"") -> Armamento:
	var m: Armamento = Armamento.new()
	m.convergenza = _convergenza
	var d: Dictionary = DatiAerei.parte(tipo, "armamento")
	if versione != &"":
		var versioni: Dictionary = d.get("versioni", {})
		if versioni.has(String(versione)):
			d = versioni[String(versione)]
		else:
			push_error("%s non ha la versione «%s»" % [tipo, versione])
	var gruppi: Array = d.get("gruppi", [])
	for x: Dictionary in gruppi:
		var g: Gruppo = Gruppo.new()
		var chiave: String = x["arma"]
		g.arma = arma(StringName(chiave))
		g.cannone = x["comando"] == "cannone"
		g.colpi = int(x["colpi"])
		var bocche: Array = x["bocche"]
		for b: Array in bocche:
			g.bocche.append(Sagome._v(b))
		m.gruppi.append(g)
	var torrette: Array = d.get("torrette", [])
	for x: Dictionary in torrette:
		var t: Torretta = Torretta.new()
		t.nome = x["nome"]
		var chiave: String = x["arma"]
		t.arma = arma(StringName(chiave))
		t.pos = Sagome._v(x["pos"])
		t.asse = Sagome._v(x["asse"]).normalized()
		t.coseno = x["cos"]
		t.canne = int(x["canne"])
		t.portata = x["portata"]
		t.colpi = int(x["colpi"])
		m.torrette.append(t)
	return m


## un colpo disperso dentro un cono attorno al versore v (distribuzione uniforme sul disco, col caso a seme)
static func disperdi(v: Vector3, semiangolo: float, caso: Caso) -> Vector3:
	var x: float = 0.0
	var y: float = 0.0
	for i: int in 8:
		x = caso.tra(-1.0, 1.0)
		y = caso.tra(-1.0, 1.0)
		if x * x + y * y <= 1.0:
			break
	var lato: Vector3 = v.cross(Vector3.UP if absf(v.y) < 0.9 else Vector3.RIGHT).normalized()
	var alto: Vector3 = lato.cross(v)
	return (v + (lato * x + alto * y) * semiangolo).normalized()


## spara le armi fisse secondo a.comandi (fuoco, fuoco_cannone) o l'intento del computer. Chiamare DOPO Balistica.passo.
func spara(a: Aereo, bal: Balistica, eventi: Eventi, dt: float, caso: Caso) -> void:
	var d: Danni = a.danni as Danni
	if d == null or not a.vivo:
		return
	var m: Armamento = d.armamento
	var mitra: bool = a.comandi.fuoco or a.intento.fuoco
	var cannone: bool = a.comandi.fuoco_cannone or a.intento.fuoco
	var puo: bool = a.menomazioni.pilota > 0.0
	m.versori(a.giocatore)
	for k: int in m.gruppi.size():
		var g: Gruppo = m.gruppi[k]
		var premuto: bool = puo and (cannone if g.cannone else mitra)
		var w: Arma = g.arma
		var canne: int = g.bocche.size()
		var ricarica: float = float(canne) * w.cadenza_vera / (60.0 * float(w.veri_per_colpo)) * dt
		if not premuto:
			g.accumulo = minf(1.0, g.accumulo + ricarica)      # il primo colpo è pronto, ma premere a scatti non spara più in fretta
			continue
		g.accumulo += ricarica
		var giri: int = 0
		while g.accumulo >= 1.0 and g.colpi > 0 and giri < canne:
			g.accumulo -= 1.0
			giri += 1
			var c: int = g.prossima
			g.prossima = (g.prossima + 1) % canne
			var bocca: Vector3 = g.bocche[c]
			var bit: int = 4 if absf(bocca.x) < 0.5 else (2 if bocca.x > 0.0 else 1)
			if (m.lati_fuori & bit) != 0:
				continue
			g.colpi = maxi(0, g.colpi - w.veri_per_colpo)
			g.contatore += 1
			var da: Vector3 = a.pos + a.assetto * bocca
			var versore: Vector3 = Vector3.ZERO
			if m.presa != null and m.presa.bersaglio != null:
				versore = disperdi(m.presa.versore(a, da, w), w.dispersione + m.presa.sparge, caso)
			else:
				versore = a.assetto * disperdi(m._versori[k][c], w.dispersione, caso)
			_lancia(a, bal, eventi, w, da, versore, g.contatore)
		g.accumulo = minf(g.accumulo, 2.0)


func _lancia(a: Aereo, bal: Balistica, eventi: Eventi, w: Arma, p: Vector3, versore: Vector3, numero: int) -> void:
	var traccia: bool = w.tracciante_ogni > 0 and numero % w.tracciante_ogni == 0
	# i colpi di chi gioca vanno dritti; quelli degli altri aerei come prima, col tiro alzato quanto scendono
	if not bal.lancia(p, a.vel + versore * w.velocita, w.indice, a.id, a.squadra, traccia, 0.0, a.giocatore):
		return
	eventi.aggiungi(Eventi.Tipo.SPARO, p, versore, a.vel, a.id, w.energia / 45000.0, w.indice)
	if traccia:
		eventi.aggiungi(Eventi.Tipo.TRACCIANTE, p, versore, a.vel + versore * w.velocita, a.id, w.energia / 45000.0, w.indice)


## un colpo sparato a mano da una torretta (Postazioni): stessi proiettili e stessi eventi dei mitraglieri
func colpo_di_torretta(a: Aereo, bal: Balistica, eventi: Eventi, w: Arma, p: Vector3, versore: Vector3, numero: int) -> void:
	_lancia(a, bal, eventi, w, p, versore, numero)


## i mitraglieri: ogni torretta spara da sola al nemico più vicino dentro il suo settore, con anticipo e caduta. Quelli del giocatore
## vedono ciò che vede lui: a chi nessuno ha ancora riconosciuto non sparano
func difesa(a: Aereo, aerei: Array[Aereo], bal: Balistica, eventi: Eventi, dt: float, caso: Caso) -> void:
	var d: Danni = a.danni as Danni
	# i mitraglieri sparano anche coi motori fermi: tacciono solo se l'aereo si è rotto
	if d == null or not a.vivo or not d.presente() or d.stato == Danni.Stato.SMEMBRATO:
		return
	var m: Armamento = d.armamento
	for i: int in m.torrette.size():
		var t: Torretta = m.torrette[i]
		t.attesa -= dt
		if t.attesa > 0.0 or t.colpi <= 0 or ((m.torrette_fuori | m.torrette_occupate) & (1 << i)) != 0:
			continue
		var origine: Vector3 = a.pos + a.assetto * t.pos
		var asse: Vector3 = a.assetto * t.asse
		var scelto: Aereo = null
		var vicino_q: float = t.portata * t.portata
		for z: Aereo in aerei:
			if z.squadra == a.squadra or not z.vivo or (a.giocatore and not z.pare_nemico(a)):
				continue
			var r: Vector3 = z.pos - origine
			var q: float = r.length_squared()
			if q < vicino_q and r.dot(asse) > t.coseno * sqrt(q):
				scelto = z
				vicino_q = q
		if scelto == null:
			t.bersaglio = -1
			t.verso = Vector3.ZERO
			t.attesa = 0.1
			continue
		if t.bersaglio != scelto.id:
			# brandeggia, inquadra, stima l'anticipo
			t.bersaglio = scelto.id
			t.raffica = 0.0
			t.attesa = caso.tra(0.5, 1.1)
			t.verso = versore_di_tiro(origine, scelto.pos, scelto.vel, a.vel, t.arma, a.giocatore)
			_nuova_raffica(t, caso)
			continue
		var w: Arma = t.arma
		if t.raffica > t.lunga:
			t.raffica = 0.0
			t.attesa = caso.tra(0.7, 1.5)
			_nuova_raffica(t, caso)
			continue
		t.raffica += float(w.veri_per_colpo) * 60.0 / (w.cadenza_vera * float(t.canne))
		t.attesa += float(w.veri_per_colpo) * 60.0 / (w.cadenza_vera * float(t.canne))
		t.attesa = maxf(t.attesa, 0.0)
		t.colpi = maxi(0, t.colpi - w.veri_per_colpo)
		t.contatore += 1
		var tiro: Vector3 = versore_di_tiro(origine, scelto.pos, scelto.vel, a.vel, w, a.giocatore)
		var canna: float = 0.0 if t.canne < 2 else (0.22 if (t.contatore & 1) == 1 else -0.22)
		# chi resta fermo nel mirino viene preso; chi attraversa in velocità costringe a rincorrerlo con la canna
		var linea: Vector3 = scelto.pos - origine
		var quanto: float = maxf(linea.length(), 20.0)
		linea /= quanto
		var passa: Vector3 = scelto.vel - a.vel
		var giro: float = (passa - linea * passa.dot(linea)).length() / quanto
		var errore: float = (MIRA_MITRAGLIERE + giro * RITARDO_MITRAGLIERE) * _mano(a) * (1.0 - 0.5 * t.raffica / t.lunga)
		var di_lato: Vector3 = tiro.cross(Vector3.UP if absf(tiro.y) < 0.9 else Vector3.RIGHT).normalized()
		tiro = (tiro + (di_lato * t.errore_x + di_lato.cross(tiro) * t.errore_y) * errore).normalized()
		t.verso = tiro
		_lancia(a, bal, eventi, w, origine + a.destra() * canna, disperdi(tiro, w.dispersione, caso), t.contatore)


## una raffica nuova parte con un errore nuovo, che i traccianti poi aiutano a correggere
static func _nuova_raffica(t: Torretta, caso: Caso) -> void:
	t.lunga = caso.tra(0.8, 1.8)
	t.errore_x = caso.tra(-1.0, 1.0)
	t.errore_y = caso.tra(-1.0, 1.0)


## la mano dei mitraglieri di quell'aereo: l'esperienza è quella dell'equipaggio
static func _mano(a: Aereo) -> float:
	var p: PilotaIA = a.pilota as PilotaIA
	return ERRORE_MANO[p.profilo.esperienza] if p != null else 0.85


## il versore che porta un colpo dall'arma (su un aereo che va a va) sul bersaglio t che va a vt
## `teso`: i colpi di chi gioca, che non scendono e frenano meno; per gli altri il tiro si alza di quanto il colpo scende
static func versore_di_tiro(m: Vector3, t: Vector3, vt: Vector3, va: Vector3, w: Arma, teso: bool = false) -> Vector3:
	var tempo: float = 0.3
	for i: int in 4:
		var p: Vector3 = t + vt * tempo - m
		var dist: float = maxf(p.length(), 1.0)
		tempo = dist / maxf(200.0, w.velocita + p.dot(va) / dist) * (1.0 + 0.5 * (w.resistenza_tesa if teso else w.resistenza) * dist)
	var meta: Vector3 = (t + vt * tempo - m) / tempo - va
	if not teso:
		meta.y += 0.5 * Numeri.G * tempo
	return meta.normalized()


## La mira assistita del gioco di oggi (nemici.js, inMira), come OPZIONE: il nemico nel cono davanti al muso (coseno 0,985,
## 750 m), col punto d'anticipo. Non muove l'aereo e non tocca la balistica: serve al mirino e al fuoco automatico
## (che spara sotto i 650 m). Ritorna la distanza, 0 se non c'è nessuno; punto_mira è dove mirare.
var punto_mira: Vector3 = Vector3.ZERO
var bersaglio_in_mira: int = -1
func in_mira(a: Aereo, aerei: Array[Aereo], vel_colpo: float = 870.0) -> float:
	var muso: Vector3 = a.avanti()
	var meglio: float = 0.985
	var distanza: float = 0.0
	bersaglio_in_mira = -1
	for z: Aereo in aerei:
		if z.squadra == a.squadra or not z.vivo:
			continue
		var r: Vector3 = z.pos - a.pos
		var dist: float = r.length()
		if dist > 750.0 or dist < 1.0:
			continue
		r += z.vel * (dist / (vel_colpo + a.tas))
		var lun: float = r.length()
		var c: float = r.dot(muso) / lun
		if c > meglio:
			meglio = c
			distanza = lun
			punto_mira = a.pos + r
			bersaglio_in_mira = z.id
	return distanza
