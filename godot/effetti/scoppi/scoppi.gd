class_name Scoppi
extends Node3D
## Scoppi, colonne d'acqua e di terra, incendi e colpi piccoli. La forma di ognuno sta in ricette.gd, il disegno in
## particelle.gdshader. Qui si scrivono le particelle una volta sola, quando l'effetto nasce; poi non c'è più niente da fare.
##
##   lancia(nome, pos, scala, verso, vel, suolo) -> id     un effetto intero in una chiamata di disegno
##   spegni(id)                                            incendi: smette di nascere, il fumo che c'è finisce la sua vita
##   colpetto(nome, pos, scala, verso, vel, suolo, cresce, pelle)   un colpo o uno schizzo: tutti insieme in una sola chiamata
##   svuota(), imposta_profilo(p), imposta_camera(c)
## Posizioni in coordinate VERE. Il caso viene da posizione e tempo: lo stesso scoppio nel replay è identico.

## tenuto in memoria con lo script: liberato alla chiusura della scena, il programma della scheda si rifà in volo
const SHADER: Shader = preload("res://effetti/scoppi/particelle.gdshader")
## il rumore arriva col pacchetto del volo: si carica quando si fa il materiale, non con lo script (che il menu legge prima)
const RUMORE: String = "res://effetti/danni/rumore.png"
const POSTI_PC: int = 28          ## effetti interi insieme
const POSTI_TELEFONO: int = 14
const VICINO_DA_VEDERE: float = 5000.0      ## m: oltre, una bomba è un puntino e il posto lo cede
const DA_VEDERE: float = 3.0       ## s: un aereo, una bomba o un siluro appena scoppiati non cedono il posto alla contraerea (25/12: vicino a una nave sparivano appena nati)
const PARTICELLE: int = 64        ## per effetto
const COLPETTI: int = 480         ## particelle dei colpi piccoli, ad anello
const CORTINA: int = 1350         ## particelle degli scoppi contraerei lontani, ad anello: nove per salva, 150 salve in cielo
const SALVA_COLPI: int = 3        ## da lontano ogni scoppio si vede come una salva di tre, aperta sopra il bersaglio
## ciò che brucia e illumina attorno: x raggio (m) a scala 1, y forza
const FUOCHI_CHE_ILLUMINANO: Dictionary[StringName, Vector2] = {&"incendio": Vector2(65.0, 1.0), &"fuoco_mare": Vector2(60.0, 1.0), &"rogo": Vector2(100.0, 1.2), &"fila": Vector2(80.0, 1.0), &"nafta": Vector2(150.0, 1.3)}
const SBUFFI_AEREO: int = 128     ## fumo e fuoco di un aereo colpito, ad anello
const NUMERI: int = 20            ## numeri per particella: 12 di posizione, 4 di colore, 4 liberi
const VIA_FOGLI: String = "res://effetti/fogli/"
const SI_VEDE_FINO_A: float = 60.0     ## metri: da qui in là i colpetti con `cresce` si ingrandiscono con la distanza. Lo fa particelle.gdshader, stesso numero

class Posto:
	var mm: MultiMesh
	var nodo: MultiMeshInstance3D
	var id: int = -1
	var nome: StringName = &""
	var libero_da: float = -1.0       ## ora del mondo in cui l'effetto è finito
	var pos: Vector3
	var vel: Vector3                  ## di chi porta l'effetto (solo incendi)
	var nato: float = 0.0
	var largo: float = 60.0

var annota: Callable            ## (nome, pos, id) a ogni effetto che nasce: il registro di chi li ha causati
var _posti: Array[Posto] = []
var _quanti: int = POSTI_PC
var _numero: int = 0
var _camera: Camera3D
var _telefono: bool = false
var _densita: float = 1.0
var _materiali: Dictionary[StringName, ShaderMaterial] = {}
var _ricette: Dictionary[StringName, Array] = {}
var _texture: Dictionary[String, Texture] = {}
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()   ## solo per l'occhio, sempre con un seme
var _dati: PackedFloat32Array = []
var _colpetti: MultiMesh
var _colpetto_n: int = 0
var _cortina: MultiMesh
var _cortina_n: int = 0
var _strati_cortina: Array = []
var _quadro: ArrayMesh
var _strati_aerei: Array = []


func _init() -> void:
	_dati.resize(PARTICELLE * NUMERI)
	_quadro = _crea_quadro()
	Mondo.origine_spostata.connect(_origine_spostata)


func imposta_profilo(p: ProfiloGrafico) -> void:
	_telefono = p.leggero()
	_densita = p.particelle_densita
	_quanti = POSTI_TELEFONO if _telefono else POSTI_PC
	_materiali.clear()
	_ricette.clear()
	_texture.clear()
	for nome: StringName in RicetteScoppi.TUTTE:
		var r: Dictionary = RicetteScoppi.TUTTE[nome]
		# gli strati `ricco` solo a particelle piene (computer, «Ultra»): telefono e «Alta» non pesano più di prima
		var suoi_strati: Array = (r["strati"] as Array).filter(func(x: Dictionary) -> bool: return _densita >= 1.0 or not x.get("ricco", false))
		_ricette[nome] = _completa(suoi_strati, r["fogli"])
		_materiali[nome] = _materiale(_ricette[nome], r["fogli"])
	var piccoli: Array = []
	for nome: StringName in RicetteScoppi.COLPETTI:
		var suoi: Array = _completa(RicetteScoppi.COLPETTI[nome]["strati"], RicetteScoppi.FOGLI_COLPETTI)
		for s: Dictionary in suoi:
			s["indice"] = int(s["indice"]) + piccoli.size()
		piccoli.append_array(suoi)
		_ricette[nome] = suoi
	for vecchio: Node in get_children():
		remove_child(vecchio)
		vecchio.queue_free()
	_posti.clear()
	for i: int in _quanti:
		_posti.append(_crea_posto())
	_strati_aerei = _completa(RicetteScoppi.AEREI["strati"], RicetteScoppi.AEREI["fogli"])
	_materiali[&"_aerei"] = _materiale(_strati_aerei, RicetteScoppi.AEREI["fogli"])
	_colpetti = MultiMesh.new()
	_prepara_multimesh(_colpetti, COLPETTI)
	var nodo: MultiMeshInstance3D = _crea_nodo(_colpetti)
	nodo.material_override = _materiale(piccoli, RicetteScoppi.FOGLI_COLPETTI)
	nodo.custom_aabb = AABB(Vector3(-40000.0, -2000.0, -40000.0), Vector3(80000.0, 22000.0, 80000.0))
	_strati_cortina = _completa(RicetteScoppi.CORTINA["strati"], RicetteScoppi.CORTINA["fogli"])
	_cortina = MultiMesh.new()
	_prepara_multimesh(_cortina, CORTINA)
	var lontani: MultiMeshInstance3D = _crea_nodo(_cortina)
	lontani.material_override = _materiale(_strati_cortina, RicetteScoppi.CORTINA["fogli"])
	lontani.custom_aabb = nodo.custom_aabb
	svuota()


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func svuota() -> void:
	for p: Posto in _posti:
		p.id = -1
		p.libero_da = -1.0
		p.mm.visible_instance_count = 0
	_colpetto_n = 0
	if _colpetti != null:
		_colpetti.visible_instance_count = 0
	_cortina_n = 0
	if _cortina != null:
		_cortina.visible_instance_count = 0


func lancia(nome: StringName, pos: Vector3, scala: float = 1.0, verso: Vector3 = Vector3.UP, vel: Vector3 = Vector3.ZERO, suolo: float = 0.0, gia_da: float = 0.0, tinta: Color = Color.WHITE) -> int:
	if not _materiali.has(nome):
		push_error("Scoppi: effetto sconosciuto «%s»" % nome)
		return -1
	if not pos.is_finite() or not vel.is_finite() or _posti.is_empty():
		return -1
	var r: Dictionary = RicetteScoppi.TUTTE[nome]
	var p: Posto = _libera(pos)
	Bagliori.via(p.id)                  # il posto cambia mano: il suo fuoco non c'è più
	_numero += 1
	p.id = _numero * 64 + _posti.find(p)
	p.nome = nome
	p.pos = pos
	p.nato = Mondo.tempo
	p.vel = Vector3.ZERO
	var continuo: bool = float(r["durata"]) <= 0.0
	p.libero_da = INF if continuo else Mondo.tempo + float(r["durata"]) * pow(scala, 0.25)
	p.largo = 70.0 * maxf(scala, 0.3)
	_caso.seed = hash([nome, roundi(pos.x * 8.0), roundi(pos.y * 8.0), roundi(pos.z * 8.0), roundi(Mondo.tempo * 60.0)])
	var n: int = 0
	var lontano: float = distanza(pos)
	for s: Dictionary in _in_ordine(_ricette[nome], RenderingServer.get_current_rendering_method() == "gl_compatibility"):
		n = _riempi(s, n, pos, scala, verso, vel, suolo, lontano, Mondo.tempo - gia_da, PARTICELLE)
	if r.has("cresce"):            # si ingrandisce con la distanza a ogni fotogramma: chi passa accanto lo vede della sua misura vera
		var piu_a_lungo: float = pow(clampf(lontano / SI_VEDE_FINO_A, 1.0, r["cresce"]), 0.25)
		p.libero_da += float(r["durata"]) * (piu_a_lungo - 1.0)
		for i: int in n:
			_dati[i * NUMERI + 10] *= piu_a_lungo
			_dati[i * NUMERI + 18] = r["cresce"]
	if tinta != Color.WHITE:       # l'acqua colorata delle granate navali
		for i: int in n:
			_dati[i * NUMERI + 12] *= tinta.r
			_dati[i * NUMERI + 13] *= tinta.g
			_dati[i * NUMERI + 14] *= tinta.b
	RenderingServer.multimesh_set_buffer(p.mm.get_rid(), _dati)
	p.mm.visible_instance_count = n
	p.nodo.material_override = _materiali[nome]
	p.nodo.set_instance_shader_parameter(&"spento", 1.0e9)
	p.nodo.set_instance_shader_parameter(&"deriva", vel if continuo else Vector3.ZERO)
	_scatola(p)
	if annota.is_valid():
		annota.call(nome, pos, p.id)
	if continuo and FUOCHI_CHE_ILLUMINANO.has(nome):
		var b: Vector2 = FUOCHI_CHE_ILLUMINANO[nome]
		Bagliori.acceso(p.id, pos + Vector3.UP * 5.0 * scala, b.x * maxf(scala, 0.5), b.y)
	return p.id


func spegni(id: int) -> void:
	var p: Posto = _cerca(id)
	if p == null or p.libero_da != INF:
		return
	p.nodo.set_instance_shader_parameter(&"spento", Mondo.tempo)
	Bagliori.via(id)
	var lunga: float = 0.0
	for s: Dictionary in _ricette[p.nome]:
		lunga = maxf(lunga, s["vita"][1])
	p.libero_da = Mondo.tempo + lunga * 1.6


## via subito, col suo fumo: per ciò che si è allontanato tanto da non vedersi più
func togli(id: int) -> void:
	var p: Posto = _cerca(id)
	if p != null:
		Bagliori.via(id)
		p.id = -1
		p.mm.visible_instance_count = 0


func acceso(id: int) -> bool:
	return _cerca(id) != null


## quanti effetti interi sono vivi adesso
func vivi() -> int:
	var q: int = 0
	for p: Posto in _posti:
		q += 1 if p.id >= 0 and p.libero_da > Mondo.tempo else 0
	return q


## `cresce`: quante volte può ingrandirsi da lontano · `pelle`: la vernice di chi è colpito, per i suoi pezzetti (come si vede, sRGB)
func colpetto(nome: StringName, pos: Vector3, scala: float = 1.0, verso: Vector3 = Vector3.UP, vel: Vector3 = Vector3.ZERO, suolo: float = -1.0e6,
		cresce: float = 1.0, pelle: Color = RicetteScoppi.PELLE_NAVE) -> void:
	if _colpetti == null or not _ricette.has(nome):
		return
	var lontano: float = distanza(pos)
	if lontano > 2500.0:
		return
	_caso.seed = hash([nome, _colpetto_n, roundi(pos.x * 8.0), roundi(pos.z * 8.0)])
	var n: int = 0
	var piu_a_lungo: float = pow(clampf(lontano / SI_VEDE_FINO_A, 1.0, cresce), 0.25)
	for s: Dictionary in _ricette[nome]:
		var primo: int = n
		n = _riempi(s, n, pos, scala, verso, vel, suolo, lontano / cresce, Mondo.tempo, 16)
		for i: int in range(primo, n):
			var o: int = i * NUMERI
			_dati[o + 10] *= piu_a_lungo
			_dati[o + 18] = cresce
			if s["pelle"]:
				# fuori la vernice, dentro il metallo: il disegno ha pezzi chiari (0,53) e pezzi scuri
				var t: Color = (pelle.srgb_to_linear() * (1.0 / 0.53)).lerp(s["tinta"], _caso.randf_range(0.2, 0.8))
				_dati[o + 12] = t.r
				_dati[o + 13] = t.g
				_dati[o + 14] = t.b
	_colpetto_n = _in_anello(_colpetti, COLPETTI, _colpetto_n, n)
	if annota.is_valid():
		annota.call(nome, pos, -1)


## uno scoppio contraereo lontano: una salva di tre (o `salva`) in un disegno che è sempre quello, senza occupare i posti degli effetti interi. Il primo
## è dove scoppia davvero; gli altri si aprono lì attorno e più in alto, così sopra le navi si forma la cortina che dice dove sono gli aerei
func cortina(pos: Vector3, scala: float = 1.0, salva: int = SALVA_COLPI) -> void:
	if _cortina == null or not pos.is_finite():
		return
	_caso.seed = hash([&"cortina", _cortina_n, roundi(pos.x * 8.0), roundi(pos.z * 8.0)])
	var n: int = 0
	var lontano: float = distanza(pos)
	var sera: float = maxf(Mondo.buio(), smoothstep(16.5, 17.5, Mondo.ora))     # al tramonto il fumo nero si vede già poco
	var grande: float = scala * clampf(lontano / 2500.0, 1.0, 1.8)      # a chilometri di distanza si devono ancora contare
	for colpo: int in salva:
		var qui: Vector3 = pos
		if colpo > 0:
			qui += Vector3(_caso.randf_range(-110.0, 110.0), _caso.randf_range(0.0, 350.0), _caso.randf_range(-110.0, 110.0))
		for s: Dictionary in _strati_cortina:
			if salva == 1 and s["disegno"] is int:
				continue                    # a mezza distanza il bagliore fatto per vedersi a 5 km è una pallina bianca
			var primo: int = n
			n = _riempi(s, n, qui, grande, Vector3.UP, Vector3.ZERO, -1.0e6, lontano, Mondo.tempo + 0.17 * colpo, 16)
			if s["disegno"] is int:         # il bagliore: col buio la cortina sono le vampate, che restano di più
				for i: int in range(primo, n):
					_dati[i * NUMERI + 10] *= lerpf(1.0, 24.0, sera)
					_dati[i * NUMERI + 2] *= lerpf(1.0, 4.2, sera)
					_dati[i * NUMERI + 6] *= lerpf(1.0, 5.4, sera)
	_cortina_n = _in_anello(_cortina, CORTINA, _cortina_n, n)


# le prime `n` particelle di _dati vanno in un disegno ad anello che ne ha scritte `scritte`; restituisce quante ne ha adesso
func _in_anello(mm: MultiMesh, capienza: int, scritte: int, n: int) -> int:
	var rid: RID = mm.get_rid()
	for i: int in n:
		var k: int = scritte % capienza
		scritte += 1
		var o: int = i * NUMERI
		RenderingServer.multimesh_instance_set_transform(rid, k, Transform3D(
			Vector3(_dati[o], _dati[o + 4], _dati[o + 8]), Vector3(_dati[o + 1], _dati[o + 5], _dati[o + 9]),
			Vector3(_dati[o + 2], _dati[o + 6], _dati[o + 10]), Vector3(_dati[o + 3], _dati[o + 7], _dati[o + 11])))
		RenderingServer.multimesh_instance_set_color(rid, k, Color(_dati[o + 12], _dati[o + 13], _dati[o + 14], _dati[o + 15]))
		RenderingServer.multimesh_instance_set_custom_data(rid, k, Color(_dati[o + 16], _dati[o + 17], _dati[o + 18], _dati[o + 19]))
	mm.visible_instance_count = mini(scritte, capienza)
	return scritte


## un disegno vuoto per il fumo e il fuoco di un aereo o di una nave (li scrivono aerei.gd e navi.gd con `sbuffo`)
func disegno_aereo() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	_prepara_multimesh(mm, SBUFFI_AEREO)
	var vuoto: PackedFloat32Array = []
	vuoto.resize(SBUFFI_AEREO * NUMERI)
	RenderingServer.multimesh_set_buffer(mm.get_rid(), vuoto)
	mm.visible_instance_count = SBUFFI_AEREO
	var nodo: MultiMeshInstance3D = _crea_nodo(mm)
	nodo.material_override = _materiali[&"_aerei"]
	return nodo


## una particella sola in un disegno di aereo. strato: vedi RicetteScoppi.AEREI
func sbuffo(rid: RID, posto: int, strato: int, pos: Vector3, vel: Vector3, nato: float, scala: float, opacita: float, seme: float) -> void:
	var s: Dictionary = _strati_aerei[strato]
	_caso.seed = hash([posto, strato, roundi(seme * 1.0e6)])
	var t: Color = (s["tinta"] as Color).lerp(s["tinta2"], _caso.randf())
	RenderingServer.multimesh_instance_set_transform(rid, posto, Transform3D(pos, vel,
		Vector3(_fra(s["r0"]) * scala, _fra(s["r1"]) * scala, _fra(s["vita"])), Vector3(nato, _fra(s["angolo"]), _fra(s["giro"]))))
	RenderingServer.multimesh_instance_set_color(rid, posto, Color(t.r, t.g, t.b, float(s["opacita"]) * opacita))
	RenderingServer.multimesh_instance_set_custom_data(rid, posto, Color(strato * 64.0 + (0 if (s["celle"] as Array).is_empty() else int(s["celle"][0])), seme, 1.0, 0.0))


## un disegno solo per `copie` esemplari di una ricetta di RicetteScoppi.LUNGHE: lo riempie Colonne con `righe`
func disegno_lungo(nome: StringName, copie: int) -> MultiMeshInstance3D:
	var r: Dictionary = RicetteScoppi.LUNGHE[nome]
	var strati: Array = _completa(r["strati"], r["fogli"])
	_ricette[nome] = strati
	# in coda gli stessi strati senza rinascita: chi si spegne passa di là e finisce la vita che stava vivendo
	var finali: Array = []
	for s: Dictionary in strati:
		finali.append(s.merged({"ripete": false}, true))
	var mm := MultiMesh.new()
	_prepara_multimesh(mm, copie * int(r["righe"]))
	var nodo: MultiMeshInstance3D = _crea_nodo(mm)
	nodo.material_override = _materiale(strati + finali, r["fogli"])
	nodo.custom_aabb = AABB(Vector3(-60000.0, -2000.0, -60000.0), Vector3(120000.0, 22000.0, 120000.0))
	return nodo


## le righe di un esemplare, sempre lo stesso numero; `gia_da` secondi che c'è già
func righe(nome: StringName, pos: Vector3, scala: float, gia_da: float) -> PackedFloat32Array:
	var quante: int = RicetteScoppi.LUNGHE[nome]["righe"]
	_caso.seed = hash([nome, roundi(pos.x), roundi(pos.z)])
	var n: int = 0
	_dati.resize(quante * NUMERI)
	for s: Dictionary in _ricette[nome]:
		n = _riempi(s, n, pos, scala, Vector3.UP, Vector3.ZERO, pos.y, 0.0, Mondo.tempo - gia_da, quante)
	assert(n == quante, "Scoppi: «%s» dichiara %d righe e ne ha %d" % [nome, quante, n])
	var sue: PackedFloat32Array = _dati.duplicate()
	_dati.resize(PARTICELLE * NUMERI)
	return sue


func _process(_delta: float) -> void:
	for p: Posto in _posti:
		if p.id >= 0 and p.libero_da <= Mondo.tempo:
			p.id = -1
			p.mm.visible_instance_count = 0


# scrive in _dati le particelle di uno strato a partire dalla numero n; restituisce la prima libera
func _riempi(s: Dictionary, n: int, pos: Vector3, scala: float, verso: Vector3, vel: Vector3, suolo: float, lontano: float, ora: float, massimo: int) -> int:
	if lontano > float(s["fino_a"]) * maxf(scala, 1.0):
		return n
	var quante: int = s["n"]
	if quante > 3 and not s["fisso"]:
		quante = maxi(3, roundi(quante * _densita))
	quante = mini(quante, massimo - n)
	var rapido: float = pow(scala, 0.75)
	var lento: float = 1.0 if s["ripete"] else pow(scala, 0.25)
	if s["in_scala"]:
		lento = clampf(scala, 0.3, 1.25)   # vita e raggio crescono insieme: fra uno sbuffo e l'altro resta la stessa proporzione
	var disegni: Array = s["celle"]
	var forma: int = s["forma_n"]
	var coseno: float = cos(deg_to_rad(s["cono"]))
	var asse: Vector3 = verso.normalized() if verso.length_squared() > 1e-6 else Vector3.UP
	var fila: Vector3 = Vector3(asse.x, 0.0, asse.z).normalized()
	if float(s["in_fila"]) > 0.0:
		asse = Vector3.UP
	var primo: int = n
	var salva: int = s["salva"]
	var della_salva: Array = []            # posto, ora e seme in comune fra i colpi di una salva
	for i: int in quante:
		var nuvola: Vector3 = _in_palla() * float(s["posto"]) * scala
		nuvola.y *= float(s["schiaccia"])
		if salva > 1:
			if i % salva == 0:
				della_salva = [nuvola, _fra(s["ritardo"]), _caso.randf(), Vector3(_caso.randf_range(-1.0, 1.0), 0.0, _caso.randf_range(-1.0, 1.0)).normalized()]
			nuvola = della_salva[0] + (della_salva[3] as Vector3) * 95.0 * (i % salva - 0.5 * (salva - 1)) + _in_palla() * 38.0
		if float(s["in_fila"]) > 0.0:
			nuvola += fila * float(s["in_fila"]) * scala * (2.0 * (i + 0.5) / quante - 1.0)
		var p0: Vector3 = pos + nuvola + Vector3(0.0, float(s["alzata"]) * scala, 0.0)
		var parte: Vector3 = _nel_cono(asse, coseno)
		var v0: Vector3
		if forma == 1 or forma == 3:
			# la forma «asse» non si muove (e per l'«anello» è il verso del suo piano)
			v0 = (Vector3.UP if s["asse_su"] else asse) + Vector3(_caso.randf_range(-1.0, 1.0), 0.0, _caso.randf_range(-1.0, 1.0)) * float(s["asse_piega"])
			if nuvola.length_squared() > 0.01:
				v0 += nuvola.normalized() * float(s["asse_piega"]) * 0.8     # i getti di lato si aprono verso fuori
			v0 = v0.normalized()
		else:
			if float(s["posto"]) > 0.0 and coseno < -0.9 and nuvola.length_squared() > 0.01:
				parte = (parte + nuvola.normalized() * 1.5).normalized()        # chi nasce di lato va di lato
			v0 = parte * _fra(s["vel"]) * rapido + vel * (0.0 if s["ripete"] else float(s["eredita"]))
		var quando: float = _fra(s["ritardo"])
		if s["a_passo"]:
			quando = lerpf(s["ritardo"][0], s["ritardo"][1], float(i) / quante)
		if salva > 1:
			quando = float(della_salva[1]) + _caso.randf() * 0.5
		var vita: float = _fra(s["vita"]) * lento
		var t: Color = (s["tinta"] as Color).lerp(s["tinta2"], _caso.randf())
		var disegno: int = disegni[_caso.randi() % disegni.size()] if not disegni.is_empty() else 0
		var o: int = n * NUMERI
		_dati[o] = p0.x
		_dati[o + 4] = p0.y
		_dati[o + 8] = p0.z
		_dati[o + 1] = v0.x
		_dati[o + 5] = v0.y
		_dati[o + 9] = v0.z
		_dati[o + 2] = _fra(s["r0"]) * scala
		_dati[o + 6] = _fra(s["r1"]) * scala
		_dati[o + 10] = vita
		_dati[o + 3] = ora + quando * lento
		_dati[o + 7] = _fra(s["angolo"])
		_dati[o + 11] = _fra(s["giro"])
		_dati[o + 12] = t.r
		_dati[o + 13] = t.g
		_dati[o + 14] = t.b
		_dati[o + 15] = s["opacita"]
		_dati[o + 16] = float(s["indice"]) * 64.0 + disegno
		_dati[o + 17] = _caso.randf() if salva <= 1 else float(della_salva[2])
		_dati[o + 18] = 1.0
		_dati[o + 19] = suolo
		n += 1
	_ordina(primo, n)
	return n


# le particelle non si riordinano da sole: dentro lo strato si scrivono dalla più lontana alla più vicina a chi guarda
func _ordina(da: int, a: int) -> void:
	if a - da < 2 or _camera == null or not _camera.is_inside_tree():
		return
	var occhio: Vector3 = Mondo.in_simulazione(_camera.global_position)
	var fila: Array[Vector2] = []
	for i: int in range(da, a):
		var o: int = i * NUMERI
		var p: Vector3 = Vector3(_dati[o] + _dati[o + 1] * 0.3, _dati[o + 4] + _dati[o + 5] * 0.3, _dati[o + 8] + _dati[o + 9] * 0.3)
		fila.append(Vector2(-p.distance_squared_to(occhio), i))
	fila.sort()
	var copia: PackedFloat32Array = _dati.slice(da * NUMERI, a * NUMERI)
	for k: int in fila.size():
		var o: int = (int(fila[k].y) - da) * NUMERI
		for j: int in NUMERI:
			_dati[(da + k) * NUMERI + j] = copia[o + j]


## metri da chi guarda
func distanza(pos: Vector3) -> float:
	if _camera == null or not _camera.is_inside_tree():
		return 0.0
	return Mondo.in_scena(pos).distance_to(_camera.global_position)


# un posto libero; se non ce n'è, quello del più lontano fra chi non brucia di continuo
func _libera(pos: Vector3) -> Posto:
	var peggio: Posto = _posti[0]
	var voto: float = -INF
	for p: Posto in _posti:
		if p.id < 0:
			return p
		var v: float = distanza(p.pos) * (0.4 if p.libero_da == INF else 1.0) + (Mondo.tempo - p.nato) * 150.0
		if p.nome != &"flak" and p.libero_da != INF and absf(Mondo.tempo - p.nato) < DA_VEDERE and distanza(p.pos) < VICINO_DA_VEDERE:
			v -= 1.0e5
		if v > voto:
			voto = v
			peggio = p
	return peggio


func _cerca(id: int) -> Posto:
	if id < 0 or id % 64 >= _posti.size():
		return null
	var p: Posto = _posti[id % 64]
	return p if p.id == id else null


func _origine_spostata(_salto: Vector3) -> void:
	for p: Posto in _posti:
		_scatola(p)


# la scatola serve a Godot per scartare chi è fuori vista e per l'ordine fra un effetto e l'altro
func _scatola(p: Posto) -> void:
	var lato: Vector3 = Vector3(p.largo, p.largo, p.largo)
	p.nodo.custom_aabb = AABB(Mondo.in_scena(p.pos) - lato, lato * 2.0)


func _fra(v: Array) -> float:
	return _caso.randf_range(v[0], v[1])


func _in_palla() -> Vector3:
	var v: Vector3 = Vector3(_caso.randfn(), _caso.randfn(), _caso.randfn()).normalized()
	return v * pow(_caso.randf(), 1.0 / 3.0)


func _nel_cono(asse: Vector3, coseno: float) -> Vector3:
	var z: float = _caso.randf_range(coseno, 1.0)
	var a: float = _caso.randf_range(0.0, TAU)
	var l: Vector3 = asse.cross(Vector3.UP if absf(asse.y) < 0.9 else Vector3.RIGHT).normalized()
	var r: float = sqrt(maxf(1.0 - z * z, 0.0))
	return asse * z + (l * cos(a) + asse.cross(l) * sin(a)) * r


const _BASE: Dictionary = {
	"n": 1, "ritardo": [0.0, 0.0], "vita": [1.0, 1.0], "r0": [1.0, 1.0], "r1": [1.0, 1.0], "vel": [0.0, 0.0], "angolo": [0.0, 0.0], "giro": [0.0, 0.0],
	"disegno": "a", "forma": "sfera", "posto": 0.0, "schiaccia": 1.0, "cono": 180.0, "eredita": 0.0, "attrito": 1.0, "spinta": 0.0, "vento": 0.5,
	"cresce": 0.55, "compare": 0.02, "sparisce": 0.6, "contatto": 0.0, "emissione": 0.0, "spegne": 0.0, "giorno": 1.0, "sotto": 0.0, "cala": 6.0, "primo": 0.0, "posa": 0.02,
	"acqua": false, "neutro": 0.0, "ripete": false, "a_passo": false, "fisso": false, "in_scala": false, "in_fila": 0.0, "salva": 1, "sparpaglia": 0.0, "stretto": 0.0, "lontano": 0.0, "dirada": 0.0, "senza_aria": 0.0, "tinta": Color.WHITE, "opacita": 1.0, "fino_a": 1.0e6, "pelle": false, "alzata": 0.0, "asse_piega": 0.0, "asse_su": true,
}


# riempie i valori non detti e prepara ciò che serve a scrivere in fretta
# nel browser la luce non si somma, copre: l'alone largo davanti alla palla di fuoco le spegnerebbe il cuore, quindi lì sta dietro
static func _in_ordine(strati: Array, browser: bool) -> Array:
	if not browser:
		return strati
	var alone: Callable = func(s: Dictionary) -> bool: return (s["celle"] as Array).has(RicetteScoppi.BAGLIORE)
	return strati.filter(alone) + strati.filter(func(s: Dictionary) -> bool: return not alone.call(s))


func _completa(strati: Array, fogli: Array) -> Array:
	var tutti: Array = []
	for grezzo: Dictionary in strati:
		var s: Dictionary = _BASE.duplicate()
		s.merge(grezzo, true)
		s["indice"] = tutti.size()
		s["forma_n"] = ["sfera", "asse", "scintilla", "anello"].find(s["forma"])
		s["tinta2"] = (grezzo.get("tinta2", s["tinta"]) as Color).srgb_to_linear()
		s["tinta"] = (s["tinta"] as Color).srgb_to_linear()
		var d: Variant = s["disegno"]
		s["celle"] = d if d is Array else ([d] if d is int else [])
		s["foglio_n"] = 2 if not (d is String) else (0 if d == "a" else 1)
		if not s.has("tempo"):
			s["tempo"] = float(RicetteScoppi.FOGLI[fogli[s["foglio_n"]]]["tempo"]) if d is String else 1.0
		tutti.append(s)
	return tutti


func _materiale(strati: Array, fogli: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.render_priority = 1
	var moto := PackedVector4Array()
	var misura := PackedVector4Array()
	var foglio := PackedVector4Array()
	var luce := PackedVector4Array()
	var altro := PackedVector4Array()
	for s: Dictionary in strati:
		moto.append(Vector4(s["forma_n"], s["attrito"], s["spinta"], s["vento"]))
		misura.append(Vector4(s["cresce"], s["compare"], s["sparisce"], s["contatto"]))
		foglio.append(Vector4(s["foglio_n"], s["tempo"], s["posa"] if s["forma"] == "scintilla" else s["dirada"], 1.0 if s["ripete"] else 0.0))
		luce.append(Vector4(-1.0 if s["acqua"] else float(s["emissione"]), s["spegne"], s["giorno"], s["sotto"]))
		altro.append(Vector4(s["primo"], s["cala"], float(s["sparpaglia"]) - float(s["stretto"]), s["lontano"] if float(s["lontano"]) > 0.0 else -float(s["senza_aria"])))
	assert(strati.size() <= 16, "Scoppi: troppi strati")
	m.set_shader_parameter(&"moto", moto)
	m.set_shader_parameter(&"misura", misura)
	m.set_shader_parameter(&"foglio", foglio)
	m.set_shader_parameter(&"lume", luce)
	m.set_shader_parameter(&"altro", altro)
	m.set_shader_parameter(&"sole_neutro", strati.reduce(func(m0: float, x: Dictionary) -> float: return maxf(m0, x["neutro"]), 0.0))
	var perni: Array[Vector2] = []
	var spinte: Array[float] = []
	for i: int in 2:
		var nome: String = fogli[i]
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VIA_FOGLI + nome + ".json"))
		perni.append(Vector2(d["perno"][0], d["perno"][1]))
		spinte.append(d["moto_max"])
		m.set_shader_parameter([&"foglio_a", &"foglio_b"][i], _foglio(nome))
		m.set_shader_parameter([&"moto_a", &"moto_b"][i], _foglio(nome + "_moto"))
	m.set_shader_parameter(&"perno", Vector4(perni[0].x, perni[0].y, perni[1].x, perni[1].y))
	m.set_shader_parameter(&"moto_max", Vector2(spinte[0], spinte[1]))
	m.set_shader_parameter(&"minuti", _foglio("minuti"))
	m.set_shader_parameter(&"rumore", load(RUMORE))
	# fumo sfrangiato e braci: due letture in più per punto, non dove le particelle sono ridotte all'osso
	m.set_shader_parameter(&"grana_forza", 1.0 if _densita >= 0.7 else 0.0)
	return m


# sul telefono si caricano le copie piccole: i fogli interi da soli peserebbero 60 MB
func _foglio(nome: String) -> Texture:
	if not _texture.has(nome):
		_texture[nome] = load(via_foglio(nome, _telefono, ResourceLoader.exists))
	return _texture[nome]


## il file di un foglio nella misura voluta. Le app da telefono portano solo le copie piccole, e lì dalle impostazioni si può scegliere
## il profilo alto: se la misura voluta non c'è si prende l'altra. `esiste` risponde se un file c'è
static func via_foglio(nome: String, piccolo: bool, esiste: Callable) -> String:
	var misure: PackedStringArray = [VIA_FOGLI + nome + ".webp", VIA_FOGLI + nome + "_telefono.webp"]
	var voluta: int = int(piccolo)
	return misure[voluta] if esiste.call(misure[voluta]) else misure[1 - voluta]


func _crea_posto() -> Posto:
	var p := Posto.new()
	p.mm = MultiMesh.new()
	_prepara_multimesh(p.mm, PARTICELLE)
	p.nodo = _crea_nodo(p.mm)
	return p


func _prepara_multimesh(mm: MultiMesh, quante: int) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _quadro
	mm.custom_aabb = AABB(Vector3(-1.0, -1.0, -1.0), Vector3(2.0, 2.0, 2.0))   # senza, Godot la calcolerebbe dai «numeri grezzi»
	mm.instance_count = quante
	mm.visible_instance_count = 0


func _crea_nodo(mm: MultiMesh) -> MultiMeshInstance3D:
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = mm
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	nodo.top_level = true         # le particelle portano coordinate vere: il nodo resta all'identità
	add_child(nodo)
	return nodo


func _crea_quadro() -> ArrayMesh:
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1.0, -1.0, 0.0), Vector3(1.0, -1.0, 0.0), Vector3(1.0, 1.0, 0.0), Vector3(-1.0, 1.0, 0.0)])
	dati[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return m
