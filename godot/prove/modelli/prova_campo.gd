extends Prova
## Nella Battaglia aperta ogni base ha le sue file di aerei fermi (veri bersagli), 60 carri e jeep in colonna, e da un chilometro si
## distinguono.

const PIXEL_PER_METRO_A_1000: float = 585.0 / 2.0 / 0.577 / 1000.0     ## iPhone di traverso (585 righe), camera a 60 gradi


func _apri() -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Modi.missione(&"atollo", {"aereo": "f6f", "seme": 3}), 3)
	return b


func _scenario() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://dati/modi/midway.json"))


func prova_ogni_base_ha_i_suoi_aerei_fermi() -> void:
	var s: Dictionary = _scenario()
	for g: Array in [["aeroporto", 16, 30], ["stazioni", 5, 14], ["base_nord", 12, 40], ["base_ovest", 6, 20], ["base_est", 3, 9]]:
		var file: int = 0
		var aerei: int = 0
		for e: Dictionary in s["edifici"]:
			if e["gruppo"] != g[0] or not str(e["tipo"]).contains("parcheggiat"):
				continue
			file += 1
			var t: StringName = StringName(e["tipo"])
			aerei += int(VistaParcheggio.TIPI[t][1]) if VistaParcheggio.ha(t) else 4
		verifica(file >= g[1] and aerei >= g[2], "%s: %d file, %d aerei" % [g[0], file, aerei])


## in piano all'asciutto, fuori dalle piste, e nessuno piantato dentro un altro edificio
func prova_gli_aerei_fermi_stanno_al_loro_posto() -> void:
	var b: Battaglia = _apri()
	var piste: Array = []
	for mappa: String in ["midway", "midway_isole"]:
		piste.append_array((JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/%s.json" % mappa)) as Dictionary).get("piste", []))
	for x: Installazione in b.installazioni.values():
		if not VistaParcheggio.ha(x.tipo):
			continue
		var come: Array = VistaParcheggio.TIPI[x.tipo]
		var mezza: float = (int(come[1]) - 1) * float(come[2]) * VistaParcheggio.scala(x.tipo, x.grandezza) * 0.5
		var asse: Vector3 = x.assetto * Vector3.RIGHT
		for lato: float in [-1.0, 0.0, 1.0]:
			var q: Vector3 = x.pos + asse * mezza * lato
			verifica(b.mondo.quota_suolo(q.x, q.z) >= 1.0, "%s: all'asciutto" % x.nome)
			for p: Dictionary in piste:
				var d: Vector2 = Vector2(q.x - p["centro"][0], q.z - p["centro"][1])
				var lungo: Vector2 = Vector2(p["direzione"][0], p["direzione"][1])
				verifica(absf(d.dot(lungo)) > p["lunghezza"] * 0.5 or absf(d.cross(lungo)) > p["larghezza"] * 0.5 + 5.0,
					"%s: sta sulla pista %s" % [x.nome, p.get("nome", "")])
		for o: Installazione in b.installazioni.values():
			if o == x or o is Veicolo:
				continue
			# il punto della fila più vicino all'altro
			var t: float = clampf((o.pos - x.pos).dot(asse), -mezza, mezza)
			var lontano: float = Compiti.piano(x.pos + asse * t, o.pos)
			verifica(lontano >= 24.0, "%s addosso a %s (%.0f m)" % [x.nome, o.nome, lontano])


func prova_da_un_chilometro_si_distinguono() -> void:
	var carro: float = (load("res://effetti/agenti/modelli/sherman.res") as ArrayMesh).get_aabb().get_longest_axis_size()
	var px: float = carro * ModelliLeggeri.GRANDI_A_TERRA * Battaglia.CARRI_GRANDI * PIXEL_PER_METRO_A_1000
	verifica(px >= 7.0, "un carro a 1000 m: %.1f pixel" % px)
	for tipo: StringName in VistaParcheggio.TIPI:
		var larga: float = SchedaMezzo.di(VistaParcheggio.TIPI[tipo][0]).misure.x * VistaParcheggio.scala(tipo, Battaglia.EDIFICI_GRANDI)
		verifica(larga * PIXEL_PER_METRO_A_1000 >= 10.0, "%s: un aereo a 1000 m: %.1f pixel" % [tipo, larga * PIXEL_PER_METRO_A_1000])


func prova_la_fila_si_vede_e_cade() -> void:
	var b: Battaglia = _apri()
	var x: Installazione = b.installazioni[&"fila_f4f_1"]
	var v: VistaParcheggio = VistaParcheggio.new()
	radice.add_child(v)
	v.prepara(x, load("res://profili/mobile.tres") as ProfiloGrafico)
	var fila: MultiMeshInstance3D = v.get_child(0) as MultiMeshInstance3D
	uguale(fila.multimesh.instance_count, 4, "quattro aerei, un solo disegno")
	var triangoli: int = (fila.multimesh.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	verifica(triangoli <= 900 and triangoli >= 300, "copia leggera: %d triangoli" % triangoli)
	for tipo: StringName in VistaParcheggio.TIPI:
		for via: String in VistaParcheggio.vie(tipo):
			verifica(ResourceLoader.exists(via), "%s: manca %s" % [tipo, via])
	var chiara: Vector3 = (fila.multimesh.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"velatura")
	verifica(chiara.x > 1.0, "più chiari del vero")
	x.vivo = false
	v.passo_fatto()
	var nera: Vector3 = (fila.multimesh.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"velatura")
	verifica(nera.x < 0.3, "bruciati")
	v.free()


func prova_i_mezzi_vanno_in_colonna() -> void:
	var b: Battaglia = _apri()
	var fermi: ComandiVolo = ComandiVolo.new()
	for i: int in 60 * 40:
		b.eventi.clear()
		b.passo(fermi)
		b.passo_n += 1
	for id: StringName in [&"nord_carri", &"aeroporto_jeep"]:
		var fila: Array[Mezzo] = b.schiera.in_piedi(id)
		var vicini: int = 0
		for i: int in range(1, fila.size()):
			vicini += int(Compiti.piano(fila[i].pos, fila[i - 1].pos) < 60.0)
		verifica(fila.size() >= 2 and vicini * 2 >= fila.size() - 1, "%s: %d di %d dietro a chi li precede" % [id, vicini, fila.size() - 1])
