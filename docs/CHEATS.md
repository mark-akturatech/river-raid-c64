# River Raid: cheats

All addresses are the original program's. Each cheat was tested on VICE from the program's own start, unless its row says otherwise.

The program is a cartridge: its bytes are in ROM, where a `POKE` changes nothing. To use a cheat, change the bytes in the source and build it again.

## Game flow

| Cheat | Address | Change to | Original | Tested on VICE |
| --- | --- | --- | --- | --- |
| The jet is never destroyed, so no plane is lost and the game does not end. | `$864C` | `EA EA EA` | `20 50 92` | not confirmed (not exercised by the test input: the baseline never changed $007A (down) apart from 3 change(s) both runs make alike) |
| The bridge number of the first two options starts at 50. | `$A0D9` | `50` | `01` | yes |
| The bridge number starts 100 higher, for both players. | `$9123` | `01` | `00` | yes |

## River objects

| Cheat | Address | Change to | Original | Tested on VICE |
| --- | --- | --- | --- | --- |
| The lower two digits of the bridge number stay the same when a bridge is destroyed. | `$9A7F` | `EA EA` | `85 72` | not confirmed (not exercised by the test input: the baseline never changed $0072 (up) apart from 2 change(s) both runs make alike) |

## Tables and start values

| Cheat | Address | Change to | Original | Tested on VICE |
| --- | --- | --- | --- | --- |
| The fuel never goes down. | `$866E` | `EA EA` | `C6 6B` | not confirmed (not exercised by the test input: the baseline never changed $006B (down) apart from 2 change(s) both runs make alike) |

## Game variables

Set one in the monitor to change the game while it runs.

| Address | What it holds |
| --- | --- |
| `data__selected_option` (`$0009`) | The option chosen on the option screen: stepped by one, checked against 8, and turned into a screen digit one higher than the stored value. |
| `cnt__fuel` (`$006B`) | Fuel left: the main line tests it for 0 and otherwise takes one away, the collision code adds 3 for each pass over a fuel depot, the needle of the fuel gauge is placed from it, and the sound routine starts the siren below 64. (energy) |
| `state__river_section` (`$0070`) | Set from the selected option's table entry, raised by one at each new section, and compared with fixed section numbers to decide which land and objects the river gets. (level) |
| `flag__curr_bridge_hi` (`$0071`) | Upper half of the four-digit bridge number: cleared when an option is set up, carried into when a bridge is destroyed, and exchanged with the other player's when play changes hands. (level) |
| `data__curr_bridge_lo` (`$0072`) | Lower half of the four-digit bridge number: starts at the selected option's starting bridge, goes up by one per bridge destroyed, and is tested against 5 together with the upper half. (level) |
| `data__score_upper_digits` (`$0073`) | Takes the last carry when points are added, and is drawn digit by digit in the status area; a carry out of it stops the score at all nines. (score) |
| `data__score_middle_digits` (`$0074`) | Takes the carry from the lower digits; its upper digit is kept before the points are added and compared afterwards, which finds each 10,000 points. (score) |
| `data__score_lower_digits` (`$0075`) | The points for an event, counted in tens, are added here in decimal and the carry runs up into the other two bytes. (score) |
| `data__planes_left` (`$007A`) | Planes left to the current player: stepped down by one in the main line, tested for zero there, and raised by one for an extra plane unless it is already 9. (lives) |
| `data__other_player_bridge_hi` (`$007C`) | The upper two digits of the bridge the waiting player has reached; set to 0 with the option and swapped in when that player's turn comes. (level) |
| `data__other_player_bridge_lo` (`$007D`) | The lower two digits of the bridge the waiting player has reached; set to the option's starting bridge and swapped in when that player's turn comes. (level) |
| `data__other_player_score_upper_digits` (`$007E`) | Top two digits of the score of the player who is waiting; stored together with the current player's score when the scores are set up, and exchanged with it when the turn changes. (score) |
| `flag__is_other_player_plane_left` (`$0085`) | The waiting player's planes left: cleared together with the current player's number, tested for zero by the main line, and exchanged with the current player's number when the turn changes. (lives) |
| `data__curr_player` (`$0087`) | The current player: 0 is the first and 1 the second. It selects the joystick port, and it changes when play passes to the other player in a two-player option. (player) |
| `data__high_score_list` (`$0600`) | The high scores; the one for the selected option is drawn in the HI line of the status area. (score) |
