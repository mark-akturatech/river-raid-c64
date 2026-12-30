# River Raid: bugs

Bugs found in the original program. All addresses are the original program's. Each bug says how it was tested on VICE: reproduced from the program's own start and input, reproduced only with the machine put into the state the bug needs (forced), or not reproduced (suspected).

## Bugs you can see

### The right bank does not keep clear of a battleship[^1]

While a battleship comes in at the top, the river can drift left until the right bank reaches under the ship's right end. The bank may come 8 units, or 16 pixels, closer than the check means to allow. Underneath, plan_next_river_line works out where the right side of the entering object lies and turns the river around if the bank would touch it. A battleship is drawn at double width and should count 8 units more, but those 8 units are never added.

The list that says which objects are double width goes by the kind of object, and only kinds 13 and 14, the battleship and the bridge, are marked in it. The load at $8BB5 reads it with the number of the object's slot instead. The slot is always below 12 there, and the first 12 entries are all 0, so the add at $8BBB is always skipped. The code that places new objects reads the same list with the kind, at $9676. Until section 9 a margin of 6 units hides most of the error; from section 9 on the margin is 0 and all 8 units are missing.

Where: `$8BB5`.

### An NTSC machine can be taken for PAL[^2]

On an NTSC machine the jet's fuel can burn at the slower rate meant for PAL, 32 in place of 39 fractions of a unit on each pass, from the first game on. Underneath, the start-up test finds a raster match that is older than the test, keeps the PAL answer in $0701 and loads the PAL timer length.

The test asks for a match with raster line 310, which only PAL has, and reads the result at $806A. The match bit was never cleared before that: the clearing loop at $8048 writes a zero to it, and only a 1 clears it. A match from before the test therefore counts as line 310. The forced test asks for line 511 instead, which no machine has, just as an NTSC machine has no line 310, and the PAL path at $8074 still runs.

Where: `$806A`, `$8048`.

## Suspected bugs (not reproduced)

### The gunner's shot can destroy a jet it never touched[^3]

The jet refuels over a fuel depot and fires. Its missile meets the gunner's shot a little way ahead, and the jet is lost although the shot never reached it. Underneath, two separate contacts in the same river block, jet with depot and missile with shot, are taken for one hit of the shot on the jet.

The video chip's sprite collision record has one bit for each sprite that touched any other sprite; it does not say which two met. The test at $9C67 and $9C69 keeps the bits of sprite 0, the jet, and sprite 3, the gunner's shot, and takes both being set as a hit of one on the other, so $9C6D stores the loss of the jet. A river block has room for a depot in one half and a gunner in the other, so both contacts can fall in one block's record.

Where: `$9C67`, `$9C69`, `$9C6D`.

### A refueling jet cannot crash into the river bank[^4]

While the jet touches a fuel depot, the player can steer it onto the river bank and it flies on unharmed. It is lost only if it is still on the bank when it no longer touches the depot. A tank's shell that bursts on the jet in that time does nothing to it either. Underneath, the touch of the bank is in the saved collision records, but handle_collisions ends before it looks at them.

After the fuel is raised, the jump at $9B40 goes straight to the end of the routine. It passes over the bank test at $9B68, the only place that records a jet lost on the bank, and over the shell test at $9B79. The other ways out of the object test that leave the jet safe do go on to the bank test. From section 9 on, fuel depots are placed with no extra margin beside the bank, so a jet can touch a depot with one wing while its body meets the bank.

Where: `$9B40`.

### The score held at its limit is not shown on the player's line[^5]

When a hit takes the score past its six stored digits, the player's score in the status area stays at the value from before that hit. In a one-player game that then sets the high score, the HI line shows the highest possible score while the P1 line above it still shows a lower one. Underneath, the stored score is set to all nines, but the digits on the screen are not written again.

After it has held the score at its limit, add_points_to_score returns at $92DA without drawing the score. The hit that passes the limit also takes away the planes left and destroys the jet, so the game ends with the old digits still on the player's line.

Where: `$92DA`.

## Notes

The notes say how each statement is known. An input such as `joystick` is a fixed sequence of stick or key presses, the same in every test; `idle` is none.

[^1]: **Observed, forced**. Tested on VICE with the `idle` input for 5000 frames with `$A05A` set to `$0D`, `$A05C` set to `$0D`, `$A05D` set to `$0D`, `$A05F` set to `$0D`, `$A060` set to `$0D`, expecting `$8BBA` never runs while `$005F` = `$01` and `$009D` = `$0D` and `$00D1` = `$FF`: confirmed ($8BBA never ran within 5000 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$8B89`, `$8BB5`, `$8BB8`, `$8BBB`, `$9676`, `$89A5`, `$950F`, `$951C`, `flag__is_object_double_width_list` (`$AA6B`), `data__random_object_kind_list` (`$A059`), `$8B85`.
[^2]: **Observed, forced**. Tested on VICE with the `idle` input for 100 frames with `$8054` set to `$FF`, expecting `$8074` runs: confirmed ($8074 ran within 100 frames of the `idle` input (forced: the overrides put the machine in the claimed state)). Rests on `$8046`, `$8048`, `$8050`, `$8055`, `$806A`, `$8070`, `$8072`, `$8074`, `$807E`, `$8652`, `$865B`, `$8662`.
[^3]: **Conclusion**. No VICE test: The jet has to stand over a fuel depot while its missile meets the shot of a gunner in the same river block. Gunners appear only from river section 13 on, and none of the input scripts steers the jet there and lines the three up. Overrides cannot set it either: the positions are cleared and worked out anew when play starts. Rests on `$9C64`, `$9C67`, `$9C69`, `$9C6D`, `$984B`, `$984E`, `$9824`, `$9B01`, `$9B20`, `$9A08`, `$949E`.
[^4]: **Conclusion**. No VICE test: No recorded input steers the jet, so none can bring it onto a depot and then onto the bank. The depot has to be touched before the bank, or the jet is lost first. Bytes set once before the start cannot steer at that moment, and replacing the collision readings would only fake the contact the test has to show. Rests on `$9B40`, `$9B34`, `$9B66`, `$9B68`, `$9B6A`, `$9B70`, `$9B79`, `$9B90`, `$89A5`, `$89AB`, `$9506`, `$95BD`.
[^5]: **Conclusion**. Tested on VICE with the `keys` input for 3000 frames with `$A035` set to `$99`, `$A036` set to `$99`, `$A037` set to `$90`, `$A125` set to `$04`, expecting `$051F` holds `$C8` when `$85E3` first runs while `$0073` = `$99` and `$0074` = `$99` and `$0075` = `$99` and `$0547` = `$C9`: unconfirmed (not exercised by the test input: the run never reached $85E3 within 3000 frames of the `keys` input). Rests on `$92CA`, `$92D4`, `$92DA`, `$92C8`, `$92D0`, `$92D7`, `$85E3`, `add_points_to_score` (`$92A4`), `record_high_score` (`$93C4`), `draw_high_score` (`$9381`).
