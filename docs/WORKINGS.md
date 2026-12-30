# How River Raid works

How the program works and where to find the code. All addresses are the original program's. Each statement ends with a note saying how it is known: Observed (seen on VICE), Code (read from the instructions) or Conclusion (inferred from what the code is for).

| Module | What it does | Routines |
| --- | --- | --- |
| `game_flow` | Starts the cartridge, runs the title screen and the main loop, and takes a game from the selected option through each lost jet to the end. | 8 |
| `display` | Shows the play screen in each frame: the chain of raster interrupts that splits the river from the status area, and the reuse of sprites 6 and 7 down the river. | 7 |
| `river` | Plans the course of the river line by line from the random bits and draws each line, with its banks, water, island and scenery, into the character graphics. | 13 |
| `river_objects` | Moves everything that lies on or flies over the river: the jet and its missile, the twelve object slots, the tank and its shell, and the gunner's shot, and acts on what hits what. | 7 |
| `score` | Keeps the score and the high scores, and writes them with the bridge number and the planes left into the status area. | 6 |
| `sound` | Plays the sound effects on the three SID voices, one step at a time. | 1 |

## Common utilities

A handful of small routines serve the rest of the game: the random bits, the keyboard, the joystick and the two ways of drawing into character graphics.

step_random_bits is the only source of chance in the river. It shifts a 24-bit value one place and feeds back a bit made from bits 7 and 2 of the high byte, so a given start value always replays the same series.[^1]

The random value moves on once for each line of an ordinary river block, and once more at the start of each stretch of two blocks. In the last block of a section it rests after that block's first line.[^2]

scan_function_and_stop_keys reports a key once. A new function key gives 4 in state__key_press and a new RUN/STOP gives 8; on the next scan the value drops to 2 and stays there until every key is up.[^3]

![scan_function_and_stop_keys reports a key once.](../resources/screenshots/the-jet-in-a-narrow-part.png)

The scan ignores the keyboard while a joystick in port 1 pulls a line low, because the two share the same port register.[^4]

read_player_joystick reads port 1 for the first player and port 2 for the second, and keeps the four directions apart from the fire button.[^5]

## Start-up, title and option screen

The cartridge starts at $8009 and runs straight on into the title and then the game, all in one body of code that never returns.

The start-up asks the VIC for a match with raster line 310, a line only a PAL machine has, and keeps the answer in cnt__ntsc_detected: 0 for PAL and 1 for NTSC. A raster match older than the test can make it keep the PAL answer on an NTSC machine. The rate at which fuel burns depends on it.[^6]

The title waits for a key, but not for ever. When its three nested counts run out it gives way to the game screen by itself and the demo starts.[^7]

F1 on the title leads to the same place at once: the option screen, which is the game screen with no game on.[^8]

On the option screen F1 starts a game, and F3, F5 or F7 selects the next option. The option is kept as 0 to 7 and shown as 1 to 8.[^9]

One byte holds the whole option. Its lowest bit makes the game one for two players; the other bits pick one of four starting bridges and one of four high scores.[^10]

The four starting bridges are 1, 5, 20 and 50, stored as two decimal digits each.[^11]

```
$A0D9: 01 05 20 50
```

Selecting an option stops the river. If no key follows, state__demo_countdown counts 37 steps of 8 frames, 296 frames in all, and the demo begins again.[^12]

## The main loop

From $846B on, one loop runs the demo, the wait for a jet and the game alike. A pass of this loop is the unit in which nearly all speeds and timers below are counted.

A pass starts by waiting for the raster beam, so the loop makes at most one pass a frame. It then sets the scroll and the first split of the picture, starts the reuse of sprites 6 and 7, plays a step of sound and reads the keys.[^13]

The rules follow in a fixed order: the river objects move, fuel burns, the stick steers the jet and its missile, collisions are judged, the tank's shell and the gunner's shot fly, the status area is drawn and the points are added.[^14]

The pass ends with two scroll steps. Each adds the jet's speed to a fraction, and only a carry moves the river one line, so a pass scrolls 0, 1 or 2 lines. At a speed of 254 the sum is skipped and every step scrolls.[^15]

Each scrolled line is made by three calls: plan_next_river_line works out its shape, draw_river_line draws it, and scroll_river_objects moves everything on the river down and places what comes in at the top.[^16]

The main loop and the raster interrupts meet at one byte. scroll_river_objects waits until cnt__river_block is 5, the value set where the status area begins, so the objects move only after the river has been shown.[^17]

RUN/STOP pauses the game. cnt__pause_step goes to 3 on the press and to 2 while the game is held; a second press, a joystick or a function key lets it go on. During the pause all three voices are silent.[^18]

A machine left alone goes dark. After 262,144 frames without a joystick, a function key or RUN/STOP the frame handler blanks the screen, waits for any key and starts the title again.[^19]

## The picture and its interrupts

The river is a picture cut into bands. Raster interrupts hand each other the work from the top of the screen to the bottom.

show_next_river_block runs at every split down the river. It switches to the character set of the next river block, 32 lines high, and sets the next split 32 lines lower while that is still above line 211.[^20]

Five character sets are used in turn, one for each river block. The splits move with the river: the first lies at line 55 plus the number of the line being built within its block.[^21]

```
$877E: 06 08 0A 0C 0E
```

Scrolling costs almost no copying. The low three bits of the line number go into the fine scroll, and four ready-made screens, each one character row further on than the one before, take over every 8 lines.[^22]

Below the river switch_to_status_area takes over at line 211, show_fuel_gauge at line 220 and set_up_next_frame at line 251, which counts the frame and starts the chain again.[^23]

The objects on the river share two sprites. At each split sprites 7 and 6 take the next objects that lie above the coming split, so the pair can show up to twelve down the screen.[^24]

Before a sprite is reused, the handler saves the VIC's collision registers for the band just shown. The game logic later reads those records together with the slot each sprite was showing, and so knows which object was hit.[^25]

When play is set up the playfield is black for 15 passes. show_blank_playfield stands in for the river's handler while the first river lines are built.[^26]

![When play is set up the playfield is black for 15 passes. show_blank_playfield stands in for the river's handler while the first river lines are built.](../resources/screenshots/the-demo-with-no-jet.png)

## How the river is built

There is no map in the cartridge. The river is worked out line by line from the random bits and the number of the section.

A river section is sixteen stretches of two river blocks, 1024 lines in all, and ends in a block with a bridge.[^27]

When a section's sixteen stretches are used up, start_next_river_section raises the section number and saves the three random bytes and the left edge of the river. Those four bytes are all it takes to build the same section again.[^28]

Section numbers stop growing at 80. After that 79 and 80 take turns for ever, while the bridge number on the screen goes on counting.[^29]

Every stretch gets a new goal for the width of its land, and the land grows or shrinks towards it a line at a time. What the land gains on each side the water loses twice.[^30]

Odd sections keep one fixed land size of 7 columns and wander sideways instead, until their last stretch narrows for the bridge. Even sections pick sizes at random: at most 8 columns before section 9, 14 before section 20 and 15 from there on.[^31]

Only even sections change between two banks and an island. The land first shrinks to nothing and then grows again in the other form, so the river never jumps.[^32]

On ordinary blocks four random bits decide the bend of each line: half of the values hold the river still, one turns it round, and the rest let it go on one step in its present direction. It also turns back at its limits and before it would run into an object just placed. For a battleship that check falls 8 units short on the right, so the right bank can reach under the ship's right end.[^33]

The bridge block bends the same way in every section. Its banks follow a fixed table of 32 sideways steps, one for each line, and not the random bits.[^34]

```
$A0A5: FF FF 00 01 00 FF 00 01 FF 00 00 01 00 00 00 FF
$A0B5: 00 00 01 FF 00 00 01 00 00 00 FF FF 01 01 00 FF
```

The mountains on the land are chosen at the first line of a block, when one random bit is set. In odd sections their place is random; in even ones the width of the land decides.[^35]

## What lies on the river

Twelve slots hold the river objects from the top of the screen to the bottom. The river routine offers a place for a new one twice in each block, at lines 0 and 16.

The last block of a section always gets the bridge at its first line and nothing at line 16.[^36]

Fuel depots come only at line 0 of a block, and get rarer with the section number. The random high byte must not exceed twice (63 less the section), a limit of 124 in section 1 that stays at 34 from section 46. Even then a second random bit leaves the place empty half of the time.[^37]

Where the limit rules a fuel depot out, one of eight entries picks the object: three battleships (13), three helicopters (8), one enemy jet (7) and one balloon (12).[^38]

```
$A059: 0D 08 0D 08 07 0D 08 0C
```

The early sections are kinder. Enemy jets become battleships before section 5, balloons become helicopters before section 3, and the place at line 16 stays empty before section 8; from section 40 it is always used.[^39]

In section 1 none of the objects in the twelve slots moves sideways: the code halves the section number and skips their movement when nothing is left. The tank has its own code, which this rule does not touch.[^40]

From section 2 on objects may move. Every 16 frames the free-running timer picks one slot, and the object there starts to move if its channel leaves it at least 4 units of two pixels.[^41]

A moving battleship or helicopter goes one unit of two pixels every second frame and turns round at the banks. A balloon takes half as many steps. An enemy jet takes one on every pass, pays no heed to the banks and comes back in at the other side of the screen.[^42]

## How the enemies fight

Nothing in the game aims. The tank and the gunner follow timers and random bits, and neither looks at where the jet is.

The jet's position is read only by its own steering and by the code that places its sprites. The routines of the objects, the tank's shell and the gunner's shot decide without it.[^43]

A tank comes with each bridge, unless one is already on the screen. A random value puts it on the left or the right side, and it drives one unit of two pixels every 4 frames until the bridge is destroyed.[^44]

The bridge tank fires only after its bridge has fallen without it, from bridge 5 on, and only when it stands near the water: less than 41 units from its limit on the left bank, less than 65 on the right.[^45]

From section 7 on a second sort of tank stands still on the bank. It appears only in the middle stretches of a section, beside an object just placed, where two random bits are both clear and the land is 5 to 13 columns wide. It opens fire once it has come down to line 60.[^46]

A shell takes 57 steps from start to end: it is fired, flies in a low arc for 16 steps, bursts for 39 and vanishes. While a jet is in play the next one follows at once.[^47]

The flying shell is harmless; only its burst destroys the jet. The burst also blows up river objects, for which the player gets no points.[^48]

From section 13 on a new helicopter has one chance in eight of becoming a gunner, if none is on the river and the section's first stretches are past. The gunner fires the way it faces. Its shot flies 2 units of two pixels a pass, and the next may go once the 8 steps of the shot's sound are over and the last shot is gone.[^49]

## The jet, its missile and its fuel

The jet stays at one height on the screen. The stick moves it sideways and sets how fast the river comes.

A jet that is ready waits for its pilot. The game holds the restart countdown at 49, and the steering code does not run until the player moves the stick or presses fire.[^50]

With the stick in use the countdown goes to 0, the jet is in play and steer_jet_and_missile runs on every pass.[^51]

Sideways flight is an acceleration. While the stick is held the side speed grows by 16 each pass, in 256ths of a two-pixel unit, up to 240; after that the jet moves a whole unit every pass. Letting go stops it at once.[^52]

The speed up the river runs from 64 to 254 and changes by 2 a pass. With the stick neither forward nor back it drifts back to 128, which scrolls one line a pass; full speed scrolls two, the slowest a line every second pass.[^53]

Only one missile can fly. It rises 4 lines a pass, and each frame it is put at the jet's own sideways position, so steering the jet steers the missile too.[^54]

With the fire button held, a new missile leaves as soon as the last one has gone.[^55]

Fuel burns by the clock and not by the speed. Every pass takes 32 parts of 256 from the fraction on a PAL machine and 39 on an NTSC one, and each borrow uses one of the 255 units of a full tank. A full tank lasts 2,048 passes on PAL and about 1,680 on NTSC.[^56]

An empty tank costs the jet.[^57]

Every pass of the main loop that finds the jet over a fuel depot adds 3 units, up to 255. A jet that crosses a depot slowly therefore takes on more fuel than a fast one.[^58]

The needle of the fuel gauge is sprite 0, the jet's own sprite, placed a second time each frame below the river. It moves one place, two pixels, for every 8 units of fuel.[^59]

## Hits, points and bridges

handle_collisions works from the records of the last finished picture, first for the missile, then for the jet and last for the tank's shell.

The missile is tested first, and the river bank stops it. If it met an object instead, the object turns into an explosion, its points are due and the missile is gone.[^60]

Then comes the jet, tested only in the two lowest bands, where it flies. A fuel depot refuels it and any other object destroys it; so does the bank, but only when the thin sprite down the middle of the jet touches land. A wing over the bank does no harm.[^61]

Points are stored in tens, by the number of the object: 100 for an enemy jet (7), 60 for a helicopter (8), 150 for a gunner (10), 60 for a balloon (12), 30 for a battleship (13), 500 for a bridge (14) and 80 for a fuel depot (15). Entry 16 is the 750 for a bridge hit with a tank on it.[^62]

```
$A125: 00 00 00 00 00 00 00 10 06 06 15 15 06 03 50 08
$A135: 75
```

Flying into a bridge destroys it as a missile would, and it counts in the bridge number, but it costs the jet and brings no points.[^63]

A destroyed bridge raises the decimal bridge number by one and makes the river flash red on every second frame for 23 frames.[^64]

Every 10,000 points bring an extra plane, up to nine. The code notices it when the ten thousands digit of the score changes.[^65]

The demo scores nothing: add_points_to_score returns at once while the demo flag is set.[^66]

There are four high scores, one for each pair of options, and a score that only equals the old one also takes its place. Sixteen checksums guard the table, so it survives a return to the title but not the random memory of a power-on.[^67]

## Losing a jet and changing players

One byte, cnt__play_restart_countdown, leads from the loss of a jet to the next one.

Both players start with 4 planes. The first is taken as the jet comes up, so 3 are left to show.[^68]

The loss of a jet sets the countdown to 254. Down to 128 the jet explodes, from 127 to 50 new river scrolls in, and at 49 the next jet waits for the stick.[^69]

The next plane starts just past the last bridge destroyed. Since the river is built ahead of the jet, start_jet_loss_and_set_restart_section corrects the section near its ends: back by one if the bridge still stands, on by one if the next bridge has already fallen.[^70]

The new river is the old one. The saved random bytes and left edge are put back before it is built, and the jet is set in the middle of the channel.[^71]

In a two-player option the turn passes after each lost jet, as long as the other player has a plane left. switch_player exchanges 11 bytes of game values, from the river section to the planes left, so no other routine has to ask whose they are.[^72]

The first player's jet is blue and the second player's yellow.[^73]

## Sound

play_sound_effects plays one step on all three voices each time it is called. The rest of the game only loads its counters.

Voice 1 belongs to the jet. The engine's pitch follows the speed, and its waveform and loudness come from a table of four bytes picked by the stick's forward and back switches.[^74]

```
$9C76: 00 81 84 82
```

Below 64 units of fuel voice 1 turns into a siren: a rising tone that takes turns with the engine. Below 4 units it is one unbroken tone that sinks with the fuel.[^75]

Refueling has two tones on voice 1: a low one while the tank fills and a higher one once it is full.[^76]

Voice 2 plays the missile, an explosion over it, and the extra plane's tune over both, because each later test replaces what the one before chose.[^77]

Voice 3 plays the gunner's shot and the tank's shell, a whistle with one pitch for each step of the flight and then noise for the burst. In the demo both stay silent.[^78]

## The sound player, its data and every sound

### The player

Kind: own; init $8009, play $9C8F, rate frame.

One routine, play_sound_effects, plays every sound of the game; there is no music. The main loop calls it once in each pass. A pass waits for the raster beam and is meant to take one frame. While play starts, the handler that blanks the playfield calls the routine as well, so for those frames it can run twice. The start-up code sets the volume to 15 and clears the other registers; nothing touches the volume again.

No routine is called to start a sound. The game stores a length in the zero page counter of that sound, and the player works out pitch, loudness and waveform from the count on every call and counts it down. The engine, the siren and the tank's shell have no length: they follow the state of the game (jet in play, speed, stick, fuel, step of the shell).

Each voice has its own list of sounds. On voice 1 the first that is due is played: the tone of a function key, the loss of the jet or refueling, the low fuel siren, the engine. On voice 2 the missile is covered by an explosion, and both by the tune for an extra plane. On voice 3 the gunner's shot is covered by the tank's shell. Covered counters go on running down.

A voice's sound is one byte: the high digit is the waveform (8 noise, A triangle, anything else silence), the low digit is the loudness, used as the sustain level with attack, decay and release all 0. When a step is louder than the one before, the gate is closed and opened again so that the envelope reaches the new level.

The pause (cnt__pause_step at 2 or 3) silences all voices, and the demo has no sound: no jet is in play and voice 3 is held silent.

The export copies the routine and its tables to their own addresses and adds a driver after them. The driver's init puts the cells the routine reads in a resting state and stores what the game stores to start the one sound. Its play calls the routine and then does the four things other parts of the game do while a sound runs: it starts the refueling tone again, steps the tank's shell, lets the jet's speed rise to cruising speed, and burns the last four units of fuel. The routine writes only its own cells in zero page and the SID, so nothing else of the game is needed. Its two reads of CIA 1 timer A, for random pitches, are pointed at a random number the driver makes.

### Data format

There are no sequences, patterns or instruments, only three byte tables and the formulas in the code. Only the high frequency bytes are ever written.

$9C76, 4 bytes, the engine by the up and down bits of the stick (0 = pushed): entry 1 (down) $81, entry 2 (up) $84, entry 3 (neither) $82; high digit 8 = noise, low digit = loudness. Entry 0, both pushed, is silence and cannot occur.

$9C7A, 4 bytes, the notes of the extra plane's tune, last note first: $40, $30, $26, $20. Each lasts 16 steps and fades from 15 to 0.

$9C7E, 17 bytes, the pitch of the tank's shell by its step: entries 1 to 16 fall from $B9 to $0C, entry 0 is never read.

Sounds made by formula (n = steps left):
Function key: triangle, pitch $20, loudness 15, 2 steps.
Loss of the jet: noise, pitch 3, loudness n/2, 24 steps.
Refueling: triangle, pitch $20, or $3F with a full tank, loudness n, 8 steps.
Low fuel siren: triangle, loudness 15, pitch 25 rising to 59 in 35 steps, then 28 steps of engine.
Last fuel: triangle, loudness 15, pitch 16 plus 8 for each unit of fuel and 2 for each quarter of one.
Engine: noise, pitch 14 plus a sixteenth of the speed, after a rise from 0 to 20.
Missile: triangle, loudness 10, pitch n, 32 steps.
Explosion: noise, pitch 1 or 2 at random, loudness n/2, 31 steps.
Gunner's shot: noise, pitch and loudness both n+6, 8 steps.
Burst of the tank's shell: noise, loudness 12, pitch 0 to 7 at random, 40 steps.

### Sounds

The number is the song in [river-raid.sid](../resources/river-raid.sid).

| number | sound | kind | group | trigger | sites | voices | loops | length |
| ---: |---|---|---|---|---|---|---|---|
| 1 | jet_engine | effect | player | the joystick starts a waiting jet: the engine rises, then runs at cruising speed until the jet is lost | $8557 | 1 | yes | 0:00.6 |
| 2 | jet_engine_fast | effect | player | the stick is held forward: the engine at top speed, louder and higher | $91B4 | 1 | yes | 0:00.8 |
| 3 | jet_engine_slow | effect | player | the stick is held back: the engine at its slowest, quieter and lower | $91B4 | 1 | yes | 0:00.8 |
| 4 | missile | effect | player | the jet fires its missile | $9A04 | 2 | no | 0:00.6 |
| 5 | jet_loss | effect | player | the jet is destroyed, or its fuel has run out | $864C | 1 | no | 0:00.5 |
| 6 | refueling | effect | player | the jet flies over a fuel depot and the tank is filling | $9B3A | 1 | yes | 0:00.2 |
| 7 | refueling_full_tank | effect | player | the jet flies over a fuel depot with its tank full | $9B3A | 1 | yes | 0:00.2 |
| 8 | low_fuel_siren | effect | player | the fuel is below 64, a quarter of the tank: a rising tone in turns with the engine | $866E | 1 | yes | 0:01.3 |
| 9 | last_fuel_tone | effect | player | fewer than 4 units of fuel are left: one tone that sinks until the tank is empty | $866E | 1 | no | 0:00.6 |
| 10 | extra_plane | effect | player | the score passes another 10,000 points and an extra plane is given | $92F5 | 2 | no | 0:01.3 |
| 11 | gunner_shot | effect | enemies | the helicopter gunner fires | $9C06 | 3 | no | 0:00.2 |
| 12 | tank_shell | effect | enemies | the tank fires: the shell whistles down, then bursts | $8678 | 3 | no | 0:01.1 |
| 13 | explosion | effect | world | the missile or the jet hits an object on the river or a bridge | $9AE0, $9B5D | 2 | no | 0:00.6 |
| 14 | option_key_tone | effect | menus | F1 starts a game, or another function key selects the next option | $8698, $86D0 | 1 | no | 0:00.0 |

### Notes

- The program has no music, no digitised samples and no unused sound: every counter the sound routine reads is set by live code. The unused code at $B400 to $BE1E holds a second copy of the same routine and no other sound. (This source leaves it out: nothing uses it.)
- Heard in the program running on its own, on an emulated C64 with input scripts written for this pass: songs 1 to 6, 8, 11 and 14 were alike in every frame compared. Song 13 was heard with the same loudness and waveform, but only its first frames were alike, because its pitch is random.
- No run reached songs 7 (refueling_full_tank), 9 (last_fuel_tone), 10 (extra_plane) and 12 (tank_shell). Songs 7, 10 and 12 rest on their recipes, which run the program's own routines.
- Song 9: the sinking pitch is the export's own work, after $8652 to $8670. Neither the recipe nor a run of the program has proven it. It is the PAL rate, 32/256 of a unit of fuel a frame; on NTSC it is 39/256.
- Rate: the export makes one step a frame. On an emulated C64 the program running on its own often made only 3 to 5 calls in 8 frames, in groups with gaps of about 5 frames, so sounds lasted longer there. This was not measured on VICE or a real C64 in this pass. The live runs compare call by call and do not settle it.
- Voices: no sound takes a voice from another voice's list, so each effect is exported alone. In play the engine or the siren goes on under the sounds of voices 2 and 3. Songs 4 and 10 to 14 are played with no jet in play (countdown 255, the program's own value), which keeps voice 1 free of the engine.
- The loss of the jet has two numbers, 1 for a crash, a shot or a full score and 2 for an empty tank, and one sound, so it is one song. A jet that flies into an object plays song 5 and song 13 together. The two function key sites also start one and the same sound.
- Songs 2 and 3 are the ends of a range. In play the speed moves by 2 a frame between 64 and 254, and the pitch goes up and down with it from 18 to 29, one step for every 16 of speed.
- Songs 6 and 7 repeat for as long as the jet is over the depot; the recipes run the game's own collision routine with the jet on a depot. By the code, song 6 goes over into song 7 when the tank is full.
- Song 8 uses the engine at cruising speed for its second half; in play that half follows the stick. By the code, the siren ends after 60 units of fuel and song 9 follows, then the loss of the jet, song 5.
- Song 12 is one shell. In play the tank fires again after one silent step, for as long as it is on the screen and a jet is in play.
- Random pitches: songs 12 and 13 read the low byte of CIA 1 timer A. The export reads a random number made by its driver instead, so that they do not depend on how a SID player sets that timer. The operands at $9D77 and $9DEC are the only bytes changed in the copied routine.
- By-product: when the title gives way to the game screen, the countdown and the fuel are both 0 for a few frames, and one call plays the lowest pitch of song 9, which sounds until the next call. It is no sound of its own and is not exported.

## Notes

The notes say how each statement is known. An input such as `joystick` is a fixed sequence of stick or key presses, the same in every test; `idle` is none.

[^1]: **Code**. From the code at `$9031`, `$9038`, `$903A`, `$903B`, `$903D`, `$903F`.
[^2]: **Code**. From the code at `$89B5`, `$89B7`, `$89B9`, `$89F1`, `$8A02`.
[^3]: **Observed**. Tested on VICE with the `keys` input for 500 frames, expecting `$05A3` holds `$04`: confirmed ($05A3 held $04 within 500 frames of the `keys` input). Rests on `$91BF`, `$91CD`, `$91D4`, `$9203`, `$9205`, `$9217`.
[^4]: **Code**. No VICE test: needs a joystick direction and a function key held at the same time, which no script gives. From the code at `$91D8`, `$91DB`, `$91DE`, `$91DF`.
[^5]: **Code**. From the code at `$919B`, `$919D`, `$91A4`, `$91AE`, `$91B4`, `$91B9`.
[^6]: **Code**. From the code at `$8050`, `$8055`, `$806A`, `$8072`, `$807E`, `$8652`. The last part is from BUGS.md (Observed, forced): An NTSC machine can be taken for PAL.
[^7]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$8530` runs: confirmed ($8530 ran within 900 frames of the `idle` input). Rests on `$80C5`, `$8236`, `$823B`, `$8240`, `$8243`, `$8530`, `$8532`.
[^8]: **Observed**. Tested on VICE with the `keys` input for 500 frames, expecting `$8245` runs: confirmed ($8245 ran within 500 frames of the `keys` input). Rests on `$8231`, `$8234`, `$8245`, `$8252`.
[^9]: **Code**. No VICE test: needs F3, F5 or F7 pressed on the option screen; the keys script never gets to the code that selects an option. From the code at `$8691`, `$8694`, `$86B0`, `$86B3`, `$86B9`, `$86BB`, `$86BD`.
[^10]: **Code**. From the code at `$90C8`, `$90CB`, `$90E7`, `$90E9`, `$9181`, `$93CE`, `$93D0`.
[^11]: **Code**. From the code at `data__option_start_bridge_lo_list` (`$A0D9`), `$911B`, `$911E`.
[^12]: **Code**. From the code at `$851E`, `$8520`, `$8524`, `$8528`, `$8529`, `$8530`, `$86E3`.
[^13]: **Code**. From the code at `$848B`, `$849B`, `$849E`, `$84A0`, `$84AC`, `$84B6`, `$84B9`, `$84CD`.
[^14]: **Code**. From the code at `$851B`, `$8664`, `$866E`, `$8672`, `$8675`, `$8678`, `$867B`, `$867E`, `$8681`.
[^15]: **Code**. From the code at `$8705`, `$8709`, `$8710`, `$8712`, `$8714`, `$8716`, `$8718`, `$871A`, `$8745`.
[^16]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$8722` runs: confirmed ($8722 ran within 900 frames of the `idle` input). Rests on `$871C`, `$871F`, `$8722`.
[^17]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$0006` holds `$05` when `$9413` first runs: confirmed ($0006 held $05 when $9413 first ran). Rests on `$8803`, `$940D`, `$940F`, `$9411`.
[^18]: **Code**. No VICE test: needs RUN/STOP pressed at set moments of a game, which no script is known to give. From the code at `$84E0`, `$84E8`, `$84EF`, `$84F1`, `$8507`, `$850E`, `$8515`, `$84D9`, `$9CA6`, `$9CA8`.
[^19]: **Code**. No VICE test: takes more than an hour of idle frames, far longer than a test may run, and start-up clears the count. From the code at `$887B`, `$8887`, `$888B`, `$888F`, `$8895`, `$88B3`, `$88C1`.
[^20]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$87AB` runs: confirmed ($87AB ran within 900 frames of the `idle` input). Rests on `$878C`, `$878E`, `$8791`, `$87A3`, `$87A7`, `$87AB`.
[^21]: **Code**. From the code at `$8795`, `$8796`, `$8798`, `$849B`, `$849E`, `$84A0`, `data__river_block_charset_bits_list` (`$877E`).
[^22]: **Code**. From the code at `$8725`, `$8729`, `$872D`, `$8735`, `$873B`, `$8741`, `$8743`, `$84AC`.
[^23]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$883E` runs: confirmed ($883E ran within 900 frames of the `idle` input). Rests on `$87E2`, `$8817`, `$8864`, `$87D0`, `$8811`, `$8829`, `$887B`.
[^24]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$98CB` runs: confirmed ($98CB ran within 900 frames of the `idle` input). Rests on `$985B`, `$985E`, `$9862`, `$98C4`, `$98C7`, `$98CB`.
[^25]: **Code**. From the code at `$984B`, `$984E`, `$9850`, `$9853`, `$9824`, `$981E`, `$9A57`, `$9A60`.
[^26]: **Observed**. Tested on VICE with the `idle` input for 2000 frames, expecting `$8976` runs: confirmed ($8976 ran within 2000 frames of the `idle` input). Rests on `$8956`, `$8959`, `$895B`, `$8962`, `$8976`, `$8978`, `$8488`.
[^27]: **Code**. From the code at `$89B1`, `$89DB`, `$89F7`, `$89FB`, `$89FE`, `$8A7B`, `$8A7D`, `$89EF`, `$94C2`.
[^28]: **Observed, forced**. Tested on VICE with the `idle` input for 2000 frames with `$A02F` set to `$02`, expecting `$90C5` runs: confirmed ($90C5 ran within 2000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$89F7`, `$89FB`, `$90B4`, `$90B6`, `$90BA`, `$90BE`, `$90C2`, `$90C5`.
[^29]: **Code**. From the code at `$909E`, `$90A0`, `$90A2`, `$90C5`, `$9A7F`.
[^30]: **Code**. From the code at `$8A77`, `$8A7F`, `$8A94`, `$8AB5`, `$8ABC`, `$8ABF`.
[^31]: **Code**. From the code at `$8A08`, `$8A18`, `$8A1E`, `$8A1F`, `$8A21`, `$8A53`, `$8A55`, `$8A64`, `$8A68`, `$8A6D`, `$8A71`, `$89A5`.
[^32]: **Code**. From the code at `$8A21`, `$8A3F`, `$8A41`, `$8A43`, `$8A47`, `$8A4F`.
[^33]: **Code**. From the code at `$8B2B`, `$8B3E`, `$8B40`, `$8B45`, `$8B4B`, `$8B7E`, `$8BBD`, `$8BC9`, `$8BF7`, `$8BFD`. The last part is from BUGS.md (Observed, forced): The right bank does not keep clear of a battleship.
[^34]: **Code**. From the code at `$8AC1`, `$8AC9`, `$8AD0`, `$8AD4`, `data__river_left_edge_step_list` (`$A0A5`).
[^35]: **Code**. From the code at `$8C0C`, `$8C12`, `$8C14`, `$8C1B`, `$8C20`, `$8C25`, `$8C3D`.
[^36]: **Observed, forced**. Tested on VICE with the `idle` input for 2000 frames with `$A02F` set to `$02`, expecting `$94C2` runs: confirmed ($94C2 ran within 2000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$94B2`, `$94B8`, `$94BA`, `$94BC`, `$94C2`.
[^37]: **Code**. From the code at `$94CF`, `$94F0`, `$94F2`, `$94F6`, `$94F8`, `$94FB`, `$94FD`, `$94FE`, `$9502`, `$9504`, `$9506`.
[^38]: **Code**. From the code at `$9500`, `$950A`, `$950C`, `$950F`, `data__random_object_kind_list` (`$A059`).
[^39]: **Code**. From the code at `$9514`, `$9518`, `$951C`, `$951E`, `$9526`, `$952A`, `$94D4`, `$94D6`, `$94D8`, `$94DF`.
[^40]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$8E94` never runs: confirmed ($8E94 never ran within 900 frames of the `idle` input). Rests on `$8E8F`, `$8E91`, `$8E92`. The last part is from INTERESTING.md (Observed): In section 1 none of the objects in the twelve slots moves sideways. move_river_objects halves the section number and skips their sideways movement when the result is 0. The tank is not one of them: it has its own code earlier in the routine, which this rule does not touch.
[^41]: **Code**. From the code at `$8DE2`, `$8DE6`, `$8DE9`, `$8DFA`, `$8E01`, `$8E07`, `$8E09`, `$8E91`.
[^42]: **Observed, forced**. Tested on VICE with the `idle` input for 2400 frames with `$A0D5` set to `$05`, expecting `$8EE9` runs: confirmed ($8EE9 ran within 2400 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$8E94`, `$8E96`, `$8E9A`, `$8EA0`, `$8EA5`, `$8EA8`, `$8EB7`, `$8EC0`, `$8EC7`, `$8ED6`, `$8EE7`.
[^43]: **Code**. From the code at `$8924`, `$99BE`, `$99D0`, `move_river_objects` (`$8DDA`), `move_tank_shell` (`$8F32`), `move_gunner_shot` (`$9BC5`).
[^44]: **Code**. From the code at `$96AF`, `$96B1`, `$96B8`, `$96D0`, `$96D4`, `$96DA`, `$8E1B`, `$8E1D`, `$8E3B`, `$8E45`, `$8E49`.
[^45]: **Code**. From the code at `$9A8E`, `$9AA5`, `$9AAB`, `$9AAD`, `$9ABA`, `$9AC3`, `$9AC5`, `$9AC7`.
[^46]: **Observed, forced**. Tested on VICE with the `idle` input for 2400 frames with `$A0D5` set to `$08`, `$9705` set to `$00`, expecting `$8F47` runs: confirmed ($8F47 ran within 2400 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$96F4`, `$96FA`, `$96FE`, `$9704`, `$9710`, `$9714`, `$97AC`, `$8E33`, `$8E37`, `$8F40`.
[^47]: **Code**. From the code at `$8F3A`, `$8F60`, `$8F62`, `$8F66`, `$8F96`, `$8F9C`, `$8F9E`, `$8FA0`.
[^48]: **Code**. From the code at `$9B79`, `$9B7D`, `$9B7F`, `$9B8E`, `$9B90`, `$9BBC`, `$9BC4`.
[^49]: **Observed, forced**. Tested on VICE with the `idle` input for 2400 frames with `$A0D5` set to `$0E`, `$9616` set to `$00`, expecting `$9C06` runs: confirmed ($9C06 ran within 2400 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$9609`, `$960F`, `$9615`, `$961B`, `$961F`, `$9BFE`, `$9C00`, `$9C04`, `$9C06`, `$9C0A`, `$9C19`, `$9C25`.
[^50]: **Observed**. Tested on VICE with the `keys` input for 2000 frames, expecting `$9991` never runs: confirmed ($9991 never ran within 2000 frames of the `keys` input). Rests on `$8540`, `$8547`, `$8550`, `$8553`, `$8555`, `$8557`, `$8672`.
[^51]: **Observed, forced**. Tested on VICE with the `keys` input for 2000 frames with `$8540` set to `$A9`, `$8541` set to `$00`, `$8542` set to `$EA`, `$8547` set to `$A9`, `$8548` set to `$00`, `$8549` set to `$EA`, expecting `$9991` runs: confirmed ($9991 ran within 2000 frames of the `keys` input (forced: the overrides put the machine in the claimed state)). Rests on `$8540`, `$8557`, `$8672`, `$9991`.
[^52]: **Code**. From the code at `$999F`, `$99A1`, `$99A8`, `$99AA`, `$99AC`, `$99B5`, `$99BE`, `$99C2`, `$99D0`.
[^53]: **Code**. From the code at `$99DA`, `$99DD`, `$99DF`, `$99E7`, `$99E8`, `$99ED`, `$99F1`, `$99F3`, `$8716`.
[^54]: **Code**. From the code at `$99F5`, `$99F7`, `$9A06`, `$9A09`, `$9A10`, `$8924`, `$892A`.
[^55]: **Observed, forced**. Tested on VICE with the `keys` input for 2000 frames with `$8540` set to `$A9`, `$8541` set to `$00`, `$8542` set to `$EA`, `$8547` set to `$A9`, `$8548` set to `$00`, `$8549` set to `$EA`, `$91A4` set to `$A9`, `$91A5` set to `$0F`, `$91A6` set to `$EA`, `$91AE` set to `$A9`, `$91AF` set to `$0F`, `$91B0` set to `$EA`, expecting `$9A02` runs: confirmed ($9A02 ran within 2000 frames of the `keys` input (forced: the overrides put the machine in the claimed state)). Rests on `$99F7`, `$99F9`, `$99FB`, `$9A02`, `$9A06`.
[^56]: **Code**. From the code at `$8652`, `$8656`, `$865B`, `$8660`, `$8662`, `$866E`, `$8670`, `data__play_state_init_list` (`$A020`). The last part is from INTERESTING.md (Code): The jet is thirstier on an NTSC machine. The main loop takes 32/256 of a unit of fuel on each pass on a PAL machine and 39/256 on an NTSC one. A full tank lasts 2,048 passes on PAL and about 1,680 on NTSC. With one pass a frame that is about 41 seconds against 28.
[^57]: **Observed, forced**. Tested on VICE with the `keys` input for 2500 frames with `$A02D` set to `$04`, `$8540` set to `$A9`, `$8541` set to `$00`, `$8542` set to `$EA`, `$8547` set to `$A9`, `$8548` set to `$00`, `$8549` set to `$EA`, expecting `$8668` runs: confirmed ($8668 ran within 2500 frames of the `keys` input (forced: the overrides put the machine in the claimed state)). Rests on `$8664`, `$8668`, `$866A`, `$866C`.
[^58]: **Code**. No VICE test: needs the jet steered over a fuel depot, which no script does. From the code at `$9B20`, `$9B26`, `$9B28`, `$9B2C`, `$9B2E`, `$9B34`.
[^59]: **Code**. From the code at `$883E`, `$8840`, `$8844`, `$8847`, `$8854`, `$88FA`.
[^60]: **Code**. From the code at `$9A29`, `$9A2B`, `$9A31`, `$9A4C`, `$9A6D`, `$9ACE`, `$9AD1`, `$9AD6`, `$9AE2`.
[^61]: **Code**. From the code at `$9AF7`, `$9B20`, `$9B34`, `$9B4D`, `$9B5F`, `$9B68`, `$9B6C`, `$9B70`, `$8916`, `$8918`.
[^62]: **Code**. From the code at `data__object_points_list` (`$A125`), `$92AA`, `$92B3`, `$92B7`, `$9A9A`.
[^63]: **Code**. From the code at `$9B43`, `$9B47`, `$9B4A`, `$9A7F`, `$9A9C`, `$9AA1`, `$9AC9`, `$9ACC`.
[^64]: **Observed, forced**. Tested on VICE with the `keys` input for 8000 frames with `$A02F` set to `$02`, `$8540` set to `$A9`, `$8541` set to `$00`, `$8542` set to `$EA`, `$8547` set to `$A9`, `$8548` set to `$00`, `$8549` set to `$EA`, `$91A4` set to `$A9`, `$91A5` set to `$0F`, `$91A6` set to `$EA`, `$91AE` set to `$A9`, `$91AF` set to `$0F`, `$91B0` set to `$EA`, `$864C` set to `$EA`, `$864D` set to `$EA`, `$864E` set to `$EA`, expecting `$9A7F` runs: confirmed ($9A7F ran within 8000 frames of the `keys` input (forced: the overrides put the machine in the claimed state)). Rests on `$9A75`, `$9A77`, `$9A7D`, `$9A7F`, `$88DB`, `$88DD`, `$88E0`, `$88E2`.
[^65]: **Code**. From the code at `$92AD`, `$92AF`, `$92DF`, `$92E5`, `$92E9`, `$92EA`.
[^66]: **Observed**. Tested on VICE with the `idle` input for 2000 frames, expecting `$92A8` runs: confirmed ($92A8 ran within 2000 frames of the `idle` input). Rests on `$92A4`, `$92A6`, `$92A8`, `$92AA`, `$92B7`.
[^67]: **Code**. From the code at `$93D0`, `$93DB`, `$93DD`, `$93E4`, `$93EA`, `$93EF`, `$93F7`, `$83C0`, `$83D0`.
[^68]: **Observed**. Tested on VICE with the `keys` input for 1500 frames, expecting `$007A` holds `$03`: confirmed ($007A held $03 within 1500 frames of the `keys` input). Rests on `$912C`, `data__play_state_init_list` (`$A020`), `$8590`, `$8592`, `$8593`.
[^69]: **Observed, forced**. Tested on VICE with the `keys` input for 9000 frames with `$8540` set to `$A9`, `$8541` set to `$00`, `$8542` set to `$EA`, `$8547` set to `$A9`, `$8548` set to `$00`, `$8549` set to `$EA`, expecting `$928D` runs: confirmed ($928D ran within 9000 frames of the `keys` input (forced: the overrides put the machine in the claimed state)). Rests on `$928D`, `$9291`, `$8565`, `$856E`, `$859C`, `$85B8`, `$8553`.
[^70]: **Code**. From the code at `$9258`, `$925A`, `$9261`, `$9263`, `$9265`, `$9269`, `$926E`, `$927B`, `$927D`.
[^71]: **Code**. From the code at `$860C`, `$860E`, `$8612`, `$8616`, `$8618`, `$861A`, `$861F`, `$8621`.
[^72]: **Code**. From the code at `$85BC`, `$85C0`, `$9181`, `$9187`, `$9189`, `$918B`, `$918D`, `$9192`, `$9195`.
[^73]: **Code**. From the code at `$88EA`, `$88EC`, `$88F0`, `$88F2`, `$88F5`.
[^74]: **Code**. From the code at `$9D15`, `$9D1C`, `$9D28`, `$9D2A`, `$9D2D`, `$9D31`, `data__engine_sound_list` (`$9C76`).
[^75]: **Observed, forced**. Tested on VICE with the `keys` input for 2000 frames with `$A02D` set to `$20`, `$8540` set to `$A9`, `$8541` set to `$00`, `$8542` set to `$EA`, `$8547` set to `$A9`, `$8548` set to `$00`, `$8549` set to `$EA`, expecting `$9D0B` runs: confirmed ($9D0B ran within 2000 frames of the `keys` input (forced: the overrides put the machine in the claimed state)). Rests on `$9CE5`, `$9CE7`, `$9CF8`, `$9D07`, `$9D0B`, `$9D02`, `$9D11`.
[^76]: **Code**. From the code at `$9B2A`, `$9B32`, `$9B3A`, `$9CC2`, `$9CCF`, `$9CD1`, `$9CD4`.
[^77]: **Code**. From the code at `$9D5F`, `$9D66`, `$9D68`, `$9D75`, `$9D7E`, `$9D8B`, `$9D92`, `$9D95`.
[^78]: **Code**. From the code at `$9DC3`, `$9DC9`, `$9DCB`, `$9DD4`, `$9DD6`, `$9DD8`, `$9DE2`, `$9DE9`, `$9DF0`.
