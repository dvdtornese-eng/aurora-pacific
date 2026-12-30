class_name ComandiVolo
extends RefCounted
## Quello che un pilota (giocatore o computer) chiede all'aereo in un passo. Uguale per tutti: è la regola che rende credibili
## gli aerei del computer, che volano con la stessa fisica del giocatore.

var rollio: float = 0.0       ## -1..1, + = ala destra giù
var beccheggio: float = 0.0   ## -1..1, + = si tira, muso su
var imbardata: float = 0.0    ## -1..1, + = pedale destro, muso a destra
var manetta: float = 0.7      ## 0..1
var emergenza: bool = false   ## potenza d'emergenza (il TURBO di oggi)
var freno: bool = false       ## motore al minimo e aerofreni dove ci sono (il FRENO di oggi)
var freni_picchiata: bool = false  ## aerofreni da picchiata aperti (SBD, D3A): resta come lo si lascia
var freno_dolce: bool = false      ## sulle ruote: un colpo di freno leggero (l'atterraggio del secondo pilota)
var freni_tirati: bool = false     ## fermo sui freni col motore a tutto, prima della corsa di decollo
var flap: float = 0.0         ## 0..1
var carrello: bool = false    ## true = giù
var fuoco: bool = false       ## mitragliatrici
var fuoco_cannone: bool = false
var sgancio: bool = false     ## bomba, razzi o siluro: quale, lo dice il carico scelto
var manovra: bool = false     ## la manovra evasiva, chiesta in questo passo (tonneau, Immelmann, scarto a turno, come nel gioco web)
var ordine: int = 0           ## ordine ai gregari dato in questo passo, 0 = nessuno (Ordini.Ordine)
## sui grandi aerei: 0 = si pilota, 1.. = una torretta o il traguardo (Postazioni). Lì la barra muove la mira, l'aereo va da sé
var postazione: int = 0
## per chi gioca a dito: accesi, il nucleo fa da sé e non guarda carrello, flap e freno scritti qui (nucleo/volo/secondo.gd)
var automatico: bool = false        ## carrello, flap, freno, decollo, avvicinamento e atterraggio
var fuoco_automatico: bool = false  ## spara quando un nemico è nella presa del mirino e a tiro; `fuoco` vale in più


func azzera() -> void:
	rollio = 0.0
	beccheggio = 0.0
	imbardata = 0.0
	manetta = 0.7
	emergenza = false
	freno = false
	freni_picchiata = false
	freno_dolce = false
	freni_tirati = false
	flap = 0.0
	carrello = false
	fuoco = false
	fuoco_cannone = false
	sgancio = false
	manovra = false
	ordine = 0
	postazione = 0
	automatico = false
	fuoco_automatico = false
