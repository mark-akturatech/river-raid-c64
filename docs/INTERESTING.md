# River Raid: interesting discoveries

What the code shows of its developer, surprises, tricks and things worth changing. All addresses are the original program's. Tables show the original bytes.

## Developer characteristics

What the code shows of the way it was made. Where a reason is given, it is a possibility and not something the program can tell.

The idea that explains most of the code is to keep a recipe in place of a picture. A river that never ends cannot be stored in a 16 KB cartridge, so the program works it out while it is being flown. The work is cut very fine: each pass of the main loop makes two scroll steps, and a step that moves the river plans one pixel line, draws it, and moves everything on the river down by one. Memory is saved and processor time is spent, a little in every frame and while the river scrolls never a whole screen at once.[^1]

Part of the design is older than this version. Accounts of Carol Shaw's Atari 2600 original describe a river built in 32-line pieces from a number generator with a fixed start, and a jet that gathers speed sideways. The code here has both: river blocks of 32 lines, a shift register for the random bits, and a side speed that grows by 16 a step. The title screen credits the adaptation to Micro Projects Engineering. The raster splits, the four screens and the reused sprites drive chips that only the C64 has, so that part was made for this version. No source says whether any of the original code was carried over.[^2]

The cartridge is short of ROM, while the C64 has RAM to spare, and the code treats the two differently. In ROM the sprites are packed: each has a head of three bytes with its address and length, and empty rows are left out. In RAM the program is generous. Four screens and five character sets take 14 KB, and in return the scroll has no graphics to copy. The saving in ROM has an exception: fourteen sprite pictures are there a second time, placed lower in the sprite, for the use of sprite 6.[^3]

Code that runs for every line or every split is often written out in full and not put in a loop. Twelve INC instructions in a row move the twelve object slots down a line, and sprites 6 and 7 each have their own copy of nearly the same loading code. The four stores of a sprite pointer are also repeated wherever a picture changes, with no shared routine for them. This costs bytes and saves the time of counting and calling, which counts most in the raster interrupts.[^4]

One number often does several jobs. The tank's sprite shape is also its state: it says whether there is a tank and which way it faces, and flipping the lowest bit turns its tracks. A new gunner gets 10 both as its kind and as its picture, and the picture number later finds the points for a hit. This saves variables and conversions. The price is that meanings are tied together: the two rotor pictures of a helicopter need two equal entries in the table of points.[^5]

The code leans on what the processor flags already hold. By count, 57 branches are always taken, about as many as there are JMPs to a fixed address (55), and each is a byte shorter than a JMP. Additions and subtractions often leave out CLC or SEC because the branch just before has settled the carry. Yes-or-no states sit in bit 7 or bit 6, where BIT can test them without touching a register. The savings are small, and the code is easy to break: a line put in between can change a flag that a later line relies on.[^6]

The program is built from a few very long routines and many short ones. Five of its 42 routines hold two fifths of the instructions. The longest, scroll_river_objects, has 533 and calls no other routine: it scrolls the slots, chooses new objects, gives them their limits and places the tanks, one after another. Small routines appear where the same step is needed in several places, such as the next random bit or a run of water.[^7]

The machine is taken over almost whole. The program makes no KERNAL calls and uses only the KERNAL's way into an interrupt, and about six in ten of its memory accesses go to the zero page, which is shorter and faster to reach and holds even lists of twelve entries. The two players show the same preference: their 11 values are exchanged when the turn changes, so the rest of the code always finds the current player in the same zero page cells and needs no index for it.[^8]

The main loop and the interrupts share data under fixed rules. The raster handlers fill one set of collision lists while the game logic reads a copy of the last complete set, and scroll_river_objects waits for the status area before it moves anything. Every handler of the normal play chain also begins by leaving decimal mode, or does so before its first addition, because an interrupt can fall in the middle of adding up the score. One place is left open: the top bits of the sprite positions are read, changed and written back by both sides with interrupts on.[^9]

Small traces of change were left in. At the end of show_next_river_block a counter is loaded, lowered and tested, and the branch leads to the very next instruction. move_gunner_shot loads the same 1 twice in a row. reset_play_state sets two cells, $0050 and $00DF, that no instruction reads by its own address. It also copies two start values of 12 from its table and then replaces both with 11. These are most likely the remains of code that was altered and not tidied afterwards. They do no harm.[^10]

## A river without a map

Nowhere in the cartridge is there a picture or a map of the river. Every bank, island and bridge comes out of a small random number generator that always tells the same story.

step_random_bits is a 24-bit shift register: two bits of data__random_hi are combined into one new bit, which is shifted into data__random_lo. The series has no chance in it. The same three starting bytes always give the same bits, and so the same river.[^11]

A whole river section, 1,024 lines long, is remembered in four bytes: the three random bytes and the position of the left bank at its start. start_next_river_section saves them each time a section begins, and keeps the four of the section before as well. When a jet is lost, the right four are put back and the same stretch of river grows again.[^12]

The river is fixed, but the traffic on it is not quite. Every 16 frames move_river_objects reads the running CIA timer to pick one object slot, and an object with enough room there starts to move sideways. The same helicopter is therefore always in the same place, but it need not set off at the same moment.[^13]

![The river is fixed, but the traffic on it is not quite.](../resources/screenshots/the-demo-with-no-jet.png)

Odd and even sections are built by different rules. In an odd section the land on each side is 7 characters wide until the narrows at its end, and from section 11 on the whole river may wander farther to the sides. In an even section the width of the land is picked at random, as a rule every two river blocks, and only there can an island appear.[^14]

Banks never jump into an island. state__river_island first marks the coming change and sets the land to a width of 0, so that the old shape shrinks away. One stretch later the new shape grows from nothing. The same width cell serves both forms: it is the land on each side, or half of the island.[^15]

The river does not go on getting harder for ever. After section 80 comes 79 again, and the two take turns from there. The random bytes run on, so the river itself still changes, but the rules that depend on the section number do not. The bridge number in the status area is a separate count and keeps rising.[^16]

## Display and sprite tricks

The river is drawn as pixels, but not in bitmap mode. It is cut into blocks 32 lines high, each with a character set of its own, and a raster interrupt switches to the next set at every seam. draw_river_line adds one pixel line at a time to the block that is coming in, so a bank can lie on any pixel pair.[^17]

Scrolling copies no graphics. Four ready-made screens show the same blocks, each one character row further on than the one before. The game steps state__river_screen through 0, 16, 32 and 48, one step for every 8 lines, and the fine scroll register does the rest.[^18]

The price of four screens is four sets of sprite pointers. Every change of a sprite's picture is stored four times, at $43F8, $47F8, $4BF8 and $4FF8 and the cells after them, so that the picture is right whichever screen is on show.[^19]

Sprites 6 and 7 play up to twelve river objects between them. The twelve slots are kept in order from the top of the screen to the bottom, so no sorting is needed: when the lowest object leaves, all the others move along one slot. reset_play_state puts a 255 behind the last height, as if to mark the end of the list, but nothing ever reads it: both searches for the next object stop at slot number 12 first.[^20]

Reusing sprites normally ruins hardware collisions, because the VIC cannot say which use of a sprite was hit. Here both collision registers are read at every seam, before sprites 6 and 7 move on. Reading clears them, so each saved byte covers one part of the screen, and the object slots shown there are noted beside it.[^21]

The missile can be steered in flight because it has no sideways position of its own. Every frame set_up_next_frame gives sprite 1 the X position of the jet, so the missile stays in line with its nose until it hits something or leaves the top.[^22]

The jet is two sprites, and the second one has a hidden job. Sprite 2 is a thin upright bar that fills the gap in the middle of the jet, and it alone is tested against the river bank. A wing tip over the land does no harm; the jet is lost only when its body gets there.[^23]

The needle of the fuel gauge is the jet's own sprite. Below the river, show_fuel_gauge takes sprite 0, which has just drawn the jet, and places it again in yellow and behind the characters of the gauge.[^24]

## Tables and numbers to change

These are the places to start for anyone who wants a different game. The bytes shown are the original ones.

The start values of play stand in data__play_state_init_list, one byte for each cell from $005E on. The planes are the byte at $A03C for the player whose turn it is and the one at $A047 for the other, both 4. One is taken off as the first jet comes up, so 3 are shown. Keep them between 1 and 10: the status area has room for a single digit. The byte at $A02D is the full tank of 255 units.[^25]

```
$A020: 0C 0C 02 FF 0C 20 14 36 01 00 00 FE 01 FF FF 11
$A030: 00 0D 01 00 00 00 00 00 00 00 00 00 04 01 00 00
$A040: 00 00 00 00 00 00 00 04 80
```

Twenty bytes hold the four starting points of the game, for bridges 1, 5, 20 and 50. They are five lists of four: the three random bytes, the left edge of the river, and the section number. Any other random bytes give a whole new river, except three zeros: the shift register can never leave that state.[^26]

```
$A0C5: E3 20 80 B4 D4 83 C1 6D F7 B5 7F C0 20 21 20 21
$A0D5: 01 05 14 32
```

The bridge number that the player sees has its own list, in decimal digits, beside the section numbers in binary. Changing only one of the two lists makes the status area and the difficulty disagree.[^27]

```
$A0D9: 01 05 20 50
```

data__random_object_kind_list decides the traffic. Three random bits pick one of its eight entries: 13 is a battleship, 8 a helicopter, 7 an enemy jet and 12 a balloon, so battleships and helicopters each take three places in eight. Before section 5 an enemy jet becomes a battleship, and before section 3 a balloon becomes a helicopter. Do not put 14 here: that is a bridge, and every one shot counts as a bridge passed.[^28]

```
$A059: 0D 08 0D 08 07 0D 08 0C
```

data__object_points_list holds the points for each kind of object in tens, as two decimal digits. Entry 7 is the enemy jet, 8 and 9 the helicopter, 10 and 11 the gunner, 12 the balloon, 13 the battleship, 14 the bridge, 15 the fuel depot, and 16 a bridge with the tank on it. The most an entry can give is 990 points, written $99. The digits A to F must not be used, because the sum is done in decimal mode.[^29]

```
$A125: 00 00 00 00 00 00 00 10 06 06 15 15 06 03 50 08
$A135: 75
```

Leave the first byte of the points table at 0. add_points_to_score is called on every pass of the main loop, hit or no hit, and outside the demo, where nothing is scored, it adds entry 0 whenever there was no hit. With a 1 there the score climbs by itself, ten points at a time.[^30]

How rare fuel depots become is set by one limit, the 46 in the operands at $94F3 and $94F5. The first object of a river block becomes a candidate for a depot when a random byte is not above 126 less twice the section number, and half of the candidates stay empty water. If the random bits are evenly spread, about one place in four has a depot in section 1, and one in fifteen from section 46 on. Both operands can go up to 63. Past that the sum wraps round, and nearly every place would become a candidate.[^31]

Most of the difficulty is a handful of compares with the section number, each easy to move. Balloons begin at section 3 ($9526), enemy jets at 5 ($9518), tanks away from a bridge at 7 ($96F4), a second object in a river block at 8 ($94D4) and the gunner at 13 ($961B).[^32]

In section 1 none of the objects in the twelve slots moves sideways. move_river_objects halves the section number and skips their sideways movement when the result is 0. The tank is not one of them: it has its own code earlier in the routine, which this rule does not touch.[^33]

A start at section 5 in place of 1 sets the traffic moving from the beginning. The byte at $A0D5 is the starting section of the first two options.[^34]

```
$A0D5: 01 05 14 32
```

data__tank_shell_x_speed_list gives the shell of a tank on the bank its speed: five pairs of a whole part and a fraction, in units of two pixels a step. Three of the pairs are 1.5, one is 2 and the last is 4. The fast one is kept for land less than 8 characters wide. A tank at a bridge does not use the list; its shell always flies at 2.[^35]

```
$A0DD: 01 80 01 80 01 80 02 00 04 00
```

The arc of the shell is 16 height steps, each one line up, level, or one line down. The shell starts 4 lines above the tank's position, and the steps add up to 4 lines down, so it bursts level with the tank that fired it. The length of the flight is fixed in the code, so a new arc needs exactly 16 entries.[^36]

```
$A0E7: FF 00 FF 00 01 00 01 00 01 00 01 00 01 00 01 00
```

The river makes the same bends at every bridge. In the last block of a section the left edge follows this list of steps, one for each of the 32 lines, in place of the random bits. The steps add up to two units to the left. A list with a larger sum would push the river sideways at each bridge, because no limit is checked there.[^37]

```
$A0A5: FF FF 00 01 00 FF 00 01 FF 00 00 01 00 00 00 FF
$A0B5: 00 00 01 FF 00 00 01 00 00 00 FF FF 01 01 00 FF
```

Three lists of 16 give each kind of object its colors: the sprite's own color, then the two shared multicolors. The shared ones belong to every multicolor sprite on the screen, so the object loaded last also recolors its neighbor. The helicopter, the gunner, the enemy jet and the battleship avoid the clash by using the same red and blue; the balloon, the bridge and the fuel depot are the exceptions.[^38]

```
$AA3B: 00 00 00 00 00 00 00 01 01 01 01 01 06 00 0F 01
$AA4B: 00 00 00 00 00 00 00 02 02 02 02 02 07 02 0C 00
$AA5B: 00 00 00 00 00 00 00 06 06 06 06 06 04 06 0B 0A
```

## Sound in a few bytes

Every sound is described by one byte: the high digit picks the waveform, 8 for noise, A for a triangle and anything else for silence, and the low digit is the loudness. The loudness goes straight into the sustain level. An effect therefore needs only a counter and a little arithmetic.[^39]

The four bytes of data__engine_sound_list are the jet's engine for the stick pushed both ways at once, back, forward, and at rest. All real entries are noise, quiet when slowing down and loudest when speeding up. Change the 8 to an A and the engine hums in place of roaring.[^40]

```
$9C76: 00 81 84 82
```

The tune for an extra plane is four bytes, played from the last to the first. The pitches rise in the ratio 32, 38, 48 and 64: a minor chord, taken note by note up to the octave. Each note lasts 16 steps and fades from full loudness to nothing.[^41]

```
$9C7A: 40 30 26 20
```

The gunner reloads by ear. A new shot is let go only when cnt__gunner_shot_sound is back at 0, and it is the sound routine that counts it down. A longer sound would also mean a slower gunner.[^42]

## Cut features and leftovers

Tanks were most likely once meant to stand on islands. scroll_river_objects still has the code that picks a place on the island and holds the tank between its shores, but it can never run: the branch at $96E8 leaves the tank code as soon as the river has an island.[^43]

To let the island code run, replace the two bytes at $96E8 and $96E9 with NOPs ($EA). From section 7 on, a tank can then be placed on an island that reaches 5 to 10 characters to each side of its middle and has no mountains on it. The test starts in section 8 and also takes away the one-in-four chance at $9704, so that the case comes up soon.[^44]

A forgotten switch changes how the jet steers. With bit 7 of data__jet_x_step_mode ($00C9) set, every step to the right moves the jet a whole unit at once, without the usual build-up of speed; the left side has no such switch. To try it, replace the branch at $99C8 with two NOPs.[^45]

Nothing in the program ever writes that switch, not even the start-up code, so it holds whatever the memory held at power-on.[^46]

The cartridge carries about two and a half kilobytes of its own code twice. The bytes from $B400 to $BE1E repeat $9400 to $9E1E, from the end of the high score checksum to the end of the sound routine. Nothing jumps there, and the jumps inside the copy lead back to the code that runs.[^47] (This source leaves it out: nothing uses it.)

At $A136 lies a second list of the addresses of the mountain pictures that nothing reads. Every address in it is exactly 8 KB too low. The second copy of the code lies 8 KB above the first, so both most likely date from a time when the program was laid out differently.[^48]

```
$A136: 46 81 6A 81 9A 81 FE 81 FE 81 52 82 52 82 02 83
```

## Oddities

The program sabotages itself, but only when it is not on a cartridge. Before play it stores the opcode of JMP over the first byte of set_up_next_frame at $8864. ROM ignores that. A copy running from RAM would have its interrupt handler broken and crash at the first frame. It is most likely a trap for copies.[^49]

The high scores are guarded by sixteen checksums of the same few bytes, each made with a different key from 0 to 15. The game compares them each time it leaves the title. Scores survive a trip back to the title that way, while the random memory of a fresh power-on fails the test and is cleared.[^50]

Reaching the highest score is a punishment. When the score passes 9,999,990 points it is held there, all the planes left are taken away, and the jet in play blows up.[^51]

Leave the game alone for 262,144 frames, 73 minutes at 60 frames a second, and it blanks the screen. It then waits inside its interrupt handler for a key and starts again from the title. The idle count goes up only once in 2,048 frames; the test makes the first step count as the last.[^52]

The jet is thirstier on an NTSC machine. The main loop takes 32/256 of a unit of fuel on each pass on a PAL machine and 39/256 on an NTSC one. A full tank lasts 2,048 passes on PAL and about 1,680 on NTSC. With one pass a frame that is about 41 seconds against 28.[^53]

Section 52 has a rule all to itself. Until its last three stretches, every tank there is moved 40 pixels to the right after its place has been worked out. It is most likely a repair by hand: a section always looks the same, so one tank in a bad place could be put right with a fixed shift.[^54]

The tank is no friend of the river's traffic either. Its bursting shell blows up helicopters, fuel depots and even bridges that it touches. The player gets no points for them, and a bridge lost that way is not counted.[^55]

The title screen names only F1 and F3, but on the option screen F5 and F7 do the same as F3. The key scan reports a new press of any of the four, but keeps apart only F1 and F7, and the code that follows asks only whether the key was F1.[^56]

A joystick held over in port 1 locks the function keys and RUN/STOP. The joystick shares its lines with the keyboard, so scan_function_and_stop_keys gives up without looking for a key while any of those lines is low.[^57]

## Published by others

These are other people's statements, not checked against the program; the numbers are those of the sources in the [README](../README.md#published-sources).

- Against the 2600 original, the Commodore 64 version has the additions Shaw made for her Atari computer version: tanks that shoot, balloons, helicopters that fire back, a bonus for a bridge with a tank on it and a choice of starting bridge. (s5, s3, s1) The sources disagree: The interview and Wikipedia describe these additions for the Atari computer version; that the Commodore 64 version has them is read from its leaflet's scoring table and variations.
- The 2600 original's difficulty switch choosing straight or guided missiles has no counterpart in the Commodore 64 leaflet, which lists only F3, F1, RUN/STOP and RESTORE. (s3, s1)

## Notes

The notes say how each statement is known. An input such as `joystick` is a fixed sequence of stick or key presses, the same in every test; `idle` is none.

[^1]: **Code**. From the code at `$8705`, `$8709`, `$870B`, `$8714`, `$871A`, `$871C`, `$871F`, `$8722`, `$8745`.
[^2]: **Conclusion**. Rests on `$89B1`, `$9038`, `$903B`, `$99A8`, `$878E`, `$9853`, published research (s5), published research (s1).
[^3]: **Code**. From the code at `$8346`, `$834C`, `$8351`, `$8354`, `$8366`, `$872D`, `$8735`, `$873B`, `$8741`, `$878E`, `$9886`, `$9914`, `$877E`, `$A5E0`, `$A8D2`, `$A9B2`, `data__object_sprite_6_shape_list` (`$AA9B`).
[^4]: **Code**. From the code at `$9419`, `$941B`, `$941D`, `$942F`, `$9889`, `$988C`, `$988F`, `$9892`, `$9917`, `$991A`, `$991D`, `$9920`, `$9A1A`, `$9A38`, `$9C50`.
[^5]: **Code**. From the code at `$8E0F`, `$8E41`, `$8E4D`, `$961F`, `$9621`, `$9623`, `$9ACE`, `$92B3`, `$A125`.
[^6]: **Code**. From the code at `$8076`, `$8078`, `$9042`, `$9044`, `$9046`, `$9048`, `$8A57`, `$8A59`, `$8A5B`, `$8DEB`, `$8DED`, `$8DEF`, `$99ED`, `$99EF`, `$99F1`, `$8A49`, `$8A4B`, `$8E25`, `$8E27`, `$92A4`.
[^7]: **Code**. From the code at `$940D`, `$9419`, `$943F`, `$94A9`, `$950F`, `$966C`, `$96AD`, `$9814`, `$89F1`, `$8A02`, `$9031`, `$8D33`, `$9046`, `scroll_river_objects` (`$940D`).
[^8]: **Conclusion**. Rests on `$882E`, `$8833`, `$9441`, `$9445`, `$944D`, `$918B`, `$918D`, `$9190`, `$9192`, `$9195`.
[^9]: **Code**. From the code at `$984E`, `$9853`, `$9821`, `$9824`, `$940D`, `$940F`, `$9411`, `$8794`, `$87A3`, `$87E2`, `$8817`, `$8864`, `$92B6`, `$92C7`, `$8F25`, `$8F2E`, `$9878`, `$98E1`.
[^10]: **Code**. From the code at `$87B1`, `$87B3`, `$87B4`, `$87B6`, `$9C60`, `$9C62`, `$915E`, `$9174`, `$912C`, `$9148`, `$914A`, `$914C`, `data__play_state_init_list` (`$A020`), `data__unused_sprite_shape` (`$0050`), `data__unused_reset_value` (`$00DF`).
[^11]: **Code**. From the code at `$9031`, `$9038`, `$903A`, `$903B`, `$903D`, `$903F`.
[^12]: **Observed**. Tested on VICE with the `idle` input for 5000 frames, expecting `$0076-$0079` is written by `$90B6`, `$90BA`, `$90BE`, `$90C2`: confirmed ($0076-$0079 was written by $90B6, $90BA, $90BE, $90C2). Rests on `$90A4`, `$90B6`, `$90BA`, `$90BE`, `$90C2`, `$860E`, `$861A`.
[^13]: **Observed**. Tested on VICE with the `idle` input for 2000 frames, expecting `$0051-$005C` is written by `$8E09`: confirmed ($0051-$005C was written by $8E09). Rests on `$8DE2`, `$8DE6`, `$8DE9`, `$8DF1`, `$8E01`, `$8E07`, `$8E09`.
[^14]: **Code**. From the code at `$8A1C`, `$8A1E`, `$8A1F`, `$8A21`, `$8A53`, `$8A4F`, `$8AFF`, `$8B00`, `$8B09`, `$8B11`.
[^15]: **Code**. From the code at `$8A39`, `$8A3F`, `$8A41`, `$8A43`, `$8A47`, `$8A4F`, `$8AB5`, `$8ABF`.
[^16]: **Observed, forced**. Tested on VICE with the `idle` input for 5000 frames with `$A0D5` set to `$50`, expecting `$0070` holds `$4F`: confirmed ($0070 held $4F within 5000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$909C`, `$909E`, `$90A0`, `$90A2`, `$90C4`, `$90C5`, `$9A7F`.
[^17]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$D018` is written by `$8791`: confirmed ($D018 was written by $8791). Rests on `$878A`, `$878C`, `$878E`, `$8791`, `$87A5`, `$8CBD`, `$8D36`, `$8D40`.
[^18]: **Observed**. Tested on VICE with the `idle` input for 1000 frames, expecting `$0007` holds `$30`: confirmed ($0007 held $30 within 1000 frames of the `idle` input). Rests on `$8725`, `$8729`, `$872D`, `$8735`, `$873B`, `$8741`, `$8743`, `$84AC`.
[^19]: **Code**. From the code at `$8902`, `$8905`, `$8908`, `$890B`, `$8EF5`, `$8EF8`, `$8EFB`, `$8EFE`.
[^20]: **Code**. From the code at `$9433`, `$943F`, `$9441`, `$947B`, `$9131`, `$9857`, `$985B`, `$98BE`, `$98C4`, `data__object_y_pos_end` (`$0016`).
[^21]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$001B-$001F` is written by `$984E`: confirmed ($001B-$001F was written by $984E). Rests on `$984B`, `$984E`, `$9850`, `$9853`, `$9862`, `$98CB`, `$9A57`, `$9A60`.
[^22]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$D002` is written by `$892A`: confirmed ($D002 was written by $892A). Rests on `$8924`, `$8926`, `$8927`, `$892A`, `$9A09`, `$9A0B`.
[^23]: **Code**. From the code at `$8916`, `$8918`, `$892D`, `$9B6A`, `$9B6C`, `$9B70`, `data__sprite_jet_overlay` (`$A73B`).
[^24]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$D000` is written by `$8847`: confirmed ($D000 was written by $8847). Rests on `$883E`, `$8847`, `$8854`, `$8859`, `$885E`, `$88FA`.
[^25]: **Observed, forced**. Tested on VICE with the `idle` input for 2000 frames with `$A03C` set to `$09`, expecting `$007A` holds `$09`: confirmed ($007A held $09 within 2000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$8434`, `$9129`, `$912C`, `$8593`, `data__play_state_init_list` (`$A020`).
[^26]: **Observed**. Tested on VICE with the `idle` input for 2000 frames, expecting `$0076` holds `$E3`: confirmed ($0076 held $E3 within 2000 frames of the `idle` input). Rests on `$90EB`, `$90EE`, `$90F2`, `$90F9`, `$9100`, `$9107`, `$9038`, `$903B`, `data__option_start_random_1_list` (`$A0C5`), `data__option_start_random_2_list` (`$A0C9`), `data__option_start_random_3_list` (`$A0CD`), `data__option_start_left_edge_x_pos_list` (`$A0D1`), `data__option_start_section_list` (`$A0D5`).
[^27]: **Code**. From the code at `$9107`, `$910A`, `$911B`, `$911E`, `data__option_start_bridge_lo_list` (`$A0D9`).
[^28]: **Code**. From the code at `$950A`, `$950C`, `$950F`, `$9518`, `$951C`, `$9526`, `$952A`, `$9A71`, `$9A7F`, `data__random_object_kind_list` (`$A059`).
[^29]: **Code**. From the code at `$92AA`, `$92B3`, `$92B6`, `$92B7`, `$9A9A`, `data__object_points_list` (`$A125`).
[^30]: **Observed, forced**. Tested on VICE with the `keys` input for 500 frames with `$A125` set to `$01`, expecting `$0075` changes (up): confirmed ($0075 changed 168 time(s) (up) within 500 frames of the `keys` input (forced: the overrides put the machine in the claimed state)). Rests on `$8681`, `$92A4`, `$92AA`, `$92B3`, `$92B7`, `$92B9`, `$937D`.
[^31]: **Code**. From the code at `$94F2`, `$94F6`, `$94F8`, `$94FB`, `$94FD`, `$94FE`, `$9502`, `$9504`, `$9506`.
[^32]: **Code**. From the code at `$9526`, `$9518`, `$96F4`, `$94D4`, `$94D6`, `$961B`.
[^33]: **Observed**. Tested on VICE with the `idle` input for 900 frames, expecting `$8ECB` never runs: confirmed ($8ECB never ran within 900 frames of the `idle` input). Rests on `$8E8F`, `$8E91`, `$8E92`, `$8E3F`, `data__tank_x_pos` (`$0047`).
[^34]: **Observed, forced**. Tested on VICE with the `idle` input for 2000 frames with `$A0D5` set to `$05`, expecting `$8ECB` runs: confirmed ($8ECB ran within 2000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$9107`, `$910A`, `$8E92`, `$8ECB`, `data__option_start_section_list` (`$A0D5`).
[^35]: **Code**. From the code at `$9725`, `$972D`, `$9731`, `$9734`, `$9739`, `$96C8`, `$96CA`, `data__tank_shell_x_speed_list` (`$A0DD`).
[^36]: **Code**. From the code at `$8F45`, `$8F47`, `$8F60`, `$8F66`, `$8F69`, `data__tank_shell_y_step_list` (`$A0E7`).
[^37]: **Code**. From the code at `$8AC1`, `$8AC3`, `$8AD0`, `$8AD4`, `$8AD7`, `$8C06`, `data__river_left_edge_step_list` (`$A0A5`).
[^38]: **Code**. From the code at `$98A0`, `$98A6`, `$98EF`, `$98F5`, `data__object_sprite_color_list` (`$AA3B`), `data__object_multicolor_0_list` (`$AA4B`), `data__object_multicolor_1_list` (`$AA5B`).
[^39]: **Code**. From the code at `$9D35`, `$9D37`, `$9D48`, `$9D4B`, `$9D4E`, `$9D50`, `$9D54`, `$9D56`, `$9D5A`, `$9D5C`.
[^40]: **Code**. From the code at `$9D28`, `$9D2A`, `$9D2D`, `$9D4E`, `$99D9`, `$99E3`, `data__engine_sound_list` (`$9C76`).
[^41]: **Code**. From the code at `$92F3`, `$9D83`, `$9D86`, `$9D8D`, `$9D90`, `$9D92`, `$9D95`, `data__extra_plane_note_list` (`$9C7A`).
[^42]: **Code**. From the code at `$9C00`, `$9C06`, `$9DC3`, `$9DC7`.
[^43]: **Observed, forced**. Tested on VICE with the `idle` input for 5000 frames with `$A0D5` set to `$08`, expecting `$9757` never runs: confirmed ($9757 never ran within 5000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$96E6`, `$96E8`, `$9740`, `$9742`, `$9757`, `$97BA`, `$97C8`.
[^44]: **Observed, forced**. Tested on VICE with the `idle` input for 5000 frames with `$96E8` set to `$EA`, `$96E9` set to `$EA`, `$9705` set to `$00`, `$A0D5` set to `$08`, expecting `$9757` runs: confirmed ($9757 ran within 5000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$96E8`, `$96F4`, `$9704`, `$9710`, `$9744`, `$9748`, `$9757`, `$9759`.
[^45]: **Code**. From the code at `$99B7`, `$99BA`, `$99C4`, `$99C6`, `$99C8`, `$99CA`, `$99CC`, `$99D0`.
[^46]: **Observed**. Tested on VICE with the `idle` input for 2000 frames, expecting `$00C9` never changes: confirmed ($00C9 never changed (any) within 2000 frames of the `idle` input). Rests on `$99C6`, `$912C`, `$9137`, `data__jet_x_step_mode` (`$00C9`).
[^47]: **Conclusion**. Rests on `scroll_river_objects` (`$940D`), `play_sound_effects` (`$9C8F`).
[^48]: **Code**. From the code at `data__unused_scenery_ptr_list` (`$A136`), `ptr__scenery_shape_list` (`$8271`), `$8C69`, `$8C6E`.
[^49]: **Observed**. Tested on VICE with the `idle` input for 700 frames, expecting `$8864` is written by `$8292`: confirmed ($8864 was written by $8292). Rests on `$8290`, `$8292`, `$8864`, `data__frame_end_handler_opcode` (`$8864`).
[^50]: **Observed**. Tested on VICE with the `idle` input for 2000 frames, expecting `$83D0` runs: confirmed ($83D0 ran within 2000 frames of the `idle` input). Rests on `$83B8`, `$83BA`, `$83C0`, `$83D0`, `$93F1`, `$93F7`, `$9403`, `$9406`.
[^51]: **Observed, forced**. Tested on VICE with the `keys` input for 500 frames with `$A035` set to `$99`, `$A036` set to `$99`, `$A037` set to `$90`, `$A125` set to `$04`, expecting `$92D4` runs: confirmed ($92D4 ran within 500 frames of the `keys` input (forced: the overrides put the machine in the claimed state)). Rests on `$92C8`, `$92CC`, `$92D2`, `$92D4`, `$92D6`, `$92D7`, `$862D`, `$864C`.
[^52]: **Observed, forced**. Tested on VICE with the `idle` input for 6000 frames with `$888F` set to `$30`, expecting `$88B3` runs: confirmed ($88B3 ran within 6000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$888B`, `$888D`, `$888F`, `$8895`, `$88B3`, `$88C0`, `$88C1`.
[^53]: **Code**. From the code at `$8652`, `$8655`, `$8656`, `$865B`, `$8660`, `$866E`, `$8670`, `$912C`.
[^54]: **Code**. From the code at `$97F0`, `$97F2`, `$97F6`, `$97F8`, `$97FD`, `$97FF`, `$9801`.
[^55]: **Code**. No VICE test: needs a tank's shell to burst on another object in a running game, which no script brings about. From the code at `$9B83`, `$9B85`, `$9BB6`, `$9BB8`, `$9BBC`, `$9BC4`.
[^56]: **Code**. No VICE test: needs F5 or F7 pressed on the option screen, which no script is known to do. From the code at `$91F7`, `$91FD`, `$9200`, `$8231`, `$8234`, `$8691`, `$8694`.
[^57]: **Code**. No VICE test: needs a joystick direction and a function key held together, which no script gives. From the code at `$91D8`, `$91DB`, `$91DE`, `$91DF`.
