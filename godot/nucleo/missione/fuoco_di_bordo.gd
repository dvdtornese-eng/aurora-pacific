class_name FuocoDiBordo
extends RefCounted
## Davide, 23/12: «quando mi avvicino alle navi avversarie deve esserci tanta contraerea che mi spara», con colpi dritti e da molto
## lontano; 24/12: «le navi sparano con tante mitragliatrici ciascuna, stessa cosa per cannoncini e mitragliatrici terrestri».
## Oltre ai pezzi della missione (Batteria: sono loro che decidono la partita), ogni nave e ogni postazione di terra che ha aperto il
## fuoco spara con molte canne insieme, sfalsate, più fitto quanto più chi gioca è vicino. Sono colpi che si vedono e si sentono:
## partono dalle armi vere, qualcuno lo prende (scintille, lamiera, scossa), e i pezzi grossi di navi, terra e aeroporti scoppiano
## davanti a lui, dentro la visuale (è scena): ci vola in mezzo. Coi danni dei nemici accesi fanno male solo a chi ci resta
## a lungo (Battaglia.da_terra) e non toccano nient'altro. Così il telefono non simula centinaia di proiettili. Il caso è suo.

const LEGGERE_M: float = Batteria.LEGGERE_M      ## m: da qui aprono mitragliere e cannoncini
const PESANTI_M: float = Batteria.PESANTI_M      ## m: da qui i pezzi grossi delle navi
const VICINO_M: float = 700.0          ## m: più vicino di così il fuoco è al massimo
const CANNE: int = 48                  ## postazioni che sparano insieme al massimo, navi e terra: le più vicine prima [scelta di gioco]
const CANNE_TERRA: int = 5             ## attorno a ogni mitragliera di terra
## (29/12) fuoco incrociato da più lati: prima di riempire le più vicine, a ognuna a tiro va questa quota delle stesse 48 bocche
const QUOTA_NAVE: int = 4
const QUOTA_TERRA: int = 2
const POSTI: Dictionary[StringName, int] = {&"portaerei": 16, &"corazzata": 16, &"incrociatore": 12, &"cacciatorpediniere": 8, &"trasporto": 4,
	&"petroliera": 4}
const RAFFICA_COLPI: int = 3           ## in media: ogni raffica ne ha da 2 a 5
const CADENZA: float = 0.1             ## s fra due colpi della raffica
const PAUSA_VICINO: float = 0.35       ## s fra due raffiche di una canna, da vicino
const PAUSA_LONTANO: float = 1.0       ## s, al limite della portata
const SCOPPI_PEZZO_VICINO: float = 1.1     ## scoppi al secondo davanti a lui per ogni nave o cannone che lo tiene sotto tiro, da vicino
const SCOPPI_PEZZO_LONTANO: float = 0.4     ## lo stesso al limite della portata dei pezzi grossi
const SCOPPI_MASSIMI: float = 7.0           ## al secondo, con quante navi e cannoni si vuole (Davide, 29/12: fuoco delle navi «almeno del doppio»; erano 3,5)
## Davide, 25/12: «la contraerea mi seguiva anche quando ero molto lontano dalle navi». Gli scoppi messi davanti a lui ci sono solo se almeno una
## nave o un cannone è entro questa distanza; più in là restano le salve vere dei pezzi (portata loro: 4200 m le navi, 4500 i cannoni di terra)
const SCOPPI_FINO_M: float = 2500.0
## (30/12) Con `tetto_scoppi_m` nelle regole la contraerea non è a caso: sopra ogni nave e ogni cannone c'è un cono che si apre verso l'alto e li
## segue. Dentro il fuoco è pieno, a CONO_META_M è metà, a SCOPPI_FINO_M finisce. Nello stesso punto si trova sempre la stessa intensità
const CONO_LARGO: float = 0.82              ## metà larghezza per ogni metro di quota: 250 m a 1.000 piedi, 750 m a 3.000
const CONO_LARGO_M: Vector2 = Vector2(100.0, 800.0)     ## m, mai meno e mai più di così
const CONO_META_M: float = 1000.0
const CONO_SCOPPI: float = 9.0              ## al secondo nel cono, e mai di più con quante navi si vuole
const CONO_ALTRE: Vector2 = Vector2(0.12, 0.5)     ## quanto aggiungono i coni delle altre, e quanta parte di ciò che manca al pieno riempiono al più: in
## mezzo a una flotta è fitto, ma sopra ogni nave lo è di più
const CONO_PESI: Dictionary[StringName, float] = {&"portaerei": 1.0, &"corazzata": 1.0, &"incrociatore": 0.9, &"cacciatorpediniere": 0.7}
const CONO_TERRA: float = 0.8               ## un cannone a terra
const RADI_SOTTO_M: float = 457.0           ## m sotto il tetto (da 6.500 a 8.000 piedi): lì gli scoppi si diradano
const RADI: float = 0.25                    ## e al tetto ne resta questa parte
const CONO_VOLO_S: float = 1.5              ## s fra la vampa e lo scoppio, al più: tardando, il fuoco resterebbe indietro rispetto al cono
const DAVANTI_M: Vector2 = Vector2(55.0, 550.0)   ## quanto avanti a lui nascono: mai attaccati al muso
const APPRESSO: float = 0.125          ## quota di scoppi vicini (entro 110 m): lo schermo trema, non più di quando gli scoppi erano la metà
const APPRESSO_CONO: float = 0.095     ## lo stesso quando sono 9 al secondo: vicini ne restano quanti prima
const LIBERO_GRADI: float = 6.0        ## il mirino, i bersagli e i segni restano scoperti
const VERTICALE_GRADI: float = 15.0    ## in piedi il telefono vede quasi solo questo di lato
const LARGO_GRADI: float = 30.0        ## per traverso si vede anche più in là
const A_SEGNO: float = 0.0045          ## quota di colpi che lo prendono, da vicino
const GUARDA: int = 15                 ## passi fra due scelte di chi spara
const GROSSI: Array[StringName] = [&"portaerei", &"corazzata", &"incrociatore", &"cacciatorpediniere"]
const ARMA: Dictionary[int, StringName] = {Mezzo.GIAPPONE: &"tipo99_2", Mezzo.USA: &"m2_50"}

var spento: bool = false                                          ## missioni con «fuoco_di_bordo»: false
var sparati: int = 0
var scoppiati: int = 0
var presi: int = 0
var caso: Caso = Caso.new()
var spara: PackedInt32Array = PackedInt32Array()                ## indici in Battaglia.navi di chi spara adesso
var quante: PackedInt32Array = PackedInt32Array()               ## e con quante canne
var a_terra: PackedInt32Array = PackedInt32Array()              ## indici in Battaglia.batterie delle mitragliere di terra a tiro
var canne_terra: PackedInt32Array = PackedInt32Array()
var pesanti: PackedInt32Array = PackedInt32Array()              ## e dei pezzi grossi di terra e degli aeroporti
var batteria: Dictionary[int, int] = {}                         ## nave → chi risulta sparare: il suo primo pezzo acceso, o la nave stessa
var attesa: Dictionary[int, PackedFloat32Array] = {}            ## chi (nave o batteria) → per canna, s al prossimo colpo
var restano: Dictionary[int, PackedInt32Array] = {}             ## chi → per canna, colpi ancora nella raffica
var lunghe: Dictionary[int, PackedInt32Array] = {}              ## chi → per canna, quanti colpi ha la raffica in corso
var sbagli: Dictionary[int, PackedVector3Array] = {}            ## chi → per canna, l'errore di mira della raffica in corso (Batteria.sbaglia)
var carica: float = 0.0                                          ## scoppi dovuti dal cono e non ancora partiti: a 1 ne parte uno
var manca_scoppio: float = 0.3                                  ## s al prossimo colpo dei pezzi grossi
## in viaggio: quando scoppiano (pezzi grossi); quando arriva, chi l'ha sparato e in che direzione (colpi a segno)
var _quando: PackedFloat64Array = PackedFloat64Array()
var _colpo_quando: PackedFloat64Array = PackedFloat64Array()
var _colpo_da: PackedInt32Array = PackedInt32Array()
var _colpo_verso: PackedVector3Array = PackedVector3Array()


func prepara(seme: int) -> void:
	caso = Caso.new(seme * 7919 + 17)


func passo(dt: float, b: Battaglia) -> void:
	if spento or b.giocatore == null:
		return
	var t: float = b.secondi()
	var io: Aereo = b.giocatore
	_arrivi(b, io, t)
	if not io.vivo:
		return
	if posmod(b.passo_n, GUARDA) == 0:
		_scegli(b, io)
	for i: int in spara.size():
		if spara[i] < b.navi.size():
			var n: Nave = b.navi[spara[i]]
			var d: float = n.pos.distance_to(io.pos)
			if batteria.has(n.id) and not n.affonda and d <= LEGGERE_M:
				_canne(dt, b, n.id, batteria[n.id], n.squadra, quante[i], n, Vector3.ZERO, io, d, t)
	for i: int in a_terra.size():
		var k: int = a_terra[i]
		if k < b.batterie.size() and apre(b, b.batterie[k]):
			var x: Batteria = b.batterie[k]
			var d: float = x.pos.distance_to(io.pos)
			if d <= LEGGERE_M and io.pos.y > x.pos.y:
				_canne(dt, b, x.id, x.id, x.squadra, canne_terra[i], null, x.pos, io, d, t)
	_grossi(dt, b, io, t)


## ciò che era in viaggio arriva
func _arrivi(b: Battaglia, io: Aereo, t: float) -> void:
	var i: int = 0
	while i < _quando.size():
		if t >= _quando[i]:
			if io.vivo and Batteria.ci_arriva(b, io.pos):
				b.evento(Evento.Tipo.SCOPPIO_FLAK, davanti(b, io)).forza = Batteria.RAGGIO_SCOPPIO
				scoppiati += 1
				b.da_terra(true)
			_quando.remove_at(i)
		else:
			i += 1
	i = 0
	while i < _colpo_quando.size():
		if t >= _colpo_quando[i]:
			if io.vivo:
				var lato: Vector3 = Vector3(caso.tra(-4.0, 4.0), caso.tra(-0.4, 0.4), caso.tra(-2.0, 2.0))
				var e: Evento = b.evento(Evento.Tipo.COLPO_AEREO, io.pos + io.assetto * lato, io.id, _colpo_da[i])
				e.nome = &"fusoliera"
				e.verso = _colpo_verso[i]
				e.vel = io.vel
				e.forza = 0.15
				presi += 1
				b.da_terra(false)
			_colpo_quando.remove_at(i)
			_colpo_da.remove_at(i)
			_colpo_verso.remove_at(i)
		else:
			i += 1


## questo pezzo si vede sparare? Davide, 24/12: basta che chi gioca sia a tiro, anche se la missione non l'ha ancora acceso (il danno resta
## quello della missione). Tace nell'attacco a sorpresa finché non suona l'allarme, e dopo un cessato allarme
static func apre(b: Battaglia, x: Batteria) -> bool:
	return x.vivo and (x.accesa or (not x.fermata and not b.sorpresa))


## chi è a tiro, i più vicini prima. Una nave con pezzi della missione spara finché ne ha uno in piedi; le altre navi da guerra o da carico
## aprono appena lui è a portata. Le mitragliere di terra, ognuna con le sue canne attorno
func _scegli(b: Battaglia, io: Aereo) -> void:
	batteria.clear()
	pesanti.clear()
	var armate: Dictionary[int, bool] = {}   # navi che nella missione hanno pezzi loro
	var tiro: Array[Vector3] = []            # (distanza, indice, 0 nave o 1 terra)
	for k: int in b.batterie.size():
		var x: Batteria = b.batterie[k]
		if x.squadra == io.squadra:
			continue
		if x.a_bordo != null:
			armate[x.a_bordo.id] = true
			if apre(b, x):
				if not batteria.has(x.a_bordo.id):
					batteria[x.a_bordo.id] = x.id
		elif apre(b, x):
			var d: float = x.pos.distance_to(io.pos)
			if not Batteria.MITRAGLIERE.has(x.arma):
				if d < PESANTI_M:
					pesanti.append(k)
			elif d < LEGGERE_M:
				tiro.append(Vector3(d, float(k), 1.0))
	for k: int in b.navi.size():
		var n: Nave = b.navi[k]
		if n.squadra == io.squadra or not n.vivo or n.affonda:
			continue
		# Davide, 24/12: chi è a portata spara. Le navi senza pezzi di missione non aspettano più l'allarme di un'altra
		if not armate.has(n.id) and POSTI.has(n.classe) and not b.sorpresa and not b.tacete:
			batteria[n.id] = n.id
		if batteria.has(n.id) and n.pos.distance_to(io.pos) < PESANTI_M:
			tiro.append(Vector3(n.pos.distance_to(io.pos), float(k), 0.0))
	tiro.sort()
	spara.clear()
	quante.clear()
	a_terra.clear()
	canne_terra.clear()
	var libere: int = CANNE
	var massimi: PackedInt32Array = PackedInt32Array()
	var date: PackedInt32Array = PackedInt32Array()
	for v: Vector3 in tiro:       # prima passata: la quota minima, in ordine di distanza
		var terra: bool = v.z > 0.5
		var m: int = CANNE_TERRA if terra else b.navi[int(v.y)].canne_vive(int(POSTI.get(b.navi[int(v.y)].classe, 4)))
		var sue: int = mini(libere, mini(m, QUOTA_TERRA if terra else QUOTA_NAVE)) if v.x <= LEGGERE_M else 0
		massimi.append(m)
		date.append(sue)
		libere -= sue
	for i: int in tiro.size():    # seconda: le bocche rimaste alle più vicine, fino al loro massimo
		var v: Vector3 = tiro[i]
		var piu: int = mini(libere, massimi[i] - date[i])
		if v.x <= LEGGERE_M:
			libere -= piu
		var sue: int = date[i] + piu
		if sue <= 0:
			continue
		if v.z > 0.5:
			a_terra.append(int(v.y))
			canne_terra.append(sue)
		else:
			spara.append(int(v.y))
			quante.append(sue)


## 0 da vicino, 1 al limite della portata delle mitragliere
static func _lontano(d: float) -> float:
	return clampf((d - VICINO_M) / (LEGGERE_M - VICINO_M), 0.0, 1.0)


## le raffiche di tutte le canne di `chi`, sfalsate: `n` è la nave (null a terra, dove stanno attorno a `qui`)
func _canne(dt: float, b: Battaglia, chi: int, da: int, squadra: int, canne: int, n: Nave, qui: Vector3, io: Aereo, d: float, t: float) -> void:
	var a: PackedFloat32Array = attesa.get(chi, PackedFloat32Array())
	var r: PackedInt32Array = restano.get(chi, PackedInt32Array())
	var l: PackedInt32Array = lunghe.get(chi, PackedInt32Array())
	var s: PackedVector3Array = sbagli.get(chi, PackedVector3Array())
	# il posto di ogni canna si conta sul massimo della nave o della postazione, non sulla quota: non si sposta quando la quota cambia
	var massimo: int = maxi(canne, n.canne_vive(int(POSTI.get(n.classe, 4))) if n != null else CANNE_TERRA)
	while a.size() < canne:
		a.append(caso.tra(0.0, PAUSA_VICINO + CADENZA * RAFFICA_COLPI))
		r.append(0)
		l.append(0)
		s.append(Vector3.ZERO)
	var lontano: float = _lontano(d)
	for p: int in canne:
		a[p] -= dt
		if a[p] > 0.0:
			continue
		if r[p] <= 0:
			r[p] = 2 + mini(int(caso.numero() * 4.0), 3)
			l[p] = r[p]
			s[p] = Batteria.sbaglia(caso)
		var corretto: float = maxf(0.35, 1.0 - 0.3 * float(l[p] - r[p]))      # la prima va larga, poi corregge
		# le dispari si prendono dal fondo: anche con poche canne sparano prua e poppa, dritta e sinistra
		var posto: int = p if p % 2 == 0 else massimo - massimo % 2 - p
		_colpo(b, postazione(n, posto, massimo) if n != null else a_terra_in(qui, posto, massimo), da, squadra, io, lontano, t, s[p] * corretto)
		r[p] -= 1
		a[p] += CADENZA if r[p] > 0 else lerpf(PAUSA_VICINO, PAUSA_LONTANO, lontano) * caso.tra(0.5, 1.6)
	attesa[chi] = a
	restano[chi] = r
	lunghe[chi] = l
	sbagli[chi] = s


## la canna `p` di `canne`: lungo tutta la nave, alternate a dritta e a sinistra del ponte
static func postazione(n: Nave, p: int, canne: int) -> Vector3:
	var lungo: float = lerpf(-0.42, 0.42, (float(p) + 0.5) / float(canne)) * n.lunga()
	var lato: float = n.larga() * (0.45 if p % 2 == 0 else -0.45)
	return n.pos + n.assetto * Vector3(lato, n.ponte() + 1.5, lungo)


## a terra: in cerchio attorno alla mitragliera della missione, a pochi metri
static func a_terra_in(qui: Vector3, p: int, canne: int) -> Vector3:
	var giro: float = TAU * float(p) / float(canne)
	var largo: float = 4.0 + 3.0 * float(p % 2)
	return qui + Vector3(Numeri.coseno(giro) * largo, 1.6, Numeri.sen(giro) * largo)


## verso dove tirare un colpo dritto perché incontri chi vola a velocità costante
static func mira_tesa(bocca: Vector3, dove: Vector3, va: Vector3, velocita: float) -> Vector3:
	var punto: Vector3 = dove
	for giro: int in 3:
		punto = dove + va * ((punto - bocca).length() / velocita)
	return (punto - bocca).normalized()


func _colpo(b: Battaglia, bocca: Vector3, da: int, squadra: int, io: Aereo, lontano: float, t: float, errore: Vector3) -> void:
	var w: Armi.Arma = b.armi.arma(ARMA.get(squadra, &"tipo99_2"))
	var dritto: Vector3 = mira_tesa(bocca, io.pos, io.vel, w.velocita)
	var preso: bool = caso.numero() < A_SEGNO * (1.0 - lontano)
	# chi lo prende va dritto davvero; gli altri portano l'errore del servente
	var v: Vector3 = dritto if preso else Batteria.storta(mira_tesa(bocca, io.pos, io.vel * (1.0 + errore.x), w.velocita), errore)
	v = Armi.disperdi(v, 0.01 if preso else 0.032, caso)
	sparati += 1
	b.esposizione.tira(t)
	var e: Evento = b.evento(Evento.Tipo.SPARO, bocca, da)
	e.nome = w.chiave
	e.verso = v
	e.forza = 1.0
	if preso:
		_colpo_quando.append(t + (io.pos - bocca).length() / w.velocita)
		_colpo_da.append(da)
		_colpo_verso.append(dritto)


## quanto è fitto il fuoco di chi sta in `da` per chi vola in `dove`: 1 dentro il suo cono, poi cala con la distanza sul piano fino a 0
static func cono(da: Vector3, dove: Vector3) -> float:
	var piano: float = Vector2(dove.x - da.x, dove.z - da.z).length()
	var mezzo: float = clampf((dove.y - da.y) * CONO_LARGO, CONO_LARGO_M.x, CONO_LARGO_M.y)
	if piano <= CONO_META_M:
		return 1.0 - 0.5 * clampf((piano - mezzo) / (CONO_META_M - mezzo), 0.0, 1.0)
	return 0.5 * clampf((SCOPPI_FINO_M - piano) / (SCOPPI_FINO_M - CONO_META_M), 0.0, 1.0)


## scoppi al secondo attorno a chi vola in `dove`: conta il cono più forte, gli altri aggiungono, fino a CONO_SCOPPI. `forze`: uno per pezzo
static func fitti(b: Battaglia, dove: Vector3, forze: PackedFloat32Array) -> float:
	if not Batteria.ci_arriva(b, dove):
		return 0.0
	var tutte: float = 0.0
	var piena: float = 0.0
	for f: float in forze:
		tutte += f
		piena = maxf(piena, f)
	var sotto_il_tetto: float = b.tetto_scoppi - Batteria.sopra_il_suolo(b.mondo, dove)
	return CONO_SCOPPI * (piena + minf((tutte - piena) * CONO_ALTRE.x, (1.0 - piena) * CONO_ALTRE.y)) * lerpf(RADI, 1.0, clampf(sotto_il_tetto / RADI_SOTTO_M, 0.0, 1.0))


## la contraerea a cono: chi spara lo decide il caso, quanto si spara no
func _a_cono(dt: float, b: Battaglia, io: Aereo, t: float) -> void:
	var bocche: PackedVector3Array = PackedVector3Array()
	var chi: PackedInt32Array = PackedInt32Array()
	var forze: PackedFloat32Array = PackedFloat32Array()
	var tutte: float = 0.0
	for k: int in spara:
		var n: Nave = b.navi[k] if k < b.navi.size() else null
		if n != null and n.classe in GROSSI and not n.affonda and batteria.has(n.id):
			bocche.append(n.pos)
			chi.append(-1 - k)
			forze.append(cono(n.pos, io.pos) * CONO_PESI[n.classe])
	for k: int in pesanti:
		if k < b.batterie.size() and apre(b, b.batterie[k]):
			bocche.append(b.batterie[k].pos + Vector3(0.0, 2.0, 0.0))
			chi.append(b.batterie[k].id)
			forze.append(cono(b.batterie[k].pos, io.pos) * CONO_TERRA)
	for f: float in forze:
		tutte += f
	carica = clampf(carica + fitti(b, io.pos, forze) * dt, -3.0, 1.5)
	if carica < 1.0 or tutte <= 0.0:
		return
	carica -= 1.0
	var punta: float = caso.numero() * tutte
	var i: int = 0
	while i < forze.size() - 1 and punta >= forze[i]:
		punta -= forze[i]
		i += 1
	var da: int = chi[i]
	var bocca: Vector3 = bocche[i]
	if da < 0:
		var n: Nave = b.navi[-1 - da]
		bocca = postazione(n, int(caso.tra(0.0, 3.99)), 4)
		da = batteria[n.id]
	_granata(b, bocca, da, io, t, CONO_VOLO_S)


## i pezzi grossi (navi, terra, aeroporti) che lo tengono sotto tiro: la vampa parte da uno di loro, lo scoppio arriva dopo il volo
func _grossi(dt: float, b: Battaglia, io: Aereo, t: float) -> void:
	if b.tetto_scoppi > 0.0:
		_a_cono(dt, b, io, t)
		return
	manca_scoppio -= dt
	if manca_scoppio > 0.0 or Batteria.sopra_il_suolo(b.mondo, io.pos) < b.quota_scoppi:
		return
	var bocche: PackedVector3Array = PackedVector3Array()
	var chi: PackedInt32Array = PackedInt32Array()
	for k: int in spara:
		var n: Nave = b.navi[k] if k < b.navi.size() else null
		if n != null and n.classe in GROSSI and not n.affonda and batteria.has(n.id):
			bocche.append(postazione(n, int(caso.tra(0.0, 1.99)), 3))
			chi.append(batteria[n.id])
	for k: int in pesanti:
		if k < b.batterie.size() and apre(b, b.batterie[k]):
			bocche.append(b.batterie[k].pos + Vector3(0.0, 2.0, 0.0))
			chi.append(b.batterie[k].id)
	var vicine: PackedInt32Array = PackedInt32Array()      # indici in `bocche` di chi è abbastanza vicino
	for j: int in bocche.size():
		if bocche[j].distance_to(io.pos) <= SCOPPI_FINO_M:
			vicine.append(j)
	if vicine.is_empty():
		manca_scoppio = 0.3
		return
	# Davide, 24/12: più navi e postazioni gli sparano, più scoppi vede
	var al_secondo: float = 0.0
	for bocca: Vector3 in bocche:
		var quanto: float = clampf((bocca.distance_to(io.pos) - VICINO_M) / (PESANTI_M - VICINO_M), 0.0, 1.0)
		al_secondo += lerpf(SCOPPI_PEZZO_VICINO, SCOPPI_PEZZO_LONTANO, quanto)
	manca_scoppio = caso.tra(0.7, 1.3) / minf(al_secondo, SCOPPI_MASSIMI)
	var i: int = vicine[mini(int(caso.numero() * float(vicine.size())), vicine.size() - 1)]
	_granata(b, bocche[i], chi[i], io, t, 6.0)


## la vampa di un pezzo grosso, e lo scoppio quando la granata arriva
func _granata(b: Battaglia, bocca: Vector3, da: int, io: Aereo, t: float, volo_max: float) -> void:
	b.esposizione.tira(t)
	_quando.append(t + clampf(bocca.distance_to(io.pos) / Batteria.VEL_GRANATA, 0.2, volo_max))
	var e: Evento = b.evento(Evento.Tipo.SPARO, bocca, da)
	e.nome = &"cannone_navale_127"
	e.verso = (io.pos - bocca).normalized()
	e.forza = 0.0


## dove scoppia: avanti a chi gioca, di lato alla rotta e mai in mezzo al mirino, così ci vola in mezzo
func davanti(b: Battaglia, io: Aereo) -> Vector3:
	var f: Vector3 = io.vel.normalized() if io.vel.length_squared() > 1.0 else io.avanti()
	var destra: Vector3 = f.cross(Vector3.UP)
	destra = destra.normalized() if destra.length_squared() > 0.001 else io.destra()   # dritti in su o in giù
	var su: Vector3 = destra.cross(f)
	var presso: bool = caso.numero() < (APPRESSO_CONO if b.tetto_scoppi > 0.0 else APPRESSO)
	var lontano: float = caso.tra(DAVANTI_M.x, 110.0) if presso else lerpf(110.0, DAVANTI_M.y, caso.numero() * caso.numero())
	# angoli sullo schermo: quanto è di lato e quanto è in alto, mai dentro il cerchio libero del mirino
	var lato: float = caso.tra(LIBERO_GRADI, VERTICALE_GRADI) if caso.numero() < 0.65 else caso.tra(VERTICALE_GRADI, LARGO_GRADI)
	lato *= 1.0 if caso.numero() < 0.5 else -1.0
	var alto: float = caso.tra(-5.0, 13.0)
	var di_lato: float = lato * Numeri.GRADI       # tangente con seno e coseno di Numeri: nel nucleo niente matematica del sistema
	var in_su: float = alto * Numeri.GRADI
	var p: Vector3 = io.pos + (f + destra * (Numeri.sen(di_lato) / Numeri.coseno(di_lato)) + su * (Numeri.sen(in_su) / Numeri.coseno(in_su))) * lontano
	return Batteria.in_quota(b, p)
