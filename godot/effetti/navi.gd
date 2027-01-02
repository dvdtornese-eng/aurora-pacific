class_name EffettiNavi
extends Node3D
## Le navi colpite. Il fuoco e il fumo escono dal punto del ponte che è stato preso e gli vanno dietro mentre la nave cammina, vira, si
## inclina e scende; quando affonda: scoppi a bordo, acqua che ribolle lungo lo scafo, e alla fine schiuma, nafta e fuoco sul mare.
##   brucia(vista, locale, forza)    un focolaio nuovo (o uno vicino che cresce); forza 0..1
##   spegni(chi)                     incendio domato
##   affonda(vista, come)            come = di_lato, di_prua, esplosa, sotto (un sommergibile: solo acqua che ribolle)
##   fotogramma(), svuota(), imposta_profilo(p), imposta_camera(c)
## La nave la muove la simulazione: qui si guarda dove sta e basta. Un disegno per nave che brucia (gli stessi degli aerei).

const FUMO: int = 4                      ## gli strati di RicetteScoppi.AEREI
const FIAMMA: int = 5
const VAPORE: int = 6
const ALONE_FUOCO: int = 7
const FIAMME: int = 5                    ## per focolaio: posti in fondo al disegno, riscritti a ogni fotogramma per restare sul ponte (l'ultimo è il chiarore)
const DURA_FUMO: float = 21.0            ## s di vita di uno sbuffo: finito l'ultimo, il disegno torna libero
const VICINI: float = 24.0               ## m: un colpo così vicino a un focolaio lo ingrossa, non ne apre un altro
const SPENTO_A: float = 0.4              ## m sul mare: sotto, l'acqua è arrivata sul fuoco
## gli scoppi a bordo mentre affonda: secondi dopo l'inizio, più o meno un quinto
const SCOPPI: Dictionary[StringName, Array] = {&"di_lato": [3.5, 11.0, 24.0, 41.0, 62.0], &"di_prua": [4.5, 14.0, 29.0, 50.0], &"esplosa": [1.1, 3.4, 7.0, 13.0], &"sotto": []}

class Focolaio:
	var locale: Vector3                  ## metri nella nave
	var forza: float
	var nato: float
	var conto: float = 0.0               ## sbuffi maturati

class Stato:
	var chi: int
	var vista: VistaMezzo
	var fuochi: Array[Focolaio] = []
	var nodo: MultiMeshInstance3D
	var n: int = 0
	var ora: float = -1.0
	var fumo_fino: float = 0.0
	var come: StringName = &""           ## vuoto finché sta a galla
	var affonda_da: float = 0.0
	var scoppi: PackedFloat32Array = []
	var schiuma_a: float = 0.0           ## prossima chiazza e prossimo ribollire lungo lo scafo
	var bolle_a: float = 0.0
	var bruciava: bool = false
	var pos: Vector3                     ## l'ultimo posto in cui si è vista, e com'era
	var lunga: float = 100.0
	var prua: Vector3 = Vector3.FORWARD
	var finita: bool = false

var scoppi: Scoppi
var chiazze: Chiazze
var lampi: LuciLampo                     ## le stesse poche luci degli scoppi
var lancia: Callable                     ## Effetti.lancia: con luce, scossa e ciò che resta sull'acqua
var viste: Dictionary[int, VistaMezzo] = {}
var massimo: int = 10                    ## navi che bruciano insieme
var focolai: int = 3                     ## per nave
var _passo_schiuma: float = 3.5
var _densita: float = 1.0
var _camera: Camera3D
var _stati: Dictionary[int, Stato] = {}
var _liberi: Array[MultiMeshInstance3D] = []
var _da_spegnere: Dictionary[int, float] = {}   ## fuochi sul mare: id -> ora
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()


func imposta_profilo(p: ProfiloGrafico) -> void:
	var telefono: bool = p.leggero()
	massimo = 5 if telefono else 10
	focolai = 2 if telefono else 3
	_passo_schiuma = 6.0 if telefono else 3.5
	_densita = clampf(p.particelle_densita, 0.4, 1.0)
	_stati.clear()
	_liberi.clear()                      # i disegni li ha appena buttati Scoppi


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func svuota() -> void:
	for s: Stato in _stati.values():
		_libera(s)
	_stati.clear()
	_da_spegnere.clear()


func quante() -> int:
	return _stati.size()


## i focolai accesi di una nave
func fuochi(chi: int) -> int:
	return _stati[chi].fuochi.size() if _stati.has(chi) else 0


## di notte: ogni focolaio si specchia nel mare (EffettiNotte)
func luci(l: LuciNotte) -> void:
	for s: Stato in _stati.values():
		if not s.finita and is_instance_valid(s.vista):
			for f: Focolaio in s.fuochi:
				l.fuoco(_sulla_nave(s, f.locale) + Vector3.UP * 5.0, 9.0 + 9.0 * f.forza, minf(1.0, f.forza + 0.3), true)


func brucia(v: VistaMezzo, locale: Vector3, forza: float) -> void:
	var s: Stato = _stato(v)
	if s == null:
		return
	# il ponte, non l'aria o la chiglia: un siluro scoppia tre metri sotto, ma il fuoco si vede sopra
	var nave := v.mezzo as Nave
	var q: Vector3 = Vector3(clampf(locale.x, -nave.larga() * 0.4, nave.larga() * 0.4), maxf(locale.y, nave.ponte()), clampf(locale.z, -nave.lunga() * 0.46, nave.lunga() * 0.46))
	var vicino: Focolaio = null
	for f: Focolaio in s.fuochi:
		if vicino == null or f.locale.distance_to(q) < vicino.locale.distance_to(q):
			vicino = f
	if vicino != null and (vicino.locale.distance_to(q) < VICINI or s.fuochi.size() >= focolai):
		vicino.forza = minf(maxf(vicino.forza, forza) + 0.12, 1.3)
		return
	var nuovo := Focolaio.new()
	nuovo.locale = q
	nuovo.forza = clampf(forza, 0.25, 1.3)
	nuovo.nato = Mondo.tempo
	s.fuochi.append(nuovo)
	s.bruciava = true


func spegni(chi: int) -> void:
	if _stati.has(chi) and _stati[chi].come == &"":
		for i: int in _stati[chi].fuochi.size():
			_soffoca(_stati[chi], 0)


func affonda(v: VistaMezzo, come: StringName) -> void:
	var s: Stato = _stato(v)
	if s == null or s.come != &"":
		return
	s.come = come if SCOPPI.has(come) else &"di_lato"
	s.affonda_da = Mondo.tempo
	s.schiuma_a = Mondo.tempo + 1.0
	s.bolle_a = Mondo.tempo + (8.0 if come != &"sotto" else 1.2)
	_caso.seed = hash([s.chi, s.come])
	for t: float in SCOPPI[s.come]:
		s.scoppi.append(t * _caso.randf_range(0.8, 1.2))
	if s.come == &"sotto":
		for i: int in 3:
			_ribolle(s, 0.75 + 0.25 * i, (i - 1) * 0.16)
		return
	var n := v.mezzo as Nave
	if s.fuochi.is_empty():
		brucia(v, Vector3(0.0, n.ponte(), n.lunga() * 0.1), 0.8)
	for f: Focolaio in s.fuochi:
		f.forza = minf(f.forza + 0.3, 1.3)
	if s.come == &"esplosa":
		# la santabarbara: il lampo a prua, subito dopo quello a poppa, e l'acqua che si alza da tutti e due i fianchi
		lancia.call(&"deposito", _sulla_nave(s, Vector3(0.0, n.ponte() + 3.0, -n.lunga() * 0.22)), Vector3.UP, 2.4, v.mezzo.vel)
		lancia.call(&"siluro", _sul_mare(s, n.larga() * 0.5, -n.lunga() * 0.22), Vector3.UP, 0.9)
		brucia(v, Vector3(0.0, n.ponte(), -n.lunga() * 0.22), 1.3)


func fotogramma() -> void:
	for chi: int in _stati.keys():
		var s: Stato = _stati[chi]
		if not s.finita and viste.has(chi) and is_instance_valid(s.vista) and s.vista.mezzo.vivo and not _sommersa(s):
			_vive(s)
		elif not s.finita:
			_sparisce(s)
		elif Mondo.tempo > s.fumo_fino:
			_libera(s)
			_stati.erase(chi)
	for id: int in _da_spegnere.keys():
		if Mondo.tempo >= _da_spegnere[id]:
			scoppi.spegni(id)
			_da_spegnere.erase(id)


# il mare si è chiuso sopra: la simulazione la fa scendere ancora per mezzo minuto, ma da qui non si vede più niente
func _sommersa(s: Stato) -> bool:
	if s.come == &"" or s.come == &"sotto":
		return false
	var n := s.vista.mezzo as Nave
	for p: Vector3 in [Vector3(0.45, n.alta(), 0.0), Vector3(-0.1, n.alta(), 0.0), Vector3(0.5, n.ponte(), -0.5), Vector3(0.5, n.ponte(), 0.5), Vector3(-0.5, n.ponte(), -0.5), Vector3(-0.5, n.ponte(), 0.5)]:
		if _sulla_nave(s, Vector3(p.x * n.larga(), p.y, p.z * n.lunga())).y > -1.0:
			return false
	return true


func _vive(s: Stato) -> void:
	var ora: float = Mondo.tempo
	var dt: float = ora - s.ora if s.ora >= 0.0 else 0.0
	s.ora = ora
	if dt < 0.0 or dt > 1.0:
		dt = 0.0
	s.pos = Mondo.in_simulazione(s.vista.global_position)
	s.prua = -s.vista.global_basis.z
	var annega: Array[Focolaio] = []
	for k: int in s.fuochi.size():
		var f: Focolaio = s.fuochi[k]
		var p: Vector3 = _sulla_nave(s, f.locale)
		if p.y < SPENTO_A:
			annega.append(f)
			continue
		_esce(s, f, k, p, dt)
	for f: Focolaio in annega:
		_soffoca(s, s.fuochi.find(f))
	if s.nodo != null:
		s.nodo.custom_aabb = AABB(Mondo.in_scena(s.pos) - Vector3(500.0, 60.0, 500.0), Vector3(1000.0, 560.0, 1000.0))
	if s.come != &"":
		_va_giu(s)


# il fumo: uno sbuffo ogni pochi metri di aria che passa sul fuoco, perché la colonna sia una e non una fila di palle
func _esce(s: Stato, f: Focolaio, k: int, p: Vector3, dt: float) -> void:
	var rid: RID = s.nodo.multimesh.get_rid()
	var posti: int = Scoppi.SBUFFI_AEREO - FIAMME * focolai
	var aria: float = (s.vista.mezzo.vel - Vector3(Mondo.vento.x, 0.0, Mondo.vento.y)).length()
	var al_secondo: float = minf(clampf(aria / 4.0, 1.8, 3.4) * lerpf(0.8, 1.0, _densita), float(posti) / (DURA_FUMO * s.fuochi.size()))
	var cresce: float = smoothstep(0.0, 4.0, Mondo.tempo - f.nato)
	f.conto += dt * al_secondo
	while f.conto >= 1.0:
		f.conto -= 1.0
		var seme: float = fposmod(float(s.n) * 0.6180339887 + s.chi * 0.137, 1.0)
		var lato: Vector3 = Vector3(fposmod(seme * 7.0, 1.0) - 0.5, 0.0, fposmod(seme * 29.0, 1.0) - 0.5)
		scoppi.sbuffo(rid, s.n % posti, FUMO, p + lato * 3.0 * f.forza + Vector3.UP * 2.0, lato * 1.5 + Vector3.UP * lerpf(2.4, 4.2, f.forza) + s.vista.mezzo.vel * 0.35,
			Mondo.tempo - f.conto / al_secondo, lerpf(0.55, 1.35, f.forza) * lerpf(0.6, 1.0, cresce), lerpf(0.7, 1.0, f.forza), seme)
		s.n += 1
		s.fumo_fino = Mondo.tempo + DURA_FUMO
		# il chiarore sul ponte e sullo scafo trema con le fiamme: dove le luci vere ci sono, a ogni sbuffo una fioca e breve
		if lampi != null and s.n % 2 == 0:
			lampi.tremola(p + Vector3.UP * 7.0, RicetteScoppi.ALONE, 1.6 + 1.6 * fposmod(seme * 13.0, 1.0), 30.0 + 20.0 * f.forza, 0.5, s.vista.mezzo.vel)
	scoppi.sbuffo(rid, posti + k * FIAMME + FIAMME - 1, ALONE_FUOCO, p + Vector3.UP * 3.0, Vector3.ZERO, f.nato, f.forza * cresce, 1.0, 0.43 * k)
	for i: int in FIAMME - 1:
		var a: float = i * 2.4 + k
		var q: Vector3 = p + Vector3(cos(a), 0.0, sin(a)) * 3.4 * f.forza * (0.35 + 0.16 * i)
		scoppi.sbuffo(rid, posti + k * FIAMME + i, FIAMMA, q, (Vector3.UP + Vector3(cos(a), 0.0, sin(a)) * 0.16).normalized(), f.nato - 0.27 * i,
			lerpf(0.55, 1.45, f.forza) * cresce * (1.0 - 0.09 * i), 1.0, fposmod(0.1 + 0.31 * i + 0.17 * k, 1.0))


func _va_giu(s: Stato) -> void:
	var ora: float = Mondo.tempo
	var n := s.vista.mezzo as Nave
	s.lunga = n.lunga()
	while not s.scoppi.is_empty() and ora - s.affonda_da >= s.scoppi[0]:
		var quando: float = s.scoppi[0]
		s.scoppi.remove_at(0)
		_caso.seed = hash([s.chi, roundi(quando * 60.0)])
		# scoppia dove già brucia, o lì vicino: un botto da solo in mezzo al ponte lascerebbe una palla di fumo staccata da tutto
		var acceso: Vector3 = s.fuochi[_caso.randi() % s.fuochi.size()].locale if not s.fuochi.is_empty() else Vector3(0.0, n.ponte(), 0.0)
		var p: Vector3 = _sulla_nave(s, acceso + Vector3(_caso.randf_range(-0.2, 0.2) * n.larga(), 1.0, _caso.randf_range(-0.05, 0.05) * n.lunga()))
		if p.y > 1.5:
			lancia.call(&"bomba_nave", p, Vector3.UP, _caso.randf_range(0.55, 1.05) * (1.7 if s.come == &"esplosa" else 1.0), n.vel)
	if ora >= s.schiuma_a:
		# l'acqua che entra ed esce lungo i fianchi
		s.schiuma_a = ora + _passo_schiuma
		_caso.seed = hash([s.chi, roundi(ora * 60.0)])
		var fianco: float = (1.0 if _caso.randf() > 0.5 else -1.0) * n.larga() * 0.55
		chiazze.sul_mare(_sul_mare(s, fianco, _caso.randf_range(-0.42, 0.42) * n.lunga()), _caso.randf_range(11.0, 19.0) * lerpf(1.0, 1.7, n.allagamento), 26.0, 0.0 if s.come == &"sotto" else 0.25)
	if ora >= s.bolle_a and (n.allagamento > 0.25 or s.come == &"sotto"):
		_caso.seed = hash([s.chi, roundi(ora * 60.0), 1])
		# più lo scafo va sotto, più aria esce: negli ultimi secondi il mare intorno bolle
		s.bolle_a = ora + _caso.randf_range(5.0, 8.0) * lerpf(1.0, 0.5, n.allagamento)
		_ribolle(s, lerpf(0.7, 1.9, n.allagamento), _caso.randf_range(-0.40, 0.40))


# è andata: l'aria che risale, la chiazza larga, la nafta che brucia ancora un po'
func _sparisce(s: Stato) -> void:
	s.finita = true
	while not s.fuochi.is_empty():
		_soffoca(s, 0)
	if s.come == &"":
		return
	for i: int in 3:
		_ribolle(s, 2.0 - 0.4 * absf(i - 1.0), (i - 1) * 0.26)
	if s.come == &"sotto":
		chiazze.sul_mare(s.pos, 24.0, 60.0)
		return
	# tante chiazze medie lungo dove stava lo scafo: una sola grande sembra una lastra bianca
	chiazze.sul_mare(s.pos + s.prua * s.lunga * 0.1, 0.34 * s.lunga, 300.0, 1.0)
	_caso.seed = hash([s.chi, 77])
	for i: int in 4:
		chiazze.sul_mare(s.pos + s.prua * s.lunga * (0.24 * i - 0.36) + Vector3(_caso.randf_range(-9.0, 9.0), 0.0, _caso.randf_range(-9.0, 9.0)), s.lunga * _caso.randf_range(0.10, 0.15), 70.0 + 12.0 * i)
	if s.bruciava:
		_da_spegnere[scoppi.lancia(&"fuoco_mare", Vector3(s.pos.x, 0.0, s.pos.z) - s.prua * s.lunga * 0.12, 1.5)] = Mondo.tempo + 45.0


func _ribolle(s: Stato, quanto: float, lungo: float) -> void:
	var n := s.vista.mezzo as Nave if is_instance_valid(s.vista) else null
	var l: float = n.lunga() if n != null else s.lunga
	var p: Vector3 = s.pos + s.prua * l * lungo
	lancia.call(&"ribolle", Vector3(p.x, 0.0, p.z), Vector3.UP, quanto)
	chiazze.sul_mare(p, 15.0 * quanto, 30.0)


# l'acqua sul fuoco: un velo di vapore largo quanto il fuoco (tutti nello stesso punto erano una palla di cotone), e le fiamme non ci sono più
func _soffoca(s: Stato, k: int) -> void:
	if k < 0 or k >= s.fuochi.size() or s.nodo == null:
		return
	var rid: RID = s.nodo.multimesh.get_rid()
	var posti: int = Scoppi.SBUFFI_AEREO - FIAMME * focolai
	var p: Vector3 = _sulla_nave(s, s.fuochi[k].locale) if is_instance_valid(s.vista) else s.pos
	for i: int in 6:
		var largo: float = (1.5 + 1.3 * i) * s.fuochi[k].forza
		scoppi.sbuffo(rid, s.n % posti, VAPORE, Vector3(p.x + largo * cos(i * 2.1), maxf(p.y, 0.5), p.z + largo * sin(i * 2.1)), Vector3(cos(i * 2.1), 5.5 - 0.6 * i, sin(i * 2.1)), Mondo.tempo + 0.45 * i, s.fuochi[k].forza, 1.0, fposmod(i * 0.37, 1.0))
		s.n += 1
	s.fumo_fino = maxf(s.fumo_fino, Mondo.tempo + 7.0)
	s.fuochi.remove_at(k)
	for i: int in FIAMME * focolai:          # quelle degli altri focolai si riscrivono da sole al prossimo fotogramma
		RenderingServer.multimesh_instance_set_transform(rid, posti + i, Traccianti.NIENTE)


# il punto della nave come la si vede adesso, in coordinate vere
func _sulla_nave(s: Stato, locale: Vector3) -> Vector3:
	return Mondo.in_simulazione(s.vista.global_transform * locale)


func _sul_mare(s: Stato, di_lato: float, lungo: float) -> Vector3:
	var avanti: Vector3 = Vector3(s.prua.x, 0.0, s.prua.z).normalized()
	var p: Vector3 = Mondo.in_simulazione(s.vista.global_position) - avanti * lungo + avanti.cross(Vector3.UP) * di_lato
	return Vector3(p.x, 0.0, p.z)


func _stato(v: VistaMezzo) -> Stato:
	if v == null or not v.mezzo is Nave:
		return null
	var s: Stato = _stati.get(v.mezzo.id)
	if s != null and not s.finita:
		return s
	if s != null:
		_libera(s)
	if _stati.size() >= massimo and not _fai_posto(v):
		return null
	s = Stato.new()
	s.chi = v.mezzo.id
	s.vista = v
	s.pos = Mondo.in_simulazione(v.global_position)
	s.prua = -v.global_basis.z
	s.lunga = (v.mezzo as Nave).lunga()
	s.nodo = _liberi.pop_back() if not _liberi.is_empty() else scoppi.disegno_aereo()
	_stati[s.chi] = s
	return s


# troppe navi in fiamme: smette di fumare la più lontana, se è più lontana di questa
func _fai_posto(v: VistaMezzo) -> bool:
	var peggio: Stato = null
	for s: Stato in _stati.values():
		if peggio == null or _distanza(s.pos) > _distanza(peggio.pos):
			peggio = s
	if _distanza(peggio.pos) <= _distanza(Mondo.in_simulazione(v.global_position)):
		return false
	_libera(peggio)
	_stati.erase(peggio.chi)
	return true


func _libera(s: Stato) -> void:
	if s.nodo == null or not is_instance_valid(s.nodo):
		return
	var rid: RID = s.nodo.multimesh.get_rid()
	for i: int in Scoppi.SBUFFI_AEREO:
		RenderingServer.multimesh_instance_set_transform(rid, i, Traccianti.NIENTE)
	_liberi.append(s.nodo)
	s.nodo = null


func _distanza(pos: Vector3) -> float:
	if _camera == null or not _camera.is_inside_tree():
		return 0.0
	return Mondo.in_scena(pos).distance_to(_camera.global_position)
