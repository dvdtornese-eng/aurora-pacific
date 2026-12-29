class_name VeicoliVisti
extends Node3D
## Carri, jeep e mezzi da sbarco degli agenti, tutti insieme: un MultiMesh per modello e uno per le scie sull'acqua. Legge i mezzi della
## partita e non decide niente.

const POSTI: int = 24          ## per modello
const SCIA := Vector2(13.0, 110.0)          ## m, larga e lunga
const IN_CORSA: float = 2.0    ## m/s: sotto non lascia scia
## la polvere dietro a carri e jeep in marcia (Davide, 29/12: i mezzi a terra si devono notare di più): uno sbuffo leggero ogni tanto, fra i
## colpetti di Scoppi, quindi senza un disegno in più
const POLVERE_OGNI_S: float = 0.24
const POLVERE_FINO_M: float = 1800.0

var scoppi: Scoppi
var _polveri: Dictionary[int, float] = {}       ## mezzo → ora del prossimo sbuffo

var _mm: Dictionary[StringName, MultiMesh] = {}
var _ombre: MultiMesh                  ## l'ombra sotto carri e jeep: sul terreno chiaro si staccano
var _campo: MultiMesh                  ## le piazzole sotto aerei fermi e cannoni (Battaglia aperta)
var _campo_di: Partita
var _scie: MultiMesh
var _prova: MultiMesh                  ## la scia della schermata d'attesa
var _prova_resta: int = 0
var _prova_macchia: MultiMesh
var _niente: Transform3D = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)


func _process(_delta: float) -> void:
	if _prova_resta > 0:
		_prova_resta -= 1
		if _prova_resta == 0:
			_prova.visible_instance_count = 0
			_prova_macchia.visible_instance_count = 0
	var p: Partita = Sessione.partita
	if p == null:
		position = Vector3.ZERO
		visible = _prova_resta > 0          # alla schermata d'attesa non c'è ancora una partita
		return
	visible = true
	position = -Mondo.origine              # il mondo si sposta attorno a chi gioca
	var quanti: Dictionary[StringName, int] = {}
	var scie: int = 0
	var ombre: int = 0
	var aperta: bool = p is Battaglia and (p as Battaglia).scala_terra() > 1.0
	if aperta:
		if _ombre == null:
			_ombre = Piazzole.nuove(POSTI * 4)
			_nodo(_ombre)
			_campo = Piazzole.nuove(160)
			_nodo(_campo)
		if _campo_di != p:
			_campo_di = p
			Piazzole.del_campo(_campo, p.altri)
	for m: Mezzo in p.altri:
		if not m.tipo in TipiAgenti.LEGGERI:
			continue
		var mm: MultiMesh = _di(m.tipo)
		var n: int = quanti.get(m.tipo, 0)
		if mm == null or n >= POSTI:
			continue
		var grande: float = ModelliLeggeri.GRANDI_A_TERRA
		if m is Veicolo:
			grande *= (m as Veicolo).grandezza     # i mezzi da sbarco restano com'erano (1)
		var base: Basis = Basis(m.assetto).scaled(Vector3.ONE * grande)
		if not m.vivo:                      # il relitto resta storto e più basso
			base = base.rotated(base.z.normalized(), 0.4).scaled(Vector3(1.0, 0.7, 1.0))
		mm.set_instance_transform(n, Transform3D(base, m.pos))
		quanti[m.tipo] = n + 1
		if aperta and m.tipo != TipiAgenti.DA_SBARCO and ombre < _ombre.instance_count:
			Piazzole.metti(_ombre, ombre, m.pos, Basis(m.assetto), Vector2(5.0, 8.0) * grande, Piazzole.OMBRA)
			ombre += 1
		if m.tipo == TipiAgenti.DA_SBARCO and m.vivo and m.vel.length() > IN_CORSA and scie < POSTI:
			_scia(scie, m)
			scie += 1
		elif m.tipo != TipiAgenti.DA_SBARCO and m.vivo:
			_polvere(m)
	for tipo: StringName in _mm:
		_mm[tipo].visible_instance_count = quanti.get(tipo, 0)
	if _scie != null:
		_scie.visible_instance_count = scie
	if _ombre != null:
		_ombre.visible_instance_count = ombre
		if not aperta:
			_campo.visible_instance_count = 0
			_campo_di = null


func _polvere(m: Mezzo) -> void:
	var via: Vector3 = Vector3(m.vel.x, 0.0, m.vel.z)
	var prossimo: float = _polveri.get(m.id, 0.0)
	if scoppi == null or via.length() < IN_CORSA or (Mondo.tempo < prossimo and Mondo.tempo > prossimo - 1.0):       # nel replay il tempo torna indietro
		return
	_polveri[m.id] = Mondo.tempo + POLVERE_OGNI_S
	if scoppi.distanza(m.pos) < POLVERE_FINO_M:
		scoppi.colpetto(&"polvere", m.pos - via.normalized() * 6.0 + Vector3.UP * 0.8, ModelliLeggeri.GRANDI_A_TERRA, Vector3.UP, via * 0.3, m.pos.y, 1.6)


func _scia(i: int, m: Mezzo) -> void:
	if _scie == null:
		_scie = _nuove_scie(POSTI)
	var via: Vector3 = Vector3(m.vel.x, 0.0, m.vel.z).normalized()
	var base: Basis = Basis(Vector3(-via.z, 0.0, via.x), Vector3.UP, -via) * Basis.from_scale(Vector3(SCIA.x, 1.0, SCIA.y))
	_scie.set_instance_transform(i, Transform3D(base, Vector3(m.pos.x, 0.8, m.pos.z) + via * 6.0))


## alla schermata d'attesa: una scia per pochi fotogrammi, perché il suo programma grafico non nasca a metà battaglia
func mostra(dove: Vector3) -> void:
	if _prova == null:
		_prova = _nuove_scie(1)
	_prova.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(SCIA.x, 1.0, SCIA.y)), Vector3(dove.x, 0.8, dove.z)))
	_prova.visible_instance_count = 1
	if _prova_macchia == null:                                  # e una macchia a terra: stesso motivo
		_prova_macchia = Piazzole.nuove(1)
		_nodo(_prova_macchia)
	Piazzole.metti(_prova_macchia, 0, dove, Basis.IDENTITY, Vector2(8.0, 8.0), Piazzole.TERRA)
	_prova_macchia.visible_instance_count = 1
	_prova_resta = 6


func _nuove_scie(quante: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = ModelliLeggeri.quadro_scia(ModelliLeggeri.SCIA)
	mm.instance_count = quante
	for n: int in quante:
		mm.set_instance_custom_data(n, Color(n * 7.31, 0.0, 0.0, 0.0))
	_nodo(mm)
	return mm


func _di(tipo: StringName) -> MultiMesh:
	if _mm.has(tipo):
		return _mm[tipo]
	var mm: MultiMesh = ModelliLeggeri.multimesh(String(tipo), POSTI)
	if mm == null:
		return null
	_nodo(mm)
	_mm[tipo] = mm
	return mm


func _nodo(mm: MultiMesh) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-60000.0, -500.0, -60000.0), Vector3(120000.0, 12000.0, 120000.0))
	add_child(n)
	mm.visible_instance_count = 0
