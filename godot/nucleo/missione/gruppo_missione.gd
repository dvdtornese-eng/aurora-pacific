class_name GruppoMissione
extends RefCounted
## Un gruppo di aerei di una missione: chi c'è, la squadriglia che lo tiene insieme, il compito di adesso e ciò che è già successo.
## Le condizioni della missione contano da qui; chi esegue i compiti è Compiti.

var nome: StringName = &""
var squadra: int = Mezzo.USA
var ruolo: StringName = &"caccia"
var membri: Array[Aereo] = []                   ## tutti, nell'ordine di partenza: il posto dice sezione e bersaglio
var sq: Squadriglia = null                      ## chi vola adesso (senza caduti né usciti); null per il giocatore
var in_volo: bool = true                        ## falso finché un'azione «entra» non lo mette in volo
var velocita: float = 90.0
var figure_piane: bool = false                 ## «figure»: «piane» nella missione: inseguito, resta alla sua quota (Inseguimento)
var inizio: Vector3 = Vector3.ZERO              ## dov'era il capo alla partenza, per i posti di chi lo segue

var compito: Dictionary = {}
var prima: Dictionary = {}                      ## il compito di prima: chi finisce un attacco ci torna
var da: int = 0                                 ## passo in cui il compito è cominciato
var tappa: int = 0
var via: bool = false                           ## tutto il gruppo ha finito e se ne va
var separati: bool = false                      ## le sezioni si sono divise sui bersagli
var tenuta: Formazione.Tenuta = Formazione.Tenuta.new()   ## il posto del capo, quando segue qualcuno

var finito: Dictionary[int, bool] = {}          ## id → ha sganciato, è uscito
var tolto: Dictionary[int, bool] = {}           ## id → fuori scena, vivo
var fase: Dictionary[int, int] = {}             ## id → momento dell'attacco al suolo
var quando: Dictionary[int, float] = {}         ## id → da quando è in quella fase
var caduti: Dictionary[int, StringName] = {}    ## id → il gruppo di chi l'ha abbattuto («» = nessuno)

var gesto: StringName = &""                     ## il segno che sta facendo con le ali (Gesti), «» = nessuno
var gesto_da: float = 0.0

var ordinato: Ordini.Ordine = Ordini.Ordine.NESSUNO   ## l'ordine del giocatore che sta eseguendo, finché non riceve un altro compito
var gregario: bool = false                       ## il compagno del giocatore (Gregario): obbedisce e sta un po' davanti
var obbedisce: bool = true                      ## falso: la missione non lascia che il giocatore gli dia ordini (Ordini)
enum Partenza { IN_VOLO, SUL_PONTE, FATTA }
var partenza: Partenza = Partenza.IN_VOLO       ## SUL_PONTE finché non sono tutti in volo e riuniti (Portaerei); FATTA = è decollato da lì
var fermi: bool = false                         ## parcheggiati sul ponte: non partono mai
var staccato: float = 0.0                       ## s: quando si è staccato l'ultimo

var sciolti: bool = false                       ## l'attacco coordinato è finito, o non è mai stato chiesto: ognuno per sé (Insieme)
var colpi_prima: int = 0                        ## colpi già presi quando il piano è cominciato
var tregua: float = 0.0                         ## s senza nemici vicini mentre si tesse

var allarme: bool = false                       ## le sirene del suo bersaglio hanno già suonato (Allarme)
var protetto_fino: float = -1.0
var salute_minima: float = 0.0


func vivi() -> int:
	var n: int = 0
	for a: Aereo in membri:
		if a.vivo:
			n += 1
	return n


## chi ha ancora il compito da finire
func attivi() -> int:
	if via:
		return 0
	var n: int = 0
	for a: Aereo in membri:
		if a.vivo and not finito.has(a.id):
			n += 1
	return n


## il primo ancora in scena, null se non c'è nessuno
func primo() -> Aereo:
	if sq != null and sq.capo != null and sq.capo.vivo:
		return sq.capo
	for a: Aereo in membri:
		if a.vivo and not tolto.has(a.id):
			return a
	return null


func abbattuti(chi: StringName = &"") -> int:
	if chi == &"":
		return caduti.size()
	var n: int = 0
	for id: int in caduti:
		if caduti[id] == chi:
			n += 1
	return n


## media dei vivi; un gruppo senza più nessuno vale 0
func salute() -> float:
	var s: float = 0.0
	var n: int = 0
	for a: Aereo in membri:
		if a.vivo:
			s += a.salute
			n += 1
	return s / n if n > 0 else 0.0


func assegna(nuovo: Dictionary, passo: int) -> void:
	prima = compito
	compito = nuovo
	ordinato = Ordini.Ordine.NESSUNO
	da = passo
	tappa = 0
	separati = false
	sciolti = false
	if sq != null:
		sq.smetti_di_tessere()
	via = nuovo.get("tipo", "") == "rientra"
	fase.clear()
	quando.clear()
	if sq != null:
		sq.stato = Squadriglia.Stato.CROCIERA
		sq.ha_meta = false
		sq.quota_minima = 30.0
		for i: int in sq.membri.size():
			libera(i, 0)


## stato di un aereo della squadriglia: 0 in formazione, 1 combatte da solo, 2 lo guida Compiti
func libera(i: int, come: int, bersaglio: int = -1) -> void:
	sq.libero[i] = 1 if come == 1 else 0
	sq.comandato[i] = 1 if come == 2 else 0
	sq.bersaglio[i] = bersaglio if come == 1 else -1


## fuori scena: non c'è più, ma non è caduto
func togli(a: Aereo) -> void:
	tolto[a.id] = true
	finito[a.id] = true
	var i: int = sq.membri.find(a) if sq != null else -1
	if i < 0:
		return
	sq.membri.remove_at(i)
	sq.tenute.remove_at(i)
	sq.libero.remove_at(i)
	sq.comandato.remove_at(i)
	sq.bersaglio.remove_at(i)
	if sq.membri.is_empty():
		sq.capo = null
	elif sq.capo == a:
		sq.capo = sq.membri[0]
