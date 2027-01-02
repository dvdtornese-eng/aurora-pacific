class_name Evento
extends RefCounted
## Una cosa successa nella simulazione, in un punto e in un passo. È l'UNICO modo in cui il nucleo parla a effetti, audio,
## radio, interfaccia e regia: chi disegna o suona non chiede al nucleo «che cosa è successo», riceve questi eventi in ordine.
## Un tipo nuovo si aggiunge in fondo all'elenco (i replay salvano il numero) e si descrive in CONTRATTI.md.

enum Tipo {
	SPARO,              ## nome = arma, chi = chi spara, pos = bocca, verso = direzione
	SCOPPIO_FLAK,       ## forza = raggio in metri
	COLPO_AEREO,        ## un proiettile su un aereo: nome = parte colpita, chi = colpito, da = chi ha sparato, forza = danno
	COLPO_NAVE,
	COLPO_MARE,         ## verso = direzione d'arrivo, forza = calibro in mm
	COLPO_TERRA,
	PEZZO_PERSO,        ## nome = pezzo (ala_sx, ala_dx, coda, elica, carrello, tettuccio…)
	INCENDIO,           ## nome = motore, serbatoio, ponte…; forza 0 = si è spento
	FUMO,               ## nome = bianco, nero, vapore, olio; forza 0..1
	MOTORE_FERMO,
	ABBATTUTO,          ## chi = abbattuto, da = chi l'ha abbattuto (-1 nessuno)
	ESPLOSIONE,         ## nome = aereo, deposito, serbatoio, santabarbara…; forza = scala, 1 = un caccia
	SCHIANTO_MARE,
	SCHIANTO_TERRA,
	COLLISIONE,         ## chi e da = i due mezzi
	SGANCIO,            ## nome = bomba, razzo, siluro
	SCOPPIO_BOMBA,      ## nome = mare, terra, nave
	SILURO_IN_ACQUA,
	SILURO_A_SEGNO,
	SALVA_NAVE,         ## cannoni di bordo: nome = calibro
	NAVE_COLPITA,       ## forza = integrità rimasta, 0..1
	NAVE_AFFONDA,       ## nome = come affonda (di lato, di prua, spezzata, esplosa)
	PARACADUTE,
	DECOLLO,            ## staccato dal ponte o dalla pista: nome = ponte, pista; da = la nave; forza = velocità nell'aria in m/s
	TOCCO,              ## ruote a terra: nome = pista, ponte, mare; da = la nave; forza = velocità verticale in m/s. nome = mancato: era sul
						## ponte ma nessun cavo l'ha preso, si dà motore e si riprova (forza 0)
	AGGANCIO,           ## cavo d'arresto preso: da = la nave, forza = numero del cavo, dal primo da poppa
	ORDINE,             ## ordine ai gregari: nome = ordine, chi = chi lo dà
	RADIO,              ## nome = chiave della frase, chi = chi parla
	OBIETTIVO,          ## nome = chiave, forza: 0 = nuovo, 1 = riuscito, -1 = fallito
	FASE,               ## la missione cambia fase: nome = chiave della fase
	FINE,               ## nome = vittoria, sconfitta, abbandono
	STRUMENTO,          ## uno strumento del giocatore: nome = bussola, mappa, velocita, quota, radio; forza 0 = spento, 1 = acceso
	SALTO,              ## la missione passa a un altro posto e a un'altra ora: nome = chiave della scritta sul nero; forza 0 = sta per
						## succedere (la scena si fa nera), 1 = fatto (il giocatore è già di là). nome = ponte: nessuna scritta, chi gioca,
						## appontato, torna in cima al ponte della sua nave (Portaerei.in_cima)
	PERDITA,            ## un serbatoio bucato: carburante che esce da un'ala, forza 0..1 (0 = finito o richiuso)
	RIMBALZO,           ## una bomba ritardata tocca e non scoppia ancora: nome = mare (salta via), nave (è contro la fiancata, chi = la nave)
	ALLARME,            ## una formazione con bombe o siluri è a 6 km da ciò che deve colpire: nome = base, nave; chi = il bersaglio, da = il capo,
						## pos = il bersaglio, forza = quanti sono. Una volta per ondata
	GRANATA,            ## una granata di bordo è in volo e si vede: pos = dov'è, vel = la sua velocità, forza = s che le mancano, chi e da = la nave,
						## arma = granata_<calibro>. Ogni colonna d'acqua di un cannone di bordo ha la sua
}

var tipo: Tipo
var passo: int = 0                 ## in che passo della simulazione
var chi: int = -1                  ## id del mezzo a cui succede, -1 nessuno
var da: int = -1                   ## id di chi lo ha causato, -1 nessuno
var nome: StringName = &""         ## dettaglio: vedi il commento di ogni tipo
var pos: Vector3 = Vector3.ZERO    ## coordinate della SIMULAZIONE (in scena: Mondo.in_scena(pos))
var verso: Vector3 = Vector3.UP    ## direzione utile: del colpo, della normale, del moto
var vel: Vector3 = Vector3.ZERO    ## velocità del mezzo in quel momento: fumo e rottami la ereditano
var forza: float = 1.0
var arma: StringName = &""         ## con che cosa: il tipo dell'ordigno, granata_<calibro>; &"fine_corsa" = siluro che affonda senza toccare


func _init(t: Tipo = Tipo.SPARO, p: Vector3 = Vector3.ZERO) -> void:
	tipo = t
	pos = p
