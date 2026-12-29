class_name Intento
extends RefCounted
## Quello che un pilota del computer VUOLE in questo passo. Lo scrivono IA e formazioni; lo eseguono l'autopilota (che muove
## stick e manetta sulla fisica vera) o il modello leggero per gli aerei lontani.

var dir: Vector3 = Vector3.FORWARD  ## dove portare la traiettoria, versore nel mondo
var vel: float = 92.0               ## velocità voluta, m/s
var virata_max: float = 1.0         ## quanto tirare: 1 = il massimo sostenibile della scheda, > 1 = si brucia energia
var ali_livellate: bool = false     ## tiene le ali piatte (bombardieri in formazione, avvicinamento)
var si_posa: bool = false              ## scende sulla pista apposta: chi pilota non richiama vicino al suolo
var bancata: float = NAN            ## bancata imposta (virate sincronizzate): NAN = la decide chi esegue
var segno: bool = false            ## la bancata imposta è un saluto: si inclina senza virare, anche a testa in giù
var quota_minima: float = 90.0      ## m sul suolo sotto cui chi esegue non scende: siluranti, mitragliamenti e picchiate la abbassano
var freni_picchiata: bool = false   ## freni da picchiata aperti (solo gli aerei che li hanno)
var fuoco: bool = false
var bersaglio: int = -1             ## id dell'aereo mirato, -1 nessuno
var nota: StringName = &""          ## che cosa sta facendo, per radio, prove e debug

## solo per VoloAcrobatico: la barra comandata direttamente (DuelloVicino), al posto di `dir`
var barra: bool = false
var barra_rollio: float = 0.0       ## rad/s, + = ala destra giù
var barra_tira: float = 0.0         ## rad/s, + = muso su
