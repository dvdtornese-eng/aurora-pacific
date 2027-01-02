extends Prova
## Battaglia aperta, la regola dei bot (Davide, 29/12): in ogni gruppo (flotta, base, cannoni, colonna) chi non è chi gioca distrugge al massimo uno
## su tre, in nessun momento di più; poi i suoi colpi non finiscono nessuno. Quello che distrugge chi gioca non conta.
## La prova lunga (dieci battaglie da 20 minuti): LUNGA=1.

const Segni = preload("res://interfaccia/hud/segni.gd")


func _apri(seme: int) -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": seme})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, seme)
	return b


## navi, edifici, cannoni e mezzi a terra che stanno in un gruppo (i mezzi da sbarco hanno il loro conto)
func _membri(b: Battaglia) -> Array[Mezzo]:
	var tutti: Array[Mezzo] = []
	tutti.append_array(b.navi)
	for x: Installazione in b.installazioni.values():
		if not (x is Veicolo and (x as Veicolo).cosa == &"sbarco"):
			tutti.append(x)
	return tutti.filter(func(m: Mezzo) -> bool: return not b._gruppo_scenario(m).is_empty())


func _distrutto(m: Mezzo) -> bool:
	return (m is Nave and (m as Nave).affonda) or not m.vivo


## {gruppo: [quanti sono, {id dei distrutti}]}
func _conta(b: Battaglia, conto: Dictionary) -> void:
	for m: Mezzo in _membri(b):
		var g: Array = b._gruppo_scenario(m)
		var voce: Array = conto.get_or_add(g[0], [g[1], {}])
		if _distrutto(m):
			voce[1][m.id] = true


func _controlla(conto: Dictionary, quando: String) -> int:
	var distrutti: int = 0
	for g: StringName in conto:
		var quanti: int = conto[g][0]
		var giu: int = (conto[g][1] as Dictionary).size()
		distrutti += giu
		verifica(giu * 3 <= quanti, "%s: nel gruppo %s i bot ne hanno distrutti %d su %d" % [quando, g, giu, quanti])
	return distrutti


func _picchia(b: Battaglia, m: Mezzo, chi: int) -> void:
	for k: int in 8:
		if m is Nave:
			b._nave_presa(m as Nave, 1, m.pos, chi, 4.0)
		elif not _distrutto(m):
			b.colpisci((m as Installazione).nome, chi)


func prova_i_colpi_dei_bot_si_fermano_a_uno_su_tre() -> void:
	var b: Battaglia = _apri(1)
	b.passo(ComandiVolo.new())
	b.passo_n += 1
	var membri: Array[Mezzo] = _membri(b)
	var bot: int = b.aerei.filter(func(a: Aereo) -> bool: return a != b.giocatore)[0].id      # -1 sarebbe la missione (prova qui sotto)
	var navi: int = 0
	for m: Mezzo in membri:
		navi += int(m is Nave)
		_picchia(b, m, bot)
	var conto: Dictionary = {}
	_conta(b, conto)
	verifica(conto.size() >= 8 and navi >= 20, "gruppi %d e navi %d: la Battaglia aperta ne ha di più" % [conto.size(), navi])
	verifica(_controlla(conto, "a colpi sicuri") >= conto.size() / 2, "i bot non distruggono più quasi niente: la prova non dice nulla")
	for m: Mezzo in membri:
		verifica(_distrutto(m) or Segni.vita(m) > 0.0, "%s è in piedi con la barra della vita vuota" % m.tipo)
	# chi gioca può buttare giù anche tutti gli altri
	for m: Mezzo in membri:
		if m.squadra != b.giocatore.squadra:
			_picchia(b, m, b.giocatore.id)
			verifica(_distrutto(m), "chi gioca non riesce a distruggere %s del gruppo %s" % [m.tipo, b._gruppo_scenario(m)[0]])


## ciò che la storia fa cadere (azione «colpisci», da nessuno) cade sempre, anche quando i bot hanno già finito il loro terzo
func prova_la_missione_abbatte_cio_che_vuole() -> void:
	var b: Battaglia = _apri(1)
	b.passo(ComandiVolo.new())
	b.passo_n += 1
	for m: Mezzo in _membri(b):
		if m is Nave and (m as Nave).resiste <= 0:       # questa la scena la tiene a galla
			continue
		for volta: int in 5:                # le corazzate reggono molte bombe
			_picchia(b, m, -1)
		verifica(_distrutto(m), "la missione non riesce ad abbattere %s" % m.tipo)


func prova_senza_chi_gioca_nessun_gruppo_passa_un_terzo() -> void:
	var lunga: bool = OS.get_environment("LUNGA") != ""
	var totale: int = 0
	for seme: int in range(1, 11 if lunga else 3):
		var b: Battaglia = _apri(seme)
		var c: ComandiVolo = ComandiVolo.new()
		var conto: Dictionary = {}
		while b.secondi() < (1200.0 if lunga else 360.0) and not b.finita:
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
			if b.passo_n % 60 == 0:
				_conta(b, conto)
		var giu: int = _controlla(conto, "seme %d" % seme)
		totale += giu
		print("TERZO seme %d: distrutti %d, per gruppo %s" % [seme, giu,
			conto.keys().map(func(g: StringName) -> String: return "%s %d/%d" % [g, (conto[g][1] as Dictionary).size(), conto[g][0]])])
	verifica(totale > 0, "in %d battaglie i bot non hanno distrutto niente" % (10 if lunga else 2))
