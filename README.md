# River Raid

The source of River Raid, a Commodore 64 game by Carol Shaw (adapted by Micro Projects Engineering), worked out from the finished program: it assembles to the program, with its routines and variables named and explained.

![The jet in a narrow part of the river at the start of a game. A fuel depot, a helicopter and a battleship lie ahead, and mountains stand on the left bank. The status area shows bridge 1 and three planes left.](resources/screenshots/the-jet-in-a-narrow-part.png)

River Raid is a cartridge game for the Commodore 64, published by Activision. The title screen credits Carol Shaw and names Micro Projects Engineering as the adapter. It gives two copyright years, 1982 and 1984: the first is most likely that of the original game, the second that of this version.[^1]

You fly a jet up a river that scrolls down the screen. You shoot battleships, helicopters, balloons and enemy jets, and refuel by flying over fuel depots. A bridge ends each section of the river, and destroying it raises the bridge number. Touching the bank with the body of the jet, or running out of fuel, costs a plane. One player can play, or two who take turns.[^2]

The river has no stored map. The program grows it line by line from a random value that always gives the same series. Four bytes are enough to build a section of 1,024 lines again after a jet is lost. None of the enemies aims: their routines never read the position of the jet.[^3]

The way the picture is made is also worth reading. The river is drawn as pixels into character sets, and four ready-made screens take turns, so scrolling copies no graphics. Two sprites play up to twelve river objects between them.[^4]

## Running it

[Build](#building-it) `river-raid.crt`, then attach it as a cartridge: `x64sc -cartcrt river-raid.crt` with [VICE](https://vice-emu.sourceforge.io/).

### Controls

| Input | What it does |
| --- | --- |
| F1 on the title screen | Goes to the option screen.[^5] |
| F3 on the option screen | Selects the next of eight options, which set one or two players and the starting bridge: 1, 5, 20 or 50.[^6] |
| F1 on the option screen | Starts a game.[^6] |
| Joystick in port 1 (port 2 for the second player), left and right | Steers the jet, and its missile with it.[^7] |
| Joystick forward | Speeds the jet up.[^8] |
| Joystick back | Slows the jet down.[^8] |
| Fire button | Fires a missile; held down, it fires the next one as soon as the last has gone.[^9] |
| RUN/STOP | Pauses the game; a second press, a joystick or a function key lets it go on.[^10] |
| RUN/STOP and RESTORE | Goes back to the title screen, according to a published source.[^11] |

## Building it

You need Java and [KickAssembler](https://theweb.dk/KickAssembler/) (made with version 5.25), and `cartconv`, which comes with VICE. In this directory:

```
java -jar KickAss.jar main.asm -binfile -o main.bin
cartconv -p -t normal -n "River Raid" -i main.bin -o river-raid.crt
```

The first line gives the cartridge's memory, and the second puts it into an emulator's cartridge file.

The program itself is not in the repository: the build lines make it.

To check your build, run `java -jar KickAss.jar main.asm -o main.prg`:

SHA-256 of `main.prg` from the unchanged source: `d233505911d97de1ce317cc5f98398bb689237cd55f826265e20736b695c10a4`

## The source

| File | What it holds |
| --- | --- |
| [`main.asm`](main.asm) | Includes the others in the order they lie in memory |
| [`src/common.asm`](src/common.asm) | Code and data that several modules share |
| [`src/const.asm`](src/const.asm) | Named constants |
| [`src/display.asm`](src/display.asm) | Raster splits and sprite reuse |
| [`src/game_flow.asm`](src/game_flow.asm) | Main loop and game flow |
| [`src/io.asm`](src/io.asm) | Chip registers and ROM entries |
| [`src/layout.asm`](src/layout.asm) | Where each piece lies in memory |
| [`src/resources.asm`](src/resources.asm) | Graphics, text and music |
| [`src/river.asm`](src/river.asm) | Building the river |
| [`src/river_objects.asm`](src/river_objects.asm) | The jet, the objects and their collisions |
| [`src/score.asm`](src/score.asm) | Score and status area |
| [`src/sound.asm`](src/sound.asm) | Sound effects |
| [`src/variables.asm`](src/variables.asm) | Cells outside the program and every zero-page name |
| `assets/` | Graphics and other data the source imports |

## Documentation

| Page | What it holds |
| --- | --- |
| [WORKINGS.md](docs/WORKINGS.md) | how the program works, system by system, with its sound and data formats |
| [INTERESTING.md](docs/INTERESTING.md) | developer characteristics, tricks, tables worth changing, unused content |
| [BUGS.md](docs/BUGS.md) | bugs in the original program and how each was tested |
| [CHEATS.md](docs/CHEATS.md) | memory changes that change the program, tested on an emulator |
| [TERMINOLOGY.md](docs/TERMINOLOGY.md) | the words the source and the docs use |

## Pictures and sound

- [The demo, with no jet on the river. An island splits the water into two channels, with a fuel depot and a helicopter to its right and a battleship near the bank below.](resources/screenshots/the-demo-with-no-jet.png)
- [sprites.png](resources/sprites.png): The sprites as they lie in memory while the program runs, in the colors it gives them; one that did not appear in the runs has the colors of its neighbor.
- [charset.png](resources/charset.png): The character sets as the program shows them on the screen, every character at the place of its code; a grey place was not seen in use.
- [river-raid.sid](resources/river-raid.sid): its 14 tunes and sound effects for a SID player such as `vsid`, with [the length of each](resources/river-raid.songlengths)

## The original

| | | Where this comes from |
| --- | --- | --- |
| Title | River Raid | shown by the program |
| Author | Carol Shaw (adapted by Micro Projects Engineering) | [published sources](#published-sources) |
| Music | None, only sound effects; nobody is credited for those | [published sources](#published-sources) |
| Publisher | Activision | shown by the program |
| Year | 1984 | shown by the program |

The source was made from a cartridge image of 16,464 bytes.

SHA-256 of the original: `8e594de9d07938274211f9a1cc9c5c8ef1c0978471a284102a2870e109d821e6`

Bytes that nothing in the program uses were removed. Everything else is the original's, and the program was compared with it step by step and on an emulator.

## Credits

The program was made by Carol Shaw (adapted by Micro Projects Engineering) and published by Activision (1984). This directory holds its code and data, taken from the finished program; the names, comments and pages were added.

## Published sources

Collected from the web on 2026-12-29. These are other people's statements in short; they were not used as facts about the code.

### Controls and rules

- F3 on the title screen steps through the game variation number, and F1 starts the game. (s1, s2) “Press F3 to select game variation number.”
- There are eight game variations: games 1 and 2 start at bridge 1, games 3 and 4 at bridge 5, games 5 and 6 at bridge 20, games 7 and 8 at bridge 50; odd numbers are for one player and even numbers for two. (s1, s2)
- The first player uses a joystick in port one; for a two-player game a second joystick goes in port two, and the players take turns. (s1, s9, s7)
- Joystick left and right bank the jet, forward accelerates, back slows down, and the fire button fires missiles. (s1, s3)
- RUN/STOP pauses the game and pressing it again continues; holding RUN/STOP and pressing RESTORE goes back to the title screen. (s1, s2) “Hold RUN/STOP down and press RESTORE to return to title screen.”
- An extra fighter is awarded for every 10,000 points. (s1, s2, s9) “Earn one additional Fighter for each 10,000 points scored.”
- The number of lives is capped: the C64-Wiki says more than 9 lives are not possible. (s2) “Mehr als 9 Leben sind nicht möglich.”
- The player starts with a fleet of four planes, according to the Zzap 64 review of the budget rerelease. (s4)
- Fuel drains at a constant rate whatever the speed, a siren sounds when it is low, and the jet refuels by flying over a fuel depot. (s1) “Fuel is used up at a constant rate, regardless of speed.”
- Because fuel drains at a constant rate, flying slowly over a depot takes on more fuel; running out of fuel costs a plane. (s4, s2)
- A fuel depot can be shot for points even while the jet is refuelling over it. (s1, s2) “To score higher, you'll find you can actually blow up a fuel depot while refueling.”
- The river is divided into sections and a bridge marks the end of each section; the bridge count measures progress, and fuel depots get rarer the farther up the river the player flies. (s1)
- Scoring: Battleship 30, Helicopter 60, Balloon 60, Fuel Depot 80, Enemy Jet 100, Helicopter Gunner 150, Bridge 500, Bridge with Tank 750. (s1, s2)
- Touching the river bank or any enemy destroys the jet; fuel depots are the only objects that can be touched safely. (s9, s4)
- After losing a jet the player restarts at the beginning of the current section, that is at the last bridge destroyed. (s8, s3)
- Only one of the player's shots can be on screen at a time, and moving the joystick left or right also carries the shot sideways. (s8, s2) The sources disagree: The HonestGamers review gives the one-shot limit; the C64-Wiki gives the sideways steering of shots. Neither states both.
- Early enemies stand still, later ones move back and forth across the river; in later sections jets cross the river at high speed and tanks on the bank fire at the player. (s4, s8)
- The status area at the bottom shows, from left to right, the game variation (1 to 8), the current bridge or level, the fuel gauge, the score and high score, and the remaining planes. (s2)
- The game has no music, only sound effects: an engine noise, shots, one explosion sound for every enemy and the low-fuel siren. (s2, s8)
- The river has no end; the leaflet speaks of over a thousand bridges and the C64-Wiki of at least 10,000 levels. (s1, s2) “Reports tell us that it never ends. Ever. Over a thousand bridges.” The sources disagree: The leaflet says over a thousand bridges; the C64-Wiki says at least 10,000 levels exist. Both agree there is no ending.

### History

- The leaflet credits the original design to Carol Shaw and this Commodore 64 version to MicroProjects Engineering; databases list Micro Projects Engineering, Inc. as the porter and Activision as publisher. (s1, s6, s10) “Original design by Carol Shaw. This version designed by MicroProjects Engineering.”
- The C64-Wiki names Arti Haroutunian as developer and I. Sabir for graphics on the Commodore 64 version, alongside Carol Shaw. (s2)
- Shaw's starting point was the coin-op Scramble; told there were too many space games, she made a vertically scrolling shooter, because vertical scrolling could move one line at a time and looked smooth. (s5, s3)
- The river came from the playfield being a mirror image left to right: mirrored, it looked like a river with islands in the middle. (s5, s3)
- The player's craft was first a boat, which did not look good, and became a jet. (s5, s3)
- In Shaw's original the river is not stored as a map: it is built in 32-line sections whose widths come from a pseudo-random number generator started from the same seed, so the river is the same in every game. Whether the Commodore 64 adaptation generates its river the same way is not stated anywhere. (s5) “I used a pseudorandom number generator to decide what the next width was going to be.”
- Players of the Commodore 64 version report that each level has a fixed layout that can be learned, which agrees with a river generated from a fixed seed. (s8)
- Difficulty rises by letting the river get narrower, within limits, and by placing fewer fuel depots. (s5, s1)
- Shaw designed the sideways movement as acceleration left and right, not a fixed step, and the forward and back controls speed up and slow down the scrolling landscape. (s5)
- The fuel tanks that can be flown over for fuel or shot for points were suggested by a colleague at Activision (David Crane or Steve Cartwright), and Crane supplied the klaxon-style low-fuel warning for the original. (s3)
- The original Atari 2600 game came out in December 1982, which accounts for the first of the two copyright years on the title screen. (s3)
- One database describes the Commodore 64 display as a mixed high resolution and multicolor title screen and 160 by 200 multicolor during play. (s7)

### Versions

- Three Commodore 64 releases are listed: Activision in the United States in 1984, Activision (UK) in October 1984, and a 1987 budget rerelease by Firebird in its Silver 199 Range across Europe. (s6, s4)
- The Commodore 64 game was sold on cartridge, disk and cassette; the leaflet itself gives loading steps for a disk and for a cartridge. (s7, s2, s1)
- Zzap 64 reviewed the Firebird rerelease in issue 26 (June 1987) at 70 percent overall, noting one or two player modes, a pause and four separate entry levels. (s4, s3)
- The C64-Wiki also lists Home Entertainment Suppliers Pty Ltd as a publisher of the Commodore 64 version. (s2)
- River Raid was placed on the German index of media harmful to young people for its military theme; the C64-Wiki says it was the first video game indexed and stayed on the index until 2002. (s2, s3)
- A cracked version by Remember with built-in cheats circulates; it is the version the C64-Wiki refers to for very high scores. (s2)
- The game was also ported to other machines, among them ZX Spectrum, MSX, IBM PCjr, Intellivision and ColecoVision; the sequel River Raid II (1988) appeared only for the Atari 2600. (s3, s2)

### Known bugs

- The C64-Wiki warns that level 28 has to be flown without a mistake: otherwise a bug appears and the next level can hardly be reached. It gives no further detail. (s2)
- A player review reports some slowdown in crowded later levels, with the controls staying responsive. (s8)

### Pokes cheats

- No poke with an address was found on any page read. The C64-Wiki only says that the crack by Remember offers many cheats, and that scores over 1,000,000 are possible at least in that version. (s2)

### Sources

- s1: [River Raid - Instructions for the Commodore 64 (Activision leaflet, scan)](https://www.gamesdatabase.org/Media/SYSTEM/Commodore_64//Manual/formated/River_Raid_-_Activision.pdf)
- s2: [River Raid - C64-Wiki (German)](https://www.c64-wiki.de/wiki/River_Raid)
- s3: [River Raid - Wikipedia](https://en.wikipedia.org/wiki/River_Raid)
- s4: [River Raid (Firebird) review, Zzap 64 issue 26, June 1987 (reprint on Everygamegoing)](https://everygamegoing.com/larticle/River-Raid-000/28374)
- s5: [VC and G Interview: Carol Shaw, Atari's First Female Video Game Developer](https://www.vintagecomputing.com/index.php/archives/800)
- s6: [River Raid - Releases - Pixelated Arcade](https://pixelatedarcade.com/games/river-raid/releases)
- s7: [River Raid - Tech Specs - Pixelated Arcade](https://pixelatedarcade.com/games/river-raid/techspecs)
- s8: [River Raid (Commodore 64) review - HonestGamers](https://www.honestgamers.com/8121/commodore-64/river-raid/review.html)
- s9: [River Raid - play online (c64.krissz.hu)](https://c64.krissz.hu/river-raid/play-online/)
- s10: [River Raid - Commodore 64 - Games Database](https://gamesdatabase.org/game/commodore-64/river-raid)

## How this was made

This is not the source the program was written from. It was worked out from the finished program with rc64, a set of analysis tools, and an AI model (Claude) that chose the names and wrote the comments and pages. The source was first made to give the original byte for byte; then what is named above was removed. Statements marked as tested were tried on an emulator; the others are readings of the code, and names are the reader's choice, not the original author's.

[^1]: The program's own text and pictures.
[^2]: [Hits, points and bridges](docs/WORKINGS.md#hits-points-and-bridges) (tested on an emulator, with the machine first put into the state it needs; read from the code); [The jet, its missile and its fuel](docs/WORKINGS.md#the-jet-its-missile-and-its-fuel) (tested on an emulator, with the machine first put into the state it needs).
[^3]: [A river without a map](docs/INTERESTING.md#a-river-without-a-map) (tested on an emulator; read from the code).
[^4]: [Display and sprite tricks](docs/INTERESTING.md#display-and-sprite-tricks) (tested on an emulator; read from the code).
[^5]: [Start-up, title and option screen](docs/WORKINGS.md#start-up-title-and-option-screen) (tested on an emulator).
[^6]: [Start-up, title and option screen](docs/WORKINGS.md#start-up-title-and-option-screen) (read from the code).
[^7]: [Common utilities](docs/WORKINGS.md#common-utilities) (read from the code); [The jet, its missile and its fuel](docs/WORKINGS.md#the-jet-its-missile-and-its-fuel) (read from the code).
[^8]: [The jet, its missile and its fuel](docs/WORKINGS.md#the-jet-its-missile-and-its-fuel) (read from the code); [published sources](#published-sources) (s1, s3).
[^9]: [The jet, its missile and its fuel](docs/WORKINGS.md#the-jet-its-missile-and-its-fuel) (tested on an emulator, with the machine first put into the state it needs; read from the code).
[^10]: [The main loop](docs/WORKINGS.md#the-main-loop) (read from the code).
[^11]: [published sources](#published-sources) (s1, s2).
