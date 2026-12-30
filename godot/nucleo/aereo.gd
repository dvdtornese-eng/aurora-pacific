class_name Aereo
extends Mezzo
## Lo stato di un aereo, uguale per giocatore, gregari e nemici. Nessun nodo di scena: la grafica legge da qui.
##
## Assi (quelli di Godot e di three.js): x destra, y alto, -z avanti. omega è in assi dell'aereo con la regola della mano
## destra: omega.x + = muso su, omega.y + = muso a sinistra, omega.z + = ala destra SU (quindi rollio a destra = -omega.z).

var ruolo: StringName = &"caccia"   ## caccia, bombardiere, silurante, picchiatore, ricognitore, trasporto
var giocatore: bool = false
var a_terra: bool = false

var omega: Vector3 = Vector3.ZERO             ## rad/s in assi dell'aereo
## l'assetto senza l'inclinazione di virata, se il modello di volo lo conosce (l'arcade: lì la bancata è solo da vedere); la
## camera segue questo, così in virata l'orizzonte resta dritto. Tutto zero = non lo so, la regia se lo ricava da sola
var assetto_volo: Quaternion = Quaternion(0.0, 0.0, 0.0, 0.0)

var tas: float = 82.0                ## velocità rispetto all'aria, m/s
var alfa: float = 0.0                ## incidenza, rad
var beta: float = 0.0                ## derapata, rad
var carico: float = 1.0              ## fattore di carico, g
var stallo: float = 0.0              ## 0 = flusso attaccato, 1 = stallo pieno
var bancata: float = 0.0             ## rad, + = ala destra giù
var carrello: float = 0.0            ## 0 = dentro, 1 = fuori e bloccato
var secondi_carrello: float = 10.0   ## per uscire o rientrare del tutto, dalla scheda del tipo; 0 = ruote fisse, sempre fuori
var giri: float = 0.6                ## 0..1, per elica e audio
var passo_coda: float = 0.0          ## m/s da tenere comunque perché chi gioca lo sta inseguendo (Inseguimento); 0 = nessuno
var agile: bool = false       ## tenuto a un passo per farsi raggiungere: va piano ma vira come a velocità piena

## riassunti per chi guarda (strumenti, audio, regia): li scrive Danni e chi spara, la simulazione non li legge
var salute: float = 1.0              ## 0..1
var munizioni: float = -1.0          ## 0..1; −1 = senza limite, e non c'è niente da mostrare
var carico_rimasto: int = 0          ## bombe, razzi o siluri ancora da sganciare
var appeso: StringName = &""         ## il prossimo a staccarsi (un tipo di Ordigno): è quello che si vede sotto l'aereo
var portati: Array[StringName] = []  ## tutto il carico della partenza, nell'ordine in cui si stacca: chi disegna sa che cosa sta sotto quale ala
var vano_s: float = 0.0              ## s: ancora quanto stanno aperti i portelli del vano bombe. Lo legge solo chi disegna
var ritardate: bool = false          ## le bombe appese hanno la spoletta ritardata: lasciate basse rimbalzano sull'acqua
var frenate: bool = false            ## le bombe appese hanno il paracadutino: un tocco ne lascia una fila
var potenza_bombe: float = 1.0       ## quanto valgono le sue bombe e i suoi siluri (Dotazione): 1 = di serie
var potenza_razzi: float = 1.0

var comandi: ComandiVolo = ComandiVolo.new()
var intento: Intento = Intento.new()
var menomazioni: Menomazioni = Menomazioni.new()
var danni: RefCounted = null         ## Danni (nucleo/combattimento/danni.gd)
var pilota: RefCounted = null        ## PilotaIA (nucleo/ia/pilota_ia.gd), null per il giocatore
var modello: RefCounted = null       ## ModelloVolo che lo fa volare


func _init() -> void:
	tipo = &"f4u"
	vel = Vector3(0.0, 0.0, -82.0)


## energia specifica in metri: quota + v²/2g. È la moneta del combattimento aereo
func energia() -> float:
	return pos.y + vel.length_squared() / (2.0 * Numeri.G)


## le ruote seguono il comando col loro tempo
func muovi_carrello(dt: float) -> void:
	if secondi_carrello <= 0.0:
		carrello = 1.0
	else:
		carrello = move_toward(carrello, 1.0 if comandi.carrello else 0.0, dt / secondi_carrello)


## mette l'aereo in volo dritto: posizione, direzione (non verticale) e velocità
func metti(p: Vector3, direzione: Vector3, velocita: float) -> void:
	pos = p
	var f: Vector3 = direzione.normalized()
	var r: Vector3 = f.cross(Vector3.UP).normalized()
	assetto = Quaternion(Basis(r, r.cross(f), -f)).normalized()
	vel = f * velocita
	tas = velocita
	omega = Vector3.ZERO
	carico = 1.0
	bancata = 0.0
