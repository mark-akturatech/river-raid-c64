#importonce
.filenamespace score
//----------------------------------------------------------------------------------------------------------------------
// Score and status area
// Keeps the score and the high scores, and writes them with the bridge number and the planes left into the status area.
//----------------------------------------------------------------------------------------------------------------------

.segment Score1

//----------------------------------------------------------------------------------------------------------------------
// Draws the three text rows of the status area on their screen, one row higher or lower to suit the river's fine
// scroll.
// Requires:
// - data__river_fine_scroll: the river's vertical fine scroll, 0 to 7 pixel lines
// - cnt__play_start_delay: 0 in normal play, not 0 while play is starting
// Notes:
// - The text is prepared in a buffer of 3 rows of 40 characters and copied whole.
// - With a small fine scroll the text goes to rows 22 to 24 and row 21 is blanked; with a larger one it goes to rows 21
//   to 23.
// - The split above the status area sets the fine scroll to 3. From a river scroll of 4 on, the screen is then one
//   character row behind, and the higher rows put the text back on the same lines of the picture.
// - While cnt__play_start_delay is counting down, the change comes at a fine scroll of 1: show_blank_playfield sets the
//   scroll to 0 partway down the screen, so any other value has already cost a row.
// - It ends by clearing a line of the river's character graphics ahead of the line being built.
//----------------------------------------------------------------------------------------------------------------------
draw_status_area:
    ldy #SCREEN_COLUMNS * 3 - 1
    lda data__river_fine_scroll
    ldx cnt__play_start_delay           // countdown from 15; at zero the usual limit of 4 applies
    bne check_scroll_during_countdown
    cmp #STATUS_SCROLL_LIMIT
    bcs copy_status_to_higher_rows
    bcc copy_status_to_lower_rows       // always taken
check_scroll_during_countdown:
    cmp #STATUS_SCROLL_LIMIT_AT_START   // still counting: only a fine scroll of 0 takes the lower rows
    bcs copy_status_to_higher_rows
copy_status_to_lower_rows:
    // Lower position: the text fills rows 22 to 24, and row 21 is blanked so that no text from the higher position
    // stays there.
    lda data__status_area_buf_list,y    // the prepared text, 3 rows of 40 characters
    sta data__status_area_screen_memory+22*40,y  // rows 22 to 24 of the status area's screen
    dey
    bpl copy_status_to_lower_rows
    ldy #SCREEN_COLUMNS - 1
    lda #$00
blank_row_above_status:
    sta data__status_area_screen_memory+21*40,y  // row 21, all 40 characters
    dey
    bpl blank_row_above_status
    bmi clear_next_river_line           // always taken
copy_status_to_higher_rows:
    // Higher position: the text fills rows 21 to 23. Row 24 is left as it was.
    lda data__status_area_buf_list,y    // the prepared text, 3 rows of 40 characters
    sta data__status_area_screen_memory+21*40,y  // rows 21 to 23 of the status area's screen
    dey
    bpl copy_status_to_higher_rows
clear_next_river_line:
    jsr river.clear_river_line_ahead
    rts

.segment Score2

//----------------------------------------------------------------------------------------------------------------------
// Adds the points for one scoring event to the score, gives an extra plane for every 10,000 points, and shows the new
// score in the status area.
// Requires:
// - A: any value; the BIT at the start reads it, but only bit 7 of the tested cell is used
// - cnt__frame_and_demo_flag: bit 7 set while the demo runs; nothing is added or drawn then
// - idx__hit_object_type: which entry of the points table to add; entries 0 to 6 are worth nothing
// Mutates:
// - data__score_upper_digits, data__score_middle_digits, data__score_lower_digits: the score in packed decimal digits,
//   held at 999999 once it overflows
// - data__planes_left: one more when the ten thousands digit changes, up to nine; zero when the score overflows
// - state__collision_event: 255 when the score overflows
// - the status area text: the plane digit when a plane is given, the score of the player whose turn it is, and the
//   bridge number
// - data__extra_plane_sound_step: started at 64 when a plane is given
// - idx__hit_object_type: 0 once the score is drawn
// Notes:
// - The points table and the score count in tens of points, so the upper digit of the middle score byte is the ten
//   thousands.
// - An overflow ends the player's game: the main loop takes the event for a hit, the jet explodes, and no plane is
//   left.
// - When the score overflows the routine returns without drawing it.
// - Otherwise it does not return here: it runs on into the code that writes the score, at the first or the second
//   player's place.
//----------------------------------------------------------------------------------------------------------------------
add_points_to_score:
    bit cnt__frame_and_demo_flag
    bpl add_event_points
    rts
add_event_points:
    clc
    ldy idx__hit_object_type
    lda data__score_middle_digits
    and #$F0
    sta temp__prev_ten_thousands        // ten thousands digit before the points are added
    lda data__object_points_list,y      // points in tens, two decimal digits
    sed
    adc data__score_lower_digits
    sta data__score_lower_digits
    lda data__score_middle_digits
    adc #$00
    sta data__score_middle_digits
    lda data__score_upper_digits
    adc #$00
    sta data__score_upper_digits
    cld
    bcc check_extra_plane
    // The score has passed its six digits: hold it at all nines, take away the planes left and raise the collision
    // event, on which the main loop starts the jet's explosion.
    lda #SCORE_ALL_NINES
    sta data__score_upper_digits
    sta data__score_middle_digits
    sta data__score_lower_digits
    ldx #$00
    stx data__planes_left
    dex
    stx state__collision_event
    rts
check_extra_plane:
    // A changed ten thousands digit earns an extra plane.
    lda data__score_middle_digits
    and #$F0
    cmp temp__prev_ten_thousands
    beq show_player_score
    ldy data__planes_left
    cpy #PLANES_LEFT_MAX                // nine planes is the most the player can hold
    beq show_player_score
    iny
    sty data__planes_left
    tya
    clc
    adc #STATUS_CHAR_ZERO               // status area character for the digit 0
    sta data__status_plane_digit_char
    lda #SOUND_STEPS_EXTRA_PLANE
    sta data__extra_plane_sound_step
show_player_score:
    // Point at the first player's score, on the first line of the status area text. When the second player is up, the
    // code below points at the second line instead.
    lda #<(data__status_area_buf_list+26)
    sta ptr__score_char_lo
    lda #>(data__status_area_buf_list+26)
    sta ptr__score_char_hi
    lda data__curr_player
    beq draw_score_digits
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Writes the score into the second player's place in the status area, then the number of the current bridge farther
// left on the same line.
// Requires:
// - data__score_upper_digits, data__score_middle_digits, data__score_lower_digits: the score in packed decimal digits
// - flag__curr_bridge_hi, data__curr_bridge_lo: the bridge number in packed decimal digits
// Mutates:
// - the status area text: six score digits and four bridge number digits, leading zeros blank
// - ptr__score_char_lo, ptr__score_char_hi: start of the second player's score in the status area text
// - flag__was_digit_drawn: 0; the cell is also idx__hit_object_type, whose type 0 is worth no points
// Notes:
// - Only the place of the score is chosen here. The code that follows writes the digits and is shared with
//   add_points_to_score, which enters it with the first player's place when the first player is up.
// - The place is on the second line of the status area text, the same six characters that otherwise hold the high
//   score.
// - While the digits are written, flag__was_digit_drawn holds the last character written: a digit's character code has
//   bit 7 set, a blank does not, so a zero is blank until a digit has been written.
// - A score of zero leaves all six places blank. The 0 behind them, the units digit, belongs to the layout of the
//   status area and never changes.
//----------------------------------------------------------------------------------------------------------------------
draw_second_player_score:
    lda #<(data__status_area_buf_list+66)
    sta ptr__score_char_lo
    lda #>(data__status_area_buf_list+66)
    sta ptr__score_char_hi
draw_score_digits:
    ldy #$00
    ldx #$00
    stx flag__was_digit_drawn           // no digit written yet, so zeros stay blank
next_score_byte:
    lda data__score_upper_digits,x      // X from $00 up to $02, 3 passes
    pha
    lsr
    lsr
    lsr
    lsr
    bne make_score_high_digit
    bit flag__was_digit_drawn
    bpl put_score_high_digit
make_score_high_digit:
    clc
    adc #STATUS_CHAR_ZERO
put_score_high_digit:
    sta (ptr__score_char_lo),y
    sta flag__was_digit_drawn
    iny
    pla
    and #$0F
    bne make_score_low_digit
    bit flag__was_digit_drawn
    bpl put_score_low_digit
make_score_low_digit:
    clc
    adc #STATUS_CHAR_ZERO
put_score_low_digit:
    sta (ptr__score_char_lo),y
    sta flag__was_digit_drawn
    iny
    inx
    cpx #SCORE_BYTES
    bcc next_score_byte
    // The bridge number, two bytes of two digits, is written the same way.
    ldy #$00
    ldx #$00
    stx flag__was_digit_drawn           // no digit written yet, so zeros stay blank
next_bridge_number_byte:
    lda flag__curr_bridge_hi,x
    pha
    lsr
    lsr
    lsr
    lsr
    and #$0F
    bne make_bridge_number_high_digit
    bit flag__was_digit_drawn
    bpl put_bridge_number_high_digit
make_bridge_number_high_digit:
    clc
    adc #STATUS_CHAR_ZERO
put_bridge_number_high_digit:
    sta data__status_area_buf_list+46,y
    sta flag__was_digit_drawn
    pla
    and #$0F
    bne make_bridge_number_low_digit
    bit flag__was_digit_drawn
    bpl put_bridge_number_low_digit
make_bridge_number_low_digit:
    clc
    adc #STATUS_CHAR_ZERO
put_bridge_number_low_digit:
    sta data__status_area_buf_list+47,y
    sta flag__was_digit_drawn
    iny
    iny
    inx
    cpx #BRIDGE_COUNT_BYTES
    bcc next_bridge_number_byte
    lda #$00
    sta flag__was_digit_drawn           // also clears idx__hit_object_type: type 0 is worth no points
    rts

//----------------------------------------------------------------------------------------------------------------------
// Writes the high score kept for the selected option into the HI line of the status area.
// Requires:
// - data__selected_option: the selected option, counted from 0
// Mutates:
// - A: 0
// - Y: 6, the number of digits written
// - X: index just past the score that was read
// - the status area text: six digits, leading zeros blank
// - flag__was_digit_drawn: 0; the cell is also idx__hit_object_type, whose type 0 is worth no points
// Notes:
// - Options are taken in pairs that share one high score: the lowest bit of the option number is dropped. Each score
//   has four bytes in the table, of which the first three are shown.
// - The score is packed decimal, two digits to a byte, highest digits first.
// - Leading zeros are left blank. The last character written, kept in flag__was_digit_drawn, doubles as the test: a
//   digit's character code has bit 7 set, a blank does not. A score of zero therefore leaves all six places blank.
//----------------------------------------------------------------------------------------------------------------------
draw_high_score:
    lda data__selected_option
    and #GAME_OPTION_PAIR_BITS          // both options of a pair share one high score
    asl                                 // four bytes per high score
    tax
    ldy #$00
    sty flag__was_digit_drawn           // no digit written yet, so zeros stay blank
draw_high_score_byte:
    // Three bytes, two digits each: the high digit first, then the low one. A zero is written as a blank until a digit
    // has been written.
    lda data__high_score_list,x
    pha
    lsr
    lsr
    lsr
    lsr
    bne make_high_score_left_digit
    bit flag__was_digit_drawn
    bpl write_high_score_left_digit
make_high_score_left_digit:
    clc
    adc #STATUS_CHAR_ZERO               // digit characters start at code $C0
write_high_score_left_digit:
    sta data__status_area_buf_list+66,y
    sta flag__was_digit_drawn
    iny
    pla
    and #$0F
    bne make_high_score_right_digit
    bit flag__was_digit_drawn
    bpl write_high_score_right_digit
make_high_score_right_digit:
    clc
    adc #STATUS_CHAR_ZERO
write_high_score_right_digit:
    sta data__status_area_buf_list+66,y
    sta flag__was_digit_drawn
    inx
    iny
    cpy #SCORE_BYTES * 2
    bcc draw_high_score_byte
    lda #$00
    sta flag__was_digit_drawn           // also clears idx__hit_object_type: type 0 is worth no points
    rts

//----------------------------------------------------------------------------------------------------------------------
// Records a player's score as the high score of the selected option when it is at least as high as the one kept there.
// Requires:
// - A: zero page address of the score, three decimal bytes with the highest digits first
// - data__selected_option: the selected option, counted from 0
// Mutates:
// - the high score table: the selected option's entry, when the score is not lower
// - the 16 checksums stored after the table: worked out again whenever an entry is written
// - param__high_score_checksum_mask: 0 after a score is recorded
// Notes:
// - Each pair of options shares one high score, so the table has four entries. They lie four bytes apart and use three
//   bytes each.
// - The main program calls this twice in a row, once for each player's score.
// - An equal score is written too, which leaves the entry as it was.
//----------------------------------------------------------------------------------------------------------------------
record_high_score:
    sta ptr__player_score_lo
    lda #$00
    sta ptr__player_score_hi            // the player's score is in zero page
    lda #>data__high_score_list
    sta ptr__high_score_hi              // memory page of the high score table
    lda data__selected_option
    and #GAME_OPTION_PAIR_BITS          // options come in pairs that share an entry: drop the low bit
    asl                                 // pair number times 4, the distance between entries
    adc #$00
    sta ptr__high_score_lo
    ldy #$00
compare_score_byte:
    // Compare the two scores from the highest digits down; the first byte that differs decides.
    lda (ptr__player_score_lo),y
    cmp (ptr__high_score_lo),y
    bcc leave_high_score                // lower than the high score: nothing to record
    bne replace_high_score
    iny
    cpy #SCORE_BYTES
    bcc compare_score_byte
replace_high_score:
    ldy #SCORE_BYTES - 1
copy_score_byte:
    lda (ptr__player_score_lo),y        // Y from $02 down to $00, 3 passes
    sta (ptr__high_score_lo),y
    dey
    bpl copy_score_byte
    // The table has changed, so store all 16 of its checksums again. Without this the check made before play would find
    // a difference and clear the table.
    ldy #HIGH_SCORE_CHECKSUM_COUNT - 1
store_table_checksum:
    sty param__high_score_checksum_mask  // Y from $0F down to $00, 16 passes
    jsr calc_high_score_checksum
    sta data__high_score_checksum_list,y
    dey
    bpl store_table_checksum
leave_high_score:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Works out one checksum byte over the 15 bytes of the high score table.
// Requires:
// - param__high_score_checksum_mask: the number of the checksum wanted, 0 to 15, mixed into every step of the sum
// Preserves:
// - Y: the callers' checksum number
// Mutates:
// - A: the checksum
// - X: $FF
// Notes:
// - Each mask gives its own checksum of the same bytes; the callers keep the 16 results in a list after the table.
// - Before play the results are compared with the stored list, and the table is cleared when one differs.
//   record_high_score stores fresh ones.
// - The carry is cleared once only, so a carry out of one addition goes into the next.
//----------------------------------------------------------------------------------------------------------------------
calc_high_score_checksum:
    lda #$00
    ldx #HIGH_SCORE_TABLE_BYTES - 1
    clc
add_high_score_byte:
    adc data__high_score_list,x         // X from $0E down to $00, 15 passes
    eor param__high_score_checksum_mask  // the mask makes each checksum of the same table differ
    dex
    bpl add_high_score_byte
    rts

.segment Score3

//----------------------------------------------------------------------------------------------------------------------
// Points for a hit, two decimal digits that count tens of points. The index is idx__hit_object_type.
// - 0 to 6: no points
// - 7: enemy jet, 100
// - 8 and 9: helicopter, 60
// - 10 and 11: helicopter gunner, 150
// - 12: balloon, 60
// - 13: battleship, 30
// - 14: bridge, 500
// - 15: fuel depot, 80
// - 16: bridge with the tank on it, 750
//----------------------------------------------------------------------------------------------------------------------
data__object_points_list:
    .byte 0, 0, 0, 0, 0, 0, 0
    .byte hit_points(100)
    .byte hit_points(60), hit_points(60)
    .byte hit_points(150), hit_points(150)
    .byte hit_points(60)
    .byte hit_points(30)
    .byte hit_points(500)
    .byte hit_points(80)
    .byte hit_points(750)
