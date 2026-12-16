<p align="center">
  <img src="docs/img/cover.jpg" alt="Aurora Squadron: Pacific 1942, a P-51D Mustang flying over the Midway lagoon" width="100%">
</p>

# Aurora Squadron: Pacific 1942

**A 3D combat flight game for the browser, set in the Pacific in June 1942.** Fly a P-51D over the Midway lagoon, dive through flak onto the enemy carrier group, land back on the deck. It runs on phones first (touch stick, tilt steering, gamepad) and on PC with mouse and keyboard. Nothing to install.

▶ **Play:** <https://www.tornil.it/apps/aurora-squadron/pacifico/>
*(for now the game sits behind the tornil.it sign-in while it is in testing; the code here is what that page runs)*

<p align="center">
  <img src="docs/media/aurora-pacific-gameplay.gif" alt="Gameplay: a carrier hit by a P-51D, shot with the CINEMA camera" width="480"><br>
  <a href="docs/media/aurora-pacific-gameplay.mp4">▶ Watch the 40-second gameplay trailer (mp4)</a> — recorded from the game itself: a thunderstorm dogfight, a bomber raid, the landing beach at sunset, a carrier sinking and a carrier landing, cut on the beat (87 BPM) from mission flights played by an autopilot and shot with the CINEMA camera.
  <br><a href="docs/media/aurora-pacific-vertical.mp4">▶ Vertical 9:16 cut (25 s, 720x1280) for phones and social</a> — filmed natively in portrait.
</p>

| | |
|---|---|
| ![Flying over the lagoon with bombs under the wings](docs/img/volo.jpg) | ![The enemy carrier ablaze behind the menu](docs/img/portaerei.jpg) |
| ![The enemy carrier group, from the opening cut](docs/img/flotta.jpg) | ![Photo mode with the Kodachrome filter and focus blur](docs/img/kodachrome.jpg) |

## What is in it

- **Five ways to play:** Dogfight over the lagoon, Open Battle on the whole Midway map, a **Campaign of 10 operations and 100 missions** (patrols, raids, convoys, sinking carriers, with an ace in the last wave), Survival, and a Flight School that teaches steering, guns, bombs and landing.
- **Real aircraft handling:** takeoff and landing on runways and on a **moving carrier deck** (arresting wires, catapult, landing signal officer), fuel and ammunition, damage you can see and feel (holes, oil, coughing engines, wings that give way), wingmen you can order around.
- **Weapons and hangar:** guns, bombs, cluster bombs and rockets, loadouts and ribbons, five flyable American aircraft and Japanese fighters you can fly too.
- **Three theatres, any hour:** the Midway atoll, a volcanic jungle and a coral atoll, from dawn to a moonlit night with searchlights and stars.
- **Career:** Navy ranks, medals, challenges, unlocks and liveries, saved online with the tornil.it account.
- **A cinema inside the game:** an opening film before every operation, a **kill cam**, **replays** with a free camera and a CINEMA camera, **Best Moments** montages you can save as a video clip, a **photo mode** (Kodachrome, newsreel, sepia, faded, focus blur) and a black-and-white **newsreel** after the last mission of each operation.
- **Deterministic simulation:** the flight runs at a fixed 60 Hz and is recorded as commands, so any flight can be replayed exactly (and checked: the replay ends in the same state).

![A newsreel frame: black and white, grain and a narrator line](docs/img/cinegiornale.jpg)

## Controls

**Phone (touch)** — touch anywhere on the left half and a stick appears: up and down to climb and dive, left and right to turn. **FIRE**, **BOOST** and **BRAKE** sit under the right thumb; **EVADE** rolls or jinks (a double tap on the empty right side does the same); **GEAR** appears near the ground; **BOMB / CLUSTER / ROCKETS** show what is left; **VIEW** changes camera. Optional tilt steering and a left-handed layout are in Settings → Controls.

**PC**

| Action | Keys |
|---|---|
| Steer | mouse, or arrow keys / WASD |
| Fire | left click, Space or J |
| Boost / Brake | Shift or K / Ctrl, Q or L |
| Evade | E or R |
| Landing gear | G |
| Bomb / Cluster / Rockets | 1 / 2 / 3 |
| Wingmen order | T |
| Camera | V or Y |
| Music / Fullscreen / Pause | M / F / Esc |

**Gamepad** — left stick flies, A or RB fires, RT boost, LT brake, X evade, Y gear, LB wingmen, B look back, D-pad for the weapons, Start pauses.

## Build and run

```bash
npm ci
npm run dev       # development server
npm run build     # builds into dist/_privato/apps/aurora-squadron/pacifico/
```

The game lives in `app-sorgenti/aurora-squadron/pacifico/` (read `STATO-PROGETTO.md` there for the current state, and `PIANO-MASTER.md` for the plan). It is plain JavaScript ES modules with [three.js](https://threejs.org), [Jolt Physics](https://github.com/jrouwe/JoltPhysics.js), [Effekseer](https://effekseer.github.io/) and Vite; no CDN, no inline scripts. Browser tests are Playwright scripts in `strumenti/`.

Since 16/12 the online game is published from this repository (the copy inside tornil is frozen). A push to `main` builds the game and uploads it to the site (`.github/workflows/pubblica.yml`, FTP secrets stored in the repository settings). Sign-in, accounts and online saving live in the private tornil.it site (`/api/…`): this repository contains only the game.

## Credits

Aircraft, ships and many vehicles are 3D models made by the author with [Meshy](https://www.meshy.ai) (credit: *Model created with Meshy – CC BY 4.0 License*) or by community artists on Sketchfab under CC BY 4.0, simplified for the game; the cockpits are our own, modelled and rendered in Blender. Trees and bushes: Poly Haven (CC0) and EZ-Tree (MIT). Real terrain: Terrain Tiles (Tilezen), USGS 3DEP, GMTED2010 and SRTM, NOAA ETOPO1. Music: Pixabay creators and Kevin MacLeod (incompetech, CC BY 4.0). Sound effects: Pixabay creators and Freesound (CC0). Radio voices of the opening film: Kokoro-82M (Apache 2.0). Fonts: SIL OFL 1.1.

Every asset, with author, license and link, is listed in [`CREDITS.md`](app-sorgenti/aurora-squadron/pacifico/CREDITS.md). Anything not yet verified is marked `[DA VERIFICARE]`.

## License

Third-party models, sounds and fonts keep their own licenses (CC BY 4.0, SIL OFL, MIT), listed in `CREDITS.md`. The game code has no open-source license chosen yet: until the author picks one, all rights are reserved.

---

🇮🇹 **In breve:** gioco di volo 3D nel browser, ambientato nel Pacifico del giugno 1942 (Midway). Campagna di 10 operazioni e 100 missioni, appontaggio sulla portaerei, kill cam, replay, modalità foto e cinegiornale. Si gioca su telefono per primo. Il sito oggi richiede l'accesso a tornil.it.
