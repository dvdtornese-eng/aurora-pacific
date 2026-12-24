extends Prova
## Il B-17 (23/12) è un aereo del giocatore come gli altri bombardieri: sta in hangar, si sceglie nella battaglia dei bombardieri col
## suo carico, ha i posti dei due piloti e le cinque postazioni del volo girano sul modello. Del modello del G è rimasta fuori la
## torretta sotto il muso: i dati di volo sono del B-17E.


func prova_in_hangar() -> void:
	verifica(CatalogoHangar.aerei().has(&"b17"), "il B-17 manca in hangar")
	var s: SchedaMezzo = CatalogoHangar.scheda(&"b17")
	verifica(s != null and s.punti.has(&"occhi") and s.punti.has(&"equipaggio"), "senza i posti dei piloti")
	verifica(CatalogoHangar.ha_ruote(s), "a terra deve stare sulle ruote")


func prova_si_sceglie_fra_i_bombardieri() -> void:
	uguale(ModoBombardieri.aereo_di("b17"), "b17", "chi sceglie il B-17 vola il B-17")
	uguale(ModoBombardieri.CARICHI.get("b17", ""), "bombe_500_x4", "il carico")


func prova_postazioni_del_volo_sul_modello() -> void:
	var dati: Dictionary = CatalogoHangar.dati(&"b17")
	var nomi: Array = (dati["armamento"]["torrette"] as Array).map(func(t: Dictionary) -> String: return t["nome"])
	uguale(CatalogoHangar.scheda(&"b17").grezza.get("torrette_mobili", []), nomi, "le canne che girano sono quelle delle postazioni")


func prova_niente_torretta_sotto_il_muso() -> void:
	var v: VistaAereo = VistaAereo.new()
	var a: Aereo = Aereo.new()
	a.id = 7
	a.tipo = &"b17"
	radice.add_child(v)
	v.prepara(a, load("res://profili/high.tres") as ProfiloGrafico)
	var corpo: MeshInstance3D = v.find_child("Corpo", true, false) as MeshInstance3D
	verifica(corpo != null, "manca il Corpo")
	if corpo != null:
		var t: Transform3D = v.global_transform.affine_inverse() * corpo.global_transform
		var sotto: int = 0
		for p: Vector3 in t * corpo.mesh.get_faces():      # la torretta del G stava lì: sotto la pancia del muso
			if absf(p.x) < 0.45 and p.z < -5.3 and p.y < -0.85:
				sotto += 1
		uguale(sotto, 0, "punti sotto il muso, dove il G ha la torretta")
	v.free()
