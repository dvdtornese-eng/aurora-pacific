class_name Nave
extends Mezzo
## Lo stato di una nave. La sua posa (rollio, beccheggio e sussulto sull'onda lunga compresi) la decide la simulazione con
## numeri deterministici, perché sul ponte si atterra: il mare in scena si disegna attorno alla nave, non la sposta.
## Come si muove lo decide Navigazione; quante bombe regge lo dice la missione.

## per classe: lunghezza e larghezza del ponte, altezza del ponte e di ciò che c'è sopra dal mare, raggio della virata più stretta, m.
## Navi vere del 1942, arrotondate; il raggio è una scelta di gioco vicina alle prove in mare [DA VERIFICARE per ogni classe]
const PENDE: float = 0.1                ## rad: da qui in su una nave che affonda si rovescia dalla parte dove pendeva [scelta di gioco]; sta qui e non in Navigazione, se no il menu si porta dietro la battaglia
const MISURE: Dictionary[StringName, Array] = {
	&"portaerei": [235.0, 28.0, 17.0, 36.0, 520.0],
	&"corazzata": [215.0, 31.0, 8.0, 38.0, 480.0],
	&"incrociatore": [178.0, 18.5, 7.0, 30.0, 400.0],
	&"cacciatorpediniere": [112.0, 10.5, 5.0, 22.0, 330.0],
	&"petroliera": [145.0, 19.0, 6.0, 22.0, 420.0],
	&"trasporto": [125.0, 17.0, 7.0, 24.0, 380.0],
	&"sommergibile": [90.0, 9.0, 0.5, 1.0, 250.0],     # immerso: sopra il mare c'è solo il periscopio
	&"idrovolante": [10.3, 11.0, 1.4, 4.6, 45.0],      # un Kingfisher che naviga sul galleggiante: lungo, apertura alare, altezza
}
## le lunghezze fuori tutto delle navi che hanno un nome, m
const LUNGHE: Dictionary[StringName, float] = {
	&"hiryu": 227.0, &"soryu": 227.0, &"akagi": 260.0, &"kaga": 247.0, &"lexington": 270.0, &"yorktown": 246.0, &"haruna": 222.0,
	&"nagara": 162.0, &"tenryu": 142.0, &"yubari": 139.0, &"minneapolis": 179.0, &"indianapolis": 186.0, &"essex": 266.0, &"independence": 190.0, &"casablanca": 156.0,
	&"gato": 95.0, &"i15": 108.7, &"fubuki": 118.0, &"hagikaze": 118.0, &"maikaze": 118.0, &"hayate": 102.0, &"kisaragi": 102.0, &"yayoi": 102.0,
	&"pbm": 24.4, &"lvt": 7.95,                      # sull'acqua: le misure vere, uguali a quelle dei loro modelli
}
## quanto è lungo il modello che si vede (quello suo, o quello della gemella che lo fa: «ripiego_modelli»): il minimo di ogni classe, e chi
## passa il suo. Lo legge solo la rete che tiene staccati gli scafi (Navigazione): colpi e ponti restano quelli di `lunga()`. La prova confronta con le schede
const SAGOME_CLASSE: Dictionary[StringName, float] = {&"portaerei": 247.0, &"corazzata": 225.0, &"incrociatore": 186.0, &"cacciatorpediniere": 119.0,
	&"trasporto": 146.0, &"petroliera": 169.0}
const SAGOME: Dictionary[StringName, float] = {
	&"yamato": 263.0, &"musashi": 263.0, &"shokaku": 258.0, &"zuikaku": 258.0,
	&"takao": 204.0, &"atago": 204.0, &"maya": 204.0, &"chokai": 204.0, &"tone": 202.0, &"chikuma": 202.0,
	&"mogami": 201.0, &"mikuma": 201.0, &"suzuya": 201.0, &"haguro": 201.0, &"oyodo": 193.0,
	&"akizuki": 135.0, &"fuyuzuki": 135.0, &"hatsuzuki": 135.0, &"suzutsuki": 135.0, &"petroliera": 169.0,
}
## il ponte di volo di chi ha un modello suo, m sul mare: è la «quota» di mezzi/navi/<id>/scheda.json (la prova controlla che restino uguali).
## Con l'altezza di classe gli aerei parcheggiati affondavano nel ponte della Kaga e stavano per aria sopra quello della Hiryu. Le gemelle senza modello (Zuikaku, Zuiho) mostrano quello della sorella
const PONTI: Dictionary[StringName, float] = {&"akagi": 19.943, &"kaga": 21.616, &"hiryu": 12.758, &"soryu": 12.758, &"yorktown": 17.18,
		&"shokaku": 14.057, &"zuikaku": 14.057, &"shoho": 11.36, &"zuiho": 11.36, &"lexington": 16.075, &"essex": 16.874, &"independence": 13.593, &"casablanca": 12.243}
const IMMERSIONE: float = 6.0      ## m sotto il pelo dell'acqua: un siluro la prende fin lì
## sommergibili veri (quelli che si immergono): quanto scendono a quota periscopio, così dal mare esce solo la cima (m sotto il galleggiamento
## da emersi; dalle schede dei modelli, la prova controlla), e quanto è alta la torretta da emersi
const PERISCOPIO_M: Dictionary[StringName, float] = {&"gato": 15.8, &"i15": 18.4}
const TORRETTA_M: float = 9.0
const PROFONDO_M: float = 55.0      ## m: qui non lo si vede e non lo raggiungono che le cariche di profondità
const IMMERSA_M: float = 2.5        ## m: più giù di così il ponte è sott'acqua: niente cannoni, raffiche, siluri

var nome: StringName = &""         ## l'id nella missione
var insegna: String = ""           ## il nome che si legge a schermo, quando il modello è quello di una gemella (formato 20): «LEXINGTON» su una Essex
var classe: StringName = &"cacciatorpediniere"  ## portaerei, corazzata, incrociatore, cacciatorpediniere, trasporto, petroliera, sommergibile
var rotta: float = 0.0             ## rad, 0 = nord (-z), + = verso est
var nodi: float = 0.0
var timone: float = 0.0            ## -1..1, per la scia; + = a dritta
var integrita: float = 1.0         ## 0..1
var allagamento: float = 0.0       ## 0..1: quanto è già sott'acqua
var affonda: bool = false
var quota_m: float = 0.0           ## sommergibile: m sotto il galleggiamento da emerso; 0 = in superficie
var quota_voluta: float = 0.0      ## dove sta andando (Sommergibili)
var sbanda: float = 0.0            ## rad, + = a dritta: quanto sta inclinata una nave ferita che resta a galla (azione «sbanda»)
var appruata: float = 0.0          ## rad, + = la prua è bassa
var sbanda_voluta: float = 0.0     ## dove arriverà: l'acqua entra piano
var appruata_voluta: float = 0.0
var ponte_chiuso: bool = false     ## una portaerei che non può ricevere nessuno: i cavi non fermano (azione «ponte»)
var torri: PackedFloat32Array = PackedFloat32Array()   ## brandeggio di ogni torre, rad rispetto alla prua

var compito: Dictionary = {}       ## «naviga», con i metri a cui comincia a schivare
var rotta_ordinata: float = 0.0    ## quella della missione: ci torna dopo aver schivato
var rotta_voluta: float = 0.0
var nodi_ordinati: float = 0.0
var urta: StringName = &""        ## la storia vuole che finisca addosso a questa (op5-m3, l'Arashio e la Nojima): fra le due non ci si scansa
var scansa: bool = false           ## sta accostando per non finire addosso a un'altra (Navigazione)
var resiste: int = 0               ## bombe che la affondano; 0 = non affonda
var come_prima: bool = false       ## la scena vuole i colpi di una volta ("come_prima" sulla nave, o regole "navi_come_prima")
var bombe: int = 0                 ## prese finora
var mezze: float = 0.0             ## il resto sotto la bomba intera: nella Battaglia aperta i colpi di chi gioca contano a frazioni
var raffiche: float = 0.0          ## parte di nave persa sotto le raffiche di chi gioca: zittiscono anche i pezzi (canne_vive)
var sotto_tiro: int = -1000        ## l'ultimo passo con un colpo di chi gioca addosso (Battaglia._raffica_su_nave)
var avanzo: float = 0.0            ## la parte di colpo in più che gli ordigni migliori stanno accumulando (Battaglia._quante)
var razzi: int = 0                 ## razzi presi finora: pochi alla volta non bastano (Battaglia.RAZZI_PER_BOMBA)
var fumo_alto: bool = false        ## brucia da un pezzo: la sua colonna nera si vede da venti chilometri (la accende Infinita, la disegna Terra)
var esplode: bool = false          ## porta benzina o munizioni: quando affonda salta in aria
var affonda_come: StringName = &"" ## di_lato, di_prua, esplosa, sotto (un sommergibile: scende e basta)
var affonda_da: int = 0            ## passo in cui ha cominciato
var colpita_nel_passo: int = -1    ## l'ultimo passo con una bomba a segno, e quante in quel passo
var colpi_nel_passo: int = 0
var tira_a: int = -1               ## la nave su cui sparano i suoi cannoni (Cannoni), -1 = tacciono
var tira_ogni: float = 20.0        ## s fra una salva e l'altra
var tira_errore: float = 150.0     ## m: quanto lontano dallo scafo può cadere la rosa
var tira_quando: float = 0.0       ## quando parte la prossima salva
var tira_da_prima: bool = false    ## sparava già: le granate partite prima stanno per cadere
var vira_m: float = 0.0           ## raggio di virata voluto dalla missione, dove il mare è poco; 0 = quello della sua classe
var tira_danno: float = 0.0        ## quante salve su una vanno a segno alla distanza `tira_bene`; 0 = mai da sole, decide la missione (Flotta)
var tira_bene: float = 4500.0      ## m
var a_segno_su: int = -1           ## la nave che sta per prendere un colpo, e quando
var a_segno_a: float = 0.0
var granate_quando: PackedFloat64Array = PackedFloat64Array()   ## le granate in viaggio: quando e dove cadono
var granate_dove: PackedVector3Array = PackedVector3Array()
var illuminata: bool = false       ## di notte: luci del ponte e proiettore verso il cielo, per chi deve ritrovarla (EffettiNotte)


func lunga() -> float:
	return LUNGHE.get(tipo, MISURE[classe][0])


func larga() -> float:
	return MISURE[classe][1]


## quanto è lungo e largo ciò che si vede (il ponte di volo passa lo scafo): per non compenetrarsi
func sagoma() -> float:
	return maxf(SAGOME.get(tipo, SAGOME_CLASSE.get(classe, 0.0)), lunga())


func baglio() -> float:
	if tipo == &"yamato" or tipo == &"musashi":
		return 39.0
	return 33.0 if classe == &"portaerei" else larga()


## quanto sta sopra il mare il ponte di coperta (di volo, sulle portaerei)
func ponte() -> float:
	return PONTI.get(tipo, MISURE[classe][2])


func immersa() -> bool:
	return quota_m > IMMERSA_M


func alta() -> float:
	return TORRETTA_M if PERISCOPIO_M.has(tipo) else MISURE[classe][3]


func raggio_virata() -> float:
	return vira_m if vira_m > 0.0 else MISURE[classe][4]


## un punto del mondo visto dalla nave: x a dritta, y in su dal galleggiamento, z verso poppa
func dentro(p: Vector3) -> Vector3:
	return assetto.inverse() * (p - pos)


## se un punto (visto dalla nave) sta sopra la sua pianta: rettangolare per le portaerei, a punta per le altre
func sulla_pianta(q: Vector3, margine: float = 0.0) -> bool:
	var lungo: float = absf(q.z) / (lunga() * 0.5 + margine)
	if lungo > 1.0:
		return false
	var stringe: float = 1.0 if classe == &"portaerei" else 1.0 - 0.75 * lungo * lungo * lungo * lungo
	return absf(q.x) <= larga() * 0.5 * stringe + margine


## se il tratto da a → b (nel mondo) prende la nave, a che frazione; -1 se passa oltre
func taglia(a: Vector3, b: Vector3) -> float:
	var r: float = lunga() * 0.5 + 25.0
	if absf(b.x - pos.x) > r or absf(b.z - pos.z) > r or b.y > pos.y + alta() + 20.0:
		return -1.0
	var q0: Vector3 = dentro(a)
	var q1: Vector3 = dentro(b)
	var l: float = lunga() * 0.5
	var s: float = larga() * 0.5
	var t: float = _scatola(q0, q1, Vector3(-s, -IMMERSIONE, -l), Vector3(s, ponte(), l))
	# sopra il ponte: l'isola di una portaerei sta a dritta, le altre hanno torri e plancia al centro
	var su: Vector3 = Vector3(s * 0.5, ponte(), -l * 0.15) if classe == &"portaerei" else Vector3(-s * 0.55, ponte(), -l * 0.5)
	var giu: Vector3 = Vector3(s, alta(), l * 0.12) if classe == &"portaerei" else Vector3(s * 0.55, alta() * 0.75, l * 0.4)
	var t2: float = _scatola(q0, q1, su, giu)
	return t if t2 < 0.0 or (t >= 0.0 and t < t2) else t2


## se chi mira lungo a → b ha la nave davanti, prua e poppa comprese: una scatola sola fino in cima, senza le scorciatoie di `taglia`
func nel_mirino(a: Vector3, b: Vector3) -> bool:
	var l: float = lunga() * 0.5
	var s: float = larga() * 0.5
	return _scatola(dentro(a), dentro(b), Vector3(-s, -IMMERSIONE, -l), Vector3(s, alta(), l)) >= 0.0


static func _scatola(a: Vector3, b: Vector3, minimo: Vector3, massimo: Vector3) -> float:
	var entra: float = 0.0
	var esce: float = 1.0
	for k: int in 3:
		var d: float = b[k] - a[k]
		if absf(d) < 1e-6:
			if a[k] < minimo[k] or a[k] > massimo[k]:
				return -1.0
			continue
		var t0: float = (minimo[k] - a[k]) / d
		var t1: float = (massimo[k] - a[k]) / d
		entra = maxf(entra, minf(t0, t1))
		esce = minf(esce, maxf(t0, t1))
		if entra > esce:
			return -1.0
	return entra


## le squadre di bordo hanno spento gli incendi: le bombe prese finora non contano più
func riparata() -> void:
	if not affonda:
		bombe = 0
		mezze = 0.0
		raffiche = 0.0
		integrita = 1.0
		fumo_alto = false


## tante bombe a segno, anche a frazioni. Vero se la fanno affondare adesso
func colpita(quante: float, passo: int) -> bool:
	if colpita_nel_passo != passo:
		colpita_nel_passo = passo
		colpi_nel_passo = 0
	colpi_nel_passo += 1
	_conta(quante)
	if affonda or resiste <= 0 or bombe + mezze < resiste - 0.001:
		return false
	affonda = true
	affonda_da = passo
	if classe == &"sommergibile":
		affonda_come = &"sotto"
	elif absf(sbanda) > PENDE:
		affonda_come = &"di_lato"
	else:
		affonda_come = &"esplosa" if colpi_nel_passo > 1 or esplode else (&"di_lato" if id % 2 == 0 else &"di_prua")
	return true


## raffiche a segno: tolgono `quota` di nave ma non la portano sotto `fondo`, quindi non la affondano mai
func mitragliata(quota: float, fondo: float) -> void:
	if affonda or resiste <= 0:
		return
	var meno: float = minf(quota, 1.0 - (bombe + mezze) / resiste - fondo)
	if meno > 0.0:
		raffiche += meno
		_conta(meno * resiste)


## i pezzi di bordo che sparano ancora: le raffiche li zittiscono in proporzione
func canne_vive(canne: int) -> int:
	return maxi(1, ceili(canne * (1.0 - raffiche)))


func _conta(quante: float) -> void:
	mezze += quante
	var intere: int = int(mezze + 0.001)
	bombe += intere
	mezze -= intere
	# una nave che non deve affondare resta ferita quanto si vuole, ma a galla
	var prese: float = bombe + mezze
	integrita = maxf(0.0, 1.0 - prese / resiste) if resiste > 0 else maxf(0.2, 1.0 - 0.18 * prese)
