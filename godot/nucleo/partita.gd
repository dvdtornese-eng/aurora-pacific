@abstract
class_name Partita
extends RefCounted
## Una partita intera, dal via alla fine: la simulazione vista da fuori. La realizza Battaglia (area volo-ia).
## Regole: passo fisso, stesso seme e stessi comandi = stessa partita su ogni dispositivo (replay e classifiche).

## Cresce a ogni modifica che cambia l'esito di una partita: i replay fatti con un altro numero non si riproducono.
<<<<<<< HEAD
const VERSIONE_REGOLE: int = 92   ## 92: la giocabilità della Battaglia aperta in tutte le partite, campagna compresa. 91: i colpi di dieci aerei partono dalle canne del modello e nel Ki-21 le mitragliatrici stanno al centro. 90: nel duello chi ha incrociato chi gioca si gira subito e lo insegue, invece di andarsene dritto. 89: oltre 3 km i calcoli della battaglia sono più radi e i mitraglieri aspettano di più. 88: nella Battaglia aperta il volo di chi gioca ha più massa e le figure acrobatiche nascono dalla leva. 87: nella Battaglia aperta il freno tenuto vicino a casa fa atterrare. 86: il gregario che la caccia ha portato lontano da chi gioca prima torna, poi combatte. 85: nel duello i nemici tengono una quindicina di metri in più e non finiscono più addosso a chi li insegue. 84: una nave che scansa controlla il fondo lungo tutta la virata, e la scorta di chi sbarca si ferma al suo posto. 83: attorno a Midway le torri di roccia in mare sono isolette e isolotti di terra, più bassi. 82: nel duello i nemici volano alla crociera di chi gioca e virano come lui, con le manovre del Pacifico; chi aspetta il turno sta più largo e il duello scende verso il mare. 81: grandi formazioni di bombardieri che attraversano la Battaglia aperta. 80: contraerea a cono sopra navi e cannoni, fra 150 e 2438 m; le portaerei tirano sulle navi nemiche; nelle postazioni i colpi partono dalle canne del modello; Battaglia aperta, navi in gruppi separati e partenza al centro della zona. 79: vicino alle nuvole lo scarto non sale più; dopo un appontaggio si riparte da poppa; le regole delle partite in un elenco solo; il duello si tiene un poco più largo (110 m invece di 82) e i nemici non gli finiscono addosso; la velocità la decide solo chi gioca, TURBO compreso; chi aspetta il turno gli resta attorno. 78: piloti che manovrano da vicino (botti, forbici, gran volte) e nessun aereo indifferente sotto tiro. 77: i nemici vicini vanno al 70% del giocatore, ingaggiati al 55%
=======
const VERSIONE_REGOLE: int = 93   ## 93: in D3A, TBD e TBF i colpi partono dalle bocche spostate sul modello; la scorta non si stacca per un ricognitore solo. 92: la giocabilità della Battaglia aperta in tutte le partite, campagna compresa. 91: i colpi di dieci aerei partono dalle canne del modello e nel Ki-21 le mitragliatrici stanno al centro. 90: nel duello chi ha incrociato chi gioca si gira subito e lo insegue, invece di andarsene dritto. 89: oltre 3 km i calcoli della battaglia sono più radi e i mitraglieri aspettano di più. 88: nella Battaglia aperta il volo di chi gioca ha più massa e le figure acrobatiche nascono dalla leva. 87: nella Battaglia aperta il freno tenuto vicino a casa fa atterrare. 86: il gregario che la caccia ha portato lontano da chi gioca prima torna, poi combatte. 85: nel duello i nemici tengono una quindicina di metri in più e non finiscono più addosso a chi li insegue. 84: una nave che scansa controlla il fondo lungo tutta la virata, e la scorta di chi sbarca si ferma al suo posto. 83: attorno a Midway le torri di roccia in mare sono isolette e isolotti di terra, più bassi. 82: nel duello i nemici volano alla crociera di chi gioca e virano come lui, con le manovre del Pacifico; chi aspetta il turno sta più largo e il duello scende verso il mare. 81: grandi formazioni di bombardieri che attraversano la Battaglia aperta. 80: contraerea a cono sopra navi e cannoni, fra 150 e 2438 m; le portaerei tirano sulle navi nemiche; nelle postazioni i colpi partono dalle canne del modello; Battaglia aperta, navi in gruppi separati e partenza al centro della zona. 79: vicino alle nuvole lo scarto non sale più; dopo un appontaggio si riparte da poppa; le regole delle partite in un elenco solo; il duello si tiene un poco più largo (110 m invece di 82) e i nemici non gli finiscono addosso; la velocità la decide solo chi gioca, TURBO compreso; chi aspetta il turno gli resta attorno. 78: piloti che manovrano da vicino (botti, forbici, gran volte) e nessun aereo indifferente sotto tiro. 77: i nemici vicini vanno al 70% del giocatore, ingaggiati al 55%
>>>>>>> origin/main
## I formati di missione che il motore sa giocare (FORMATO-MISSIONI.md). Una missione con un altro formato resta fuori dal menu.
const FORMATI: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 19, 20, 22]
const DT: float = 1.0 / 60.0

var seme: int = 1
var missione: StringName = &""     ## chiave in dati/campagna/, vuoto = volo libero
var passo_n: int = 0
var finita: bool = false
var esito: StringName = &""        ## vittoria, sconfitta, abbandono
var fatica: bool = false          ## il dispositivo non regge il ritmo (lo dice chi disegna): chi può manda meno aerei
var smessa: bool = false           ## chi gioca ha detto basta (Infinita.smetti): il rapporto arriva subito
var mondo: MondoSim = MondoSim.new()
var ambiente: Dictionary = {}      ## ora, tempo e vento di adesso, come nei dati della missione: chi disegna il mondo legge da qui
var giocatore: Aereo = null
var aerei: Array[Aereo] = []
var navi: Array[Nave] = []
var altri: Array[Mezzo] = []       ## siluri, veicoli, installazioni
var rinnovi: int = 0               ## sale quando un mezzo entra o esce: chi li disegna si riallinea
var colpi: Balistica = null        ## i proiettili in aria (pos, vel, arma, traccia): chi disegna i traccianti legge da qui
var ripresa_chiesta: bool = false  ## la missione dice che questo è un buon punto da cui ricominciare: Sessione ne fa il ritratto
var eventi: Array[Evento] = []     ## solo quelli dell'ultimo passo: Sessione li distribuisce subito dopo


## il ritratto della partita in questo istante, null se non si può fare
func istantanea() -> Partita:
	return null


## prepara la partita dai dati della missione (vuoto = volo libero)
@abstract func prepara(dati_missione: Dictionary, seme_partita: int) -> void

## fa avanzare tutto di DT. `c` sono i comandi del giocatore in questo passo: non va conservato, va letto e basta
@abstract func passo(c: ComandiVolo) -> void


## i comandi di chi non può toccarli (filmati, salti di tempo): l'aereo va dritto da solo
func tieni_dritto(c: ComandiVolo) -> void:
	c.azzera()


## chi gioca accende o spegne i danni dei nemici a partita in corso (Impostazioni «gioco/danni_nemici»)
func metti_danni(_attivi: bool) -> void:
	pass


## quanti gruppi amici sentono un ordine del giocatore adesso: 0 = il tasto degli ordini non serve
func gregari_in_ascolto() -> int:
	return 0


## la velocità con cui partirebbe la bomba o il siluro che il giocatore mollasse adesso: la legge il mirino di caduta
func velocita_di_sgancio() -> Vector3:
	return giocatore.vel


## vero mentre il secondo pilota tiene l'aereo basso apposta (atterraggio, siluro): l'HUD e la radio non gridano di tirare su
func basso_apposta() -> bool:
	return false


## dove l'aria porterebbe una bomba col paracadutino lasciata in `da` a velocità `v`: la legge il mirino di caduta
func deriva_di_sgancio(_da: Vector3, _v: Vector3) -> Vector3:
	return mondo.vento


## ciò che il giocatore ha fatto, per il debriefing e la carriera: stelle, abbattuti, navi… Vuoto = la partita non lo sa
func resoconto() -> Dictionary:
	return {}


func secondi() -> float:
	return passo_n * DT


## tutti i mezzi per id, per chi ne cerca tanti nello stesso fotogramma (`mezzo` li scorre uno a uno)
func per_id() -> Dictionary[int, Mezzo]:
	var t: Dictionary[int, Mezzo] = {}
	for a: Aereo in aerei:
		t[a.id] = a
	for n: Nave in navi:
		t[n.id] = n
	for m: Mezzo in altri:
		t[m.id] = m
	return t


func mezzo(id: int) -> Mezzo:
	for a: Aereo in aerei:
		if a.id == id:
			return a
	for n: Nave in navi:
		if n.id == id:
			return n
	for m: Mezzo in altri:
		if m.id == id:
			return m
	return null


## un mezzo per nome, come lo chiamano missioni e filmati: giocatore, gregario_1 (gli altri aerei della sua squadra, in ordine),
## nemico_1, nave_1 (nella lista delle navi), id:12
func cerca(chi: String) -> Mezzo:
	if chi == "giocatore":
		return giocatore
	if chi.begins_with("id:"):
		return mezzo(chi.trim_prefix("id:").to_int())
	var quale: int = chi.get_slice("_", 1).to_int()
	if chi.begins_with("nave_"):
		return navi[quale - 1] if quale >= 1 and quale <= navi.size() else null
	var amico: bool = chi.begins_with("gregario_")
	if not amico and not chi.begins_with("nemico_"):
		return null
	var mia: int = giocatore.squadra if giocatore != null else Mezzo.USA
	for a: Aereo in aerei:
		if a != giocatore and (a.squadra == mia) == amico:
			quale -= 1
			if quale == 0:
				return a
	return null
