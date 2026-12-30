# Manovre del duello, dal Pacifico al gioco

Che cosa facevano davvero i piloti e che cosa fa il gioco (`nucleo/ia/duello.gd`, numeri in `dati/volo/manovre.json`). Misure convertite: 1 piede = 0,3048 m; 1 nodo = 1,852 km/h.

## Fonti

- **McGuire 1944**: T. McGuire, *Combat Tactics in the Southwest Pacific Area*, V Fighter Command, 4 maggio 1944. [475th.org](https://475th.org/history/articles/combattactics)
- **Zero catturato 1942**: prove americane sull'A6M2 di Akutan contro i caccia USA, trascrizione in un forum (ripiego: non è il documento originale). [ww2aircraft.net](https://ww2aircraft.net/forum/threads/corsair-vs-zero.639)
- **Thach**: *Flying into a Beehive: Fighting Three at Midway*, US Naval Institute. [usni.org](https://www.usni.org/magazines/naval-history/2007/june/flying-beehive-fighting-three-midway)
- **Hineri-komi**: voce *Mitsubishi A6M Zero*, Wikipedia (ripiego). [en.wikipedia.org](https://en.wikipedia.org/wiki/Mitsubishi_A6M_Zero)

## Che cosa dicono, e dove sta nel gioco

| Situazione | Che cosa facevano | Nel gioco |
|---|---|---|
| Inseguito da dietro | Mezzo giro e giù (split-S), quasi sempre rollando a sinistra; lo Zero lo chiudeva in 210-300 m (McGuire) | `split_s`, `affondo`, con `sinistra` 0,8 |
| Inseguito, da lento | Tira su a sinistra fin quasi allo stallo (McGuire) | `cabrata`, `sinistra` 0,8 |
| Di fronte | Nove su dieci rompono per primi, in virata verticale, poi tornano in coda (McGuire) | fase `INCROCIA`, poi `rovesciata` o `immelmann` |
| Sotto tiro da vicino | Virata secca di rottura; botte per farsi superare | `rottura`, `forbici`, `botte` (solo entro 200 m) |
| Chi insegue è più veloce o più lento | Yo-yo alto per non superare, yo-yo basso per accorciare | `yo_yo_alto`, `yo_yo_basso` |
| Pilota esperto con lo Zero | Hineri-komi: una gran volta storta, che finisce in coda | `hineri_komi`, solo dal livello veterano |
| In due | Thach Weave: chi è inseguito gira verso il compagno, che spara a chi insegue | `_compagno` e `thach_p`, di più a difficoltà alta |
| Raffiche | Da 1 a 3 secondi, entro 270 m (McGuire) | `raffica_s` 1,6 e `pausa_s` 0,5; si avvicina fino a `attacca_fino_m` (95 m), poi rompe |

Lo Zero faceva un rollio completo in 5,4 s a 200 nodi e gli alettoni diventavano duri oltre quella velocità (Zero catturato). Nel gioco rolla più in fretta (4-5,7 rad/s), come l'aereo di chi gioca: è una scelta di gioco, non un dato storico.

## Regole del duello

1. Il nemico vola alla crociera dell'aereo di chi gioca (82 m/s, 159 nodi), con la sua stessa virata, spinta, gravità e perdita di velocità in curva. TURBO e FRENO di chi gioca non cambiano la sua velocità.
2. In due secondi non gira più di 150 gradi: niente dietrofront sul posto.
3. Strappi rapidi (scarto, tonneau) uguali a quelli di chi gioca, stessa ricarica, al massimo due per duello. L'Immelmann lo fa alla virata normale, perché da strappo sarebbe un dietrofront.
4. Una botte non cambia rotta: solo da vicino e mai due di fila, se no da lontano sembra che tiri dritto.
5. Uno combatte, gli altri aspettano a circa 450 m. A difficoltà alta attaccano in due.
6. Il duello scende verso il mare, fino a 420 m dal suolo.

Controlli: `prove/nucleo/prova_sotto_tiro.gd`, `prove/nucleo/prova_duello_vicino.gd`.
