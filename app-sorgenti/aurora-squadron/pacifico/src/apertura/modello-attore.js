// Aurora Squadron: Pacific 1942 — quale modello di aereo disegna un attore del trailer o di un filmato (17/12).
// Davide (17/12, ancora): «nel video iniziale continuano ad esserci p51d che sparano altri p51d invece dei giapponesi».
// Causa vera: gli attori `ruolo: 'zero'` non dicono `modello`, e la regia dava a tutti il default 'p51' (= indice 4 in
// MODELLI_BATTAGLIA): nemici3d.js disegna ciò che dice `m`, quindi i «nemici» erano P-51 con la squadra giapponese. Il
// vecchio rimedio (partitaTrailer, 'p51' forzato) riguardava il lato del giocatore, non questo. Ora lo Zero è il default
// di chi ha ruolo 'zero'. Puro (si legge anche da Node): lo controlla strumenti/prova-regressioni.mjs, punto 12.
import { MODELLI_BATTAGLIA } from '../sim/battaglia.js';

const MODELLO = Object.fromEntries(MODELLI_BATTAGLIA.map((n, i) => [n, i]));
export const modelloAttore = d => MODELLO[d.modello || (d.ruolo === 'zero' ? 'zero' : 'f6f')] ?? (d.ruolo === 'zero' ? MODELLO.zero : MODELLO.f6f);
export const nomeModelloAttore = d => MODELLI_BATTAGLIA[modelloAttore(d)];
