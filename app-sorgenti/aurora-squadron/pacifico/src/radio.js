// Aurora Squadron: Pacific 1942 — la radio di bordo. Davide (24/11): «ogni tanto comunicazioni via radio tipiche del
// 1942, in inglese, tra alleati, su quello che succede: arrivano i nemici, le navi, i bombardieri».
// Solo interfaccia: legge gli eventi della simulazione e lo stato, non tocca niente (le partite si rigiocano uguali).
//
// (12/12, piano W3) Davide: «comunicazioni radio come chat piccola laterale che scorre, pochissime, bianche senza
// sfondo, con un carattere della seconda guerra mondiale». Il pannello a destra con l'icona non c'è più: una chat di
// al massimo 3 righe a sinistra sopra la minimappa (#radio in stile.css; il posto e le misure li decide hud.js,
// zonaChat), la più nuova in basso, le vecchie più tenui. Nome di chi parla in stencil, testo a macchina da scrivere.
// Poche righe: al massimo una ogni PASSO secondi e AL_MINUTO in un minuto. Ogni frase ha una priorità:
//   1 obiettivi e pericoli (bombardieri in arrivo, la flotta, la contraerea, il fumo del giocatore...),
//   2 notizie (abbattimenti, ma solo uno su tre; navi affondate; i B-17 di passaggio),
//   3 chiacchiere, solo quando da un po' non succede niente.
// In coda aspetta al massimo una frase: una più importante (o ugualmente importante ma più nuova) la sostituisce, il
// resto si scarta. Se la frase ha un luogo, lo si passa subito a `segnala` (hud.js: anello sulla mappa e sullo
// schermo), anche quando la riga non entra: i segnali non dipendono dai limiti della chat. Il giocatore è Red Leader.
// Le frasi sono corte apposta (nome compreso ≤ 54 caratteri: due righe sul telefono, vedi zonaChat in hud.js).

// [chi parla, frase, 1 se è un nemico intercettato]
const FRASI = {
  incursione: [
    ['MIDWAY', 'Bombers inbound from the east, angels two!'],
    ['MIDWAY', 'Bombers over the reef. Break them up!'],
    ['RED TWO', 'Bombers eleven o\'clock low, heading for the island!'],
    ['MIDWAY', 'Big formation, Betties and Vals. All fighters, scramble!'],
    ['RED THREE', 'Bombers! Whole sky is full of them!']],
  ondata: [
    ['RED TWO', 'Bandits! Zeros high, twelve o\'clock!'],
    ['RED THREE', 'Tally-ho! Zeros coming down on us!'],
    ['MIDWAY', 'Radar shows bandits closing from the east.'],
    ['RED TWO', 'Zeros diving out of the sun! Break left!'],
    ['MIDWAY', 'Red flight, Midway. Many bogeys, bearing zero-nine-zero.']],
  abbattuto: [
    ['RED TWO', 'Splash one! Nice shooting, Leader.'],
    ['RED THREE', 'He\'s going down in flames!'],
    ['RED TWO', 'Got him! Scratch one Zero.'],
    ['RED THREE', 'Flamer! That\'s the way, Leader!'],
    ['MIDWAY', 'Confirmed kill, Red Leader. Beautiful.'],
    ['RED TWO', 'He\'s trailing smoke and going in the drink!'],
    ['RED THREE', 'Boom! Zero down, Leader. Keep at it!']],
  affondataPortaerei: [['RED THREE', 'Scratch one flattop!']],
  affondata: [
    ['RED TWO', 'She\'s burning stem to stern. Ship sinking!'],
    ['RED THREE', 'Look at her go! That ship is finished.'],
    ['MIDWAY', 'Observers report a ship sinking. Fine work.'],
    ['RED TWO', 'She\'s rolling over! Look at that smoke!']],
  sbarcato: [
    ['MIDWAY', 'Boat on the sand! Marines ashore.'],
    ['RED TWO', 'Another one is on the beach. Keep them coming.'],
    ['RED THREE', 'They\'re getting off! Keep those guns quiet!']],
  sbarcoPerso: [
    ['MIDWAY', 'Landing craft hit! She\'s going down.'],
    ['RED TWO', 'We lost a boat. Silence that battery!'],
    ['RED THREE', 'Another boat gone. Cover them, Leader!']],
  sommergibile: [
    ['RED TWO', 'Oil and bubbles! The sub is going down.'],
    ['MIDWAY', 'Confirmed: submarine sunk. Good hunting.'],
    ['RED THREE', 'Got her! Nothing left but a slick.']],
  bomba: [
    ['MIDWAY', 'Hits on Eastern Island! Get those bombers!'],
    ['MIDWAY', 'Bombs on the runway! Hangar two is burning!'],
  ],
  // nemici intercettati (in inglese anche loro: è come la sentirebbe il giocatore tradotta dalla radio)
  nemicoIncursione: [
    ['KAGA LEADER', 'Target Midway in sight. Begin the run!', 1],
    ['TOMONAGA', 'Escorts, stay close. Bombers, hold formation!', 1],
  ],
  nemicoFlotta: [
    ['IJN DESTROYER', 'Enemy aircraft over the fleet! Fire!', 1],
    ['IJN CARRIER', 'American fighter overhead! Fill the sky!', 1],
  ],
  nemicoBase: [['ENEMY AIRFIELD', 'Enemy plane over the field! Open fire!', 1]],
  // (25/11) i B-17 di Midway contro la flotta nemica
  contrattacco: [
    ['MIDWAY', 'Fortresses off to the carriers. Cover them!'],
    ['FORTRESS LEAD', 'Climbing out. Target the carriers.'],
  ],
  // (2/12) nel dogfight: una V di B-17 di passaggio sopra la laguna (vedi sorvolo in sim/battaglia.js)
  sorvolo: [
    ['MIDWAY', 'Fortresses over the lagoon. Check your fire.'],
    ['FORTRESS LEAD', 'Over the atoll. Keep Zeros off us, Navy.'],
  ],
  affondataB17: [
    ['FORTRESS LEAD', 'Direct hits! Their ship is going down!'],
    ['MIDWAY', 'Fortresses report a ship sinking. Good work!'],
  ],
  // (6/12) le missioni della campagna: i B-17 da scortare in cerchio sopra la laguna, gli Zero che li cercano
  scorta: [
    ['FORTRESS LEAD', 'Circling the lagoon. Keep Zeros off us!'],
    ['MIDWAY', 'Red Leader, stay close to the Fortresses.'],
  ],
  cacciatori: [
    ['FORTRESS LEAD', 'Zeros on us! Navy, we need you now!'],
    ['RED TWO', 'Bandits going for the bombers! Get on them!'],
  ],
  // (42) difesa della flotta: aerosiluranti sulla portaerei amica, bombe e siluri sullo scafo
  siluranti: [
    ['LADY LEX', 'Torpedo planes low on the water! Red Leader, get them!'],
    ['RED TWO', 'Torpedo bombers on the deck, heading for the carrier!'],
  ],
  // (103) i siluranti arrivano da due lati insieme
  tenaglia: [
    ['LADY LEX', 'Torpedo planes on both bows! They are pinching us!'],
    ['RED TWO', 'Torpedo bombers from two sides, low on the water! Split up, Red Leader!'],
  ],
  naveColpita: [
    ['LADY LEX', 'We\'re hit! Damage control to the hangar deck!'],
    ['LADY LEX', 'Hit amidships! She\'ll take a few more, not many.'],
  ],
  naveAffondata: [['LADY LEX', 'Abandon ship! Abandon ship!']],
  fumo: [['RED TWO', 'Leader, you\'re trailing smoke! Watch your tail!'], ['RED THREE', 'Leader, you\'re hit bad. Black smoke from the engine!'], ['MIDWAY', 'Red Leader, you\'re burning. Break off if you can!']],
  // (B1) carrello e pista: Midway guida l'atterraggio, a terra c'è l'equipaggio
  carrello: [
    ['MIDWAY', 'Wheels down, Leader. You\'re cleared to land.'],
    ['MIDWAY', 'Gear down. Hold her steady on final.'],
  ],
  atterra: [
    ['MIDWAY', 'Good landing, Red Leader. Hold the brake.'],
    ['MIDWAY', 'Nice touchdown. Stop and we\'ll patch you up.'],
  ],
  atterraggioDuro: [['MIDWAY', 'Hard landing, Leader! Easy on the brakes.']],
  riarmato: [['GROUND CREW', 'Fueled and armed. Good hunting, Leader!']],
  // (SURVIVAL, regole 61) il boss e i potenziamenti che arrivano col riarmo
  bossArriva: [['LADY LEX', 'Flagship bomber inbound with heavy escort. Bring it down!']],
  corazzataArriva: [['LADY LEX', 'Battleship Kirishima in the lagoon! Heavy flak, stay low and hit her with bombs!']],
  ricoArriva: [['LADY LEX', 'Enemy scout plane crossing the lagoon! Shoot it down before it reports us: bonus points!']],
  ricoGiu: [['LADY LEX', 'Scout down. They will not find us today!']],
  ricoVia: [['LADY LEX', 'The scout got away. They know where we are.']],
  bossGiu: [['LADY LEX', 'Flagship down! Outstanding, Red Leader!']],
  potCarrier: [['LADY LEX', 'Damage control has patched our hull.']],
  potMunizioni: [['GROUND CREW', 'Special ammo loaded: extra rockets and bombs.']],
  potGregario: [['MIDWAY', 'Another fighter is joining your wing.']],
  asso: [['ENEMY ACE', 'You fly well, American. Not well enough!', 1]],
  decollo: [['MIDWAY', 'Airborne! Gear up when you\'re clear.']],
  // (16/12, regole 36) la portaerei: il segnalatore (LSO) guida l'appontaggio, i cavi, il bolter, la catapulta. Sono risposte a quello
  // che si fa (priorità 0, vedi PRIORITA): subito, fuori dal passo e dal limite al minuto. Il pilota è Red Leader, la nave «Lady Lex»
  lsoVista: [['LSO', 'Roger ball, Red Leader. Call the ball, you\'re on glide.']],
  lsoAlto: [['LSO', 'You\'re high. Ease her down.']],
  lsoBasso: [['LSO', 'You\'re low! Power, power!']],
  lsoPotenza: [['LSO', 'Add power. You\'re slow.']],
  lsoSinistra: [['LSO', 'You\'re left of the line. Come right.']],
  lsoDestra: [['LSO', 'You\'re right of the line. Come left.']],
  lsoBene: [['LSO', 'Looking good. Hold her there.']],
  lsoTaglia: [['LSO', 'Cut! Cut! Let her settle.']],
  lsoRiprova: [['LSO', 'Wave off! Wave off! Go around!']],
  guasto1: [['LSO', 'Red Leader, we show your hook up. Barricade is being rigged. Take it easy.']],
  guasto2: [['LSO', 'Red Leader, your gear is stuck. Barricade is being rigged. Bring her in easy.']],
  guastoCarrello: [['LSO', 'Gear won\'t come down. Land on the belly, we have the barricade.']],
  barricata: [['LSO', 'Barricade! Good engagement, Red Leader. Safe aboard.']],
  barricataSfondata: [['LSO', 'Too fast for the barricade! Go around!']],
  cavo1: [['LSO', 'One wire. Good trap, Red Leader.']],
  cavo2: [['LSO', 'Two wire. Good trap, Red Leader.']],
  cavo3: [['LSO', 'Three wire! Perfect, Red Leader.']],
  cavo4: [['LSO', 'Four wire. Safe aboard, Leader.']],
  bolter: [['LSO', 'Bolter! Bolter! Full power, go around!']],
  catapulta: [['DECK CREW', 'Cat shot! Good hunting, Red Leader.']],
  // (B2) i gregari: le risposte agli ordini (priorità 0: subito, fuori dal passo e dal limite al minuto) e le notizie
  ordineCover: [['RED TWO', 'Copy, Leader. Covering your six.'], ['RED THREE', 'Roger. Sticking to your tail, Leader.']],
  ordineAttack: [['RED TWO', 'Roger, going in! Break and attack!'], ['RED THREE', 'Attacking! Tally-ho, Leader!']],
  ordineForm: [['RED TWO', 'Copy. Forming up on your wing.'], ['RED THREE', 'Red Three, tucking in tight.']],
  ordineTarget: [['RED TWO', 'Your target, Leader! Engaging!'], ['RED THREE', 'On your bandit, Leader. Going in.']],
  ordineBreak: [['RED TWO', 'Breaking formation! Hunting free.'], ['RED THREE', 'Spreading out, Leader. Good hunting.']],
  ordineHome: [['RED TWO', 'Copy, heading home. Be careful, Leader.'], ['RED THREE', 'Red Three, returning to base.']],
  gregariInVolo: [['RED TWO', 'Red Two on your wing, Leader.'], ['RED THREE', 'Red Three in position. Ready when you are.']],
  gregarioSplash: [['RED TWO', 'Splash one Zero! He\'s going down!'], ['RED THREE', 'Got him! Scratch one Zero for the flight.']],
  zeroCoppia: [['ZERO LEAD', 'Bait going in. Come down out of the sun!', 1], ['ZERO TWO', 'I am the bait. Hit him from above!', 1]],
  ondataNovellini: [['MIDWAY', 'Green flight inbound, sounds like rookies. They will make mistakes.'], ['RED TWO', 'Those Zeros are fresh out of school, Leader. Press them!']],
  ondataVeterani: [['MIDWAY', 'Veteran flight inbound! Watch the vertical, they come from above.'], ['RED TWO', 'Old hands, Leader. They will dive away if you get on their tail.']],
  gregarioAttaccato: [['RED TWO', 'Leader, a Zero is on my wing! Little help here!'], ['RED THREE', 'I have a bandit on me, Leader! Can\'t shake him!']],
  zeroSole: [['RED TWO', 'Bandit is breaking into the sun, Leader! I lost him in the glare!'], ['RED THREE', 'He went up the sun! Watch your six, I cannot see him!']],
  scortaRompe: [['ZERO LEAD', 'Escorts, break off and take him! Do not let him touch the bombers!', 1], ['ZERO TWO', 'I am on him! Fighters, cover the bombers!', 1]],
  zeroRientro: [['MIDWAY', 'Zero smoking, heading home. Run him down if you can!']],
  zeroAiuto: [['ZERO LEAD', 'I am hit! Help me, he is on me!', 1], ['ZERO TWO', 'Under attack! Somebody cover me!', 1]],
  gregarioCoda: [['RED TWO', 'Leader, bandit on your six! I\'m on him, keep it steady!'], ['RED THREE', 'Zero on your tail, Leader! Breaking in, hold on!']],
  gregarioAvvista: [['RED TWO', 'Bandit in sight, Leader! Going in.'], ['RED THREE', 'Contact! Zero, closing. I\'ll take him.']],
  gregarioAbbattuto: [['RED TWO', 'I\'m hit! Going down, Leader!'], ['RED THREE', 'Mayday, Mayday! I\'m hit bad!']],
  abbattutoIo: [['RED TWO', 'Red Leader is hit! Bail out, bail out!']],
  // (16/12) fuoco al motore e lancio col paracadute
  fuoco: [['RED TWO', 'Fire in your engine, Leader! Nose down, dive it out!'], ['RED THREE', 'You\'re burning, Leader! Dive! Dive!']],
  fuocoSpento: [['RED TWO', 'Fire\'s out! Nice flying, Leader.']],
  salto: [['RED TWO', 'Chute! I see a chute! Red Leader is out!']],
  ammaraggio: [['MIDWAY', 'Red Leader is on the water. Catalina, go get him.']],
  salvoMare: [['MIDWAY', 'A Catalina is inbound. We\'ll pick him up, hold tight, Red Leader.']],
  pilotaColpito: [['MIDWAY', 'Red Leader was hit in the chute. We lost him.']],
  salvoTerra: [['MIDWAY', 'Red Leader is down safe. Ground crew is bringing him back.']],
  // (16/12, N9) prima erano scritte a schermo: ora le dice la radio. Le urgenti sono di priorità 0 (saltano il passo)
  schianto: [['MIDWAY', 'Red Leader is down! Crash crew, go go go!']],
  suolo: [['MIDWAY', 'Pull up, Red Leader! Pull up!'], ['RED TWO', 'Leader, the water! Pull up!']],
  confine: [['MIDWAY', 'Red Leader, you are leaving the area. Turn back!']],
  confineArena: [['RED TWO', 'Leader, you\'re drifting off. Come back to the fight!']],
  rientro: [['MIDWAY', 'Turning you back, Leader. Hold on.']],
  armi1: [['GROUND CREW', 'Guns tuned up, Leader. Faster rate of fire!']],
  armi2: [['GROUND CREW', 'Heavier rounds loaded. Make them count!']],
  ondataBis: [['RED THREE', 'More bandits! Another wave, high!'], ['MIDWAY', 'More bandits closing from the east.']],
  manovra1: [['RED TWO', 'Nice roll, Leader!']],
  manovra2: [['RED THREE', 'Over the top! Clean Immelmann!']],
  manovra3: [['RED TWO', 'Jinking! Good, keep it moving.']],
  ricompare: [['MIDWAY', 'Glad to have you back, Red Leader.']],
  // (16/12, D1) le armi d'attacco: lo sgancio e i razzi sono la risposta a un tocco (priorità 0); il resto sono notizie
  sgancio: [['RED TWO', 'Bomb is falling, Leader. Watch the splash!'], ['RED THREE', 'Bomb away! Looks good from here.'], ['RED TWO', 'Down she goes!'], ['RED THREE', 'Pickle! Eyes on the target.']],
  razzi: [['RED TWO', 'Rockets away, Leader!'], ['RED THREE', 'Rockets in the air!'], ['RED TWO', 'Nice salvo. Brace for the burst.']],
  grappoloAperto: [['RED THREE', 'Cluster opening! Right over them!'], ['RED TWO', 'Bomblets scattering, Leader!']],
  colpoNostro: [['RED TWO', 'Direct hit! Good bombing, Leader.'], ['RED THREE', 'On the money, Red Leader!'], ['MIDWAY', 'Hit confirmed. Keep it up.']],
  distruttoNostro: [['RED THREE', 'Target destroyed, Leader!'], ['RED TWO', 'That\'s one less for the Emperor!'], ['MIDWAY', 'Target destroyed. Well done, Red Leader.']],
  finitoBombe: [['GROUND CREW', 'Out of bombs, Leader!'], ['RED TWO', 'Bomb racks empty, Leader.']],
  finitoGrappoli: [['GROUND CREW', 'Out of cluster bombs, Leader!'], ['RED THREE', 'Cluster rack is empty, Leader.']],
  finitoRazzi: [['GROUND CREW', 'Out of rockets, Leader!'], ['RED TWO', 'Rails empty, Leader. No rockets left.']],
  // (regole 35) il carburante del volo libero: si torna a Midway, si atterra, si fa il pieno (fermi 5 s) e si riparte
  riserva: [['MIDWAY', 'Red Leader, you\'re on reserve fuel. Land at Midway or on the carrier to refuel.'], ['RED TWO', 'Bingo fuel, Leader! Time to head home.'], ['MIDWAY', 'Red Leader, gauge reads low. Come home before she coughs.']],
  munizioni: [['RED TWO', 'Watch your ammo, Leader, you\'re running low!'], ['MIDWAY', 'Red Leader, ammo low. Make every burst count.'], ['GROUND CREW', 'Leader, belts are nearly empty. Short bursts!']],
  winchester: [['RED TWO', 'Leader, you\'re Winchester! Guns dry, head home and rearm.'], ['MIDWAY', 'Red Leader, you\'re out of ammo. Land and rearm, follow the green arrow.']],
  secco: [['RED TWO', 'Your engine\'s sputtering, Leader! Glide her down to Midway!'], ['MIDWAY', 'Red Leader, tanks dry. Glide in, any runway.'], ['RED THREE', 'Leader, the prop is windmilling. Dead stick! Glide!']],
  finitoTutto: [['GROUND CREW', 'All racks empty. Land and rearm, Leader.'], ['MIDWAY', 'Red Leader, you\'re out of ordnance. Return to rearm.']],
  // (16/12) le reazioni: un colpo preso e non ancora grave, la notte, la pioggia
  colpito: [
    ['RED TWO', 'You\'re hit, Leader! Tracers behind you!'],
    ['RED THREE', 'Leader, they\'re all over your tail! Break!'],
    ['MIDWAY', 'Red Leader, you took hits. Report your condition.'],
    ['RED TWO', 'That was close! Fabric torn on your wing!'],
  ],
  notte: [
    ['MIDWAY', 'Red flight, Midway. Night patrol. Lights out, eyes open.'],
    ['RED TWO', 'Dark as pitch up here, Leader. Stay close.'],
    ['RED THREE', 'Moon\'s up. I can see the reef, barely.'],
  ],
  pioggia: [
    ['MIDWAY', 'Squalls moving in over the atoll. Watch your instruments.'],
    ['RED TWO', 'Rain on the canopy, Leader. Visibility is poor.'],
  ],
  chiacchiereNotte: [
    ['RED TWO', 'Can\'t see my own wingtip. Keep talking, Leader.'],
    ['MIDWAY', 'Red flight, Midway. Searchlights are up. Stay low.'],
    ['RED THREE', 'Stars are out. Pretty, if nobody\'s shooting.'],
  ],
  flotta: [
    ['RED THREE', 'Enemy task force below! Lots of flak.'],
    ['RED TWO', 'Ships on the horizon. Enemy fleet, east!'],
  ],
  flak: [['RED THREE', 'Heavy flak over their field! Keep jinking!']],
  chiacchiere: [
    ['RED TWO', 'Eyes open, boys. Check your six.'],
    ['RED THREE', 'Stay in pairs. Don\'t chase them into the clouds.'],
    ['MIDWAY', 'Red flight, Midway. Fuel and ammo holding?'],
    ['RED TWO', 'Don\'t turn with a Zero. Hit and run.'],
    ['RED THREE', 'Sun\'s behind us. Good, let \'em come.'],
    ['MIDWAY', 'Torpedo squadrons heading for the enemy fleet.'],
    ['MIDWAY', 'Red flight, Midway. Remember your training. Short bursts.'],
    ['RED THREE', 'Wish I had a cup of coffee up here.'],
    ['RED TWO', 'Quiet sky. I don\'t like it, Leader.'],
    ['MIDWAY', 'All stations, keep radio chatter short.']],
};
// la priorità di ogni tipo (quelli non elencati sono 1: obiettivi e pericoli)
const PRIORITA = { lsoVista: 0, lsoAlto: 0, lsoBasso: 0, lsoPotenza: 0, lsoSinistra: 0, lsoDestra: 0, lsoBene: 0, lsoTaglia: 0, lsoRiprova: 0, guasto1: 0, guasto2: 0, guastoCarrello: 0, barricata: 0, barricataSfondata: 0, cavo1: 0, cavo2: 0, cavo3: 0, cavo4: 0, bolter: 0, catapulta: 0, fuoco: 0, fuocoSpento: 0, salto: 0, salvoMare: 0, ammaraggio: 0, salvoTerra: 0, pilotaColpito: 0, schianto: 0, suolo: 0, confine: 0, confineArena: 0, rientro: 0, abbattutoIo: 0, armi1: 2, armi2: 2, manovra1: 3, manovra2: 3, manovra3: 3, ordineCover: 0, ordineAttack: 0, sgancio: 0, razzi: 0, grappoloAperto: 2, colpoNostro: 2, distruttoNostro: 2, ordineForm: 0, ordineTarget: 0, ordineBreak: 0, ordineHome: 0, gregariInVolo: 2, gregarioSplash: 2, zeroCoppia: 2, ondataNovellini: 1, ondataVeterani: 1, gregarioAttaccato: 1, zeroRientro: 1, scortaRompe: 1, zeroSole: 1, zeroAiuto: 2, gregarioCoda: 1, gregarioAvvista: 2, gregarioAbbattuto: 1, abbattuto: 2, affondata: 2, affondataPortaerei: 2, affondataB17: 2, sorvolo: 2, ricompare: 2, carrello: 2, atterra: 2, atterraggioDuro: 2, riarmato: 2, bossArriva: 0, ricoArriva: 0, ricoGiu: 0, ricoVia: 0, corazzataArriva: 0, bossGiu: 0, potCarrier: 2, potMunizioni: 2, potGregario: 2, asso: 0, decollo: 2, naveAffondata: 0, siluranti: 1, naveColpita: 1, riserva: 0, secco: 0, munizioni: 1, winchester: 0, chiacchiere: 3, chiacchiereNotte: 3, colpito: 1, notte: 2, pioggia: 2 };
// dopo una frase di questo tipo, per quanti secondi non se ne ripete un'altra uguale
const PAUSA = { lsoVista: 20, lsoAlto: 3, lsoBasso: 3, lsoPotenza: 3, lsoSinistra: 3, lsoDestra: 3, lsoBene: 6, lsoTaglia: 3, lsoRiprova: 2, guastoCarrello: 15, bolter: 3, catapulta: 4, suolo: 6, confine: 12, confineArena: 20, rientro: 20, ondataBis: 20, manovra1: 40, manovra2: 40, manovra3: 40, gregarioSplash: 20, zeroCoppia: 40, ondataNovellini: 30, ondataVeterani: 30, gregarioAttaccato: 25, zeroRientro: 25, scortaRompe: 30, zeroSole: 30, zeroAiuto: 25, gregarioCoda: 12, gregarioAvvista: 30, ordineCover: 1.5, ordineAttack: 1.5, ordineForm: 1.5, ordineTarget: 1.5, ordineBreak: 1.5, ordineHome: 1.5, abbattuto: 25, bomba: 45, sgancio: 6, razzi: 6, grappoloAperto: 10, colpoNostro: 14, distruttoNostro: 14, affondata: 10, ondata: 20, fumo: 60, flak: 90, colpito: 25, notte: 120, pioggia: 120, carrello: 20, atterra: 8, decollo: 20 };
const PASSO = 8;          // secondi tra due righe, al minimo
const AL_MINUTO = 4;      // righe al massimo in 60 secondi
const VITA = 12;          // secondi che una riga resta sullo schermo (poi sparisce in 0,6 s, vedi stile.css).
                          // Non 7 come scriveva il piano: con una riga ogni 8 s se ne vedrebbe sempre una sola
const RIGHE = 3;          // righe visibili al massimo
const SCADE = { 0: 4, 1: 20, 2: 10, 3: 6 };   // dopo quanti secondi una frase rimasta in coda non vale più la pena dirla
const BATTUTA = 0.024;    // secondi per carattere della comparsa a macchina da scrivere (spenta col movimento ridotto)
const BATTUTA_URGENTE = 0.012;   // le frasi urgenti (priorità 0) si battono al doppio
const ABBATTUTI_OGNI = 3; // degli abbattimenti la radio ne commenta uno su tre

import { veste } from './lato.js';
import { FRASI_GIAP } from './radio-giap.js';
import { t as tradotto } from './lingua.js';

export function creaRadio(el, suoni, segnala = () => {}) {
  const ultimo = {}, giro = {}, dette = [], righe = [];
  let notte = false, pioggia = false, aperta = false, giap = false;   // (51) giap: il giocatore è dalla parte del Giappone
  let dillo = null;   // (regole 66) la radio parlata: voce-radio.js, opzionale
  let coda = null, ultimaRiga = -1e9, ultimoPericolo = -1e9, prossimaChiacchiera = 75, abbattuti = 0;
  const ridotto = matchMedia('(prefers-reduced-motion: reduce)');

  // (C, scuola di volo) nella scuola parla solo l'istruttore: delle frasi del gioco restano le risposte ai gregari e la pista
  let scuola = false;
  let nomi = [];   // i nomi dei gregari del volo: [{ etichetta, cognome }], posto 0 = RED TWO
  const NELLA_SCUOLA = new Set(['ordineCover', 'ordineAttack', 'ordineForm', 'carrello', 'atterra', 'atterraggioDuro', 'riarmato', 'decollo', 'ricompare']);
  // una frase dell'istruttore: subito (priorità 0, fuori dal passo di 8 s e dal limite al minuto), sempre a mano
  function parla(chi, cosa, tempo) { coda = { chi, cosa, nemico: false, pri: 0, quando: tempo }; }

  // tipo: una chiave di FRASI; dove (facoltativo): { x, y, z, testo, amico } il luogo di cui parla la frase
  function di(tipo, tempo, dove = null) {
    const l = (giap && FRASI_GIAP[tipo]) || FRASI[tipo];   // (regole 64) dalla parte del Giappone le frasi sono della Marina imperiale
    if (!l || (scuola && !NELLA_SCUOLA.has(tipo))) return;
    if (tipo === 'abbattuto' && ++abbattuti % ABBATTUTI_OGNI !== 1) return;   // il primo, il quarto, il settimo...
    if (tempo - (ultimo[tipo] ?? -1e9) < (PAUSA[tipo] ?? 0)) return;
    ultimo[tipo] = tempo;
    giro[tipo] = ((giro[tipo] ?? Math.floor(Math.random() * l.length)) + 1) % l.length;   // a turno, partendo a caso
    if (!Array.isArray(l[giro[tipo]])) { console.error('radio: frase mancante', tipo, giro[tipo], l.length); giro[tipo] = 0; }
    let [chi, cosa, nemico] = l[giro[tipo]] || [];
    const pri = PRIORITA[tipo] ?? 1;
    if (giap) { chi = veste(chi); cosa = veste(cosa); }
    cosa = tradotto(cosa);   // (16/12) prima del cognome dei gregari: «Red Two» è nella frase italiana come in quella inglese
    // (16/12) i gregari con un nome: RED TWO / RED THREE diventano «ENS DUNN» e nel testo il cognome
    const posto = chi === 'RED TWO' ? 0 : chi === 'RED THREE' ? 1 : -1;
    if (posto >= 0 && nomi[posto]) { chi = nomi[posto].etichetta; cosa = cosa.replace(/Red (Two|Three)/g, m => (m === 'Red Two') === (posto === 0) ? nomi[posto].cognome.charAt(0) + nomi[posto].cognome.slice(1).toLowerCase() : m); }
    if (pri === 1) ultimoPericolo = tempo;
    if (dove) segnala(dove.x, dove.y, dove.z, !nemico && dove.amico, dove.testo, 12);
    // in coda ne aspetta una sola: entra se la coda è vuota, se è più importante o, a pari importanza, perché è più nuova
    if (!coda || pri <= coda.pri) coda = { chi, cosa, nemico: !!nemico, pri, quando: tempo };
  }

  // una riga nuova in fondo alla chat
  function mostra({ chi, cosa, nemico, pri }, tempo) {
    chi = tradotto(chi); cosa = tradotto(cosa);   // tradotte prima di batterle a macchina: a pezzi l'osservatore non le riconoscerebbe
    const p = document.createElement('p');
    const b = document.createElement('b'), t = document.createElement('span'), sr = document.createElement('span');
    b.textContent = chi;
    t.setAttribute('aria-hidden', 'true');   // il testo che si batte a macchina: ai lettori di schermo va quello intero
    sr.className = 'sr'; sr.textContent = cosa;
    p.append(b, ' ', t, sr);
    if (nemico) p.classList.add('nemico');
    el.append(p);
    const scrive = !ridotto.matches;
    t.textContent = scrive ? '' : cosa;
    righe.push({ p, t, cosa, nato: tempo, battuta: pri === 0 ? BATTUTA_URGENTE : BATTUTA, battuti: scrive ? 0 : cosa.length, via: false });
    // la più vecchia oltre il limite se ne va subito (succede di rado: le righe arrivano ogni 8 s e ne vivono 12)
    while (righe.length > RIGHE) righe.shift().p.remove();
    ultimaRiga = tempo; dette.push(tempo);
    suoni.radio?.({ nemico: !!nemico, urgente: pri === 0, durata: Math.min(6, cosa.length * (pri === 0 ? BATTUTA_URGENTE : BATTUTA)) });
    if (dillo) dillo(cosa, { giap, nemico: !!nemico, urgente: pri === 0 });
  }

  // a ogni fotogramma
  function aggiorna(tempo, inVolo) {
    const nascosta = !inVolo || !righe.length;
    if (el.hidden !== nascosta) el.hidden = nascosta;   // solo quando cambia: niente scritture nel DOM a ogni fotogramma
    if (!inVolo) return;
    // il primo commento sul cielo, qualche secondo dopo il via (una volta sola a partita)
    if (!aperta && tempo > 7 && !scuola) { aperta = true; if (notte) di('notte', tempo); else if (pioggia) di('pioggia', tempo); }
    // le righe: la macchina da scrivere, poi lo sbiadire e via
    for (let i = righe.length - 1; i >= 0; i--) {
      const r = righe[i], eta = tempo - r.nato;
      if (r.battuti < r.cosa.length) {
        const n = Math.min(r.cosa.length, Math.floor(eta / r.battuta));
        if (n !== r.battuti) { r.battuti = n; r.t.textContent = r.cosa.slice(0, n); }
      }
      if (!r.via && eta > VITA) { r.via = true; r.p.classList.add('via'); }
      if (eta > VITA + 0.7) { r.p.remove(); righe.splice(i, 1); }
    }
    // le chiacchiere solo nei momenti calmi: niente pericoli da 40 s e niente in coda
    if (tempo > prossimaChiacchiera) {
      if (!coda && tempo - ultimoPericolo > 40) di(notte && Math.random() < 0.5 ? 'chiacchiereNotte' : 'chiacchiere', tempo);
      prossimaChiacchiera = tempo + 90 + Math.random() * 60;
    }
    if (coda && tempo - coda.quando > SCADE[coda.pri]) coda = null;   // ormai è passata
    while (dette.length && tempo - dette[0] > 60) dette.shift();
    // le risposte agli ordini (priorità 0) non aspettano il passo di 8 s né il limite al minuto: sono la risposta a un tocco
    if (coda && (coda.pri === 0 || (tempo - ultimaRiga >= PASSO && dette.length < AL_MINUTO))) { mostra(coda, tempo); coda = null; }
  }

  function svuota() {
    coda = null; ultimaRiga = -1e9; ultimoPericolo = -1e9; dette.length = 0; abbattuti = 0; aperta = false;
    for (const r of righe) r.p.remove();
    righe.length = 0; el.hidden = true;
    if (dillo) dillo(null);
  }
  // per le prove e le foto (window.__volo.radio): riempie la chat subito, senza la coda né i limiti di passo e di minuto
  function prova(elenco, tempo) {
    for (const [chi, cosa, nemico] of elenco) mostra({ chi, cosa, nemico, pri: 1 }, tempo);
  }
  return { di, parla, aggiorna, svuota, prova, righe: () => righe.length, nomi: l => { nomi = Array.isArray(l) ? l : []; }, nellaScuola: si => { scuola = !!si; }, lato: si => { giap = !!si; }, voce: f => { dillo = f; }, cielo: (n, p) => { notte = !!n; pioggia = !!p; } };
}
