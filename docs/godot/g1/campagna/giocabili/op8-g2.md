# op8-g2 · Ultima luce sulla Hiyo

*LAST LIGHT ON THE HIYO. Mare delle Filippine, 20 giugno 1944. Mezz'ora prima del tramonto.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op08.md).

**Fai la guardia alle navi fino al buio: dei due cacciatorpediniere di soccorso, al massimo uno colpito.** Fare la guardia, al tramonto, ai cacciatorpediniere fermi a raccogliere i naufraghi della Hiyo.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | nave_1 | La Hiyo da prua, sola sul mare arancione: dietro di lei solo la sua scia. Suono: turbine, vento sul ponte, nessuna voce. |
| 3.6-6.6 | gregario_1 | Il capo di profilo, con il sole alle spalle: conta quanti sono rimasti, e ci mette poco. Suono: motore. |
| 6.6-9.6 | nave_2 | L'Akishimo dal pelo dell'acqua: i cannoni di prua girano verso est e sparano. È la nave che più tardi si fermerà. Suono: due colpi secchi. |
| 9.6-12.0 | nemico_1 | Il primo picchiatore da davanti, con il sole in faccia: i vetri lampeggiano. Sopra e dietro, più piccoli, i caccia blu. Suono: un motore grosso, regolare. |
| 12.0-15.0 | giocatore | Dietro al giocatore, verso est: davanti le nuvole nere dei cannoni e i puntini che crescono. La camera si ferma dove comincia il gioco. Suono: solo il motore, e un respiro. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | -11958, -15961 | 1750 | 80 | 95 | il giocatore |
| capo | 1 a6m | +60, +42, +5 da giocatore |  |  |  | rotta |
| tre | 1 a6m | -40, -58, +7 da giocatore |  |  |  | segui capo |
| picchiatori | 3 sbd | -4764, -17119 | 1950 | 264 | 84 | picchiata hiyo |
| cani | 2 f6f | -4217, -17966 | 2500 | 262 | 100 | scorta picchiatori |
| da_nord | 1 sbd | -7052, -21637 | 2300 | 216 | 88 | picchiata hiyo |
| siluri_sud | 2 tbf | -11461, -10527 | 330 | 345 | 76 | silura hiyo |
| siluri_nord | 1 tbf | -10976, -20233 | 150 | 208 | 76 | silura hiyo |
| cani_bassi | 2 f6f | -9310, -11372 | 900 | 330 | 125 | attacca giocatore |
| luce_uno | 1 sbd | -15461, -20597 | 800 | 148 | 80 | picchiata akishimo |
| luce_due | 1 sbd | -15925, -21011 | 860 | 146 | 80 | picchiata akishimo |
| mitraglieri | 2 f6f | -19229, -16866 | 560 | 85 | 125 | mitraglia michishio |
| ultimo_uno | 1 tbf | -18053, -17734 | 260 | 98 | 79 | silura michishio |
| ultimo_due | 1 tbf | -19429, -16866 | 280 | 92 | 79 | silura akishimo |
| cani_ultimi | 2 f6f | -18998, -18113 | 700 | 100 | 125 | attacca capo |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| hiyo | portaerei | -11300, -16200 | 290 | 22 |
| akishimo | cacciatorpediniere | -11466, -16708 | 290 | 22 |
| michishio | cacciatorpediniere | -11213, -15679 | 290 | 22 |
| junyo | portaerei | -17178, -17594 | 290 | 22 |
| nagato | corazzata | -15691, -18756 | 290 | 22 |

Finché manca il modello giusto: `hiyo` usa `hiryu`, `junyo` usa `hiryu`, `nagato` usa `haruna`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase allarme |  |
| 0:00 | nuovo obiettivo: guardia |  |
| 0:00 |  | io: «La Hiyo è rimasta indietro. Da sola, con tutto il sole addosso.» |
| 0:06 |  | hiyo: «Plancia della Hiyo ai caccia. Aerei da est. Molti.» |
| 0:13 |  | capo: «Li vedo. Picchiatori, davanti a noi. Addosso!» |
| 0:13 | comincia la fase picchiatori |  |
| 0:22 |  | tre: «Caccia, sopra di loro! Quelli blu, quelli grossi!» |
| 0:39 |  | capo: «Continua a tirare! Stanno per picchiare!» |
| 0:41 | cade picchiatori (giocatore) |  |
| 0:42 |  | capo: «Uno di meno. Non guardarlo cadere.» |
| 1:05 | cade picchiatori (giocatore) |  |
| 1:11 |  | hiyo: «Un altro, da nord! Tutta a dritta! Tutta a…» |
| 1:16 | nave colpita hiyo (copione) |  |
| 1:16 | comincia la fase muta |  |
| 1:20 |  | io: «Hiyo? … Plancia della Hiyo, rispondete.» |
| 1:21 | entra siluri_sud |  |
| 1:21 | entra siluri_nord |  |
| 1:21 | perde carburante siluri_nord |  |
| 1:26 |  | capo: «Lassù non c'è più nessuno che chiami. Guarda tu.» |
| 1:29 | cade cani (giocatore) |  |
| 1:32 |  | capo: «Siluranti, bassi! Da due lati! Quelli a sud sono tuoi!» |
| 1:32 | comincia la fase siluranti |  |
| 1:32 | nuovo obiettivo: settore |  |
| 1:39 |  | io: «Giù. Giù finché conto le onde.» |
| 1:51 |  | capo: «Il mio perde benzina da tutte e due le ali. E non gira.» |
| 1:59 |  | io: «Quello a nord ha lanciato. Da lì non si sbaglia.» |
| 2:02 | cade siluri_sud (giocatore) |  |
| 2:07 | cade siluri_nord (copione) |  |
| 2:08 | entra cani_bassi |  |
| 2:19 |  | io: «La scia va dritta. Da quella plancia non la guarda nessuno.» |
| 2:26 |  | capo: «A sud è pulito. Bene.» |
| 2:26 | cade siluri_sud (giocatore) |  |
| 2:26 | obiettivo riuscito: settore |  |
| 2:50 | cade cani_bassi (giocatore) |  |
| 2:54 | nave colpita hiyo (copione) |  |
| 2:54 | nave colpita hiyo (copione) |  |
| 2:54 | nave colpita hiyo (copione) |  |
| 2:54 | comincia la fase ferma |  |
| 2:56 |  | io: «Una colonna d'acqua, più alta dell'albero. Si ferma.» |
| 2:58 | nave colpita hiyo (siluri_nord) |  |
| 3:00 |  | io: «Quei puntini in acqua. Sono tutti uomini.» |
| 3:06 | salto: op8-g2.scritta.dopo |  |
| 3:06 | cade picchiatori (copione) |  |
| 3:06 | cade cani (copione) |  |
| 3:06 | cade da_nord (copione) |  |
| 3:06 | cade cani_bassi (copione) |  |
| 3:08 | comincia la fase naufraghi |  |
| 3:08 | punto di ripresa |  |
| 3:08 | entra luce_uno |  |
| 3:08 | entra luce_due |  |
| 3:09 |  | akishimo: «Akishimo ai caccia. Siamo fermi, con le corde in acqua. Restateci sopra.» |
| 3:15 |  | capo: «Quelli che hanno colpito gli altri tornano a casa da qui. Guarda contro la luce.» |
| 3:21 |  | tre: «Eccoli! Due, neri, dalla parte chiara!» |
| 3:37 | cade luce_uno (giocatore) |  |
| 3:38 |  | io: «Ha buttato le bombe in mare.» |
| 3:43 |  | capo: «Basta così. Non serve abbatterli. Basta che non arrivino.» |
| 4:01 |  | akishimo: «Caccia sulla Michishio! Ha il ponte pieno di gente!» |
| 4:01 | cade luce_due (giocatore) |  |
| 4:01 | entra mitraglieri |  |
| 4:01 | comincia la fase mitragliano |  |
| 4:01 | nuovo obiettivo: fermi |  |
| 4:10 | nave colpita hiyo (copione) |  |
| 4:10 | nave colpita hiyo (copione) |  |
| 4:12 |  | io: «La Hiyo. È scoppiato qualcosa, dentro.» |
| 4:21 |  | akishimo: «Ne abbiamo trecento a bordo. Dateci altri due minuti.» |
| 4:29 | cade mitraglieri (giocatore) |  |
| 4:38 | entra ultimo_uno |  |
| 4:38 | entra ultimo_due |  |
| 4:38 | comincia la fase ultimi |  |
| 4:41 |  | capo: «Altri due, a pelo d'acqua, da ovest!» |
| 4:42 | obiettivo fallito: fermi |  |
| 4:46 | cade mitraglieri (copione) |  |
| 4:53 | entra cani_ultimi |  |
| 4:55 |  | akishimo: «Vedo ancora delle teste in acqua. Un altro minuto.» |
| 5:02 | cade ultimo_uno (giocatore) |  |
| 5:05 |  | capo: «Bravo. L'altro è mio.» |
| 5:11 |  | tre: «Sono quasi sulle navi! Tagliagli la strada!» |
| 5:14 | cade ultimo_due (copione) |  |
| 5:14 | comincia la fase buio |  |
| 5:15 | obiettivo riuscito: guardia |  |
| 5:15 | esito: vittoria |  |
| 5:15 |  | akishimo: «È buio. Se ne vanno. … Grazie, lassù.» |
| 5:18 | nave colpita hiyo (copione) |  |
| 5:18 | nave colpita hiyo (copione) |  |
| 5:18 | nave colpita hiyo (copione) |  |
| 5:18 | nave colpita hiyo (copione) |  |
| 5:18 | bersaglio perso: hiyo |  |
| 5:18 | nave colpita hiyo (copione) |  |
| 5:18 | nave colpita hiyo (copione) |  |
| 5:18 | nave colpita hiyo (copione) |  |
| 5:19 |  | io: «La Hiyo alza la prua. Piano.» |
| 5:23 |  | capo: «Stasera nessun ponte per noi. Scendi accanto alla Akishimo. Verranno a prenderti.» |
| 5:30 |  | io: «Ruote su. Motore al minimo. L'acqua è nera.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 6:18 | 0 | 100% | 0 |
| medio | vittoria | 5:36 | 10 | 64% | 2 |
| bravo | vittoria | 5:23 | 14 | 78% | 3 |
| asso | vittoria | 5:26 | 11 | 93% | 2 |
| lontano | sconfitta | 6:03 | 4 | 75% | 0 |
| abbattuto | sconfitta | 4:39 | 5 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: L'attacco sulla Hiyo cominciò alle 17:45, mezz'ora prima del tramonto (18:17 secondo la fonte). Con la latitudine di quel punto il gioco fa tramontare il sole più tardi: qui l'ora è spostata perché la luce sia quella. [F24](http://www.combinedfleet.com/hiyo.htm)
- `navi.junyo.pos`: La Hiyo aveva girato per lanciare due Tenzan che dovevano stendere il fumo, ed era rimasta 6.000 metri dietro alla Junyo. [F24](http://www.combinedfleet.com/hiyo.htm)
- `gruppi.picchiatori`: Prima i picchiatori, poi i siluranti, in un attacco coordinato; sulla Hiyo c'erano aerei della Enterprise o della Lexington, che avevano ancora i Dauntless. [F24](http://www.combinedfleet.com/hiyo.htm) [F16](https://www.cv6.us/history/1944/marianas)
- `inneschi.bomba`: Una bomba piccola toccò l'albero di prua e scoppiò sopra la plancia: morirono quasi tutti quelli che erano lì, compreso l'ufficiale di volo. [F24](http://www.combinedfleet.com/hiyo.htm)
- `gruppi.siluri_nord`: Un silurante della Belleau Wood, colpito e in fiamme, si avvicinò lo stesso alla distanza migliore, lanciò e prese la sala macchine di dritta; poi cadde in mare. Altri tre lanciarono da troppo lontano. [F24](http://www.combinedfleet.com/hiyo.htm) [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html)
- `navi.michishio`: La Michishio si avvicinò dal lato sinistro di poppa e la Akishimo si mise contro la prua, a dritta, per prendere gli uomini. [F24](http://www.combinedfleet.com/hiyo.htm)
- `inneschi.prua`: La Hiyo alzò la prua e affondò di poppa alle 19:32. I cacciatorpediniere salvarono 1.400 uomini, 247 morirono. [F24](http://www.combinedfleet.com/hiyo.htm)
- `giocatore`: Sopra la flotta di Ozawa c'erano circa 75 caccia; ne furono abbattuti 65. [F2](https://history.navy.mil/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1944/battle-philippine-sea/turkey-shoot.html)

**Inventato per il gioco:**

- Il pilota, i compagni, le parole alla radio e l'ordine di ammarare accanto a un cacciatorpediniere alla fine
- Gli attacchi ai cacciatorpediniere fermi: nelle fonti lette gli americani erano già sulla via di casa
- Le distanze e i tempi, molto accorciati: fra il siluro e l'affondamento passarono quasi due ore
