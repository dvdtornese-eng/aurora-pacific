extends "res://interfaccia/hud/pezzo.gd"
## I segni sulla scena: collimatore, punto d'anticipo, riquadri dei nemici con distanza e quota, segnetti, amici, frecce ai
## bordi per chi è fuori vista, e il posto dove andare. La forma dice da che parte sta (rombo avversario, quadrato amico, per aerei,
## navi e mezzi a terra; Davide, 23/12), il colore lo conferma (rosso nemico, blu nostro, mai giallo né verde; Davide, 24/12),
## la barretta, dello stesso colore, quanto gli resta; il nemico che la missione dice di colpire ha due trattini ai lati; il
## cerchio chiaro è chi non si sa ancora chi sia. Si ricalcolano a ogni fotogramma: di un
## mezzo che sparisce non resta niente. Pochi segni:
## - riquadro intero solo al bersaglio scelto, a chi ti attacca e all'obiettivo: mai più di quattro;
## - distanza e quota accanto ai riquadri, su una targhetta scura (si legge sulle nuvole come sul mare); dove i riquadri sono
##   vicini la scrive solo il più importante: la nave da colpire, il bersaglio, poi chi è più vicino;
## - agli altri una sagoma piccola che sfuma con la distanza; ciò che si traguarda (R12) ha la sagoma intera, anche lontano;
## - oltre tre chilometri niente, salvo bersaglio e obiettivo; bombe e batterie mai, le installazioni solo se vanno difese o colpite;
## - un riquadro che finisce sotto gli strumenti si attenua, un segno piccolo sparisce;
## - sotto i 400 metri sul bersaglio inseguito restano la sagoma sottile e la sua barra, senza scritte: si deve vedere l'aereo, i colpi
##   che gli arrivano (Davide, 22/12) e quanto lo si è rovinato (Davide, 23/12);
## - sul telefono e sul tablet (`pochi`) la metà di tutto: il riquadro al bersaglio, a un solo assalitore e alla nave da colpire, quattro
##   segnetti sopra e non addosso agli aerei, una freccia per i nemici e una per l'obiettivo, solo la distanza;
## - quattro trattini scattano attorno al collimatore quando un colpo entra, rossi e più grandi quando l'aereo va giù.

const Strumento := preload("res://interfaccia/hud/strumento.gd")

const PORTATA_MIRA: float = 1500.0     ## fin qui il nemico principale ha l'anticipo, e la freccia lo tiene quando esce dallo schermo
const PREDA_M: float = 600.0             ## più vicino di così sul muso è l'avversario con cui si sta combattendo
const CONO: float = 0.7                ## rad dal muso entro cui si sceglie il principale
const RAGGIO_MIRA: float = 6.0 + 2.6   ## m: entro questo scarto i colpi prendono un caccia
const ALFA_AMICO: float = 0.85          ## quanto resta pieno, almeno, il quadrato di un amico
const QUANTE_FRECCE: int = 3
const SOPRA_CHI_NON_SI_SA: float = 11.0  ## punti fra un aereo da riconoscere e il suo segno
const PORTATA_SEGNI: float = 3000.0    ## oltre, solo bersaglio e obiettivo
const INTERI: int = 4                  ## riquadri interi insieme
const INTERI_POCHI: int = 3            ## su telefono e tablet
const ASSALITORI: int = 2
const DIST_ATTACCO: float = 1200.0
const VIA_DA: float = 450.0            ## m: chi se ne va ed è più lontano di così si lascia andare
const DA_VICINO: float = 400.0         ## m: più vicino di così sul bersaglio non si disegna niente
const POCHI_SEGNETTI: int = 4          ## sullo schermo a tocco: nemici col segnetto, e metà amici
const FRECCE_OBIETTIVO: int = 2
const DURA_COLPO: float = 0.16         ## s: i trattini del colpo a segno
const DURA_ABBATTUTO: float = 0.55
const VICINE: float = 80.0             ## punti: più vicini di così, scrive uno solo
const AMMUCCHIATI: float = 18.0        ## punti: due segnetti uguali più vicini di così sono uno solo, quello del più vicino
const LARGA_SCRITTA: float = 64.0
const SPAZIO_FRECCIA: float = 30.0     ## punti fra il centro di una freccia e ciò che non deve toccare
const SOTTO_HUD: float = 0.3           ## quanto resta di un segno intero finito sotto uno strumento
const SCURO: Color = Color(0.02, 0.04, 0.05)
const LATO_LUOGO: float = 22.0
const PRIMO_LUOGO: int = -10           ## i posti non sono mezzi: id sotto zero
const PRIMO_FRONTE: int = -50         ## battaglia aperta: gli obiettivi facoltativi, ognuno con la sua lettera
const LATO_FRONTE: float = 15.0
const SOPRA_FRONTE: float = 34.0       ## punti fra la nave (o il posto) e la sua lettera
const SOPRA_BARRA: float = 18.0        ## punti fra la cima del segno di una nave, che ha la barra della vita, e la sua lettera
const RISERVA: int = -100              ## il posto della freccia di riserva
const MARCA: float = 9.0               ## punti: la misura di rombi e quadrati, una sola, vicino o lontano (Davide, 24/12)
const FILO: float = 0.7                ## spessore delle sagome: sottilissimo (Davide, 23, 24 e 25/12)
const FILO_FORTE: float = 1.0          ## il bersaglio
const FILO_SCORTA: float = 1.2         ## chi si scorta: stesso blu degli amici, si riconosce dal tratto
## i bordi sfumati: sotto il filo un'ombra larga e tenue (si legge sul mare come sulle nuvole) e un alone del suo colore
const OMBRA: float = 1.4               ## di quanto l'ombra è più larga del filo
const ALONE: float = 0.8
## e trasparenti (Davide, 25/12: i simboli si devono vedere appena, sopra viene l'aereo): quanto copre ogni passata
const VELO: float = 0.7                ## il filo del suo colore: sotto, sul mare scuro, non si trova più
const VELO_ALONE: float = 0.15
const VELO_OMBRA: float = 0.12
const CHIARO_AMICO: float = 0.3        ## il blu degli amici si schiarisce, se no sul mare blu sparisce
const MIRINO: float = 1.0              ## l'anello e le tacche di mira
const BARRE: int = 16                  ## cose a terra senza sagoma che mostrano la sola barretta, le più vicine
const BARRE_POCHE: int = 10            ## su telefono e tablet
const BARRE_FITTE: float = 14.0        ## punti: più vicine di così ne resta una
const BARRA_INTERA: float = 0.5        ## la barretta di chi è intero sta indietro, quella di chi è colpito si fa notare
const BARRA_COLPITA: float = 0.75
## Battaglia aperta: barre della salute sottili e piccole, piene e su fondo scuro. [larga, alta] in punti, per `taglia`: telefono, tablet, computer
const BARRA_APERTA: Array[Vector2] = [Vector2(20, 1), Vector2(22, 1), Vector2(26, 1)]
const BARRA_APERTA_NAVE: Array[Vector2] = [Vector2(28, 1), Vector2(32, 1), Vector2(38, 1)]
const BARRA_ORLO: float = 0.0          ## punti di fondo scuro attorno: nessuno, è lui che la faceva sembrare spessa
const NAVE_VICINA: float = 2000.0      ## m: più lontana, la barra della nave è come quella degli aerei: le flotte stanno strette
const BARRA_VELO: float = 0.95
const BARRA_FONDO: float = 0.6
const BARRE_LARGHE: Vector2 = Vector2(34, 20)   ## punti: cose a terra più vicine di così sullo schermo hanno una barra sola
const PORTATA_NAVI: float = 5000.0     ## m: fin qui una nave ha il suo segno e la sua barra
const SEGNO_A_TERRA: float = 2500.0    ## m: fin qui un bersaglio a terra ha anche il rombo, non la sola barra
const TARGA_VELO: float = 0.55         ## la targa con la lettera dell'obiettivo sta in mezzo agli aerei: si vede attraverso
const ADDOSSO: float = 12.0            ## punti: entro tanto dalle mie ali e dalla fusoliera niente barrette di terra
const CONO_SGUARDO: float = 0.12       ## rad attorno al muso: ciò che si sta traguardando ha sempre il suo segno (direttiva R12)
const SGUARDO_M: Array[float] = [5000.0, 9000.0, 4000.0]   ## m fin dove si traguarda un aereo, una nave, qualcosa a terra
const MUTO_S: float = 2.0              ## s senza un segno da seguire prima che compaia la riserva: un buco fra due segni non la chiama

static var SENZA_ARMI: Armi.Arma = Armi.Arma.new()   ## chi non ha armi fisse ha comunque un mirino

enum Genere { AEREO, NAVE, TERRA }      ## che cos'è: decide solo fin dove si traguarda
enum Forma { CERCHIO, ROMBO, QUADRATO }  ## rombo avversario, quadrato amico (Davide, 23/12); cerchio: non si sa ancora chi sia
const ROMBO_LARGO: float = 1.15          ## il rombo, a pari raggio, sembra più piccolo del quadrato
const QUADRATO_STRETTO: float = 0.88     ## e il quadrato più grande
enum Specie { RIQUADRO, PUNTO, AMICO, FRECCIA, MIRA, ANTICIPO, OBIETTIVO, OBIETTIVO_FUORI, LUOGO, CODA, FRONTE, BARRA }


## chi mi sta in coda e spara (Davide, 23/12, come in Ace Combat): un segno sul bordo, dalla parte dove sta
const NOME_ALTO: float = 13.0      ## la riga del nome sopra la targhetta di un asso
const CODA_DIST: float = 700.0       ## m: più lontano i suoi colpi non arrivano
const CODA_DIETRO: float = 0.35      ## coseno: oltre una decina di gradi dietro il mio traverso
const CODA_MIRA: float = 0.93        ## coseno: il suo muso è su di me entro una ventina di gradi
const CODA_RESTA: float = 1.2        ## s dopo l'ultima raffica: fra una e l'altra il segno non sfarfalla


class Segno extends RefCounted:
	var specie: int = 0
	var id: int = -1
	var p: Vector2 = Vector2.ZERO      ## punti
	var lato: float = 0.0
	var angolo: float = 0.0
	var dist: float = 0.0
	var quota: float = 0.0
	var scarto: float = 0.0            ## quota sua meno la mia
	var scritta: bool = false
	var dove: Vector2 = Vector2.ZERO   ## dove sta la scritta rispetto al segno
	var nave: bool = false
	var forma: int = Forma.CERCHIO
	var vita: float = -1.0             ## 0..1 quanto le resta; -1 = senza barra
	var coperta: bool = false          ## la sua barra finirebbe sopra quella di uno più importante: non si disegna
	var grande: bool = false           ## un amico che si sta traguardando: sagoma intera e non il segnetto
	var gregario: bool = false         ## il tuo gregario: una punta sopra il suo segno, e non si toglie mai
	var ingaggiato: bool = false       ## il bersaglio che il gregario sta attaccando per tuo ordine: quattro angoli del suo colore
	var da_colpire: bool = false       ## il nemico che la missione dice di colpire: stesso rosso, con due trattini ai lati
	var alta: float = 27.0             ## della scritta: distanza e quota, o solo la distanza per ciò che sta fermo sul mare o a terra
	var colore: Color = Color.WHITE
	var acceso: bool = false           ## anticipo: mira giusta
	var alfa: float = 1.0              ## sfuma con la distanza e sotto gli strumenti
	var alfa_scritta: float = 1.0
	var lettera: String = ""           ## di un obiettivo facoltativo


var segni: Array[Segno] = []           ## riusati di fotogramma in fotogramma
var quanti: int = 0
var occupati: Array[Rect2] = []        ## gli elementi dell'HUD, in punti: niente scritte sopra
var occupati_tondi: Array[bool] = []   ## quali di quelli sono cerchi
var pollice: Rect2 = Rect2()           ## il cerchio della leva mentre un dito la tiene: lì sotto una freccia non la vede nessuno
var striscia: Rect2 = Rect2()          ## la frase della radio adesso a schermo: le frecce non ci vanno sotto
var bersaglio: int = -1                ## id del nemico principale
var preso: int = -1                    ## id di chi sta nella presa del mirino (`Presa`), -1 = nessuno
var preda: int = -1                    ## l'ultimo nemico avuto da vicino sul muso: uscito dallo schermo, la prima freccia resta su di lui
var scelto: int = -1
var asso: int = -1                 ## id dell'asso nemico di questa missione: la sua targhetta ha il nome
var asso_nome: String = ""                   ## id di chi gioca ha scelto coi due tocchi sull'occhio: riquadro e prima freccia sono suoi
var cloche: Vector2 = Vector2.ZERO
var obiettivi: PackedInt32Array = []   ## id dei mezzi da segnare
var luoghi: PackedVector3Array = []    ## posti dove andare, in metri del mondo
var fronti: Array[Dictionary] = []     ## battaglia aperta: { id, lettera, pos, nemico, dist } di ogni obiettivo facoltativo (Obiettivi.guarda_fronti)
var fronte: String = ""                ## l'id di quello di cui si parla: il suo segno è pieno, gli altri più leggeri
var riserva: Dictionary = {}           ## { id, pos } da indicare se da un po' non c'è niente da seguire (Obiettivi.riserva)
var rifornimento: Dictionary = {}      ## { id, pos } della casa dove fare benzina: c'è solo in riserva, e si indica sempre
var muto: float = 0.0                  ## s da quando sullo schermo non c'è un segno da seguire
var difesi: PackedInt32Array = []      ## installazioni da difendere
var suolo_m: float = 0.0               ## terreno scritto nella missione (vedi `suolo_sotto`)
var aperta: bool = false               ## Battaglia aperta: barre grandi, bersagli a terra col rombo, quote in piedi
var pochi: bool = false                ## schermo a tocco: lo spazio è poco e si guarda il cielo
var taglia: int = 0                    ## 0 telefono, 1 tablet, 2 computer: la decide l'HUD, come i raggi della carta
var senza_frecce: bool = false         ## bussola e carta guaste: niente frecce verso ciò che non si vede
var _spari: Dictionary[int, float] = {}  ## id -> secondi che gli restano da «sta sparando»
var _colpo: float = 0.0                ## secondi che restano ai trattini del colpo a segno
var _abbattuto: bool = false           ## quelli rossi: è andato giù
var _dist_mira: float = 300.0
var _colore_mira: Color = CREMA
var _scritte: Dictionary[int, Array] = {}   ## id -> [distanza, quota, testo distanza, testo quota]
var _vuoto: bool = true
var _figure: Dictionary[StringName, TelaHud.Figura] = {}
var _libera: Rect2 = Rect2()       ## la zona di mezzo senza elementi: lì non serve controllarli uno per uno
var _libera_di: Array[Rect2] = []
var _messe: Array[Rect2] = []
var _molli: Array[Rect2] = []


## la quota da cui si misura l'altezza in un punto: il terreno dove c'è, il mare altrimenti. Se il mondo non ha ancora la
## mappa del teatro vale il terreno scritto nella missione, per chi ci sta sopra [approssimato]
static func suolo_sotto(p: Partita, pos: Vector3, della_missione: float) -> float:
	if p.mondo.mappa.is_empty() and della_missione > 0.0 and pos.y >= della_missione - 3.0:
		return della_missione
	return p.mondo.quota_suolo(pos.x, pos.z)


## quanto resta a un mezzo, da 1 (intero) a 0: ciò che il nucleo usa davvero per abbatterlo, affondarlo o farlo cadere
static func vita(m: Mezzo) -> float:
	if m is Aereo:
		return clampf((m as Aereo).salute, 0.0, 1.0)
	if m is Nave:
		return clampf((m as Nave).integrita, 0.0, 1.0)
	if not m is Installazione:
		return -1.0
	var x: Installazione = m as Installazione
	var preso: float = float(x.colpi) / maxf(1.0, x.bombe_per_cadere)
	if x.raffiche_per_cadere > 0:
		preso = maxf(preso, float(x.raffiche) / x.raffiche_per_cadere)
	if x is Veicolo and Schiera.SCHEDE.has((x as Veicolo).cosa):
		preso = maxf(preso, 1.0 - float((x as Veicolo).tenuta) / float(Schiera.SCHEDE[(x as Veicolo).cosa]["tenuta"]))
	return clampf(1.0 - preso, 0.0, 1.0)


static func genere(m: Mezzo) -> int:
	return Genere.AEREO if m is Aereo else (Genere.NAVE if m is Nave else Genere.TERRA)


## la forma dice da che parte sta, per aerei, navi e mezzi a terra, anche a chi non distingue i colori
static func forma(m: Mezzo, io: Mezzo) -> int:
	if m.visto_come == &"ignoto":
		return Forma.CERCHIO
	return Forma.ROMBO if m.pare_nemico(io) else Forma.QUADRATO


## chi sta su un ponte di volo non ha un segno suo: basta quello della nave, se no la copre a chi appontando la guarda
static func _sul_ponte(m: Mezzo) -> bool:
	return m is Aereo and (m as Aereo).a_terra and (m as Aereo).modello is Rullaggio and ((m as Aereo).modello as Rullaggio).ponte.nave != null


## che cosa si sta traguardando: il mezzo più vicino al muso, anche lontano o fuori da quelli della missione (R12)
func _traguardato(partita: Partita, io: Aereo, muso: Vector3) -> Mezzo:
	var meglio: Mezzo = null
	var scarto: float = CONO_SGUARDO
	for lista: Array in [partita.aerei, partita.navi, partita.altri]:
		for m: Mezzo in lista:
			var v: Vector3 = m.pos - io.pos
			var d: float = v.length()
			# prima la distanza: scarta quasi tutto senza altre domande (9000 = la portata più lunga di SGUARDO_M)
			if d > 9000.0 or d < 1.0 or m == io or not m.vivo or m is Ordigno or m.visto_come == &"niente" or _sul_ponte(m) or d > SGUARDO_M[genere(m)]:
				continue
			var a: float = muso.angle_to(v / d)
			if a < scarto:
				scarto = a
				meglio = m
	return meglio


## bombe, siluri, batterie e aerei su una portaerei non si segnano mai; le installazioni solo se la missione dice di difenderle o di colpirle
func segnabile(m: Mezzo) -> bool:
	if m is Ordigno or m is Batteria or m.visto_come == &"niente":
		return false
	if _sul_ponte(m):
		return false
	return not m is Installazione or difesi.has(m.id) or obiettivi.has(m.id)


## un caccia o un mitragliere nemico che ha preso di mira il giocatore, gli è vicino e gli punta il muso addosso
func ha_sparato(id: int) -> void:
	_spari[id] = CODA_RESTA


## dietro di me, col muso su di me e abbastanza vicino da prendermi
static func in_coda(a: Aereo, io: Aereo) -> bool:
	var v: Vector3 = a.pos - io.pos
	var d: float = v.length()
	if a.squadra == io.squadra or d > CODA_DIST or d < 1.0:
		return false
	return io.avanti().dot(v / d) < -CODA_DIETRO and a.avanti().dot(-v / d) > CODA_MIRA


static func mi_attacca(a: Aereo, io: Aereo) -> bool:
	if a.squadra == io.squadra or a.intento.bersaglio != io.id:
		return false
	var v: Vector3 = io.pos - a.pos
	var d: float = v.length()
	return d < DIST_ATTACCO and (d < 1.0 or a.avanti().dot(v / d) > 0.5)


## Un nemico che ha finito e torna a casa. Il 22/12 il cerchio dell'anticipo restava su uno Zero senza più colpi, veloce quanto chi gioca:
## chi lo seguiva finiva fuori dalla zona e la missione era «abbandonata» (op3-m2)
static func se_ne_va(p: Partita, a: Aereo) -> bool:
	if not p is Battaglia or not a.pare_nemico(p.giocatore):
		return false
	var g: GruppoMissione = (p as Battaglia).gruppi.get((p as Battaglia).gruppo_di(a.id))
	# chi ha sganciato e poi riceve l'ordine di attaccare non se ne sta andando: op8-s1, i due Zero «tornano» e restavano senza segno (22/12)
	return g != null and (g.via or g.finito.has(a.id) and g.compito.get("tipo", "") != "attacca")


static func sfuma(d: float) -> float:
	return clampf(remap(d, 600.0, PORTATA_SEGNI, 1.0, 0.4), 0.4, 1.0)


func _segno(specie: int, id: int, p: Vector2) -> Segno:
	if quanti == segni.size():
		segni.append(Segno.new())
	var s: Segno = segni[quanti]
	quanti += 1
	s.specie = specie
	s.id = id
	s.p = p
	s.scritta = false
	s.nave = false
	s.forma = Forma.CERCHIO
	s.vita = -1.0
	s.coperta = false
	s.grande = false
	s.gregario = false
	s.ingaggiato = false
	s.da_colpire = false
	s.acceso = false
	s.alfa = 1.0
	return s


## un colpo del giocatore è entrato (o ha buttato giù il bersaglio): si vede subito, attorno al collimatore
func a_segno(abbattuto: bool) -> void:
	if _colpo > 0.0 and _abbattuto and not abbattuto:
		return
	_abbattuto = abbattuto
	_colpo = DURA_ABBATTUTO if abbattuto else DURA_COLPO


func azzera() -> void:
	muto = 0.0
	riserva = {}
	fronti = []
	fronte = ""
	rifornimento = {}
	quanti = 0
	_colpo = 0.0
	bersaglio = -1
	preda = -1
	obiettivi.clear()
	luoghi.clear()
	difesi.clear()
	senza_frecce = false
	_scritte.clear()
	queue_redraw()


## dove sta in scena: la vista (già morbida fra due passi) se c'è, altrimenti la posizione della simulazione
func _in_scena(m: Mezzo, scena: ScenaVolo) -> Vector3:
	if scena != null and scena.viste.has(m.id):
		return scena.viste[m.id].global_position
	return Mondo.in_scena(m.pos)


func _schermo(camera: Camera3D, p: Vector3) -> Vector2:
	return camera.unproject_position(p) / k


func aggiorna(partita: Partita, camera: Camera3D, scena: ScenaVolo, sicura: Rect2, delta: float) -> void:
	quanti = 0
	bersaglio = -1
	_colpo = maxf(0.0, _colpo - delta)
	for id: int in _spari.keys():
		_spari[id] -= delta
		if _spari[id] <= 0.0:
			_spari.erase(id)
	var io: Aereo = partita.giocatore if partita != null else null
	if io == null or camera == null or partita.finita:
		if not _vuoto:
			_vuoto = true
			queue_redraw()
		return
	var qui: Vector3 = _in_scena(io, scena)
	var muso: Vector3 = io.avanti()
	if scena != null and scena.viste.has(io.id):
		muso = -scena.viste[io.id].global_basis.z
	var occhio: Transform3D = camera.global_transform.affine_inverse()
	var schermo: Rect2 = Rect2(Vector2.ZERO, dim()).grow(-14.0)
	var dentro: Rect2 = sicura.grow(-6.0)
	if occupati != _libera_di:
		_libera_di = occupati.duplicate()
		_libera = zona_libera(dentro, occupati)
	var principale: Mezzo = null
	var migliore: float = INF
	var colore_nemico: Color = TemaUI.nemico()     # una lettura delle impostazioni, non una a mezzo
	var colore_amico: Color = TemaUI.amico()
	var tutti: Array = []          # [distanza, mezzo, posizione in scena]
	var mio: int = -1              # il gregario che risponde agli ordini, e chi sta attaccando per te
	var sua_preda: int = -1
	if partita is Battaglia:
		var b: Battaglia = partita
		var chi: Array[GruppoMissione] = Ordini.gregari(b)
		if not chi.is_empty():
			var a: Aereo = Ordini.vicino(b, chi)
			mio = a.id
			sua_preda = Ordini.preda(b, b.gruppi[b.gruppo_di(a.id)])
	# chi sta nel cerchio del mirino è il bersaglio (dalla torretta, chi tiene il mitragliere)
	preso = -1
	if partita is Battaglia and io.vivo:
		var b: Battaglia = partita
		preso = b.postazioni.preso if b.postazioni.attivo > 0 else b.presa.chi
	var assalitori: Array = []
	var di_missione: Array = []
	var lasciati: Dictionary[int, bool] = {}      # nemici che se ne vanno: un puntino sbiadito, né cerchio né freccia
	for lista: Array in [partita.aerei, partita.navi, partita.altri]:
		for m: Mezzo in lista:
			if m is Batteria or m is Ordigno or m == io or not m.vivo or not segnabile(m):     # le armi delle navi: centinaia, mai segnate
				continue
			var mio_obiettivo: bool = obiettivi.has(m.id)
			# chi è ben oltre la portata non costa nemmeno il calcolo della posizione sullo schermo
			if not mio_obiettivo and m.id != scelto and io.pos.distance_squared_to(m.pos) > pow(_portata(m) + 100.0, 2.0):
				continue
			var p: Vector3 = _in_scena(m, scena)
			var v: Vector3 = p - qui
			var d: float = v.length()
			var voce: Array = [d, m, p]
			tutti.append(voce)
			if mio_obiettivo:
				di_missione.append(voce)
			if not m.pare_nemico(io) or not m is Aereo:
				continue
			if d > VIA_DA and not mio_obiettivo and m.id != scelto and se_ne_va(partita, m as Aereo):
				lasciati[m.id] = true
				if m.id == preso:
					preso = -1
				continue
			if d < PORTATA_MIRA and d > 1.0:
				var a: float = muso.angle_to(v / d)
				var voto: float = -1.0 if m.id == preso else a + d / 4000.0
				if a < CONO and voto < migliore and io.vivo:
					migliore = voto
					principale = m
			if mi_attacca(m as Aereo, io):
				assalitori.append(voce)
	var guardato: Mezzo = _traguardato(partita, io, muso) if io.vivo else null
	if guardato != null and not tutti.any(func(x: Array) -> bool: return x[1] == guardato):
		var qua: Vector3 = _in_scena(guardato, scena)
		tutti.append([(qua - qui).length(), guardato, qua])
	# chi ha il riquadro intero: il bersaglio, quello che si traguarda, chi attacca, l'obiettivo, in quest'ordine
	var interi: PackedInt32Array = []
	if principale != null:
		interi.append(principale.id)
	if scelto >= 0 and not interi.has(scelto):
		interi.append(scelto)
	var tetto: int = INTERI_POCHI if pochi else INTERI
	assalitori.sort_custom(_piu_vicino)
	for i: int in mini(assalitori.size(), 1 if pochi else ASSALITORI):
		if not interi.has((assalitori[i][1] as Mezzo).id):
			interi.append((assalitori[i][1] as Mezzo).id)
	di_missione.sort_custom(_piu_vicino)
	var fermo: int = -1            # la nave o il bersaglio a terra più vicino fra quelli da colpire: uno solo
	for voce: Array in di_missione:
		var m: Mezzo = voce[1]
		if interi.size() >= tetto or not m.pare_nemico(io) or interi.has(m.id) or (pochi and m is Aereo):
			continue
		if not m is Aereo:
			if fermo >= 0:
				continue
			fermo = m.id
		interi.append(m.id)
	# ciò che si traguarda ha il riquadro intero se non c'è già un aereo bersaglio (se no ha la sua sagoma, sotto) e c'è posto
	if guardato != null and guardato.pare_nemico(io) and (principale == null or not guardato is Aereo) and not interi.has(guardato.id) and interi.size() < tetto:
		interi.append(guardato.id)

	var riquadri: Array[Segno] = []
	var fuori: Array = []
	var ignoti: PackedVector3Array = []    # chi ha già il suo rombo sopra: il posto della missione non lo copre con l'anello
	var segnetti: int = 0
	var amici: int = 0
	tutti.sort_custom(_piu_vicino)     # il posto va ai più vicini
	for voce: Array in tutti:
		var d: float = voce[0]
		var m: Mezzo = voce[1]
		var p: Vector3 = voce[2]
		var nemico: bool = m.pare_nemico(io)
		var intero: bool = interi.has(m.id)
		var mio_obiettivo: bool = obiettivi.has(m.id)
		if d > _portata(m) and not intero and not mio_obiettivo and m != guardato:
			continue
		var davanti: bool = not camera.is_position_behind(p)
		var s2: Vector2 = _schermo(camera, p) if davanti else Vector2.ZERO
		if davanti and schermo.has_point(s2):
			var s: Segno
			if nemico and intero:
				s = _segno(Specie.RIQUADRO, m.id, s2)
				s.lato = MARCA * 2.0
				s.colore = colore_nemico
				s.da_colpire = mio_obiettivo
				s.quota = m.pos.y - suolo_sotto(partita, m.pos, suolo_m)
				s.scarto = m.pos.y - io.pos.y
				# addosso a chi si insegue niente scritte: restano la sagoma, più leggera, e la sua barra
				if m == principale and d < DA_VICINO:
					s.alfa = 0.75
				else:
					riquadri.append(s)
			elif nemico:
				segnetti += int(m is Aereo)
				if pochi and m is Aereo and segnetti > POCHI_SEGNETTI and m.id != sua_preda:
					continue
				s = _segno(Specie.PUNTO, m.id, s2)
				s.grande = m == guardato
				s.lato = MARCA * 2.0
				s.colore = colore_nemico
				s.da_colpire = mio_obiettivo
				s.alfa = 1.0 if mio_obiettivo or s.grande else (0.4 if lasciati.has(m.id) else sfuma(d))
			elif m.visto_come == &"ignoto":                  # sopra e non addosso: è proprio lui che si deve guardare per capire chi è
				ignoti.append(m.pos)
				var mezza: float = clampf(_schermo(camera, p + camera.global_basis.x * 7.0).distance_to(s2), 0.0, 24.0) if m is Aereo else 0.0
				s = _segno(Specie.PUNTO, m.id, s2 + Vector2.UP * (mezza + SOPRA_CHI_NON_SI_SA))
				s.grande = m == guardato
				s.lato = MARCA * 2.0
				s.colore = CREMA      # né rosso né blu finché non si sa chi è
			else:
				amici += int(m is Aereo)
				if pochi and m is Aereo and amici > POCHI_SEGNETTI / 2 and m != guardato and m.id != mio:
					continue
				s = _segno(Specie.AMICO, m.id, s2)
				s.gregario = m.id == mio
				s.grande = m == guardato
				s.lato = MARCA * 2.0
				s.colore = colore_amico
				s.alfa = 1.0 if s.grande else maxf(ALFA_AMICO, sfuma(d))      # il blu sul blu del cielo e del mare non deve svanire
			s.ingaggiato = m.id == sua_preda
			s.forma = forma(m, io)
			s.vita = vita(m)
			s.nave = m is Nave
			s.alta = 27.0 if m is Aereo and not pochi else 14.0
			if m.id == asso:
				s.alta += NOME_ALTO
			s.dist = d
		elif nemico and not senza_frecce and not mio_obiettivo and not lasciati.has(m.id):
			fuori.append([d, m.id, _verso(occhio, p)])

	_sfoltisci(riquadri)
	var alle_spalle: Dictionary[int, bool] = _in_coda(partita, io, scena, occhio, dentro)

	# le frecce: i nemici fuori vista più vicini; davanti a tutti chi si stava combattendo, e davanti ancora chi è stato scelto.
	# Senza, in mezzo a tanti la freccia salta al più vicino e l'avversario si perde
	if principale != null and principale.pos.distance_squared_to(io.pos) < PREDA_M * PREDA_M:
		preda = principale.id
	var regole: Variant = partita.get(&"regole")
	fuori.sort_custom(_piu_vicino)
	if regole is Dictionary and bool((regole as Dictionary).get("sensazioni", false)):
		# il duellante della battaglia, quando c'è, vale più dell'ultimo passato sul muso
		var duellante: int = (partita as Battaglia).vicino.primo if partita is Battaglia else -1
		_in_testa(fuori, duellante if duellante >= 0 else preda, PORTATA_MIRA)
	_in_testa(fuori, scelto, INF)
	var angoli: PackedFloat32Array = PackedFloat32Array()
	for f: Array in fuori:
		if angoli.size() >= (1 if pochi else QUANTE_FRECCE):
			break
		var a: float = f[2]
		if alle_spalle.has(f[1]) or _gia_li(angoli, a):
			continue
		angoli.append(a)
		var s: Segno = _segno(Specie.FRECCIA, f[1], _sul_bordo(a, dentro))
		s.angolo = a
		s.dist = f[0]
		s.colore = colore_nemico
		s.lato = 1.25 if angoli.size() == 1 else 1.0
	_obiettivi(io, camera, dentro, occhio, di_missione, interi, riquadri, principale, ignoti)
	_fronti(camera, dentro, occhio)
	_barre(partita, io, camera, scena, schermo, colore_nemico, colore_amico)
	muto = 0.0 if _c_e_da_seguire(lasciati) else muto + delta
	if muto > MUTO_S and riserva.has("pos"):
		_di_riserva(riserva, io, camera, dentro, occhio, riquadri)
	if rifornimento.has("pos"):
		_di_riserva(rifornimento, io, camera, dentro, occhio, riquadri)
	_attenua()
	if aperta:
		_sfoltisci_barre()
	# collimatore e anticipo: prima delle scritte, che se possono gli stanno fuori
	var reticolo: Rect2 = Rect2()
	var alla_torretta: Battaglia = partita as Battaglia
	if alla_torretta != null and alla_torretta.postazioni.attivo > 0:
		reticolo = _mira_torretta(alla_torretta, io, camera, scena)
	elif io.vivo and not io.a_terra:
		reticolo = _mira(partita, io, principale, camera, scena, qui, muso, delta)
	_scrivi_accanto(riquadri, dentro, reticolo, fermo)
	_dimentica()
	_vuoto = quanti == 0
	queue_redraw()


## porta in testa a `fuori` ([distanza, id, …]) il mezzo `id`, se c'è e non è oltre `entro` metri
static func _in_testa(fuori: Array, id: int, entro: float) -> void:
	for i: int in fuori.size():
		if fuori[i][1] == id and fuori[i][0] <= entro:
			fuori.push_front(fuori.pop_at(i))
			return


## ciò che sta a terra senza una sagoma sua (cannoni, mezzi, edifici, mezzi da sbarco) ha la sola barretta: quanto gli resta si vede
## su tutto (Davide, 25/12). Di una batteria a bordo risponde la barra della nave
func _barre(partita: Partita, io: Aereo, camera: Camera3D, scena: ScenaVolo, schermo: Rect2, rosso: Color, blu: Color) -> void:
	var vicine: Array = []
	for m: Mezzo in partita.altri:
		if not m is Installazione or not m.vivo or m.visto_come == &"niente" or segnabile(m) or (m is Batteria and (m as Batteria).a_bordo != null):
			continue
		var d2: float = io.pos.distance_squared_to(m.pos)
		if d2 <= PORTATA_SEGNI * PORTATA_SEGNI:
			vicine.append([sqrt(d2), m])
	vicine.sort_custom(_piu_vicino)
	if aperta:                         # i posti sono pochi: prima ciò che si può colpire, poi le cose nostre
		vicine = vicine.filter(func(v: Array) -> bool: return v[1].pare_nemico(io)) + vicine.filter(func(v: Array) -> bool: return not v[1].pare_nemico(io))
	var gia: Dictionary[int, bool] = {}
	for i: int in quanti:
		gia[segni[i].id] = true
	var messe: PackedVector2Array = []
	var ali: PackedVector2Array = _mie_ali(io, camera, scena)
	for voce: Array in vicine:
		if messe.size() >= (BARRE_POCHE if pochi else BARRE):
			break
		var m: Mezzo = voce[1]
		var p: Vector3 = _in_scena(m, scena)
		if gia.has(m.id) or camera.is_position_behind(p):
			continue
		var s2: Vector2 = _schermo(camera, p)
		if not schermo.has_point(s2) or _addosso(s2 + Vector2.UP * (MARCA + 5.0), ali) or Array(messe).any(_troppo_vicine.bind(s2)):
			continue
		messe.append(s2)
		var s: Segno = _segno(Specie.BARRA, m.id, s2)
		s.lato = MARCA * 2.0
		s.forma = forma(m, io)
		s.vita = vita(m)
		s.colore = CREMA if m.visto_come == &"ignoto" else (rosso if m.pare_nemico(io) else blu)
		s.dist = voce[0]
		s.grande = aperta and voce[0] < SEGNO_A_TERRA and s.colore == rosso
		s.alfa = maxf(ALFA_AMICO, sfuma(voce[0]))     # è un filo di pochi punti: se sbiadisce non c'è più


func _troppo_vicine(a: Vector2, b: Vector2) -> bool:
	if aperta:
		return absf(a.x - b.x) < BARRE_LARGHE.x and absf(a.y - b.y) < BARRE_LARGHE.y
	return a.distance_squared_to(b) < BARRE_FITTE * BARRE_FITTE


## fin dove si segna un mezzo
func _portata(m: Mezzo) -> float:
	return PORTATA_NAVI if aperta and m is Nave else PORTATA_SEGNI


## le ali e la fusoliera del mio aereo sullo schermo, a due punti per volta: una barretta di terra lì sopra gli resterebbe scritta addosso
func _mie_ali(io: Aereo, camera: Camera3D, scena: ScenaVolo) -> PackedVector2Array:
	var qui: Vector3 = _in_scena(io, scena)
	if camera.is_position_behind(qui):
		return PackedVector2Array()
	var vista: VistaMezzo = scena.viste.get(io.id) if scena != null else null
	var basi: Basis = vista.global_basis.orthonormalized() if vista != null else Basis(io.assetto)
	var mis: Vector3 = vista.misure() if vista != null else Vector3(12.0, 4.0, 10.0)
	var punti: PackedVector2Array = []
	for mezza: Vector3 in [basi.x * mis.x / 2.0, basi.z * mis.z / 2.0]:
		punti.append(_schermo(camera, qui - mezza))
		punti.append(_schermo(camera, qui + mezza))
	return punti


static func _addosso(p: Vector2, ali: PackedVector2Array) -> bool:
	for i: int in range(0, ali.size(), 2):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, ali[i], ali[i + 1])) < ADDOSSO:
			return true
	return false


## chi spara da dietro: il più vicino (su computer i due più vicini). Il segno sta nella metà bassa del bordo: al centro se è dritto
## in coda, verso il lato da cui viene. Torna chi lo ha, che così non ha anche la freccia
func _in_coda(partita: Partita, io: Aereo, scena: ScenaVolo, occhio: Transform3D, dentro: Rect2) -> Dictionary[int, bool]:
	var presi: Dictionary[int, bool] = {}
	if _spari.is_empty() or not io.vivo or io.a_terra or senza_frecce:
		return presi
	var chi: Array = []
	for a: Aereo in partita.aerei:
		if _spari.has(a.id) and a.vivo and a.pare_nemico(io) and in_coda(a, io):
			chi.append([io.pos.distance_squared_to(a.pos), a])
	chi.sort_custom(_piu_vicino)
	for i: int in mini(chi.size(), 1 if pochi else 2):
		var a: Aereo = chi[i][1]
		var l: Vector3 = occhio * _in_scena(a, scena)
		var lato: float = atan2(l.x, maxf(l.z, 0.0))          # 0 dritto in coda, positivo a destra
		var angolo: float = atan2(cos(lato), sin(lato))
		var s: Segno = _segno(Specie.CODA, a.id, _sul_bordo(angolo, dentro))
		s.angolo = angolo
		s.colore = TemaUI.nemico()
		presi[a.id] = true
	return presi


## una formazione lontana è un mucchio di segni uno sull'altro: dove se ne vedrebbero due attaccati ne resta uno, e dentro un riquadro
## nessuno. Avvicinandosi si separano da soli
func _sfoltisci(riquadri: Array[Segno]) -> void:
	var tenuti: int = 0
	for i: int in quanti:
		var s: Segno = segni[i]
		if (s.specie == Specie.PUNTO or s.specie == Specie.AMICO and not s.grande) and not s.gregario and not s.ingaggiato \
				and _doppione(s, tenuti, riquadri):
			continue
		segni[i] = segni[tenuti]
		segni[tenuti] = s
		tenuti += 1
	quanti = tenuti


func _doppione(s: Segno, tenuti: int, riquadri: Array[Segno]) -> bool:
	if aperta and s.vita >= 0.0 and s.vita < 0.999:
		return false                   # chi è già colpito tiene il suo segno: quanto gli resta serve
	for r: Segno in riquadri:
		if maxf(absf(r.p.x - s.p.x), absf(r.p.y - s.p.y)) < r.lato * 0.5 + 4.0:
			return true
	for i: int in tenuti:
		var t: Segno = segni[i]
		if t.specie == s.specie and t.nave == s.nave and t.colore == s.colore and t.da_colpire == s.da_colpire and t.p.distance_squared_to(s.p) < AMMUCCHIATI * AMMUCCHIATI:
			return true
	return false


static func _piu_vicino(a: Array, b: Array) -> bool:
	return a[0] < b[0]


## l'angolo sullo schermo verso un punto fuori vista
static func _verso(occhio: Transform3D, p: Vector3) -> float:
	var l: Vector3 = occhio * p
	var v: Vector2 = Vector2(l.x, -l.y)
	return v.angle() if v.length() > 0.001 else PI / 2.0


static func _gia_li(angoli: PackedFloat32Array, a: float) -> bool:
	for altro: float in angoli:
		if absf(angle_difference(a, altro)) < 0.4:
			return true
	return false


## il segno sugli obiettivi, del colore di chi è: sopra quelli col riquadro (e sugli amici da coprire), e per i due più vicini fuori
## vista una freccia al bordo (se ancora si può). Lo stesso per i posti: un anello con la distanza
func _obiettivi(io: Aereo, camera: Camera3D, dentro: Rect2, occhio: Transform3D, di_missione: Array, interi: PackedInt32Array, riquadri: Array[Segno],
		principale: Mezzo, ignoti: PackedVector3Array) -> void:
	var angoli: PackedFloat32Array = PackedFloat32Array()
	var amici: int = 0
	# col tocco, se uno da colpire (o da proteggere) si vede già, la freccia per gli altri della stessa specie è di troppo
	var si_vede: Dictionary[bool, bool] = {}
	if pochi:
		for voce: Array in di_missione:
			if not camera.is_position_behind(voce[2]) and dentro.has_point(_schermo(camera, voce[2])):
				si_vede[(voce[1] as Mezzo).pare_nemico(io)] = true
	for voce: Array in di_missione:
		var m: Mezzo = voce[1]
		var p: Vector3 = voce[2]
		var davanti: bool = not camera.is_position_behind(p)
		var s2: Vector2 = _schermo(camera, p) if davanti else Vector2.ZERO
		if davanti and dentro.has_point(s2):
			if not m.pare_nemico(io):
				amici += 1
				if amici > 2:
					continue
			elif not interi.has(m.id) or (m == principale and voce[0] < DA_VICINO):
				continue
			var s: Segno = _segno(Specie.OBIETTIVO, m.id, s2)
			s.lato = MARCA * 2.0
			s.dist = voce[0]
			s.forma = forma(m, io)
			s.vita = vita(m)
			s.nave = m is Nave
			s.colore = _di_chi(m, io)
			s.da_colpire = m.pare_nemico(io)
		elif fronti.is_empty() and not si_vede.has(m.pare_nemico(io)):      # la lettera di un obiettivo facoltativo dice già da che parte è
			_fuori_vista(m.id, voce[0], _verso(occhio, p), dentro, angoli, _di_chi(m, io))
	for i: int in luoghi.size():
		var p: Vector3 = Mondo.in_scena(luoghi[i])
		var d: float = io.pos.distance_to(luoghi[i])
		var s2: Vector2 = _schermo(camera, p) if not camera.is_position_behind(p) else Vector2.INF
		if s2.is_finite() and dentro.has_point(s2):
			if _segnato(ignoti, luoghi[i]):
				continue
			var s: Segno = _segno(Specie.LUOGO, PRIMO_LUOGO - i, s2)
			s.lato = LATO_LUOGO
			s.dist = d
			s.colore = AMBRA
			s.alta = 14.0
			riquadri.append(s)
		else:
			_fuori_vista(PRIMO_LUOGO - i, d, _verso(occhio, p), dentro, angoli, AMBRA)


## gli obiettivi facoltativi: una lettera sopra ognuno, con la distanza; fuori vista sta sul bordo con la punta verso dove andare
func _fronti(camera: Camera3D, dentro: Rect2, occhio: Transform3D) -> void:
	var angoli: PackedFloat32Array = []
	var ordine: Array[Dictionary] = fronti.duplicate()
	ordine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] == fronte or (b["id"] != fronte and a["dist"] < b["dist"]))
	for f: Dictionary in ordine:
		var p: Vector3 = Mondo.in_scena(f["pos"])
		var s2: Vector2 = _schermo(camera, p) if not camera.is_position_behind(p) else Vector2.INF
		var s: Segno
		# sopra la sagoma e la barra di chi ce l'ha già, che ha anche la distanza sotto: qui non si riscrive
		var sotto: Segno = null
		for i: int in quanti:
			if segni[i].specie in [Specie.RIQUADRO, Specie.OBIETTIVO] and segni[i].p.distance_to(s2) < 6.0:
				sotto = segni[i]
		var su: Vector2 = Vector2(0, SOPRA_FRONTE if sotto == null else _cima(sotto.forma, MARCA) + SOPRA_BARRA)
		if s2.is_finite() and dentro.has_point(s2 - su) and dentro.has_point(s2):
			s = _segno(Specie.FRONTE, PRIMO_FRONTE - (f["lettera"] as String).unicode_at(0), s2 - su)
			s.scritta = true
			s.grande = sotto != null
		else:
			var a: float = _verso(occhio, p)
			if senza_frecce or _gia_li(angoli, a):
				continue
			angoli.append(a)
			s = _segno(Specie.FRONTE, PRIMO_FRONTE - (f["lettera"] as String).unicode_at(0), _sul_bordo(a, dentro))
			s.angolo = a
		s.lato = LATO_FRONTE
		s.lettera = f["lettera"]
		s.dist = f["dist"]
		s.colore = TemaUI.nemico() if f["nemico"] else TemaUI.amico()
		s.alfa = 0.95 if f["id"] == fronte else 0.6


func _c_e_da_seguire(lasciati: Dictionary[int, bool]) -> bool:
	for i: int in quanti:
		if segni[i].specie not in [Specie.AMICO, Specie.MIRA, Specie.BARRA] and not lasciati.has(segni[i].id):
			return true
	return false


## un segno solo, con la distanza: il posto o l'aereo a cui andare
func _di_riserva(chi: Dictionary, io: Aereo, camera: Camera3D, dentro: Rect2, occhio: Transform3D, riquadri: Array[Segno]) -> void:
	var p: Vector3 = Mondo.in_scena(chi["pos"])
	var d: float = io.pos.distance_to(chi["pos"])
	var s2: Vector2 = _schermo(camera, p) if not camera.is_position_behind(p) else Vector2.INF
	if s2.is_finite() and dentro.has_point(s2):
		var s: Segno = _segno(Specie.LUOGO, chi["id"], s2)
		s.lato = LATO_LUOGO
		s.dist = d
		s.colore = AMBRA
		s.alta = 14.0
		riquadri.append(s)
	else:
		_fuori_vista(chi["id"], d, _verso(occhio, p), dentro, PackedFloat32Array(), AMBRA)


## in quel posto c'è uno sconosciuto che ha già il suo segno (il posto si rilegge qualche volta al secondo: basta che sia vicino)
static func _segnato(ignoti: PackedVector3Array, posto: Vector3) -> bool:
	for p: Vector3 in ignoti:
		if p.distance_squared_to(posto) < 150.0 * 150.0:
			return true
	return false


## il colore dice da che parte sta: rosso i nemici, blu gli amici, chiaro chi non si sa. Mai giallo o verde (Davide, 24/12)
static func _di_chi(m: Mezzo, io: Mezzo) -> Color:
	if m.visto_come == &"ignoto":
		return CREMA
	return TemaUI.nemico() if m.pare_nemico(io) else TemaUI.amico()


func _fuori_vista(id: int, d: float, angolo: float, dentro: Rect2, angoli: PackedFloat32Array, colore: Color) -> void:
	if senza_frecce or angoli.size() >= (1 if pochi else FRECCE_OBIETTIVO) or _gia_li(angoli, angolo):
		return
	angoli.append(angolo)
	var s: Segno = _segno(Specie.OBIETTIVO_FUORI, id, _sul_bordo(angolo, dentro))
	s.angolo = angolo
	s.dist = d
	s.colore = colore


## l'ingombro di un segno che sta sul mezzo, in punti
static func ingombro(s: Segno) -> Rect2:
	match s.specie:
		Specie.RIQUADRO, Specie.LUOGO, Specie.AMICO, Specie.OBIETTIVO, Specie.PUNTO, Specie.FRONTE, Specie.BARRA:
			return Rect2(s.p - Vector2(s.lato, s.lato) / 2.0, Vector2(s.lato, s.lato))
	return Rect2()


## un rettangolo di `dentro` che non tocca nessun elemento: per ogni elemento si taglia il lato che costa meno
static func zona_libera(dentro: Rect2, elementi: Array[Rect2]) -> Rect2:
	var z: Rect2 = dentro
	for o: Rect2 in elementi:
		if not z.intersects(o):
			continue
		var tagli: Array[Rect2] = [
			Rect2(z.position, Vector2(z.size.x, o.position.y - z.position.y)), Rect2(z.position, Vector2(o.position.x - z.position.x, z.size.y)),
			Rect2(z.position.x, o.end.y, z.size.x, z.end.y - o.end.y), Rect2(o.end.x, z.position.y, z.end.x - o.end.x, z.size.y)]
		var meglio: Rect2 = Rect2()
		for t: Rect2 in tagli:
			if t.size.x > 0.0 and t.size.y > 0.0 and t.get_area() > meglio.get_area():
				meglio = t
		z = meglio
	return z


## se il riquadro tocca uno degli elementi dell'HUD (i tondi per quello che sono)
func coperto(r: Rect2) -> bool:
	if _libera.encloses(r):
		return false
	for i: int in occupati.size():
		var o: Rect2 = occupati[i]
		if not o.intersects(r):
			continue
		if not occupati_tondi[i]:
			return true
		var c: Vector2 = o.get_center()
		if c.clamp(r.position, r.end).distance_to(c) < o.size.x / 2.0:
			return true
	return false


func _attenua() -> void:
	for i: int in quanti:
		var s: Segno = segni[i]
		if s.specie == Specie.FRECCIA or s.specie == Specie.OBIETTIVO_FUORI or (s.specie == Specie.FRONTE and not s.scritta) or not coperto(ingombro(s)):
			continue
		s.alfa = s.alfa * SOTTO_HUD if s.specie in [Specie.RIQUADRO, Specie.OBIETTIVO, Specie.LUOGO] else 0.0


## la distanza accanto ai riquadri interi: sotto; se lì c'è altro, sopra, a destra o a sinistra. Fra riquadri vicini la scrive
## solo il più importante: `fermo` (la nave o la cosa a terra da colpire), il bersaglio, poi il più vicino
func _scrivi_accanto(riquadri: Array[Segno], dentro: Rect2, reticolo: Rect2, fermo: int) -> void:
	riquadri.sort_custom(func(a: Segno, b: Segno) -> bool:
		var ra: int = 0 if a.id == fermo else (1 if a.id == bersaglio else 2)
		var rb: int = 0 if b.id == fermo else (1 if b.id == bersaglio else 2)
		return ra < rb or (ra == rb and a.dist < b.dist))
	_messe.clear()
	for i: int in quanti:
		if segni[i].specie in [Specie.RIQUADRO, Specie.OBIETTIVO, Specie.LUOGO]:
			_messe.append(ingombro(segni[i]))
	# su tablet e computer le barre sono più grandi: nemmeno su quelle si scrive (sul telefono resta com'era)
	if aperta and taglia > 0:
		for i: int in quanti:
			var b: Segno = segni[i]
			if b.vita >= 0.0 and not b.coperta and b.alfa > 0.0 and b.specie in [Specie.RIQUADRO, Specie.PUNTO, Specie.AMICO, Specie.OBIETTIVO, Specie.BARRA]:
				_messe.append(_dove_barra(b, _cima(b.forma, MARCA)).grow(1.0))
	# gli ostacoli «morbidi», da scansare se si può: il collimatore e i segnetti
	_molli.clear()
	_molli.append(reticolo)
	for i: int in quanti:
		if segni[i].specie == Specie.PUNTO:
			_molli.append(Rect2(segni[i].p - Vector2(5, 5), Vector2(10, 10)))
	for n: int in riquadri.size():
		var s: Segno = riquadri[n]
		var da_solo: bool = true
		for prima: int in n:
			da_solo = da_solo and not (riquadri[prima].scritta and riquadri[prima].p.distance_to(s.p) < VICINE)
		if not da_solo:
			continue
		var sotto: float = s.lato / 2.0 + 3.0
		var alta: float = s.alta
		var posti: Array[Vector2] = [Vector2(0, sotto), Vector2(0, -sotto - alta - (8.0 if s.id == asso else 0.0)), Vector2(sotto + 36.0, -alta / 2.0), Vector2(-sotto - 36.0, -alta / 2.0)]
		# chi sta dentro il collimatore scrive sopra o sotto l'anello, non attraverso
		if reticolo.has_point(s.p):
			posti.append(Vector2(0, reticolo.position.y - s.p.y - alta - 2.0))
			posti.append(Vector2(0, reticolo.end.y - s.p.y + 2.0))
		s.scritta = true
		s.dove = posti[0]
		s.alfa_scritta = 0.0           # se non c'è un posto libero non si scrive: mezza targhetta sotto uno strumento non si legge
		# due giri: il primo fuori anche dagli ostacoli morbidi, il secondo si accontenta
		for giro: int in posti.size() * 2:
			var q: Vector2 = posti[giro % posti.size()]
			var r: Rect2 = Rect2(s.p.x + q.x - LARGA_SCRITTA / 2.0, s.p.y + q.y, LARGA_SCRITTA, alta)
			if (giro >= posti.size() or _sgombro(r)) and _libero(r, dentro):
				s.dove = q
				s.alfa_scritta = 1.0
				_messe.append(r)
				break


func _sgombro(r: Rect2) -> bool:
	for o: Rect2 in _molli:
		if o.intersects(r):
			return false
	return true


func _libero(r: Rect2, dentro: Rect2) -> bool:
	if not dentro.encloses(r) or coperto(r):
		return false
	for o: Rect2 in _messe:
		if o.intersects(r):
			return false
	return true


## il punto della freccia: su un'ellisse dentro l'area sicura, ritirata finché non scansa gli elementi dell'HUD
func _sul_bordo(angolo: float, dentro: Rect2) -> Vector2:
	var c: Vector2 = dim() / 2.0
	var raggi: Vector2 = Vector2(minf(c.x - dentro.position.x, dentro.end.x - c.x), minf(c.y - dentro.position.y, dentro.end.y - c.y)) - Vector2(22, 26)
	var t: float = 1.0
	var p: Vector2 = c
	while t > 0.3:
		p = c + Vector2(cos(angolo), sin(angolo)) * raggi * t
		var q: Rect2 = Rect2(p, Vector2.ZERO).grow(SPAZIO_FRECCIA)
		if not coperto(q) and not striscia.intersects(q) and not _sotto_il_pollice(p):
			break
		t -= 0.05
	return p


func _sotto_il_pollice(p: Vector2) -> bool:
	return pollice.has_area() and p.distance_to(pollice.get_center()) < pollice.size.x / 2.0 + SPAZIO_FRECCIA / 2.0


## l'arma con cui si mira: quella che fa più danno al secondo fra chi ha ancora colpi. Nello Zero sono i 20 mm finché durano
static func gruppo_che_conta(io: Aereo) -> Armi.Gruppo:
	var meglio: Armi.Gruppo = null
	var quanto: float = 0.0
	var d: Danni = io.danni as Danni
	if d != null and d.armamento != null:
		for g: Armi.Gruppo in d.armamento.gruppi:
			var fa: float = g.arma.danno * g.arma.cadenza_vera * g.bocche.size()
			if g.colpi > 0 and fa > quanto:
				meglio = g
				quanto = fa
	return meglio


## dove portare il mirino perché i colpi arrivino insieme al nemico: conta quanto corre quell'arma (i 20 mm dello Zero un terzo
## meno di una Browning), l'aria che la frena come in `Balistica`, la caduta, e la velocità dell'aereo, che in virata non va dove
## guarda il muso
static func punto_di_tiro(io: Aereo, qui: Vector3, p: Vector3, vel: Vector3) -> Vector3:
	var g: Armi.Gruppo = gruppo_che_conta(io)
	var arma: Armi.Arma = g.arma if g != null else SENZA_ARMI
	var freno: float = arma.resistenza_tesa * MondoSim.densita_relativa(io.pos.y)
	var meta: Vector3 = p - qui
	var tiro: Vector3 = meta
	for giro: int in 5:
		var verso: Vector3 = meta.normalized()
		var spinta: float = verso.dot(io.vel)
		var parte: float = spinta + sqrt(maxf(1.0, arma.velocita * arma.velocita - io.vel.length_squared() + spinta * spinta))
		var t: float = minf((exp(freno * meta.length()) - 1.0) / (freno * parte), arma.vita)
		tiro = verso * parte - io.vel
		meta = p + vel * t - qui
	return qui + tiro.normalized() * qui.distance_to(p)


func _mira(partita: Partita, io: Aereo, principale: Mezzo, camera: Camera3D, scena: ScenaVolo, qui: Vector3, muso: Vector3, delta: float) -> Rect2:
	var voluta: float = 300.0
	var anticipo: Vector3 = Vector3.ZERO
	var dentro: bool = false
	if principale != null:
		bersaglio = principale.id
		var p: Vector3 = _in_scena(principale, scena)
		voluta = qui.distance_to(p)
		anticipo = punto_di_tiro(io, qui, p, principale.vel)
		var lungo: float = (anticipo - qui).dot(muso)
		dentro = lungo > 0.0 and ((anticipo - qui) - muso * lungo).length() < RAGGIO_MIRA
	_dist_mira += (clampf(voluta, 100.0, PORTATA_MIRA) - _dist_mira) * (1.0 - exp(-delta * 6.0))
	var centro: Vector3 = qui + muso * _dist_mira
	if camera.is_position_behind(centro):
		return Rect2()
	# rosso solo col muso davvero sull'anticipo
	_colore_mira = AMBRA if principale != null and voluta < 600.0 else CREMA
	if dentro:
		_colore_mira = TemaUI.ROSSO
	var m: Segno = _segno(Specie.MIRA, -1, _schermo(camera, centro))
	m.acceso = dentro
	m.colore = _colore_mira
	if principale != null and not camera.is_position_behind(anticipo):
		var a: Segno = _segno(Specie.ANTICIPO, principale.id, _schermo(camera, anticipo))
		a.acceso = dentro
		a.colore = TemaUI.nemico()
	return Rect2(m.p, Vector2.ZERO).grow(28.0)


## alla torretta il mirino sta dove puntano le canne, al centro della vista; chi è nel mirino lo accende, e il puntino dice dove
## mirare per prenderlo. Al traguardo di puntamento non c'è: lì vale il cerchio di caduta (`Caduta`)
func _mira_torretta(b: Battaglia, io: Aereo, camera: Camera3D, scena: ScenaVolo) -> Rect2:
	var posto: Postazioni.Posto = b.postazioni.posto()
	if posto == null or posto.torretta < 0 or not io.vivo:
		return Rect2()
	var centro: Vector3 = camera.global_position + b.postazioni.direzione(io) * PORTATA_MIRA
	if camera.is_position_behind(centro):
		return Rect2()
	_colore_mira = TemaUI.ROSSO if preso >= 0 else CREMA
	var m: Segno = _segno(Specie.MIRA, -1, _schermo(camera, centro))
	m.acceso = preso >= 0
	m.colore = _colore_mira
	var t: Armi.Torretta = (io.danni as Danni).armamento.torrette[posto.torretta]
	for a: Aereo in b.aerei:
		if a.id != preso or not a.vivo:
			continue
		bersaglio = a.id
		var qui: Vector3 = _in_scena(a, scena)
		var la: Vector3 = Armi.versore_di_tiro(io.pos + io.assetto * t.pos, a.pos, a.vel, io.vel, t.arma, true)
		var punto: Vector3 = camera.global_position + la * camera.global_position.distance_to(qui)
		if not camera.is_position_behind(punto):
			var s: Segno = _segno(Specie.ANTICIPO, a.id, _schermo(camera, punto))
			s.acceso = true
			s.colore = TemaUI.nemico()
	return Rect2(m.p, Vector2.ZERO).grow(28.0)


func _dimentica() -> void:
	if _scritte.is_empty():
		return
	var vivi: Dictionary[int, bool] = {}
	for i: int in quanti:
		vivi[segni[i].id] = true
	for id: int in _scritte.keys():
		if not vivi.has(id):
			_scritte.erase(id)


static func distanza(d: float) -> String:
	if d < 1000.0:
		return "%d M" % maxi(10, roundi(d / 10.0) * 10)
	return "%.1f KM" % (d / 1000.0)


# ---------------------------------------------------------------- le figure, disegnate una volta sola

func _rombo(r: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, -r), Vector2(r, 0), Vector2(0, r), Vector2(-r, 0)])


## un segno di poche righe: `che` dice quale; il pieno è bianco (si tinge), il bordo scuro
func _figura(che: StringName) -> TelaHud.Figura:
	var f: TelaHud.Figura = _figure.get(che)
	if f == null:
		f = figura("segno|" + che, _riquadro_figura(che), func(p: Control) -> void: _disegna_figura(p, che))
		_figure[che] = f
	return f


## il contorno di un rombo di raggio `r`
func _rombo_figura(r: float, spesso: float) -> TelaHud.Figura:
	return figura("rombo|%.1f|%.1f" % [r, spesso], Rect2(-r - 3.0, -r - 3.0, r * 2.0 + 6.0, r * 2.0 + 6.0), func(p: Control) -> void:
		var chiuso: PackedVector2Array = _rombo(r)
		chiuso.append(chiuso[0])
		chiuso.append(chiuso[1])
		p.call(&"spezzata", chiuso, Color.WHITE, spesso))


## quanto posto serve a ogni figura, in punti attorno al suo centro: l'immagine dell'HUD non ne spreca
static func _riquadro_figura(che: StringName) -> Rect2:
	match che:
		&"arco":
			return Rect2(35, -16, 10, 32)
		&"freccia", &"obiettivo_cerchio":
			return Rect2(-20, -20, 40, 40)
		&"coda":
			return Rect2(-18, -22, 40, 44)
	return Rect2(-13, -13, 26, 26)


func _disegna_figura(p: Control, che: StringName) -> void:
	match che:
		&"obiettivo_cerchio":
			p.call(&"anello", Vector2.ZERO, 13.0, Color(SCURO, 0.55), 2.8)
			p.call(&"anello", Vector2.ZERO, 13.0, Color.WHITE, 1.4)
		&"obiettivo_punta":
			p.call(&"poli", PackedVector2Array([Vector2(8, 0), Vector2(-4, -6), Vector2(-1, 0), Vector2(-4, 6)]), Color.WHITE, Color(SCURO, 0.85), 1.0)
		&"freccia":
			p.call(&"poli", PackedVector2Array([Vector2(13, 0), Vector2(-6, -9), Vector2(-2, 0), Vector2(-6, 9)]), Color.WHITE, Color(SCURO, 0.85), 1.2)
		&"arco":
			p.call(&"arco", Vector2.ZERO, 40.0, -0.3, 0.3, Color.WHITE, 1.2)
		&"coda":
			# due punte una dietro l'altra: non si confonde con la freccia dei nemici fuori vista
			for x: float in [-9.0, 4.0]:
				p.call(&"poli", PackedVector2Array([Vector2(x, -17), Vector2(x + 13, 0), Vector2(x, 17), Vector2(x - 4, 14), Vector2(x + 6, 0),
					Vector2(x - 4, -14)]), Color.WHITE, Color(SCURO, 0.9), 1.4)
		&"su", &"giu":
			var v: float = -3.5 if che == &"su" else 3.5
			p.call(&"poli", PackedVector2Array([Vector2(0, v), Vector2(-3.5, -v), Vector2(3.5, -v)]), CREMA, Color(0, 0, 0, 0.8))


func cataloga() -> void:
	_figure.clear()
	for che: StringName in [&"obiettivo_cerchio", &"obiettivo_punta", &"freccia", &"arco", &"su", &"giu", &"coda"]:
		_figura(che)
	for w: float in [FILO, MIRINO, 1.4, FILO_FORTE, FILO_SCORTA, 2.2, 2.4]:
		for spesso: float in [w, w + 1.0, w + 1.2, w + 1.4, w + 1.8, w + ALONE, w + OMBRA]:
			tela.linea(spesso, false)
			tela.linea(spesso, true)
	for w: float in [4.0, 3.2, 5.0]:
		tela.linea(w, false)
	for w: float in [FILO, FILO_FORTE, FILO_SCORTA]:
		for largo: float in [w, w + ALONE, w + OMBRA]:
			anello_figura(MARCA, largo)
			_rombo_figura(MARCA * ROMBO_LARGO, largo)
	anello_figura(24.0, MIRINO)
	anello_figura(24.0, MIRINO + 1.2)
	for raggio: float in [2.9, 2.4, 2.3, 1.7, 1.5, 1.4]:
		tondo_figura(raggio)
	tela.bianco()
	cifre(11, "0123456789 .MK")
	cifre(10, "0123456789 .KM-")
	cifre(11, "ABCD")                  # gli obiettivi della battaglia aperta
	for a: Dictionary in AssiNemici.tutti().values():
		cifre(11, a["nome"])          # le lettere dei nomi degli assi, pronte prima che servano


## quanto sale sopra il centro la sagoma di raggio `r`: la barra sta subito sopra
static func _cima(come: int, r: float) -> float:
	return r * ROMBO_LARGO if come == Forma.ROMBO else r


## rombo avversario, quadrato amico, cerchio chi non si sa: un filo sottile dai bordi sfumati (Davide, 24/12), così sotto si vede
## l'aereo e non solo il segno. Tre passate, dalla più larga e tenue: l'ombra, l'alone del suo colore, il filo
func _sagoma(p: Vector2, come: int, r: float, col: Color, spesso: float) -> void:
	for passata: Array in [[spesso + OMBRA, Color(SCURO, VELO_OMBRA * col.a)], [spesso + ALONE, Color(col, VELO_ALONE * col.a)], [spesso, Color(col, VELO * col.a)]]:
		var largo: float = passata[0]
		var tinta: Color = passata[1]
		match come:
			Forma.QUADRATO:
				var q: float = r * QUADRATO_STRETTO
				cornice(Rect2(p - Vector2(q, q), Vector2(q, q) * 2.0), tinta, largo)
			Forma.ROMBO:
				timbro(_rombo_figura(r * ROMBO_LARGO, largo), p, tinta)
			_:
				cerchio_vuoto(p, r, tinta, largo)


## chi la missione dice di colpire ha due trattini ai lati del rombo: si riconosce dalla forma, non dal colore, e il centro resta libero
func _trattini_di_lato(s: Segno, tinta: Color) -> void:
	if not s.da_colpire:
		return
	for verso: float in [-1.0, 1.0]:
		var da: Vector2 = s.p + Vector2(verso * (MARCA * ROMBO_LARGO + 2.0), 0)
		tratto(da, da + Vector2(verso * 4.0, 0), Color(SCURO, VELO_OMBRA * tinta.a), FILO_FORTE + OMBRA)
		tratto(da, da + Vector2(verso * 4.0, 0), Color(tinta, VELO * tinta.a), FILO_FORTE)


## la barretta di quanto gli resta, sopra la sagoma: un filo, lungo uguale per tutti, del colore di chi è (rossa i nemici, blu gli amici)
func _barra_vita(s: Segno, r: float, tinta: Color) -> void:
	var p: Vector2 = s.p
	var resta: float = s.vita
	if resta < 0.0 or s.coperta:
		return
	if aperta:
		var q: Rect2 = _dove_barra(s, r)
		# lontana o vicina si legge uguale; sotto uno strumento sbiadisce col suo segno
		var a: float = tinta.a if tinta.a <= SOTTO_HUD else maxf(tinta.a, ALFA_AMICO)
		barra(q.grow(BARRA_ORLO), Color(0, 0, 0, BARRA_FONDO * a))
		barra(Rect2(q.position, Vector2(maxf(1.5, q.size.x * resta), q.size.y)), Color(tinta, BARRA_VELO * a))
		return
	var larga: float = MARCA * 1.6
	var b: Rect2 = Rect2(p.x - larga / 2.0, p.y - r - 5.0, larga, 1.0)
	barra(b.grow(0.4), Color(0, 0, 0, 0.25 * tinta.a))
	var pieno: float = BARRA_INTERA if resta >= 0.999 else BARRA_COLPITA
	barra(Rect2(b.position, Vector2(maxf(1.0, larga * resta), b.size.y)), Color(tinta, pieno * tinta.a))


func _dove_barra(s: Segno, r: float) -> Rect2:
	var m: Vector2 = (BARRA_APERTA_NAVE if s.nave and s.dist < NAVE_VICINA else BARRA_APERTA)[taglia]
	return Rect2(s.p.x - m.x / 2.0, s.p.y - r - 4.0 - m.y, m.x, m.y)


## in una flotta lontana le barre una sull'altra diventano una striscia rossa sola: resta quella che conta di più, cioè il bersaglio,
## poi chi è già colpito, poi il più vicino
func _sfoltisci_barre() -> void:
	var chi: Array[Segno] = []
	for i: int in quanti:
		var s: Segno = segni[i]
		var doppio: bool = (s.specie == Specie.OBIETTIVO and _nemico_segnato(s.id)) or (s.specie == Specie.AMICO and obiettivi.has(s.id))
		if s.vita >= 0.0 and s.alfa > 0.0 and not doppio and s.specie in [Specie.RIQUADRO, Specie.PUNTO, Specie.AMICO, Specie.OBIETTIVO, Specie.BARRA]:
			chi.append(s)
	chi.sort_custom(func(a: Segno, b: Segno) -> bool:
		var pa: int = 0 if a.id == bersaglio else (1 if a.vita < 0.999 else 2)
		var pb: int = 0 if b.id == bersaglio else (1 if b.vita < 0.999 else 2)
		return pa < pb or (pa == pb and a.dist < b.dist))
	var messe: Array[Rect2] = []
	for s: Segno in chi:
		var q: Rect2 = _dove_barra(s, _cima(s.forma, MARCA)).grow(1.5)
		for o: Rect2 in messe:
			s.coperta = s.coperta or o.intersects(q)
		if not s.coperta:
			messe.append(q)


## la distanza scritta di un segno, rifatta solo quando cambia
func _metri(s: Segno) -> String:
	var c: Array = _scritte.get_or_add(s.id, [-1, -1, "", ""])
	var d: int = roundi(s.dist / 100.0)
	if c[0] != d:
		c[0] = d
		c[2] = distanza(d * 100.0)
	return c[2]


## la targhetta accanto al riquadro: distanza, e quota con il triangolo (su = più alto di me, giù = più basso). Il filo a
## sinistra ha il colore del segno; i numeri sono sempre chiari su scuro
func _etichetta(s: Segno, centro: Vector2, alfa: float) -> void:
	var c: Array = _scritte.get_or_add(s.id, [-1, -1, "", ""])
	var d: int = roundi(s.dist / 10.0)
	var q: int = roundi(s.quota * Strumento.PIEDI / 100.0) if aperta else roundi(s.quota / 10.0)
	if c[0] != d:
		c[0] = d
		c[2] = distanza(s.dist)
	if c[1] != q:
		c[1] = q
		c[3] = str(q * (100 if aperta else 10))
	var due: bool = s.alta > 20.0
	if s.id == asso:
		due = s.alta - NOME_ALTO > 20.0
		numero(asso_nome, centro + Vector2(0, 6), 11, Color(CREMA, alfa))      # a lettere dell'atlante, come i numeri
		centro.y += NOME_ALTO
	numero(c[2], centro + Vector2(0, 7), 11, Color(CREMA, 0.92 * alfa))
	if not due:
		return
	var l: float = tela.largo_cifre(c[3], cifre(10)) / k
	numero(c[3], centro + Vector2(5, 19), 10, Color(CREMA, 0.8 * alfa))
	var t: Vector2 = centro + Vector2(5 - l / 2.0 - 7.0, 19)
	if absf(s.scarto) < 50.0:
		barra(Rect2(t - Vector2(3, 0.75), Vector2(6, 1.5)), Color(CREMA, 0.8 * alfa))
	else:
		timbro(_figura(&"su" if s.scarto > 0.0 else &"giu"), t, Color(1, 1, 1, alfa))


## un tratto scuro sotto e uno colorato sopra: si legge sul cielo chiaro come sul mare
func _doppio(a: Vector2, b: Vector2, col: Color, spesso: float, buio: float = 0.7, attorno: float = 1.8) -> void:
	tratto(a, b, Color(SCURO, buio * col.a), spesso + attorno)
	tratto(a, b, col, spesso)


## l'obiettivo è un nemico che ha già la sua sagoma: non se ne disegna un'altra
func _nemico_segnato(id: int) -> bool:
	for i: int in quanti:
		if segni[i].specie == Specie.RIQUADRO and segni[i].id == id:
			return true
	return false


## i trattini del colpo a segno: partono larghi e si stringono spegnendosi
func _trattini(p: Vector2) -> void:
	var t: float = _colpo / (DURA_ABBATTUTO if _abbattuto else DURA_COLPO)
	var da: float = (13.0 if _abbattuto else 9.0) + 5.0 * t
	var lunghi: float = 13.0 if _abbattuto else 8.0
	var col: Color = Color(TemaUI.ROSSO if _abbattuto else Color.WHITE, minf(1.0, t * 2.0))
	for i: int in 4:
		var v: Vector2 = Vector2.from_angle(PI * 0.25 + i * PI * 0.5)
		_doppio(p + v * da, p + v * (da + lunghi), col, 3.2 if _abbattuto else 2.2)


func _draw() -> void:
	for i: int in quanti:
		var s: Segno = segni[i]
		if s.alfa <= 0.0:
			continue
		var p: Vector2 = s.p
		# sagoma e barra degli amici si schiariscono, se no il blu sul mare blu sparisce
		var tinta: Color = Color(s.colore.lightened(CHIARO_AMICO) if s.forma == Forma.QUADRATO else s.colore, s.alfa)
		if s.gregario:                     # la punta che distingue il tuo gregario dagli altri amici
			var q: Vector2 = p + Vector2(0, -s.lato / 2.0 - 19.0)
			tratto(q + Vector2(-7, -5), q, Color(tinta, VELO * tinta.a), FILO_FORTE)
			tratto(q, q + Vector2(7, -5), Color(tinta, VELO * tinta.a), FILO_FORTE)
		if s.ingaggiato:                   # «attacca quello»: quattro angoli del colore degli amici
			var mezzo_lato: float = maxf(s.lato / 2.0, 7.0) + 6.0
			var blu: Color = Color(TemaUI.amico(), VELO)
			for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var angolo: Vector2 = p + v * mezzo_lato
				tratto(angolo, angolo - Vector2(v.x * 6.0, 0), blu, FILO_FORTE)
				tratto(angolo, angolo - Vector2(0, v.y * 6.0), blu, FILO_FORTE)
		match s.specie:
			Specie.RIQUADRO:
				_sagoma(p, s.forma, MARCA, tinta, FILO_FORTE if s.id == bersaglio else FILO)
				_trattini_di_lato(s, tinta)
				_barra_vita(s, _cima(s.forma, MARCA), tinta)
				if s.scritta and s.alfa_scritta > 0.0:
					_etichetta(s, p + s.dove, s.alfa_scritta)
			Specie.PUNTO:
				_sagoma(p, s.forma, MARCA, tinta, FILO)
				_trattini_di_lato(s, tinta)
				_barra_vita(s, _cima(s.forma, MARCA), tinta)
			Specie.OBIETTIVO:
				# un bersaglio nemico ha già il suo rombo coi trattini; chi si scorta ha il quadrato blu col tratto più forte
				if not _nemico_segnato(s.id):
					_sagoma(p, s.forma, MARCA, tinta, FILO if s.da_colpire else FILO_SCORTA)
					_trattini_di_lato(s, tinta)
					_barra_vita(s, _cima(s.forma, MARCA), tinta)
			Specie.LUOGO:
				cerchio_vuoto(p, 9.0, Color(SCURO, 0.55 * s.alfa), FILO + 1.4)
				cerchio_vuoto(p, 9.0, Color(AMBRA, s.alfa), FILO)
				tondo_pieno(p, 1.7, Color(AMBRA, s.alfa))
				if s.scritta and s.alfa_scritta > 0.0:
					_etichetta(s, p + s.dove, s.alfa_scritta)
			Specie.FRONTE:
				var q: Rect2 = Rect2(p - Vector2(s.lato, s.lato) / 2.0, Vector2(s.lato, s.lato))
				barra(q.grow(1.2), Color(SCURO, 0.3 * s.alfa))
				barra(q, Color(tinta, TARGA_VELO * tinta.a))
				numero(s.lettera, p, 11, Color(CREMA, minf(1.0, s.alfa + 0.25)))
				if s.scritta and not s.grande:
					numero(_metri(s), p + Vector2(0, 14.0), 10, Color(CREMA, s.alfa))
				elif not s.scritta:
					girato(_figura(&"obiettivo_punta"), p + Vector2.from_angle(s.angolo) * 15.0, s.angolo, tinta)
			Specie.OBIETTIVO_FUORI:
				timbro(_figura(&"obiettivo_cerchio"), p, s.colore)
				girato(_figura(&"obiettivo_punta"), p, s.angolo, s.colore)
			Specie.AMICO:
				if obiettivi.has(s.id):
					continue
				_sagoma(p, s.forma, MARCA, tinta, FILO)
				_barra_vita(s, _cima(s.forma, MARCA), tinta)
			Specie.BARRA:
				if s.grande:
					_sagoma(p, s.forma, MARCA, tinta, FILO)
				_barra_vita(s, _cima(s.forma, MARCA) if s.grande else MARCA, tinta)
			Specie.FRECCIA:
				girato(_figura(&"freccia"), p, s.angolo, s.colore, s.lato)
			Specie.CODA:
				girato(_figura(&"coda"), p, s.angolo, Color(s.colore, 0.75 + 0.25 * sin(Time.get_ticks_msec() / 65.0)))
			Specie.MIRA:
				var col: Color = s.colore
				if s.acceso:
					col.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 70.0)
				var lieve: Color = Color(col, 0.85 * col.a)
				cerchio_vuoto(p, 24.0, Color(SCURO, 0.4 * col.a), MIRINO + 1.2)
				cerchio_vuoto(p, 24.0, lieve, MIRINO)
				for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					_doppio(p + v * 20.0, p + v * 30.0, lieve, MIRINO, 0.45, 1.2)
				tondo_pieno(p, 2.4, Color(SCURO, 0.45))
				tondo_pieno(p, 1.4, lieve)
				if _colpo > 0.0:
					_trattini(p)
				# quanto si tira la cloche: una tacca fuori dall'anello, lunga quanto è piegata
				var f: float = minf(1.0, cloche.length())
				if f >= 0.05 and not pochi:     # col dito la leva si vede già sotto il pollice
					var a: float = atan2(-cloche.y, cloche.x)
					var alone: Color = Color(col, 0.35 + 0.6 * f)
					girato(_figura(&"arco"), p, a, alone)
					_doppio(p + Vector2.from_angle(a) * 40.0, p + Vector2.from_angle(a) * (44.0 + 8.0 * f), alone, 2.2)
			Specie.ANTICIPO:
				var punto: Color = Color(s.colore, VELO * s.colore.a)
				tondo_pieno(p, 2.3, Color(SCURO, 0.25 * s.colore.a))
				tondo_pieno(p, 1.5, Color(s.colore, 0.75 * s.colore.a))
				if not s.acceso:          # quattro tacche finché la mira non è giusta: non è una sagoma, è dove sparare
					for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
						_doppio(p + v * 5.0, p + v * 8.0, punto, MIRINO, 0.25, 1.0)
