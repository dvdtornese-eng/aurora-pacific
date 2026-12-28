extends Node3D
## Nuvole per i telefoni: ogni nuvola è la sua forma intera cotta di lato, da 32 gradi e dall'alto (cuoci.py), su un solo
## cartello di otto punti che segue il contorno del disegno (un secondo foglio solo per quella in cui si sta entrando).
## Stesso elenco, stessi posti e stesse misure delle volumetriche. Tutto in un MultiMesh (una chiamata), ordinato dal più
## lontano, con un tetto a quante volte si ridisegna lo schermo.
## Si arriva a 52 km: lontano restano solo le nuvole medie e grandi, che svaniscono per gradi (sagoma.gdshader).
## In più: il coperto del maltempo (un piano) e il bianco dentro la nuvola.
##
## Il processore rifà l'elenco a rate (LAVORO unità a fotogramma): i cartelli stanno fermi rispetto a un'ancora che si
## muove col vento, e tutto ciò che dipende dalla distanza della camera lo calcola lo shader. Solo dopo un salto della
## camera l'elenco si rifà tutto in una volta. Niente allocazioni mentre si vola.

const Meteo := preload("res://nuvole/meteo.gd")
const RISORSE := "res://nuvole/risorse/"
const ORIZZONTE := 52000.0          # come in sagoma.gdshader, con le altre tre misure qui sotto
const LONTANO_PICCOLE := 22000.0    # fin dove si vedono le piccole (raggio 320); le grandi (850) fino all'orizzonte
const PICCOLO := 0.005              # sotto questa mezza altezza sullo schermo non vale la pena disegnare
const LONTANI := 250               # cartelli in più, oltre il tetto del profilo, per l'orizzonte (le piccole sono tante)
const TETTO_CARTELLI := 600
const FOGLI_IN_PIU := 24            # posti per i fogli davanti delle nuvole in cui si sta entrando
const FOGLIO_DAVANTI := 4.0         # segno nel quarto numero del cartello (come in sagoma.gdshader)
const SFUMA_TETTO := 0.15
const DUE_FOGLI := 2.0              # entro tanti raggi la nuvola ha due fogli (come in sagoma.gdshader)
const MARGINE_FOGLI := 500.0        # metri di anticipo: la camera si muove mentre l'elenco resta lo stesso
const TETTO_GRANDI := 1.35          # schermi ridisegnati dalle nuvole che coprono almeno l'1% dello schermo
const TETTO_PICCOLE := 0.7          # e da quelle piccole e lontane
const TETTO_FOGLI := 0.6             # e dai secondi fogli, a parte: non tolgono posto alle nuvole dietro (farebbe scatti)
const PASSO_OPACITA := 0.18          # di quanto può cambiare un cartello da un elenco al successivo: il tetto non fa scatti
const PICCOLA_AREA := 0.01
const PARTE_DISEGNATA := 0.4        # parte del rettangolo di due raggi per due mezze altezze davvero disegnata
const PARTE_VICINA := 0.9           # da vicino la nuvola riempie il suo rettangolo: contata al 40% il tetto sforava
const QUADRETTO := 4000.0
const LATI := 8                     # quadretti per lato del quadrato che si ripete
const VICINE := 16000.0              # entro qui nessuna nuvola inquadrata si perde per il tetto dei cartelli
const CANDIDATI := 4096             # posti per i candidati (l'indice sta in 12 bit)
const LAVORO := 420                 # unità a fotogramma: una nuvola guardata 1, un cartello scritto 2, quattro quadretti scartati 1
const MARGINE := 0.34               # radianti in più attorno allo sguardo: ci si gira mentre l'elenco si rifà
const SPOSTATA := 150.0             # metri e
const GIRATA := 0.05                # radianti dopo i quali si ricomincia un giro
const SALTO := 150.0                # metri e
const SCATTO := 0.2                 # radianti in un solo fotogramma: è uno stacco, l'elenco si rifà subito
const RAGGI := 80                   # la ruota del coperto: spicchi, e anelli in metri
const ANELLI: Array[float] = [900.0, 2000.0, 3500.0, 5500.0, 8000.0, 11500.0, 16000.0, 22000.0, 30000.0, 40000.0, 52000.0]
const DATI := 6                     # numeri per nuvola in _n

enum {FERMO, GUARDA, SCEGLI, ORDINA, SCRIVI}

var meteo: Meteo
var schermi_ridisegnati: float = 0.0
var disegnati: int = 0
var secondi_fogli: float = 0.0      # schermi ridisegnati in più dal secondo foglio delle nuvole vicine
var lavoro: int = 0                 # unità fatte nell'ultimo fotogramma
var subito: int = 0                 # quante volte l'elenco è stato rifatto tutto in una volta
var giri: int = 0                   # elenchi completati
var camera: Camera3D

var _massimo: int = 300
var _multi := MultiMesh.new()
var _nodo := MultiMeshInstance3D.new()
var _cartelli := ShaderMaterial.new()
var _velo: MeshInstance3D
var _dentro: MeshInstance3D
# le nuvole, in file di numeri: x, z, raggio, altezza, forma, specchio
var _n := PackedFloat32Array()
var _w := PackedFloat32Array()      # densità, +2 se cumulonembo
var _limite := PackedFloat32Array() # fin dove si vede
var _op := PackedFloat32Array()     # l'opacità data a ogni nuvola nell'ultimo elenco (-1: mai), e al suo secondo foglio
var _op_f := PackedFloat32Array()
var _stacco: bool = true            # elenco rifatto tutto in una volta: le opacità vanno subito al loro posto
var _quadretti: Array[PackedInt32Array] = []
var _dati := PackedFloat32Array()   # i numeri del giro in corso
var _a_schermo := PackedFloat32Array()      # quelli dell'elenco che si vede (si scambiano, senza copie)
# il giro in corso
var _passo: int = FERMO
var _cella: int = 0
var _nella: int = 0
var _quanti: int = 0
var _scelti: int = 0
var _scritti: int = 0
var _c_id := PackedInt32Array()
var _c_x := PackedFloat32Array()
var _c_z := PackedFloat32Array()
var _c_d := PackedFloat32Array()
var _c_peso := PackedFloat32Array()
var _chiavi := PackedInt64Array()
var _ancora := Vector2.ZERO         # dove si guardava (coordinate meteo) all'inizio del giro
var _quota: float = 0.0
var _avanti := Vector3.FORWARD
var _destra := Vector3.RIGHT
var _su := Vector3.UP
var _tan: float = 0.6
var _forma: float = 1.78
var _cono: float = -1.0
var _grandi: float = 0.0
var _piccole: float = 0.0
var _fogli: float = 0.0
var _davanti: int = 0               # quanti fogli davanti ha l'elenco in corso
var _fatti: int = 0                 # posti già scritti, dal fondo dell'elenco
var _totale: int = 0                # cartelli dell'elenco a schermo, fogli davanti compresi
# l'elenco a schermo
var _mostrata_ancora := Vector2.ZERO
var _mostrato_avanti := Vector3.ZERO    # zero = non c'è ancora un elenco
var _mostrato_tan: float = 0.0
var _sgombro: float = 0.0               # metri: entro qui non si scrive nessun cartello (0 = dappertutto)
var _prima_qui := Vector2.ZERO
var _prima_quota: float = 0.0
var _prima_avanti := Vector3.ZERO


func prepara(m: Meteo, p: ProfiloGrafico) -> void:
	meteo = m
	_massimo = mini((p.nuvole_sagome_max if p.nuvole_sagome_max > 0 else 300) + LONTANI, TETTO_CARTELLI)
	var materiale: ShaderMaterial = _cartelli
	materiale.shader = load("res://nuvole/sagome/sagoma.gdshader")
	materiale.set_shader_parameter(&"luci_a", load(RISORSE + "atlante_a.png"))
	materiale.set_shader_parameter(&"luci_b", load(RISORSE + "atlante_b.png"))
	materiale.set_shader_parameter(&"rumore", _rumore_cartelli())
	_contorni()
	materiale.render_priority = -100
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_custom_data = true
	_multi.mesh = _poligono()
	_multi.instance_count = _massimo + FOGLI_IN_PIU
	_multi.visible_instance_count = 0
	_nodo.multimesh = _multi
	_nodo.material_override = materiale
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.custom_aabb = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	add_child(_nodo)
	_dati.resize((_massimo + FOGLI_IN_PIU) * 16)
	_a_schermo.resize((_massimo + FOGLI_IN_PIU) * 16)
	_c_id.resize(CANDIDATI)
	_c_x.resize(CANDIDATI)
	_c_z.resize(CANDIDATI)
	_c_d.resize(CANDIDATI)
	_c_peso.resize(CANDIDATI)
	_chiavi.resize(CANDIDATI)
	_monta_velo()
	_monta_dentro()


## il cartello: un ventaglio di otto punti; dove stanno lo decide lo shader secondo la forma e la vista (contorni)
func _poligono() -> ArrayMesh:
	var v := PackedVector3Array()
	var indici := PackedInt32Array()
	for k: int in 8:
		v.append(Vector3(k, 0, 0))
	for k: int in range(1, 7):
		indici.append_array([0, k, k + 1])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## i poligoni delle 48 viste e le stime per le nuvole lontane, cotti da cuoci.py
func _contorni() -> void:
	var testo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RISORSE + "atlante_contorni.json"))
	var numeri := PackedVector4Array()
	for v: Array in testo["viste"]:
		for k: int in 4:
			numeri.append(Vector4(v[k * 4], v[k * 4 + 1], v[k * 4 + 2], v[k * 4 + 3]))
	_cartelli.set_shader_parameter(&"contorni", numeri)
	var lontano: Dictionary = testo["lontano"]
	for nome: String in ["dietro", "sotto", "cielo"]:
		var c: Array = lontano[nome]
		_cartelli.set_shader_parameter("stima_" + nome, Vector3(c[0], c[1], c[2]))


## quattro rumori in una lettura sola, dalla stessa fetta delle altre versioni: grana, grana fine, strappi, bolle
func _rumore_cartelli() -> ImageTexture:
	var fetta := FileAccess.get_file_as_bytes(RISORSE + "rumore_piccolo.bin").slice(0, 128 * 128)
	var tutti := PackedByteArray()
	tutti.resize(128 * 128 * 4)
	for y: int in 128:
		for x: int in 128:
			var o: int = (y * 128 + x) * 4
			tutti[o] = fetta[y * 128 + x]
			tutti[o + 1] = fetta[((y * 3 + 14) % 128) * 128 + (x * 3 + 47) % 128]
			tutti[o + 2] = fetta[((y * 2 + 22) % 128) * 128 + (x * 2 + 52) % 128]
			tutti[o + 3] = fetta[((y * 5 + 71) % 128) * 128 + (x * 5 + 9) % 128]
	var i := Image.create_from_data(128, 128, false, Image.FORMAT_RGBA8, tutti)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


## una fetta del rumore volumetrico: lo stesso disegno delle altre versioni
func _fetta_rumore() -> ImageTexture:
	var fetta := FileAccess.get_file_as_bytes(RISORSE + "rumore_piccolo.bin").slice(0, 128 * 128)
	var i := Image.create_from_data(128, 128, false, Image.FORMAT_L8, fetta)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _monta_velo() -> void:
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://nuvole/sagome/velo.gdshader")
	materiale.set_shader_parameter(&"rumore", _fetta_rumore())
	materiale.render_priority = -101
	_velo = MeshInstance3D.new()
	_velo.mesh = _ruota()
	_velo.material_override = materiale
	_velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_velo)


## il coperto è una ruota attorno alla camera: raggi fitti quanto le fasce dell'orizzonte (aria.gdshaderinc), anelli fitti vicino
static func _ruota() -> ArrayMesh:
	var v: PackedVector3Array = [Vector3.ZERO]
	var indici: PackedInt32Array = []
	for a: int in ANELLI.size():
		for k: int in RAGGI:
			var qui: int = 1 + a * RAGGI + k
			var dopo: int = 1 + a * RAGGI + (k + 1) % RAGGI
			v.append(Vector3(cos(TAU * k / RAGGI), 0.0, sin(TAU * k / RAGGI)) * ANELLI[a])
			if a == 0:
				indici.append_array([0, qui, dopo])
			else:
				indici.append_array([qui - RAGGI, qui, dopo, qui - RAGGI, dopo, dopo - RAGGI])
	var d: Array = []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	return m


func _monta_dentro() -> void:
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://nuvole/sagome/dentro.gdshader")
	materiale.set_shader_parameter(&"rumore", (_velo.material_override as ShaderMaterial).get_shader_parameter(&"rumore"))
	materiale.render_priority = 100          # sopra tutto: si è dentro la nuvola
	# quattro fogli grandi quanto lo schermo, dal più vicino: in z il numero del foglio
	var v: PackedVector3Array = []
	var indici: PackedInt32Array = []
	for k: int in 4:
		v.append_array([Vector3(-1, -1, k), Vector3(1, -1, k), Vector3(-1, 1, k), Vector3(1, 1, k)])
		for i: int in [0, 1, 2, 1, 3, 2]:
			indici.append(k * 4 + i)
	var d: Array = []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_INDEX] = indici
	var fogli := ArrayMesh.new()
	fogli.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	_dentro = MeshInstance3D.new()
	_dentro.mesh = fogli
	_dentro.material_override = materiale
	_dentro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dentro.custom_aabb = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	_dentro.visible = false
	add_child(_dentro)


func rigenera(nuova: bool) -> void:
	if nuova or _quadretti.is_empty():
		_riparti()
	_velo.visible = meteo.strato > 0.01
	(_velo.material_override as ShaderMaterial).set_shader_parameter(&"strato", meteo.strato)
	_cartelli.set_shader_parameter(&"strato", meteo.strato)
	var fasce := Vector2(Meteo.SGOMBRO_DA, Meteo.SGOMBRO_A) if Meteo.sgombro() > 0.0 else Vector2.ZERO
	_cartelli.set_shader_parameter(&"sgombro", fasce)
	(_velo.material_override as ShaderMaterial).set_shader_parameter(&"sgombro", fasce)
	if _sgombro != fasce.x:
		_sgombro = fasce.x
		_mostrato_avanti = Vector3.ZERO      # l'elenco a schermo va rifatto
	_aggiorna()


func _process(_delta: float) -> void:
	if meteo != null:
		_aggiorna()


## le nuvole divise in quadretti di 4 km, per guardare solo quelle davanti
func _riparti() -> void:
	var quante: int = meteo.nuvole.size()
	_n.resize(quante * DATI)
	_w.resize(quante)
	_limite.resize(quante)
	_op.resize(quante)
	_op.fill(-1.0)
	_op_f.resize(quante)
	_op_f.fill(-1.0)
	var liste: Array[Array] = []
	for k: int in LATI * LATI:
		liste.append([])
	for i: int in quante:
		var n: Dictionary = meteo.nuvole[i]
		var c: Vector2 = n["centro"]
		var raggio: float = n["raggio"]
		var torre: bool = int(n["tipo"]) == 1
		_n[i * DATI] = c.x
		_n[i * DATI + 1] = c.y
		_n[i * DATI + 2] = raggio
		_n[i * DATI + 3] = n["alta"]
		_n[i * DATI + 4] = n["forma"]
		_n[i * DATI + 5] = n["specchio"]
		_w[i] = float(n["densa"]) + (2.0 if torre else 0.0)
		_limite[i] = ORIZZONTE if torre else lerpf(LONTANO_PICCOLE, ORIZZONTE, smoothstep(320.0, 850.0, raggio))
		liste[(int(c.y / QUADRETTO) % LATI) * LATI + int(c.x / QUADRETTO) % LATI].append(i)
	_quadretti.clear()
	for l: Array in liste:
		# prima quelle che si vedono più lontano: nei quadretti distanti ci si ferma presto
		l.sort_custom(func(a: int, b: int) -> bool: return _limite[a] > _limite[b])
		_quadretti.append(PackedInt32Array(l))
	# l'elenco a schermo non vale più
	_passo = FERMO
	_mostrato_avanti = Vector3.ZERO


func _aggiorna() -> void:
	if camera == null or not camera.is_inside_tree():
		return
	var spinta: Vector2 = Mondo.vento * Mondo.tempo
	var vero: Vector3 = Mondo.in_simulazione(camera.global_position)
	var qui := Vector2(vero.x - spinta.x, vero.z - spinta.y)
	var avanti: Vector3 = -camera.global_basis.z
	var tan_mezzo: float = tan(deg_to_rad(camera.fov) * 0.5)
	lavoro = 0
	# uno stacco di camera si riconosce dal salto in un solo fotogramma; in volo non succede mai
	var da_rifare: bool = _mostrato_avanti == Vector3.ZERO or qui.distance_to(_prima_qui) > SALTO or absf(vero.y - _prima_quota) > SALTO \
			or avanti.angle_to(_prima_avanti) > SCATTO or avanti.angle_to(_mostrato_avanti) > MARGINE * 1.6 or absf(tan_mezzo - _mostrato_tan) > 0.08
	_prima_qui = qui
	_prima_quota = vero.y
	_prima_avanti = avanti
	if da_rifare:
		subito += 1
		_stacco = true
		_comincia(qui, vero.y, avanti, tan_mezzo)
		_lavora(1 << 30)
	else:
		if _passo == FERMO and (qui.distance_to(_mostrata_ancora) > SPOSTATA or avanti.angle_to(_mostrato_avanti) > GIRATA):
			_stacco = false
			_comincia(qui, vero.y, avanti, tan_mezzo)
		if _passo != FERMO:
			_lavora(LAVORO)
	# i cartelli stanno fermi rispetto all'ancora: il nodo li porta col vento e segue lo scatto dell'origine
	_nodo.position = Vector3(_mostrata_ancora.x + spinta.x - Mondo.origine.x, 0.0, _mostrata_ancora.y + spinta.y - Mondo.origine.z)
	var occhio: Vector3 = camera.global_position
	_velo.global_position = Vector3(occhio.x, 1150.0, occhio.z)
	_bianco_dentro(qui, vero.y, avanti)


## dentro una nuvola: tutto diventa bianco, meno il proprio aereo
func _bianco_dentro(qui: Vector2, quota: float, avanti: Vector3) -> void:
	if _sgombro > 0.0:       # nessuna nuvola dove si gioca: non ci si entra mai
		_dentro.visible = false
		return
	# anche quella subito davanti, così ci si entra per gradi
	var fitta: float = 0.0
	for k: int in 3:
		var avanzo: float = k * 70.0
		fitta = maxf(fitta, meteo.densita_meteo(qui.x + avanti.x * avanzo, quota + avanti.y * avanzo, qui.y + avanti.z * avanzo) * (1.0 - 0.3 * k))
	_dentro.visible = fitta > 0.01
	if _dentro.visible:
		var m := _dentro.material_override as ShaderMaterial
		m.set_shader_parameter(&"quanto", smoothstep(0.0, 0.9, fitta))
		m.set_shader_parameter(&"vicino", fin_dove_si_vede(get_viewport().get_visible_rect().size.aspect()))


## metri entro cui dentro una nuvola ci si vede ancora: ci deve stare il proprio aereo. Con lo schermo in piedi la camera della
## Regia si allontana (regia/inquadratura.gd)
static func fin_dove_si_vede(aspetto: float) -> float:
	return 52.0 * maxf(1.0, 1.15 / aspetto)


func _comincia(qui: Vector2, quota: float, avanti: Vector3, tan_mezzo: float) -> void:
	_ancora = qui
	_quota = quota
	_avanti = avanti
	_destra = camera.global_basis.x
	_su = camera.global_basis.y
	_tan = tan_mezzo
	_forma = get_viewport().get_visible_rect().size.aspect()
	_cono = cos(minf(atan(tan_mezzo * sqrt(1.0 + _forma * _forma)) + MARGINE, 1.6))
	_passo = GUARDA
	_cella = 0
	_nella = 0
	_quanti = 0


## porta avanti il giro in corso per al più `quanto` unità
func _lavora(quanto: int) -> void:
	while _passo != FERMO and lavoro < quanto:
		match _passo:
			GUARDA:
				_guarda(quanto)
			SCEGLI, ORDINA:
				# un riordino vale un fotogramma intero: non si somma al resto
				if lavoro > 0 and quanto == LAVORO:
					return
				lavoro += LAVORO
				if quanto == LAVORO:
					quanto = 0             # il resto del giro al prossimo fotogramma
				if _passo == SCEGLI:
					_scegli()
				else:
					_ordina()
			SCRIVI:
				_scrivi(quanto)


## i quadretti attorno all'ancora, e dentro a quelli davanti le nuvole una per una
func _guarda(quanto: int) -> void:
	var mezzo_lato: int = ceili(ORIZZONTE / QUADRETTO)
	var lato: int = mezzo_lato * 2 + 1
	var primo_x: int = floori(_ancora.x / QUADRETTO) - mezzo_lato
	var primo_z: int = floori(_ancora.y / QUADRETTO) - mezzo_lato
	var seno: float = sqrt(maxf(1.0 - _cono * _cono, 0.0))
	var ax: float = _avanti.x
	var ay: float = _avanti.y
	var az: float = _avanti.z
	while _cella < lato * lato:
		if lavoro >= quanto:
			return
		var gx: int = primo_x + _cella % lato
		var gz: int = primo_z + _cella / lato
		if _nella == 0:
			lavoro += 1 if _cella % 4 == 0 else 0
			var mx: float = (gx + 0.5) * QUADRETTO - _ancora.x
			var mz: float = (gz + 0.5) * QUADRETTO - _ancora.y
			var my: float = 2000.0 - _quota
			var lontano: float = sqrt(mx * mx + my * my + mz * mz)
			if lontano - 6500.0 > ORIZZONTE or mx * ax + my * ay + mz * az < lontano * _cono - 6500.0 * (seno + 1.0):
				_cella += 1
				continue
		var lista: PackedInt32Array = _quadretti[posmod(gz, LATI) * LATI + posmod(gx, LATI)]
		var dx: float = (gx + 0.5) * QUADRETTO - _ancora.x
		var dz: float = (gz + 0.5) * QUADRETTO - _ancora.y
		var almeno: float = sqrt(dx * dx + dz * dz) - QUADRETTO * 0.71
		# il quadrato del meteo si ripete: i quadretti si contano senza tornare da capo, fino all'orizzonte
		var sx: float = floorf(float(gx) / LATI) * Meteo.PERIODO - _ancora.x
		var sz: float = floorf(float(gz) / LATI) * Meteo.PERIODO - _ancora.y
		while _nella < lista.size():
			if lavoro >= quanto:
				return
			lavoro += 1
			var i: int = lista[_nella]
			_nella += 1
			var limite: float = _limite[i]
			if limite < almeno:
				_nella = lista.size()
				break
			var o: int = i * DATI
			var x: float = _n[o] + sx
			var z: float = _n[o + 1] + sz
			var piano: float = x * x + z * z
			if piano > limite * limite:
				continue
			var raggio: float = _n[o + 2]
			# dentro il raggio sgombro la scheda la spegnerebbe comunque: non le si fa nemmeno il cartello
			if _sgombro > 0.0 and sqrt(piano) - raggio < _sgombro - SPOSTATA * 3.0:
				continue
			var alta: float = _n[o + 3]
			var y: float = Meteo.BASE + alta * 0.5 - _quota
			var dist: float = sqrt(piano + y * y)
			var fondo: float = x * ax + y * ay + z * az
			var grande: float = maxf(raggio, alta * 0.5)
			if fondo < dist * _cono - grande * (seno + 1.0):
				continue
			var mezza: float = maxf(alta * 0.5, raggio * 0.5 * absf(y) / maxf(dist, 1.0)) / maxf(dist, 1.0)
			if mezza < PICCOLO * _tan or _quanti >= CANDIDATI:
				continue
			# prima quelle che si vedono grandi nello schermo; quelle nel margine valgono meno
			# con un largo margine: quando l'elenco andrà a schermo lo sguardo si sarà già girato un po'
			var davanti: bool = fondo > 0.0 and absf(x * _destra.x + y * _destra.y + z * _destra.z) < fondo * _tan * _forma * 1.8 + raggio \
					and absf(x * _su.x + y * _su.y + z * _su.z) < fondo * _tan * 1.8 + alta
			_c_id[_quanti] = i
			_c_x[_quanti] = x
			_c_z[_quanti] = z
			_c_d[_quanti] = dist
			var vicina: float = VICINE / maxf(dist, 1.0)
			_c_peso[_quanti] = mezza * (maxf(vicina * vicina, 1.0) if davanti else 0.3)
			_quanti += 1
		_cella += 1
		_nella = 0
	_passo = SCEGLI


## se sono troppe si tengono le più grandi sullo schermo (chiavi intere: l'ordine è svelto)
func _scegli() -> void:
	_scelti = mini(_quanti, _massimo)
	if _quanti > _massimo:
		_chiavi.fill(1 << 62)
		for k: int in _quanti:
			_chiavi[k] = (int((1000.0 - minf(_c_peso[k], 1000.0)) * 1e7) << 12) | k
		_chiavi.sort()
	else:
		for k: int in _quanti:
			_chiavi[k] = k
	_passo = ORDINA


## le scelte in ordine di distanza, dalla più vicina
func _ordina() -> void:
	for k: int in _scelti:
		var i: int = _chiavi[k] & 0xFFF
		_chiavi[k] = (int(_c_d[i]) << 12) | i
	for k: int in range(_scelti, CANDIDATI):
		_chiavi[k] = 1 << 62
	_chiavi.sort()
	_scritti = 0
	_grandi = 0.0
	_piccole = 0.0
	_fogli = 0.0
	_davanti = 0
	_fatti = 0
	# i cumulonembi prendono la loro parte di schermo prima di tutti
	for k: int in _scelti:
		var i: int = _chiavi[k] & 0xFFF
		if _w[_c_id[i]] >= 2.0:
			_grandi += _area(i)
		if _davanti < FOGLI_IN_PIU and _doppia(i):
			_davanti += 1
	_passo = SCRIVI


## se il candidato `k` è così vicino da volere anche il foglio davanti
func _doppia(k: int) -> bool:
	var raggio: float = _n[_c_id[k] * DATI + 2]
	return raggio >= 520.0 and _c_d[k] < DUE_FOGLI * raggio + MARGINE_FOGLI


## da 1 (entro un raggio e un quarto) a 0 (oltre due), per gradi: un conto a scatti farebbe scattare le nuvole dietro
func _vicinanza(raggio: float, distanza: float) -> float:
	return 1.0 - smoothstep(raggio * 1.25, raggio * DUE_FOGLI, distanza)


## quante volte lo schermo ridisegna il candidato `k` (solo la parte che ci sta dentro)
func _area(k: int) -> float:
	var o: int = _c_id[k] * DATI
	var x: float = _c_x[k]
	var z: float = _c_z[k]
	var raggio: float = _n[o + 2]
	var alta: float = _n[o + 3]
	var y: float = Meteo.BASE + alta * 0.5 - _quota
	var fondo: float = maxf(x * _avanti.x + y * _avanti.y + z * _avanti.z, raggio * 0.6) * _tan
	# visto dall'alto il cartello è più alto: fino al diametro
	var piano: float = x * x + z * z
	var su: float = absf(y) / maxf(sqrt(piano + y * y), 1.0)
	var semi: float = alta * 0.5 * sqrt(maxf(1.0 - su * su, 0.0)) + raggio * su
	return _quota_lato((x * _destra.x + y * _destra.y + z * _destra.z) / fondo / _forma, raggio / fondo / _forma) \
			* _quota_lato((x * _su.x + y * _su.y + z * _su.z) / fondo, semi / fondo) \
			* lerpf(PARTE_DISEGNATA, PARTE_VICINA, _vicinanza(raggio, _c_d[k]))


## i numeri dei cartelli, contando dal più vicino quante volte si ridisegna lo schermo: raggiunto il tetto, i cartelli
## grandi che stanno dietro (in gran parte coperti) svaniscono. Nel MultiMesh vanno dal più lontano.
func _scrivi(quanto: int) -> void:
	while _scritti < _scelti:
		if lavoro >= quanto:
			return
		lavoro += 2
		var k: int = _chiavi[_scritti] & 0xFFF
		var i: int = _c_id[k]
		var o: int = i * DATI
		var alta: float = _n[o + 3]
		var mezzo_y: float = Meteo.BASE + alta * 0.5
		var opaco: float = 1.0
		if _w[i] < 2.0:          # i cumulonembi si vedono sempre: il loro posto è già contato in _ordina
			var area: float = _area(k)
			if area < PICCOLA_AREA:
				if _piccole + area > TETTO_PICCOLE:
					opaco = 0.0
				else:
					_piccole += area
			else:
				# chi ci sta si disegna intero, chi sfora di poco svanisce
				opaco = clampf((TETTO_GRANDI - _grandi - area) / SFUMA_TETTO + 1.0, 0.0, 1.0)
				_grandi += area * ceilf(opaco)
		opaco = _per_gradi(_op, i, opaco)
		# il foglio davanti va dopo quello di dietro nel MultiMesh: si disegna sopra
		if _fatti - _scritti < _davanti and _doppia(k):
			# anche il secondo foglio ha il suo tetto: se non ci sta, la nuvola resta con quello di dietro
			var area_f: float = _area(k) * _vicinanza(_n[o + 2], _c_d[k])
			var davanti: float = opaco
			if _w[i] < 2.0:
				davanti *= clampf((TETTO_FOGLI - _fogli - area_f) / SFUMA_TETTO + 1.0, 0.0, 1.0)
			_fogli += area_f * ceilf(davanti)
			davanti = _per_gradi(_op_f, i, davanti)
			_metti(k, o, mezzo_y, davanti, _w[i] + FOGLIO_DAVANTI)
		_metti(k, o, mezzo_y, opaco, _w[i])
		_scritti += 1
	# pronto: si scambia l'elenco a schermo
	var libero: PackedFloat32Array = _a_schermo
	_a_schermo = _dati
	_dati = libero
	_multi.buffer = _a_schermo
	_totale = _scelti + _davanti
	_multi.visible_instance_count = _totale
	disegnati = _scelti
	schermi_ridisegnati = _grandi + _piccole
	secondi_fogli = _fogli
	_mostrata_ancora = _ancora
	_mostrato_avanti = _avanti
	_mostrato_tan = _tan
	giri += 1
	_passo = FERMO
	if OS.has_environment("NUVOLE_CONTA"):
		print("NUVOLE sagome %d (candidate %d), schermi ridisegnati %.2f" % [disegnati, _quanti, schermi_ridisegnati])


## verso l'opacità voluta un passo per elenco (dopo uno stacco, subito)
func _per_gradi(ultime: PackedFloat32Array, i: int, voluta: float) -> float:
	var ora: float = voluta if _stacco or ultime[i] < 0.0 else move_toward(ultime[i], voluta, PASSO_OPACITA)
	ultime[i] = ora
	return ora


## scrive un cartello nel primo posto libero partendo dal fondo (il MultiMesh va dal più lontano)
func _metti(k: int, o: int, mezzo_y: float, opaco: float, quarto: float) -> void:
	var d: int = (_scelti + _davanti - 1 - _fatti) * 16
	_dati[d] = _n[o + 2]
	_dati[d + 3] = _c_x[k]
	_dati[d + 5] = _n[o + 3]
	_dati[d + 7] = mezzo_y
	_dati[d + 10] = 1.0
	_dati[d + 11] = _c_z[k]
	_dati[d + 12] = _n[o + 4]
	_dati[d + 13] = _n[o + 5]
	_dati[d + 14] = opaco
	_dati[d + 15] = quarto
	_fatti += 1


## quanta parte di un lato dello schermo (da -1 a 1) copre un tratto con quel centro e quella mezza misura
static func _quota_lato(centro: float, mezza: float) -> float:
	return maxf(minf(centro + mezza, 1.0) - maxf(centro - mezza, -1.0), 0.0) * 0.5


## i cartelli a schermo, per le prove: [posto in coordinate meteo (x, y di mezzo, z), raggio, forma, opacità]
func voci() -> Array[Array]:
	var out: Array[Array] = []
	for k: int in _totale:
		var d: int = k * 16
		if _a_schermo[d + 15] >= FOGLIO_DAVANTI:
			out[-1][4] = _a_schermo[d + 14]      # il secondo foglio viene subito dopo il suo primo
			continue
		out.append([Vector3(_a_schermo[d + 3] + _mostrata_ancora.x, _a_schermo[d + 7], _a_schermo[d + 11] + _mostrata_ancora.y),
			_a_schermo[d], int(_a_schermo[d + 12]), _a_schermo[d + 14], 0.0])
	return out
