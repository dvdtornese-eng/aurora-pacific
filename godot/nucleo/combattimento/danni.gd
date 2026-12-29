class_name Danni
extends RefCounted
## I danni per parte di UN aereo: dove colpisce conta. Scrive a.menomazioni (l'unico ponte verso il volo), fa crescere
## incendi e perdite, rompe le ali sotto carico, decide quando l'aereo è perduto. Il riassunto per la grafica è in fondo
## (fumo, colore_fumo, fiamma, perdita, parti_mancanti, stato).

enum Stato { VOLA, VITE, SPIRALE, CADUTA_FUMO, SMEMBRATO, ESPLOSO, SCHIANTATO }
enum Fumo { NESSUNO, VAPORE, OLIO, NERO }

const FUOCO_CRESCE: float = 0.055      ## 1/s: da un serbatoio acceso (0,3) a un aereo perduto passano 8 s
const PICCHIA_E_SPEGNE: float = -28.0  ## m/s in giù: chi gioca spegne la fiamma picchiando
const FUOCO_SI_SPEGNE: float = 0.1     ## 1/s: un incendio appena nato se ne va in 3 s
const APPESA: float = 0.12            ## chi gioca: una parte che sta per cedere resta a questa frazione…
const RESPIRO_S: float = 3.0          ## …per questi secondi, una volta sola per parte
## punti di ogni parte per un caccia di robustezza 1 (scelta di gioco, da tarare) [DA VERIFICARE]
const PUNTI: Array[float] = [110.0, 1.0e9, 70.0, 230.0, 170.0, 50.0, 260.0, 140.0, 60.0, 55.0, 45.0, 40.0]
const PELLE: float = 1.0            ## mm che un colpo perde a ogni parte attraversata
const LUNGO_PENETRA: float = 9.0    ## m oltre l'ingresso che un proiettile può percorrere dentro l'aereo
const MAX_PASSATE: int = 6

var sagoma: Sagome.Sagoma = null
var armamento: Armi.Armamento = null
var integ: PackedFloat32Array = PackedFloat32Array()     ## punti rimasti per parte
var pieni: PackedFloat32Array = PackedFloat32Array()     ## punti da intatta
var perdite: PackedFloat32Array = PackedFloat32Array()   ## serbatoi: carburante perso al secondo (frazione del pieno)

var stato: Stato = Stato.VOLA
var carburante: float = 1.0
var tenuta: float = 1.0          ## quanto in fretta se ne va da un buco: meno di 1 = serbatoio migliore (Dotazione)
var olio: PackedFloat32Array = PackedFloat32Array()             ## per motore, 1 = pieno
var perdita_olio: PackedFloat32Array = PackedFloat32Array()     ## per motore, al secondo
var liquido: PackedFloat32Array = PackedFloat32Array()          ## per motore (solo raffreddati a liquido)
var perdita_liquido: PackedFloat32Array = PackedFloat32Array()
var calore: PackedFloat32Array = PackedFloat32Array()           ## surriscaldamento 0..1 per motore (1 = grippa)
var fuoco: float = 0.0           ## 0..1
var fuoco_parte: int = -1
var salute_pilota: float = 1.0   ## 1 sano, 0,6 ferito, 0 perso (tutti i piloti)
var piloti_vivi: int = 1
var motori: PackedInt32Array = PackedInt32Array()   ## indici delle parti motore
var deriva: int = 0              ## lato dove scivola un aereo senza pilota (-1, +1)
## regole della partita, le scrive chi la conduce
var sconto: float = 1.0          ## quanta parte del danno arriva (difficoltà): 1 = tutto
var pilota_tenace: bool = false  ## il pilota regge più ferite e non perde mano: il giocatore, e chi una scena protegge
var cede_sotto: float = 0.999    ## un'ala con meno di questa integrità può cedere tirando troppo; 0 = mai (il volo arcade tira sempre 8 g)
var intoccabile: bool = false    ## fase di prova: i colpi arrivano, si vedono e si sentono, ma non fanno niente
var minimo: float = 0.0          ## > 0: nessuna parte scende sotto questa frazione, niente incendi né piloti persi
var ultimo_attaccante: int = -1
const URTO_PIANO: float = 45.0      ## m/s: sotto, tamponare un nemico non è la fine per chi gioca col volo semplice
const DURA_URTO: int = 30           ## passi: finché due aerei restano a contatto è lo stesso urto
var urtato: Dictionary[int, int] = {}   ## id dell'altro aereo → passi prima che toccarlo ancora sia un urto nuovo
var ammaccate: int = 0           ## bit = parti già prese in questo urto: una botta sola, non una ogni passo
var colpi_presi: int = 0

# riassunto per la grafica
var fumo: float = 0.0
var colore_fumo: Fumo = Fumo.NESSUNO
var fiamma: float = 0.0
var perdita: float = 0.0         ## scia di carburante 0..1
var motore_fermo: int = 0        ## su chi ne ha più d'uno, il lato del motore che non gira più: -1 sinistra, 1 destra, 0 nessuno
var parti_mancanti: int = 0      ## bit i = la parte i della sagoma è staccata

var _tempo_critico: float = 0.0
var _respiro: float = 0.0        ## secondi in cui nessuna parte di chi gioca può cedere
var _avvisate: int = 0           ## bit i = la parte i ha già avuto il suo avviso
var _soglia_scoppio: float = 6.0
var _livello_fumo: int = 0
var _livello_perdita: int = 0
var _annunciato: bool = false
var _t: PackedFloat32Array = PackedFloat32Array()


## crea danni e armamento di un aereo (a.tipo decide tutto)
static func prepara(a: Aereo, sagome: Sagome, armi: Armi) -> Danni:
	var d: Danni = Danni.new()
	d.sagoma = sagome.di(a.tipo)
	d.armamento = armi.armamento(a.tipo, a.versione)
	var n: int = d.sagoma.quante
	d.integ.resize(n)
	d.pieni.resize(n)
	d.perdite.resize(n)
	d.perdite.fill(0.0)
	d._t.resize(n)
	for i: int in n:
		var p: int = d.sagoma.parte[i]
		d.pieni[i] = PUNTI[p] * d.sagoma.robustezza
		d.integ[i] = d.pieni[i]
		if p == Sagome.Parte.MOTORE:
			d.motori.append(i)
	var nm: int = d.motori.size()
	d.olio.resize(nm)
	d.olio.fill(1.0)
	d.liquido.resize(nm)
	d.liquido.fill(1.0)
	d.perdita_olio.resize(nm)
	d.perdita_liquido.resize(nm)
	d.calore.resize(nm)
	d.piloti_vivi = d.sagoma.piloti
	a.danni = d
	return d


## c'è ancora un corpo in aria da colpire
func presente() -> bool:
	return stato != Stato.ESPLOSO and stato != Stato.SCHIANTATO


## non combatte più: perso il pilota, l'ala, la coda, i motori, o in fiamme senza rimedio
func fuori_combattimento() -> bool:
	return stato != Stato.VOLA


func frazione(i: int) -> float:
	return integ[i] / pieni[i]


## quale motore (indice in `motori`) serve una parte di quel lato: il primo dello stesso lato, altrimenti il primo
func _motore_di(lato: int) -> int:
	for k: int in motori.size():
		if sagoma.lato[motori[k]] == lato:
			return k
	return 0


## surriscaldamento del motore messo peggio
func calore_massimo() -> float:
	var c: float = 0.0
	for k: int in calore.size():
		c = maxf(c, calore[k])
	return c


## integrità di un tipo di parte su un lato (la peggiore); 1 se non c'è
func integrita(p: Sagome.Parte, lato: int = 0) -> float:
	var peggio: float = 1.0
	for i: int in sagoma.quante:
		if sagoma.parte[i] == p and sagoma.lato[i] == lato:
			peggio = minf(peggio, frazione(i))
	return peggio


## Un proiettile entra nella parte `prima` nel punto `entra` andando verso `verso` (assi dell'aereo). Attraversa le parti
## in fila: le corazze lo fermano, gli esplosivi scoppiano alla prima. `relativa` = velocità d'urto in m/s.
func colpo(a: Aereo, prima: int, entra: Vector3, verso: Vector3, w: Armi.Arma, relativa: float, letalita: float,
		attaccante: int, eventi: Eventi, caso: Caso, solo_segno: bool = false) -> void:
	if not presente():
		return
	colpi_presi += 1
	ultimo_attaccante = attaccante
	var rapporto: float = clampf(relativa / w.velocita, 0.35, 1.25)
	var forza: float = 1.0 if w.raggio_scoppio > 0.0 else rapporto * rapporto
	var peso: float = w.danno * float(w.veri_per_colpo) * letalita * forza * sconto
	var mondo_punto: Vector3 = a.pos + a.assetto * entra
	var mondo_verso: Vector3 = a.assetto * verso
	var mondo_normale: Vector3 = a.assetto * sagoma.normale(prima, entra)
	var p_prima: int = sagoma.parte[prima]
	var materiale: Eventi.Materiale = Eventi.Materiale.METALLO
	if p_prima == Sagome.Parte.ALETTONE or p_prima == Sagome.Parte.TIMONE or p_prima == Sagome.Parte.EQUILIBRATORE:
		materiale = Eventi.Materiale.TELA
	elif p_prima == Sagome.Parte.ABITACOLO:
		materiale = Eventi.Materiale.VETRO
	eventi.aggiungi(Eventi.Tipo.IMPATTO, mondo_punto, mondo_verso, a.vel, a.id, w.energia / 45000.0, p_prima, sagoma.lato[prima],
			materiale, attaccante, mondo_normale)
	if materiale == Eventi.Materiale.METALLO:
		eventi.aggiungi(Eventi.Tipo.SCINTILLE, mondo_punto, mondo_verso.bounce(mondo_normale), a.vel, a.id, w.energia / 45000.0,
				p_prima, sagoma.lato[prima], materiale, attaccante, mondo_normale)
	if intoccabile or solo_segno:       # solo_segno: si vede e si sente, il danno lo decide chi chiama (Esposizione)
		return

	if w.raggio_scoppio > 0.0:
		var centro: Vector3 = entra + verso * 0.25
		for i: int in sagoma.quante:
			var dist: float = sagoma.distanza(i, centro)
			if dist < w.raggio_scoppio:
				var q: float = 1.0 if i == prima else (1.0 - dist / w.raggio_scoppio) * 0.55
				_ferisci_parte(a, i, peso * q * caso.tra(0.7, 1.3), verso, w, letalita, q, eventi, caso)
		_postazioni(centro, w.raggio_scoppio, 0.6, caso)
	else:
		var fine: Vector3 = entra + verso * LUNGO_PENETRA
		for i: int in sagoma.quante:
			_t[i] = sagoma.taglia(i, entra, fine)
		_t[prima] = 0.0
		var penetra: float = w.penetrazione * rapporto
		var resto: float = 1.0
		var i_ora: int = prima
		for passata: int in MAX_PASSATE:
			_t[i_ora] = -1.0
			var p: int = sagoma.parte[i_ora]
			var corazza: float = 0.0
			if p == Sagome.Parte.ABITACOLO:
				# il colpo che va verso il muso (-z) arriva da dietro: trova il seggiolino corazzato
				corazza = sagoma.corazza_pilota * maxf(-verso.z, 0.0) + sagoma.parabrezza * maxf(verso.z, 0.0)
			elif p == Sagome.Parte.MOTORE:
				corazza = sagoma.corazza_motore * maxf(verso.z, 0.0)
			if corazza > penetra * caso.tra(0.8, 1.2):
				break
			penetra -= corazza + PELLE
			_ferisci_parte(a, i_ora, peso * resto * caso.tra(0.7, 1.3), verso, w, letalita, resto, eventi, caso)
			resto *= 0.75
			if penetra <= 0.0 or not presente():
				break
			var poi: int = -1
			var meglio: float = 2.0
			for i: int in sagoma.quante:
				if _t[i] >= 0.0 and _t[i] < meglio:
					meglio = _t[i]
					poi = i
			if poi < 0:
				break
			i_ora = poi
		_postazioni(entra, 0.9, 0.12, caso)
	aggiorna(a, eventi)


## un mitragliere vicino al punto colpito può essere messo fuori
func _postazioni(dove: Vector3, raggio: float, probabilita: float, caso: Caso) -> void:
	for i: int in armamento.torrette.size():
		if armamento.torrette[i].pos.distance_squared_to(dove) < raggio * raggio and caso.numero() < probabilita:
			armamento.torrette_fuori |= 1 << i


func _ferisci_parte(a: Aereo, i: int, punti: float, verso: Vector3, w: Armi.Arma, letalita: float, quota: float,
		eventi: Eventi, caso: Caso) -> void:
	var p: int = sagoma.parte[i]
	var lato: int = sagoma.lato[i]
	# quanta "parte" di colpo del gioco è arrivata qui, per le probabilità
	var n: float = float(w.veri_per_colpo) * quota
	if p == Sagome.Parte.ABITACOLO:
		if minimo > 0.0:
			return
		if piloti_vivi > 0 and caso.numero() < minf(0.55, 0.035 * n * letalita * (w.danno / 3.2)) * sconto:
			var muore: bool = salute_pilota < 1.0 or caso.numero() < 0.35
			if pilota_tenace:
				salute_pilota = maxf(0.0, salute_pilota - 0.25)
				muore = salute_pilota <= 0.0
			if muore:
				piloti_vivi -= 1
				salute_pilota = 1.0 if piloti_vivi > 0 else 0.0
				if piloti_vivi == 0:
					deriva = 1 if caso.numero() < 0.5 else -1
			elif not pilota_tenace:
				salute_pilota = 0.6
			eventi.aggiungi(Eventi.Tipo.PILOTA_COLPITO, a.pos + a.assetto * sagoma.centro(i), a.assetto * verso, a.vel, a.id,
					1.0 if muore else 0.5, p, 0, Eventi.Materiale.CARNE, ultimo_attaccante)
		return

	var prima: float = integ[i]
	integ[i] = maxf(minf(prima, pieni[i] * minimo), prima - punti)
	if _perdona(a):
		_ultimo_avviso(i, prima)
	match p:
		Sagome.Parte.MOTORE:
			if caso.numero() < 0.07 * n * sconto:
				var k: int = motori.find(i)
				# un foro di fucile gocciola, uno da 20 mm svuota: senza, un colpo solo da 7,7 fermava il motore due minuti dopo
				perdita_olio[k] = minf(0.08, perdita_olio[k] + caso.tra(0.003, 0.01) * sconto * clampf(w.danno / 3.2, 0.35, 1.5))
			if caso.numero() < 0.5 * w.p_incendio * n * letalita * sconto * (1.0 - frazione(i)):
				_accendi(a, i, 0.2, eventi)
		Sagome.Parte.RADIATORE:
			var k: int = _motore_di(lato)
			perdita_liquido[k] = minf(0.1, perdita_liquido[k] + 0.004 * n * sconto)
		Sagome.Parte.SERBATOIO:
			var buco: float = 0.0006 * n * sconto * (0.12 if sagoma.autosigillanti else 1.0)
			perdite[i] = minf(0.03, perdite[i] + buco)
			var pi: float = 1.0 - pow_intero(1.0 - w.p_incendio, int(maxf(1.0, n + 0.5)))
			pi *= (0.1 if sagoma.autosigillanti else 0.9) * (0.4 + 0.6 * carburante) * letalita * sconto
			if perdite[i] > 0.004:
				pi *= 1.5
			if caso.numero() < pi:
				_accendi(a, i, 0.3, eventi)
		Sagome.Parte.MUNIZIONI:
			if caso.numero() < 0.06 * n:
				armamento.lati_fuori |= 2 if lato > 0 else (1 if lato < 0 else 4)     # 4 = le armi sul muso
			if caso.numero() < 0.0015 * n * letalita * sconto * (w.danno / 3.2):
				_accendi(a, i, 0.5, eventi)

	if prima > 0.0 and integ[i] <= 0.0:
		_stacca(a, i, eventi)


## potenza intera senza la libreria del sistema
static func pow_intero(x: float, n: int) -> float:
	var r: float = 1.0
	for i: int in n:
		r *= x
	return r


func _accendi(a: Aereo, i: int, forza: float, eventi: Eventi) -> void:
	if minimo > 0.0:
		return
	if fuoco <= 0.0:
		fuoco = forza
		fuoco_parte = i
		_soglia_scoppio = 5.0 + float((a.id * 7 + colpi_presi * 3) % 8)
		eventi.aggiungi(Eventi.Tipo.INCENDIO, a.pos + a.assetto * sagoma.centro(i), a.sopra(), a.vel, a.id, forza, sagoma.parte[i],
				sagoma.lato[i], Eventi.Materiale.METALLO, ultimo_attaccante)
	else:
		fuoco = minf(1.0, fuoco + forza * 0.3)


## una parte arrivata a zero: se è di quelle che si staccano, vola via
func _stacca(a: Aereo, i: int, eventi: Eventi) -> void:
	var p: int = sagoma.parte[i]
	var lato: int = sagoma.lato[i]
	var si_stacca: bool = p == Sagome.Parte.ALA_RADICE or p == Sagome.Parte.ALA_ESTERNA or p == Sagome.Parte.ALETTONE \
			or p == Sagome.Parte.CODA or p == Sagome.Parte.TIMONE or p == Sagome.Parte.EQUILIBRATORE
	if not si_stacca:
		return
	_segna_mancante(a, i, eventi)
	# con la radice se ne va tutta l'ala; con l'ala esterna anche l'alettone; con la deriva il timone
	for j: int in sagoma.quante:
		if sagoma.lato[j] != lato or j == i:
			continue
		var q: int = sagoma.parte[j]
		var segue: bool = false
		if p == Sagome.Parte.ALA_RADICE:
			segue = q == Sagome.Parte.ALA_ESTERNA or q == Sagome.Parte.ALETTONE
		elif p == Sagome.Parte.ALA_ESTERNA:
			segue = q == Sagome.Parte.ALETTONE
		elif p == Sagome.Parte.CODA:
			segue = q == Sagome.Parte.EQUILIBRATORE or q == Sagome.Parte.TIMONE
		if segue:
			integ[j] = 0.0
			_segna_mancante(a, j, eventi)


func _segna_mancante(a: Aereo, i: int, eventi: Eventi) -> void:
	if (parti_mancanti & (1 << i)) != 0:
		return
	parti_mancanti |= 1 << i
	var fuori: Vector3 = a.assetto * (Vector3(float(sagoma.lato[i]), 0.3, 0.4).normalized())
	eventi.aggiungi(Eventi.Tipo.PEZZO_STACCATO, a.pos + a.assetto * sagoma.centro(i), fuori, a.vel, a.id,
			1.0 if sagoma.parte[i] == Sagome.Parte.ALA_RADICE else 0.5, sagoma.parte[i], sagoma.lato[i], Eventi.Materiale.METALLO,
			ultimo_attaccante)


func _manca(p: Sagome.Parte, lato: int) -> bool:
	for i: int in sagoma.quante:
		if sagoma.parte[i] == p and sagoma.lato[i] == lato and (parti_mancanti & (1 << i)) != 0:
			return true
	return false


## chi gioca col volo semplice, su facile e medio: niente morti che non si vedono arrivare
func _perdona(a: Aereo) -> bool:
	return pilota_tenace and sconto < 0.5 and a.modello is VoloArcade


## quattro colpi da 20 mm portavano via un'ala a chi era sano, in due secondi: morire così non insegna niente (22/12, op1-m4). La prima
## volta che una parte sta per cedere resta appesa a un filo, rossa sull'HUD, il tempo di schivare; su difficile no
func _ultimo_avviso(i: int, prima: float) -> void:
	var filo: float = pieni[i] * APPESA
	if integ[i] >= filo or prima <= 0.0:
		return
	if (_avvisate & (1 << i)) == 0 and prima > filo:
		_avvisate |= 1 << i
		_respiro = RESPIRO_S
	if _respiro > 0.0:
		integ[i] = minf(prima, filo)


## un passo di tutto ciò che cresce da solo. Chiamare una volta per aereo, dopo la balistica.
func passo(a: Aereo, dt: float, eventi: Eventi, caso: Caso, mondo: MondoSim) -> void:
	if not presente():
		return
	# suolo e mare
	if not a.a_terra and a.pos.y - 1.2 <= mondo.quota_suolo(a.pos.x, a.pos.z):
		schianta(a, eventi, mondo)
		return
	if colpi_presi == 0 and parti_mancanti == 0 and fuoco <= 0.0:
		return
	_respiro = maxf(0.0, _respiro - dt)

	# olio, liquido di raffreddamento e calore, motore per motore. Chi è protetto dalla storia si scalda ma non grippa, e nemmeno chi
	# gioca col volo semplice: un foro in un serbatoio spegneva il motore un minuto e mezzo dopo, senza un segno (22/12, op2-g1)
	var non_si_ferma: bool = minimo > 0.0 or _perdona(a)
	var tetto: float = 0.6 if non_si_ferma else 1.0
	for k: int in motori.size():
		if perdita_olio[k] > 0.0 and olio[k] > 0.0:
			olio[k] = maxf(0.0, olio[k] - perdita_olio[k] * dt)
			if olio[k] <= 0.0:
				calore[k] = maxf(calore[k], 0.6)
		if perdita_liquido[k] > 0.0 and liquido[k] > 0.0:
			liquido[k] = maxf(0.0, liquido[k] - perdita_liquido[k] * dt)
		var prima_calore: float = calore[k]
		if olio[k] <= 0.0:
			calore[k] = minf(tetto, calore[k] + 0.03 * dt)
		elif sagoma.liquido and liquido[k] < 0.4:
			calore[k] = minf(tetto, calore[k] + 0.05 * (1.0 - liquido[k] / 0.4) * dt)
		if prima_calore < 1.0 and calore[k] >= 1.0:
			var i: int = motori[k]
			integ[i] = 0.0
			eventi.aggiungi(Eventi.Tipo.GRIPPAGGIO, a.pos + a.assetto * sagoma.centro(i), a.avanti(), a.vel, a.id, 1.0, Sagome.Parte.MOTORE,
					sagoma.lato[i])

	# carburante
	var scia: float = 0.0
	var peggiore: int = 0
	for i: int in sagoma.quante:
		if perdite[i] > 0.0:
			scia += perdite[i]
			if perdite[i] > perdite[peggiore]:
				peggiore = i
			# i serbatoi autosigillanti si richiudono piano
			if sagoma.autosigillanti:
				perdite[i] = maxf(0.0, perdite[i] - 0.0004 * dt)
	# chi è protetto dalla storia perde carburante ma non resta a secco: se no cade lo stesso, un minuto dopo
	carburante = maxf(minf(carburante, 0.15) if non_si_ferma else 0.0, carburante - scia * tenuta * dt)
	perdita = clampf(scia / 0.012, 0.0, 1.0) if carburante > 0.0 else 0.0
	var livello: int = 0 if perdita <= 0.08 else 1 + mini(2, int(perdita * 3.0))
	if livello != _livello_perdita:
		_livello_perdita = livello
		eventi.aggiungi(Eventi.Tipo.PERDITA, a.pos + a.assetto * sagoma.centro(peggiore), a.avanti(), a.vel, a.id, perdita if livello > 0 else 0.0,
				Sagome.Parte.SERBATOIO, sagoma.lato[peggiore])

	if fuoco > 0.0:
		_brucia(a, dt, eventi, caso)
		if not presente():
			return

	# cedimento di un'ala sotto carico
	var g: float = absf(a.carico)
	if g > 2.5 and minimo <= 0.0:
		for i: int in sagoma.quante:
			var p: int = sagoma.parte[i]
			if (p != Sagome.Parte.ALA_RADICE and p != Sagome.Parte.ALA_ESTERNA) or integ[i] <= 0.0:
				continue
			var f: float = frazione(i)
			if f < cede_sotto and g > lerpf(2.5, sagoma.g_rottura, f):
				integ[i] = 0.0
				_stacca(a, i, eventi)

	aggiorna(a, eventi)


func _brucia(a: Aereo, dt: float, eventi: Eventi, caso: Caso) -> void:
	# in picchiata veloce la fiamma si soffoca; l'estintore aiuta
	var soffoca: float = 0.0
	var cresce: float = FUOCO_CRESCE
	if pilota_tenace and a.modello is VoloArcade:
		# chi gioca deve avere il tempo di accorgersene e qualcosa da fare: i 145 m/s nel volo arcade non si raggiungono (22/12)
		cresce *= minf(1.0, 0.2 + 0.9 * sconto)
		if a.vel.y < PICCHIA_E_SPEGNE:
			soffoca = cresce + FUOCO_SI_SPEGNE
	if a.tas > 145.0 and a.vel.y < -35.0 and fuoco < 0.75:
		soffoca = 0.16
	if sagoma.estintore and fuoco < 0.5:
		soffoca += 0.09
	if sagoma.autosigillanti and fuoco < 0.35:
		soffoca += 0.07
	fuoco = minf(1.0, fuoco + (cresce - soffoca) * dt)
	if fuoco <= 0.0:
		fuoco = 0.0
		_tempo_critico = 0.0
		eventi.aggiungi(Eventi.Tipo.INCENDIO_SPENTO, a.pos + a.assetto * sagoma.centro(fuoco_parte), a.avanti(), a.vel, a.id, 0.5,
				sagoma.parte[fuoco_parte], sagoma.lato[fuoco_parte])
		return
	# consuma la parte e quelle vicine
	var centro: Vector3 = sagoma.centro(fuoco_parte)
	var lato: int = sagoma.lato[fuoco_parte]
	for i: int in sagoma.quante:
		var p: int = sagoma.parte[i]
		if integ[i] <= 0.0 or p == Sagome.Parte.ABITACOLO:
			continue
		var vicina: bool = i == fuoco_parte or (sagoma.lato[i] == lato and sagoma.distanza(i, centro) < 1.2)
		if vicina:
			integ[i] = maxf(0.0, integ[i] - fuoco * fuoco * 9.0 * dt)
			if integ[i] <= 0.0:
				_stacca(a, i, eventi)
	if fuoco > 0.6 and piloti_vivi > 0 and centro.distance_squared_to(sagoma.centro(sagoma.trova(Sagome.Parte.ABITACOLO))) < 4.0 \
			and caso.numero() < 0.05 * dt:
		piloti_vivi = 0
		salute_pilota = 0.0
		deriva = 1 if caso.numero() < 0.5 else -1
		eventi.aggiungi(Eventi.Tipo.PILOTA_COLPITO, a.pos, a.sopra(), a.vel, a.id, 1.0, Sagome.Parte.ABITACOLO, 0,
				Eventi.Materiale.CARNE, ultimo_attaccante)
	if fuoco > 0.85:
		_tempo_critico += dt
		if _tempo_critico > _soglia_scoppio:
			esplodi(a, eventi)


func esplodi(a: Aereo, eventi: Eventi) -> void:
	if not presente():
		return
	for i: int in sagoma.quante:
		integ[i] = 0.0
		_segna_mancante(a, i, eventi)
	_perduto(a, Stato.ESPLOSO, eventi)
	a.vivo = false
	eventi.aggiungi(Eventi.Tipo.ESPLOSIONE, a.pos, a.sopra(), a.vel, a.id, 1.0, -1, 0, Eventi.Materiale.METALLO, ultimo_attaccante)


func schianta(a: Aereo, eventi: Eventi, mondo: MondoSim) -> void:
	if not presente():
		return
	var suolo: float = mondo.quota_suolo(a.pos.x, a.pos.z)
	var dove: Vector3 = Vector3(a.pos.x, suolo, a.pos.z)
	var mare: bool = suolo <= 0.3
	var forza: float = clampf(a.vel.length() / 120.0, 0.2, 1.0)
	eventi.aggiungi(Eventi.Tipo.SPLASH if mare else Eventi.Tipo.IMPATTO_TERRA, dove, a.vel.normalized(), a.vel, a.id, forza, -1, 0,
			Eventi.Materiale.ACQUA if mare else Eventi.Materiale.TERRA, ultimo_attaccante, Vector3.UP)
	_perduto(a, Stato.SCHIANTATO, eventi)
	a.vivo = false
	a.a_terra = true


func _perduto(a: Aereo, nuovo: Stato, eventi: Eventi) -> void:
	stato = nuovo
	a.menomazioni.pilota = 0.0 if nuovo != Stato.CADUTA_FUMO else a.menomazioni.pilota
	if not _annunciato:
		_annunciato = true
		eventi.aggiungi(Eventi.Tipo.FUORI_COMBATTIMENTO, a.pos, a.avanti(), a.vel, a.id, 1.0, -1, 0, Eventi.Materiale.NESSUNO,
				ultimo_attaccante)


## quanto rende un motore (0..1)
func _resa(i: int) -> float:
	var f: float = frazione(i)
	return 0.0 if f <= 0.0 else clampf(0.25 + 0.75 * f * 1.15, 0.0, 1.0)


## lo stato in un numero solo, per strumenti e missioni: 1 intero, 0 perduto. Conta la parte vitale messa peggio e il totale
func salute() -> float:
	if fuori_combattimento():
		return 0.0
	if fuoco <= 0.0 and salute_pilota >= 1.0 and integ == pieni:      # intatto (quasi tutti, quasi sempre): il conto darebbe 1
		return 1.0
	var peggio: float = 1.0
	var somma: float = 0.0
	var quante: int = 0
	for i: int in sagoma.quante:
		var p: int = sagoma.parte[i]
		if p == Sagome.Parte.ABITACOLO or p == Sagome.Parte.MUNIZIONI:
			continue
		var f: float = clampf(integ[i] / pieni[i], 0.0, 1.0)
		somma += f
		quante += 1
		if p != Sagome.Parte.ALETTONE and p != Sagome.Parte.TIMONE and p != Sagome.Parte.EQUILIBRATORE:
			peggio = minf(peggio, f)
	var s: float = 0.55 * peggio + 0.45 * somma / float(maxi(1, quante))
	return clampf(s * (0.55 + 0.45 * salute_pilota) * (1.0 - 0.5 * fuoco), 0.01, 1.0)


## la missione dice che cade: motore in fiamme e giù, come se l'avesse colpito `chi`
func abbatti(a: Aereo, chi: int, eventi: Eventi) -> void:
	if fuori_combattimento():
		return
	minimo = 0.0
	ultimo_attaccante = chi
	for i: int in motori:
		integ[i] = 0.0
	if not motori.is_empty():
		_accendi(a, motori[0], 0.8, eventi)
		fuoco = maxf(fuoco, 0.8)
	aggiorna(a, eventi)


## la missione buca un serbatoio d'ala: la scia bianca, e il carburante che se ne va (frazione del pieno al secondo)
func buca(al_secondo: float) -> void:
	for i: int in sagoma.quante:
		if sagoma.parte[i] == Sagome.Parte.SERBATOIO and sagoma.lato[i] != 0:
			perdite[i] = maxf(perdite[i], al_secondo)
			colpi_presi = maxi(colpi_presi, 1)       # da qui i suoi danni si contano a ogni passo
			return


## la missione ferma un motore a chi ne ha due, quello di destra: è da lì che esce il fumo dei bimotori
func pianta() -> void:
	if motori.size() < 2:
		return
	integ[motori[_motore_di(1)]] = 0.0
	colpi_presi = maxi(colpi_presi, 1)       # da qui i suoi danni si contano a ogni passo


## la contraerea: schegge su poche parti a caso
func schegge(a: Aereo, punti: float, eventi: Eventi, caso: Caso) -> void:
	if not presente():
		return
	colpi_presi += 1                    # chi l'aveva già colpito resta l'ultimo: una scheggia non gli toglie l'abbattimento
	if intoccabile:
		return
	for k: int in 3:
		var i: int = mini(sagoma.quante - 1, int(caso.numero() * float(sagoma.quante)))
		if sagoma.parte[i] == Sagome.Parte.ABITACOLO:
			continue
		var prima: float = integ[i]
		integ[i] = maxf(minf(prima, pieni[i] * minimo), prima - punti * sconto * caso.tra(0.6, 1.4))
		if _perdona(a):
			_ultimo_avviso(i, prima)
		if prima > 0.0 and integ[i] <= 0.0:
			_stacca(a, i, eventi)
	aggiorna(a, eventi)


## ricalcola Menomazioni, stato e riassunto dallo stato delle parti
func aggiorna(a: Aereo, eventi: Eventi) -> void:
	if not presente():
		return
	var m: Menomazioni = a.menomazioni
	var ala_sx: float = 1.0
	var ala_dx: float = 1.0
	var alettoni: float = 1.0
	var coda: float = 1.0
	var equil: float = 1.0
	var timone: float = 1.0
	var ali_via: bool = false
	var coda_via: bool = false
	var fus: float = 1.0
	var strappi: float = 0.0
	for i: int in sagoma.quante:
		var f: float = integ[i] / pieni[i]
		if f >= 1.0:
			continue
		var p: int = sagoma.parte[i]
		var lato: int = sagoma.lato[i]
		var quota_ala: float = 1.0
		strappi += (1.0 - f) * 0.12
		if p == Sagome.Parte.ALA_RADICE:
			quota_ala = 0.55 + 0.45 * f if f > 0.0 else 0.0
			if f <= 0.0:
				ali_via = true
		elif p == Sagome.Parte.ALA_ESTERNA:
			quota_ala = 0.7 + 0.3 * f if f > 0.0 else 0.45
		elif p == Sagome.Parte.ALETTONE:
			alettoni -= 0.5 * (1.0 - f)
		elif p == Sagome.Parte.CODA:
			coda = minf(coda, 0.4 + 0.6 * f)
			if f <= 0.0 and lato != 0 and _manca(Sagome.Parte.CODA, -lato):
				coda_via = true
		elif p == Sagome.Parte.EQUILIBRATORE:
			equil -= 0.45 * (1.0 - f)
		elif p == Sagome.Parte.TIMONE:
			timone -= (1.0 - f) * (1.0 if lato == 0 else 0.5)
		elif p == Sagome.Parte.FUSOLIERA:
			fus = minf(fus, f)

		if lato > 0:
			ala_dx *= quota_ala
		else:
			ala_sx *= quota_ala

	var spinta: float = 0.0
	var motori_vivi: int = 0
	for k: int in motori.size():
		var r: float = _resa(motori[k]) * (1.0 - 0.75 * clampf((calore[k] - 0.3) / 0.7, 0.0, 1.0))
		if calore[k] >= 1.0:
			r = 0.0
		spinta += r
		if r > 0.0:
			motori_vivi += 1
		elif motori.size() > 1:
			motore_fermo = sagoma.lato[motori[k]]
	spinta /= float(maxi(1, motori.size()))
	if carburante <= 0.0:
		spinta = 0.0
		motori_vivi = 0

	# senza pilota l'aereo scivola piano da una parte e finisce in spirale
	if deriva > 0:
		ala_dx *= 0.9
	elif deriva < 0:
		ala_sx *= 0.9
	m.portanza_sx = ala_sx
	m.portanza_dx = ala_dx
	m.spinta = spinta
	m.rollio = clampf(alettoni, 0.05, 1.0)
	m.beccheggio = clampf(equil * coda, 0.05, 1.0)
	m.imbardata = clampf(timone * coda, 0.05, 1.0)
	m.resistenza = 1.0 + minf(strappi, 0.8)
	m.pilota = 0.0 if piloti_vivi <= 0 else (1.0 if pilota_tenace else salute_pilota)

	# stato
	var nuovo: Stato = Stato.VOLA
	if ali_via or fus <= 0.0:
		nuovo = Stato.SMEMBRATO
	elif coda_via or m.beccheggio <= 0.07:
		nuovo = Stato.VITE
	elif piloti_vivi <= 0:
		nuovo = Stato.SPIRALE
	elif motori_vivi == 0 or fuoco > 0.75:
		nuovo = Stato.CADUTA_FUMO
	elif absf(m.portanza_sx - m.portanza_dx) > 0.5:
		nuovo = Stato.VITE
	if stato != Stato.VOLA and nuovo == Stato.VOLA:
		nuovo = stato
	if nuovo != stato:
		stato = nuovo
		if not _annunciato:
			_perduto(a, nuovo, eventi)
	if stato == Stato.SMEMBRATO or stato == Stato.VITE:
		m.pilota = 0.0

	# riassunto per la grafica
	fiamma = fuoco
	var bianco: float = 0.0
	var grigio: float = 0.0
	var fuma: int = -1                       # la parte da cui esce: il motore messo peggio, o dove brucia
	var peggio: float = 0.0
	for k: int in motori.size():
		var bia: float = clampf(perdita_liquido[k] * 25.0, 0.0, 0.8) if liquido[k] > 0.0 else 0.0
		var gri: float = maxf(clampf(perdita_olio[k] * 25.0 + calore[k] * 0.6, 0.0, 0.85), (1.0 - frazione(motori[k])) * 0.7)
		bianco = maxf(bianco, bia)
		grigio = maxf(grigio, gri)
		if maxf(bia, gri) > peggio:
			peggio = maxf(bia, gri)
			fuma = motori[k]
	if fuoco > 0.0:
		fuma = fuoco_parte
	fumo = maxf(maxf(bianco, grigio), fuoco)
	if fuoco > 0.0:
		colore_fumo = Fumo.NERO
	elif grigio >= bianco and grigio > 0.05:
		colore_fumo = Fumo.OLIO
	elif bianco > 0.05:
		colore_fumo = Fumo.VAPORE
	else:
		colore_fumo = Fumo.NESSUNO
	var livello: int = 0 if fumo <= 0.05 else 1 + mini(2, int(fumo * 3.0))
	if livello != _livello_fumo:
		_livello_fumo = livello
		var dove: Vector3 = a.pos if fuma < 0 else a.pos + a.assetto * sagoma.centro(fuma)
		eventi.aggiungi(Eventi.Tipo.FUMO, dove, a.avanti(), a.vel, a.id, fumo, colore_fumo, 0 if fuma < 0 else sagoma.lato[fuma])


## urti fra aerei: sfere larghe, poi le parti come segmenti con un raggio, in 4 istanti del passo (moto relativo)
static func collisioni(aerei: Array[Aereo], dt: float, eventi: Eventi) -> void:
	# si guardano solo le coppie vicine lungo x: con 80 aerei il confronto di tutti con tutti costava 3 ms per passo
	var n: int = aerei.size()
	var fila: PackedInt64Array = PackedInt64Array()
	fila.resize(n)
	var raggio_max: float = 0.0
	for i: int in n:
		fila[i] = (int(floorf(aerei[i].pos.x * 16.0)) + 0x10000000) << 12 | i
		var di: Danni = aerei[i].danni as Danni
		if di != null:
			if not di.urtato.is_empty():
				di._passa_urto()
			raggio_max = maxf(raggio_max, di.sagoma.raggio)
	fila.sort()
	for s: int in n - 1:
		var p: int = fila[s] & 0xFFF
		var dp: Danni = aerei[p].danni as Danni
		if dp == null or not dp.presente() or aerei[p].a_terra:
			continue
		var fin_qui: float = aerei[p].pos.x + dp.sagoma.raggio + raggio_max + 900.0 * dt
		for k: int in range(s + 1, n):
			var q: int = fila[k] & 0xFFF
			if aerei[q].pos.x > fin_qui:
				break
			var a: Aereo = aerei[mini(p, q)]
			var b: Aereo = aerei[maxi(p, q)]
			var da: Danni = a.danni as Danni
			var db: Danni = b.danni as Danni
			if da == null or db == null or a.a_terra or b.a_terra or not da.presente() or not db.presente():
				continue
			var somma: float = da.sagoma.raggio + db.sagoma.raggio
			var r: Vector3 = b.pos - a.pos
			var rv: Vector3 = (b.vel - a.vel) * dt
			var limite: float = somma + rv.length()
			if r.length_squared() > limite * limite:
				continue
			for passo_n: int in 4:
				var dove: Vector3 = r - rv * (float(passo_n) / 4.0)
				if dove.length_squared() <= somma * somma and _tocca(a, b, dove, (b.vel - a.vel).length(), eventi):
					break


static func _tocca(a: Aereo, b: Aereo, scarto: Vector3, velocita: float, eventi: Eventi) -> bool:
	var da: Danni = a.danni as Danni
	var db: Danni = b.danni as Danni
	var inv: Quaternion = a.assetto.inverse()
	var q: Quaternion = inv * b.assetto
	var origine: Vector3 = inv * scarto
	var sa: Sagome.Sagoma = da.sagoma
	var sb: Sagome.Sagoma = db.sagoma
	for j: int in sb.quante:
		var pj: int = sb.parte[j]
		if pj == Sagome.Parte.MUNIZIONI or pj == Sagome.Parte.SERBATOIO or (db.parti_mancanti & (1 << j)) != 0:
			continue
		# la parte di b campionata in tre punti, con il suo raggio
		var raggio_b: float = 0.25 if sb.scatola[j] == 1 else sb.r[j]
		var e0: Vector3 = sb.a[j]
		var e1: Vector3 = sb.b[j]
		if sb.scatola[j] == 1:
			var h: Vector3 = sb.b[j]
			var asse: Vector3 = sb.basi[j].x * h.x
			if h.y > h.x and h.y > h.z:
				asse = sb.basi[j].y * h.y
			elif h.z > h.x:
				asse = sb.basi[j].z * h.z
			e0 = sb.a[j] - asse
			e1 = sb.a[j] + asse
		for k: int in 3:
			var p: Vector3 = origine + q * e0.lerp(e1, float(k) * 0.5)
			for i: int in sa.quante:
				var pi: int = sa.parte[i]
				if pi == Sagome.Parte.MUNIZIONI or pi == Sagome.Parte.SERBATOIO or (da.parti_mancanti & (1 << i)) != 0 \
						or (da.ammaccate & (1 << i)) != 0 and (db.ammaccate & (1 << j)) != 0:
					continue
				if sa.distanza(i, p) <= raggio_b:
					_urto(a, b, i, j, velocita, a.pos + a.assetto * p, eventi)
					return true
	return false


static func _urto(a: Aereo, b: Aereo, i: int, j: int, velocita: float, dove: Vector3, eventi: Eventi) -> void:
	var da: Danni = a.danni as Danni
	var db: Danni = b.danni as Danni
	var punti: float = velocita * velocita * 0.12 + 30.0
	# chi gioca col volo semplice: sfiorare un compagno è una botta, non la fine (22/12, op1-g1: seguendo la freccia sul capo gli si
	# finiva addosso e la missione era persa da sani); addosso a chi si insegue, piano, si resta appesi a un filo
	var amici: bool = a.squadra == b.squadra
	if amici and (da._perdona(a) or db._perdona(b)):
		punti = minf(punti, 30.0)
	var piano: bool = amici or velocita < URTO_PIANO
	if not da.urtato.has(b.id):
		eventi.aggiungi(Eventi.Tipo.COLLISIONE, dove, (b.pos - a.pos).normalized(), (a.vel + b.vel) * 0.5, a.id,
				clampf(velocita / 150.0, 0.1, 1.0), da.sagoma.parte[i], da.sagoma.lato[i], Eventi.Materiale.METALLO, b.id)
		da.urtato[b.id] = DURA_URTO
		db.urtato[a.id] = DURA_URTO
	da.ultimo_attaccante = b.id
	db.ultimo_attaccante = a.id
	if (da.ammaccate & (1 << i)) == 0:
		da.ammaccate |= 1 << i
		da._botta(a, i, punti, eventi, piano)
	if (db.ammaccate & (1 << j)) == 0:
		db.ammaccate |= 1 << j
		db._botta(b, j, punti, eventi, piano)


func _passa_urto() -> void:
	for id: int in urtato.keys():
		urtato[id] -= 1
		if urtato[id] <= 0:
			urtato.erase(id)
	if urtato.is_empty():
		ammaccate = 0


func _botta(a: Aereo, i: int, punti: float, eventi: Eventi, piano: bool = false) -> void:
	colpi_presi += 1
	if intoccabile:
		return
	var prima: float = integ[i]
	if sagoma.parte[i] == Sagome.Parte.ABITACOLO:
		if punti > 200.0 and minimo <= 0.0:
			piloti_vivi = 0
			salute_pilota = 0.0
	else:
		integ[i] = maxf(minf(prima, pieni[i] * minimo), prima - punti)
		if piano and _perdona(a):
			_ultimo_avviso(i, prima)
		if prima > 0.0 and integ[i] <= 0.0:
			_stacca(a, i, eventi)
	aggiorna(a, eventi)


func impronta(h: int) -> int:
	var v: PackedFloat64Array = PackedFloat64Array([float(stato), carburante, fuoco, salute_pilota,
			float(piloti_vivi), float(parti_mancanti), float(colpi_presi)])
	for k: int in motori.size():
		v.append(olio[k])
		v.append(liquido[k])
		v.append(calore[k])
	for i: int in sagoma.quante:
		v.append(integ[i])
		v.append(perdite[i])
	return Numeri.impronta(v, h)
