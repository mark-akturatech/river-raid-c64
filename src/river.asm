#importonce
.filenamespace river
//----------------------------------------------------------------------------------------------------------------------
// Building the river
// Plans the course of the river line by line from the random bits and draws each line, with its banks, water, island
// and scenery, into the character graphics.
//----------------------------------------------------------------------------------------------------------------------

.segment River1

//----------------------------------------------------------------------------------------------------------------------
// Addresses of the scenery shapes, low byte first, one for each width from 3 to 10 characters. plan_next_river_line
// reads an entry with twice the width as the index, from a base six bytes before the table. Widths 6 and 7 share a
// shape, and so do widths 8 and 9.
//----------------------------------------------------------------------------------------------------------------------
ptr__scenery_shape_list:
    .word data__scenery_shape_width_3
    .word data__scenery_shape_width_4
    .word data__scenery_shape_width_5
    .word data__scenery_shape_width_6
    .word data__scenery_shape_width_6
    .word data__scenery_shape_width_8
    .word data__scenery_shape_width_8
    .word data__scenery_shape_width_10

.segment River2

//----------------------------------------------------------------------------------------------------------------------
// Clears the character graphics of the five river blocks and the 12 object slots, so that play starts with an empty
// river.
// Mutates:
// - The graphics of the five river blocks: the 1280 bytes of each are zero
// - data__object_image_list, data__object_kind_list: zero in all 12 slots
// - data__object_y_pos_list: 224 in all 12 slots
// - state__jet_sprite_shape: 64, the empty shape
// - data__missile_y_pos: zero, no missile is flying
// Notes:
// - The blocks start 2048 bytes apart, the size of one character set, and use 160 characters each. The 768 bytes
//   between the end of one and the start of the next are left alone.
//----------------------------------------------------------------------------------------------------------------------
clear_playfield:
    lda #SHAPE_EMPTY
    sta state__jet_sprite_shape
    lda #>data__river_block_char_gfx_list  // high byte of the graphics of river block 1
    sta ptr__playfield_buf_hi
    lda #<data__river_block_char_gfx_list
    sta data__missile_y_pos
    sta ptr__playfield_buf_lo
    tay
clear_playfield_buffer:
    ldx #RIVER_BLOCK_GFX_PAGES          // 256-byte pages to clear in each buffer
clear_playfield_byte:
    sta (ptr__playfield_buf_lo),y       // X from $05 down to $01, 5 passes
    iny
    bne clear_playfield_byte
    inc ptr__playfield_buf_hi
    dex
    bne clear_playfield_byte
    inc ptr__playfield_buf_hi
    inc ptr__playfield_buf_hi
    inc ptr__playfield_buf_hi
    bpl clear_playfield_buffer          // bit 7 comes on once the pointer is past the fifth block
    // Empty the 12 object slots that sprites 6 and 7 are loaded from.
    ldy #OBJECT_SLOT_COUNT - 1
clear_object_slot:
    lda #OBJECT_NONE                    // Y from $0B down to $00, 12 passes
    sta data__object_image_list,y       // fills 12 bytes at data__object_image_list with OBJECT_NONE
    sta data__object_kind_list,y        // fills 12 bytes at data__object_kind_list with OBJECT_NONE
    lda #Y_POS_EMPTY_SLOT               // vertical position 224, below the split at line 211
    sta data__object_y_pos_list,y       // fills 12 bytes at data__object_y_pos_list with Y_POS_EMPTY_SLOT
    dey
    bpl clear_object_slot
return_from_clear_playfield:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Character set bits of VMCSB for each river block, one byte per block. The five sets lie 2 KB apart, the first at
// +$1800 in the VIC bank.
// Indexed by the river block number, 1 to 5, so the code reads from one byte before the table. show_next_river_block
// combines an entry with state__river_screen.
//----------------------------------------------------------------------------------------------------------------------
data__river_block_charset_bits_list:
    .byte charset_bits(data__river_block_char_gfx_list)
    .byte charset_bits(data__river_block_char_gfx_list+$0800)
    .byte charset_bits(data__river_block_char_gfx_list+$1000)
    .byte charset_bits(data__river_block_char_gfx_list+$1800)
    .byte charset_bits(data__river_block_char_gfx_list+$2000)

//----------------------------------------------------------------------------------------------------------------------
// High byte of the address of each river block's character graphics, one byte per block. The blocks lie 2 KB apart, the
// size of one character set.
// Indexed by the river block number, 1 to 5, so the code reads from one byte before the table. draw_river_line and
// clear_river_line_ahead take the high byte of the drawing position from it.
//----------------------------------------------------------------------------------------------------------------------
data__river_block_gfx_start_hi_list:
    .byte >data__river_block_char_gfx_list, >(data__river_block_char_gfx_list+$0800)
    .byte >(data__river_block_char_gfx_list+$1000), >(data__river_block_char_gfx_list+$1800)
    .byte >(data__river_block_char_gfx_list+$2000)

.segment River3

//----------------------------------------------------------------------------------------------------------------------
// Works out the shape of the next line of the river: where it lies, how wide the land in it is, and what scenery stands
// on that land.
// Requires:
// - state__river_section: number of the section being built
// - data__random_lo, data__random_mid: the pseudo-random value every choice is taken from
// Mutates:
// - idx__river_block_line: line within the block, 0 to 31
// - idx__river_block: number of the block being built, 1 to 5 in turn
// - data__river_left_edge_x_pos: left edge of the 128 units that the river and its land share
// - data__land_width, data__open_water_width: land on each side (or half the island), and the water left over
// - state__river_island: $00 banks, $C0 island, $40 open before an island, $80 open before banks
// - data__river_block_kind: bit 7 set in the last block of a section
// - cnt__bridge_destroyed: 0 from the first line of that last block, as its bridge has yet to be destroyed
// - data__object_bank_margin: 6 in sections 1 to 8, 0 in later ones
// - state__land_scenery: 0 for no scenery, otherwise bit 7 picks the side
// - ptr__scenery_line_lo, data__scenery_width, data__scenery_height, data__scenery_col: the scenery chosen for the
//   block
// Notes:
// - A block is 32 lines, a stretch is two blocks with one land width as its goal, and a section is 16 stretches.
// - Every section, odd or even, ends with a stretch in which the land grows or shrinks to 54 on each side, which leaves
//   a narrow river.
// - Before that last stretch, odd sections have a land width goal of 28 and only wander sideways, while even sections
//   change width and can split around an island. The first stretch of an odd section brings the land back from 54 to
//   28.
// - In the first block of an odd section's last stretch the river is also steered to the middle.
// - Banks never turn into an island directly: one stretch first shrinks the land to nothing, and the new shape grows
//   from there.
// - The last block of a section is the one with the bridge. It moves sideways by a fixed table, not at random, and
//   another table draws bands of cyan across its green banks.
// - The river turns back when its land would come too near the object that is coming in. A wide object was most likely
//   meant to get 8 units more room on its right side, but the table of wide kinds is read with the slot number, which
//   is always below 12, so every object counts as narrow.
// - The random value moves on once a line, except after the first line of that last block, so the same start value
//   gives the same river.
//----------------------------------------------------------------------------------------------------------------------
plan_next_river_line:
    ldy #$00
    lda state__river_section
    cmp #SECTION_OBJECT_MARGIN_ENDS
    bcs store_object_margin
    ldy #EARLY_OBJECT_BANK_MARGIN       // sections 1 to 8: more room around an object, and less land
store_object_margin:
    sty data__object_bank_margin
    inc idx__river_block_line
    lda idx__river_block_line
    cmp #RIVER_BLOCK_LINES              // 32 lines to a river block
    bcs start_river_block
    bit data__river_block_kind
    bpl step_random_for_line
    bmi continue_river_line             // always taken
start_river_block:
    // A new block of 32 lines begins. Every second block starts a new stretch; the second block of a section's last
    // stretch is the special one that ends the section.
    ldx idx__river_block
    inx
    cpx #RIVER_BLOCK_COUNT + 1
    bcc reset_block_state
    ldx #$01
reset_block_state:
    stx idx__river_block
    ldx #$00
    stx idx__river_block_line
    stx state__land_scenery
    stx flag__is_river_moving_to_middle
    lda data__river_block_kind
    and #BLOCK_ENDS_EVEN_SECTION
    ora #BLOCK_IS_ORDINARY              // ordinary block; bit 2 stays as the last section end left it
    sta data__river_block_kind
    ldx data__target_land_columns
    stx data__prev_land_columns
    dec cnt__stretch_blocks_left
    beq start_river_stretch
    ldx cnt__section_stretches_left
    dex
    bne step_random_for_line
    stx cnt__bridge_destroyed
    lda state__river_section
    lsr
    lda #BLOCK_HAS_BRIDGE
    bcs mark_section_end_block
    lda #BLOCK_HAS_BRIDGE | BLOCK_ENDS_EVEN_SECTION  // bit 2 marks the end of an even section
mark_section_end_block:
    sta data__river_block_kind
step_random_for_line:
    jsr step_random_bits
continue_river_line:
    jmp step_land_width
start_river_stretch:
    dec cnt__section_stretches_left
    bne choose_stretch_shape
    jsr start_next_river_section
    ldx #STRETCHES_PER_SECTION
    stx cnt__section_stretches_left     // 16 stretches of two blocks to a section
choose_stretch_shape:
    jsr step_random_bits
    ldx cnt__section_stretches_left
    dex
    bne choose_land_size
    // The last stretch of every section, odd or even, has banks and a land width goal of 54, so the river narrows. The
    // river of an odd section wanders farther from the middle than that of an even one, so there it is also steered
    // back to the middle.
    stx state__river_island
    lda #LAND_COLUMNS_SECTION_END       // 13 columns, the land width goal of 54 rounded down
    sta data__target_land_columns
    lda state__river_section
    lsr
    bcc narrow_river_for_section_end
    dec flag__is_river_moving_to_middle
narrow_river_for_section_end:
    lda #LAND_WIDTH_SECTION_END         // land of 54 on each side leaves 20 of the 128 units as water
    bne start_width_change              // always taken
choose_land_size:
    // Choose the land for any stretch but the last. Odd sections always take the same size. Even sections pick a random
    // size or change between banks and island, always by way of a stretch with no land at all. The limit for a random
    // size is 8 in sections 1 to 8, 14 up to section 19 and 15 from section 20, one less for an island in the later
    // two.
    lda state__river_section
    lsr
    lda #LAND_COLUMNS_ODD_SECTION       // odd section before its last stretch: size 7, a land width of 28
    bcs store_land_size
    lda state__river_island
    dex
    bne check_shape_change              // next to last stretch: an island must open now
    cmp #RIVER_HAS_ISLAND
    beq open_river_fully
    bne return_to_banks                 // always taken
check_shape_change:
    asl
    eor state__river_island             // bits 7 and 6 differ while the river is open between two shapes
    bmi finish_shape_change
    lda data__random_lo
    and #CHANCE_BITS_SHAPE_CHANGE       // one time in four the shape changes, otherwise only the width
    bne pick_random_land_size
open_river_fully:
    lda state__river_island
    and #RIVER_OPEN_BEFORE_BANKS
    bne store_open_shape
    ora #RIVER_OPEN_BEFORE_ISLAND
store_open_shape:
    sta state__river_island
    lda #$00
    beq store_land_size                 // always taken
finish_shape_change:
    lda #RIVER_HAS_ISLAND
    bit state__river_island
    bvs store_new_shape
return_to_banks:
    lda #RIVER_HAS_BANKS
store_new_shape:
    sta state__river_island
pick_random_land_size:
    ldy #LAND_COLUMNS_LARGEST
    lda data__random_lo
    and #$0F
    cmp #LAND_COLUMNS_SMALLEST
    bcs limit_island_size
    adc #LAND_COLUMNS_SMALLEST          // carry is clear: sizes 0 and 1 become 2 and 3
limit_island_size:
    bit state__river_island
    bpl limit_size_by_section
    dey
limit_size_by_section:
    ldx state__river_section
    cpx #SECTION_RIVER_FULL_RANGE
    bcs limit_size_in_early_sections
    dey
limit_size_in_early_sections:
    ldx data__object_bank_margin
    beq cap_land_size
    ldy #LAND_COLUMNS_EARLY_LARGEST
cap_land_size:
    sty temp__land_columns_max
    cmp temp__land_columns_max
    bcc store_land_size
    lda temp__land_columns_max
store_land_size:
    sta data__target_land_columns
    asl
    asl
start_width_change:
    ldy #STRETCH_BLOCKS
    sty cnt__stretch_blocks_left        // a stretch is two blocks
    sta data__target_land_width
    sec
    sbc data__land_width
    beq step_land_width
    bcc choose_width_step_down
    cmp #RIVER_BLOCK_LINES
    lda #LAND_STEP_GROW
    bne store_width_step                // always taken
choose_width_step_down:
    cmp #256 - RIVER_BLOCK_LINES
    lda #LAND_STEP_SHRINK
store_width_step:
    adc #<data__river_edge_pattern_list  // carry makes it 2 a line up, or 1 a line down, to fit in 32 lines
    sta data__land_width_step
step_land_width:
    // Move the land width one step towards its goal, and stop once it is there.
    lda data__land_width_step
    beq move_river_sideways
    bpl check_width_step_up
    lda data__target_land_width
    cmp data__land_width
    bcs end_width_change
    bcc apply_width_step                // always taken
check_width_step_up:
    lda data__land_width
    cmp data__target_land_width
    bcc apply_width_step
end_width_change:
    lda #$00
    sta data__land_width_step
    beq move_river_sideways             // always taken
apply_width_step:
    lda data__land_width
    clc
    adc data__land_width_step
    sta data__land_width
    lda data__open_water_width
    sec                                 // land grows on both sides, so the water loses twice the step
    sbc data__land_width_step
    sec
    sbc data__land_width_step
    sta data__open_water_width
move_river_sideways:
    bit data__river_block_kind
    bpl move_river_to_middle
    lda #$00
    sta state__river_drift
    ldx idx__river_block_line
    lda data__bank_variant_line_list,x
    sta cnt__bank_variant_lines
    lda data__river_left_edge_step_list,x
    clc
    adc data__river_left_edge_x_pos
    tax
use_new_left_edge:
    jmp store_left_edge
move_river_to_middle:
    lda flag__is_river_moving_to_middle
    beq choose_edge_limits
    ldx data__river_left_edge_x_pos
    cpx #LEFT_EDGE_STEERED_MIN
    bcs check_river_too_far_right
    inx
    bne use_new_left_edge
check_river_too_far_right:
    cpx #LEFT_EDGE_MIDDLE_MAX + 1
    bcc choose_edge_limits
    dex
    bne use_new_left_edge
choose_edge_limits:
    // Limits for the left edge: 28 and 36 in sections 1 and 2, and 25 and 40 from section 3. Odd sections widen them to
    // 13 and 52 from section 11, and to 1 and 64 from section 21, except while the river is steered to the middle. In
    // these wider ones, a side with scenery on it keeps the limit of 25 or 40, so there is enough land to hold it.
    ldx #LEFT_EDGE_FULL_MIN
    ldy #LEFT_EDGE_FULL_MAX
    lda state__river_section
    cmp #SECTION_RIVER_MIDDLE_LIMITS
    bcs choose_limits_by_section
    ldx #LEFT_EDGE_EARLY_MIN
    ldy #LEFT_EDGE_EARLY_MAX
    bne store_edge_limits               // always taken
choose_limits_by_section:
    lsr
    bcc use_middle_limits
    lda flag__is_river_moving_to_middle
    bne use_middle_limits
    lda state__river_section
    cmp #SECTION_RIVER_WIDE_LIMITS      // only odd sections come here, so from section 11
    bcs choose_wide_limits
use_middle_limits:
    ldy #LEFT_EDGE_MIDDLE_MAX
    bne raise_left_limit                // always taken
choose_wide_limits:
    cmp #SECTION_RIVER_FULL_RANGE
    bcs keep_room_for_scenery
    ldx #LEFT_EDGE_WIDE_MIN
    ldy #LEFT_EDGE_WIDE_MAX
keep_room_for_scenery:
    lda state__land_scenery
    beq store_edge_limits
    bmi raise_left_limit
    ldy #LEFT_EDGE_MIDDLE_MAX
    bne store_edge_limits               // always taken
raise_left_limit:
    ldx #LEFT_EDGE_MIDDLE_MIN
store_edge_limits:
    stx state__river_left_edge_min
    sty state__river_left_edge_max
    // Wander sideways. A river with no drift takes one at random, left or right, and moves at once. For a river that
    // drifts, eight of the 16 random values leave it where it is, one turns it around, and the others move it one unit
    // the way it was going. One of those, 15, also keeps the river still when this block or the one before has the
    // largest land: size 15, or 14 for an island.
    lda data__random_mid
    and #DRIFT_RANDOM_VALUES - 1
    ldy state__river_drift
    bne choose_random_move
    cmp #DRIFT_RANDOM_VALUES / 2
    lda #DRIFT_RIGHT
    bcs start_river_moving
    lda #DRIFT_LEFT
start_river_moving:
    sta state__river_drift
    jmp check_river_move
choose_random_move:
    cmp #DRIFT_RANDOM_MOVES
    bcs check_random_turn
keep_left_edge:
    jmp choose_block_scenery
check_random_turn:
    cmp #DRIFT_RANDOM_TURNS
    bne check_largest_land
    lda state__river_drift
    eor #DRIFT_LEFT ^ DRIFT_RIGHT       // turns 1 into -1 and back
    sta state__river_drift
    bne check_river_move
check_largest_land:
    cmp #DRIFT_RANDOM_LAND_HOLDS
    bne check_river_move
    ldx #LAND_COLUMNS_LARGEST - 1
    bit state__river_island
    bpl hold_river_at_largest_land
    dex
hold_river_at_largest_land:
    cpx data__target_land_columns
    bcc keep_left_edge
    cpx data__prev_land_columns
    bcc keep_left_edge
check_river_move:
    // Before the river moves, check that the bank or island coming closer would not touch the object that is coming in
    // at the top. If it would, or if the edge is at its limit, turn around instead. The widest land of this stretch is
    // used, so the room also lasts while the land grows.
    lda data__land_width
    cmp data__target_land_width
    bcs store_max_land_width
    lda data__target_land_width
store_max_land_width:
    sta data__max_land_width
    lda #RIVER_BAND_WIDTH / 2
    sec
    sbc data__max_land_width
    asl
    sta data__min_water_width
    ldx idx__new_object_slot
    lda state__river_drift
    bpl check_move_right
    lda data__river_left_edge_x_pos
    cmp state__river_left_edge_min
    bcs check_object_on_right
    jmp turn_river_around
check_object_on_right:
    cpx #OBJECT_SLOT_COUNT
    bcs move_river_left
    lda data__object_kind_list,x
    cmp #OBJECT_HELICOPTER              // kinds 0 to 7 do not hold the river back
    bcc move_river_left
    lda data__river_left_edge_x_pos
    bit state__river_island
    bpl use_right_bank
    bit data__object_side
    bpl use_island_left_side
    adc #RIVER_BAND_WIDTH - 1           // carry is set: the right bank, 128 from the left edge
    bne get_object_right_side
use_island_left_side:
    lda data__min_water_width
    lsr
    clc
    adc data__river_left_edge_x_pos
    bne get_object_right_side
use_right_bank:
    clc
    adc data__min_water_width
    clc
    adc data__max_land_width
get_object_right_side:
    sta data__curr_river_edge_x_pos
    lda data__object_x_pos_list,x
    clc
    adc #SPRITE_X_TO_RIGHT_SIDE
    clc
    adc data__object_bank_margin
    ldy common.flag__is_object_double_width_list,x  // X is the slot, 0 to 11, not the kind: always 0
    beq compare_object_right_side
    clc
    adc #WIDE_OBJECT_EXTRA_WIDTH
compare_object_right_side:
    cmp data__curr_river_edge_x_pos
    bcs turn_river_around
move_river_left:
    ldx data__river_left_edge_x_pos
    dex
    jmp store_left_edge
check_move_right:
    lda data__river_left_edge_x_pos
    cmp state__river_left_edge_max
    bcs turn_river_around
    cpx #OBJECT_SLOT_COUNT
    bcs move_river_right
    lda data__object_kind_list,x
    cmp #OBJECT_HELICOPTER              // kinds 0 to 7 do not hold the river back
    bcc move_river_right
    lda data__river_left_edge_x_pos
    bit state__river_island
    bpl use_left_bank
    bit data__object_side
    bpl compare_object_left_side
    adc #RIVER_BAND_WIDTH / 2 - 1       // carry is set: the middle, then half the island on top
    adc data__max_land_width
    bne compare_object_left_side
use_left_bank:
    clc
    adc data__max_land_width
compare_object_left_side:
    clc
    adc #OBJECT_BANK_CLEARANCE
    sta data__curr_river_edge_x_pos
    lda data__object_x_pos_list,x
    clc
    adc #RIVER_TO_SPRITE_X
    sec
    sbc data__object_bank_margin
    cmp data__curr_river_edge_x_pos
    bcs move_river_right
turn_river_around:
    lda state__river_drift
    eor #DRIFT_LEFT ^ DRIFT_RIGHT
    sta state__river_drift
    bne choose_block_scenery
move_river_right:
    ldx data__river_left_edge_x_pos
    inx
store_left_edge:
    stx data__river_left_edge_x_pos
choose_block_scenery:
    // On the first line of an ordinary block, choose the scenery. Odd sections take one of eight entries at random;
    // even sections take the entry that goes with the size of the land, and none where the land is too small.
    bit data__river_block_kind
    bmi check_right_bank_scenery_col
    lda idx__river_block_line
    bne check_right_bank_scenery_col
    lda data__random_mid
    and #CHANCE_BITS_SCENERY            // half of the blocks try for scenery
    beq check_right_bank_scenery_col
    lda state__river_section
    lsr
    bcc choose_scenery_by_land_size
    lda data__random_lo
    and #RANDOM_ENTRY_BITS
    tax
    lda data__random_scenery_col_list,x
    bpl store_scenery
choose_scenery_by_land_size:
    ldx data__target_land_columns
    cpx data__prev_land_columns
    bcc check_scenery_fits
    ldx data__prev_land_columns         // the smaller size, so the scenery fits at both ends of the block
check_scenery_fits:
    cpx #SCENERY_MIN_BANK_COLUMNS
    bcc check_right_bank_scenery_col
    bit state__river_island
    bpl get_scenery_col
    cpx #SCENERY_MIN_ISLAND_COLUMNS
    bcc check_right_bank_scenery_col
    txa
    adc #SCENERY_ISLAND_ENTRIES - 1     // carry is set: 11 entries on, the part of the table for islands
    tax
get_scenery_col:
    lda data__land_scenery_col_list,x
store_scenery:
    sta data__scenery_col
    lda data__scenery_width_list,x
    sta data__scenery_width
    tax                                 // the width also picks the shape's height and picture
    lda river_objects.data__random_object_kind_list+5,x  // widths start at 3: the first height is 3 bytes on
    sta data__scenery_height
    ldy data__river_left_edge_x_pos
    lda data__random_mid
    and #SCENERY_ON_LEFT_BANK
    bmi check_other_side_room
    cpy #LEFT_EDGE_MIDDLE_MAX + 1
    bcc store_scenery_side
    bcs switch_scenery_side             // always taken
check_other_side_room:
    cpy #LEFT_EDGE_STEERED_MIN
    bcs store_scenery_side
switch_scenery_side:
    eor #SCENERY_ON_LEFT_BANK           // too little land on this side: use the other one
store_scenery_side:
    clc
    adc #$01
    sta state__land_scenery
    txa
    asl
    tax
    lda ptr__scenery_shape_list-6,x     // widths start at 3: the first pointer is 6 bytes on
    sta ptr__scenery_line_lo
    lda ptr__scenery_shape_list-5,x
    sta ptr__scenery_line_hi
check_right_bank_scenery_col:
    lda state__land_scenery
    beq finish_river_line
    bmi finish_river_line
    lda data__scenery_col
    bne finish_river_line
    sta state__land_scenery
finish_river_line:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Draws one pixel line of the river, with its banks, its water and any island, into the character graphics of the river
// block being built.
// Requires:
// - idx__river_block: river block being built, which selects its page of character graphics
// - idx__river_block_line: line of the block to draw, 0 to 31, counted from the bottom up
// - state__river_island: bit 7 set when an island divides the river
// - data__river_left_edge_x_pos: planned position of the left bank's edge, in pixel pairs, 16 more than its place on
//   the line
// - data__open_water_width: width of the open water in pixel pairs, both channels together when the river is divided
// - data__land_width: half the island's width in a divided river, otherwise the extra width of the left bank
// - state__land_scenery: 0 for no scenery, bit 7 set for the left bank, any other value for the right bank; in a
//   divided river any value but 0 puts it on the island
// - data__scenery_height: number of lines the scenery takes, from the bottom of the block
// - data__scenery_col: for the left bank and the island, character columns from the left side of the screen to the
//   scenery; for the right bank, one more than the columns of bank left between the scenery and the right side
// - data__scenery_width: width of the scenery in character columns
// - ptr__scenery_line_lo: the line of the scenery shape to draw
// - cnt__bank_variant_lines: not 0 for bank in pixel color 3 on this line, 0 for bank in pixel color 2
// Mutates:
// - cnt__bank_variant_lines: one lower, unless it was 0 already
// - ptr__scenery_line_lo: moved on to the shape's next line when scenery was drawn
// - data__river_edge_x_pos_list: on lines 0 and 16 of the block, the limits of the two or four edges drawn; the second
//   pair is 0 when there is no island
// Notes:
// - A block is 32 lines: four character rows of 40 characters, each character with its own 8 bytes of graphics.
// - Positions are in pixel pairs, four to a character. A position divided by 4 gives the character, and the 2 bits left
//   over select one of four edge patterns, so an edge can lie on any pixel pair.
// - An edge pattern is two bytes, for two neighboring characters. Each of the four places has a pair with land on the
//   left, then one with land on the right; the same eight pairs with land in pixel color 3 follow 16 bytes on.
// - An island less than 12 pixel pairs wide is not drawn: its width is added to the water. One of 12 or 14 is drawn
//   whole in pixel color 3, and only a wider one is filled as bank and can carry scenery.
// - The bank color is a choice for one line, not a count of lines: only zero or not zero matters here.
//   plan_next_river_line loads it on every line of a section's last block, from a table with an entry of 0 or 9 for
//   each line, so a line with 9 can be followed at once by one with 0. In all other blocks it is not loaded. The
//   table's last ten entries are 0, so the last block leaves it at 0.
//----------------------------------------------------------------------------------------------------------------------
draw_river_line:
    lda #>data__river_edge_pattern_list  // the patterns of the byte pairs that hold an edge
    sta ptr__river_pattern_hi
    lda #<data__river_edge_pattern_list
    sta ptr__river_pattern_lo
    // Find the line's first byte. The block's four character rows are 320 bytes apart, and the lines are drawn from the
    // bottom of the block to its top.
    ldx idx__river_block
    lda data__river_block_gfx_start_hi_list-1,x  // high byte of the graphics that belong to this block
    sta ptr__drawing_pos_hi
    lda idx__river_block_line
    cmp #CHAR_PIXEL_LINES * 3
    bcc check_second_char_row
    ldx #$00                            // lines 24-31: top character row of the block
    ldy #$00
    beq calc_line_addr                  // always taken
check_second_char_row:
    cmp #CHAR_PIXEL_LINES * 2
    bcc check_third_char_row
    ldx #<(SCREEN_COLUMNS * CHAR_PIXEL_LINES)  // +$0140: one row of 40 characters further on
    ldy #>(SCREEN_COLUMNS * CHAR_PIXEL_LINES)
    bne calc_line_addr                  // always taken
check_third_char_row:
    cmp #CHAR_PIXEL_LINES
    bcc use_bottom_char_row
    ldx #<(SCREEN_COLUMNS * CHAR_PIXEL_LINES * 2)
    ldy #>(SCREEN_COLUMNS * CHAR_PIXEL_LINES * 2)
    bne calc_line_addr                  // always taken
use_bottom_char_row:
    ldx #<(SCREEN_COLUMNS * CHAR_PIXEL_LINES * 3)
    ldy #>(SCREEN_COLUMNS * CHAR_PIXEL_LINES * 3)
calc_line_addr:
    stx ptr__drawing_pos_lo
    tya
    clc
    adc ptr__drawing_pos_hi
    sta ptr__drawing_pos_hi
    lda idx__river_block_line
    eor #CHAR_PIXEL_LINES - 1           // line 0 is the bottom one, so the byte in the character counts down
    and #CHAR_PIXEL_LINES - 1
    clc
    adc ptr__drawing_pos_lo
    sta ptr__drawing_pos_lo
    ldx #$00
    stx cnt__river_line_char
    ldx #EDGES_NOT_RECORDED             // negative: the edges of this line are not recorded
    lda idx__river_block_line
    and #RIVER_BLOCK_LINES / 2 - 1
    bne start_edge_list
    ldx #$00
    stx flag__island_right_edge_x_pos   // third and fourth edge, which only an island gives
    stx data__right_channel_edge_x_pos
start_edge_list:
    stx idx__river_edge
    // Left bank, with its scenery if there is any on this line, then its edge.
    lda data__river_left_edge_x_pos
    sec
    sbc #RIVER_TO_SCREEN_X
    bit state__river_island
    bmi draw_left_bank
    clc
    adc data__land_width                // undivided river: the land width goes to the left bank
draw_left_bank:
    tax
    lsr
    lsr
    tay
    dey                                 // whole characters of bank before the two that hold the edge
    bit state__river_island
    bmi finish_left_bank
    lda state__land_scenery
    bpl finish_left_bank
    lda idx__river_block_line
    cmp data__scenery_height
    bcs finish_left_bank
    tya
    pha
    ldy data__scenery_col
    jsr draw_river_bank_run
    jsr draw_scenery_line
    pla
    sec
    sbc data__scenery_width
    sbc data__scenery_col
    tay
finish_left_bank:
    jsr draw_river_bank_run
    jsr draw_byte_pair_variant
    jsr record_river_edge
    lda data__open_water_width
    bit state__river_island
    bpl draw_last_channel
    ldy data__land_width
    cpy #LAND_WIDTH_ISLAND_DRAWN        // island still too narrow to draw: leave it as water
    bcs draw_left_channel
    adc data__land_width
    adc data__land_width
    jmp draw_last_channel
draw_left_channel:
    // Divided river: the left channel, the island's left edge, the island and its right edge. The right channel is
    // drawn by the code that draws the water of an undivided river.
    stx data__curr_river_edge_x_pos
    lsr                                 // half of the water lies left of the island
    clc
    adc data__curr_river_edge_x_pos
    tax
    lsr
    lsr
    sec
    sbc cnt__river_line_char
    tay
    jsr draw_river_water_run
    adc #EDGE_PATTERN_LAND_ON_RIGHT     // +2: the pattern pair with water on the left, land on the right
    ldy data__land_width
    cpy #LAND_WIDTH_ISLAND_FILLED
    bcs draw_island_left_edge
    adc #EDGE_PATTERN_CYAN_LAND         // +16: the same edge with its land in pixel color 3
draw_island_left_edge:
    jsr draw_byte_pair
    jsr record_river_edge
    stx data__curr_river_edge_x_pos
    lda data__land_width
    asl                                 // the island is twice the land width
    adc data__curr_river_edge_x_pos
    tax
    lsr
    lsr
    sec
    sbc cnt__river_line_char
    tay
    dey
    lda data__land_width
    cmp #LAND_WIDTH_ISLAND_FILLED
    bcs fill_wide_island
    jsr fill_char_run_with_color_3
    clc
    adc #EDGE_PATTERN_CYAN_LAND
    bne draw_island_right_edge          // always taken
fill_wide_island:
    lda state__land_scenery
    beq finish_wide_island
    lda idx__river_block_line
    cmp data__scenery_height
    bcs finish_wide_island
    lda data__scenery_col
    sec
    sbc cnt__river_line_char
    sta data__curr_river_edge_x_pos     // not an edge here: columns of land left of the scenery
    tya
    sec
    sbc data__curr_river_edge_x_pos
    sbc data__scenery_width
    pha
    ldy data__curr_river_edge_x_pos
    jsr draw_river_bank_run
    jsr draw_scenery_line
    pla
    tay
finish_wide_island:
    jsr draw_river_bank_run
draw_island_right_edge:
    jsr draw_byte_pair
    jsr record_river_edge
    lda data__open_water_width
    lsr
draw_last_channel:
    // The last or only channel, then the right bank up to the side of the screen.
    stx data__curr_river_edge_x_pos
    clc
    adc data__curr_river_edge_x_pos
    tax
    lsr
    lsr
    sec
    sbc cnt__river_line_char
    tay
    jsr draw_river_water_run
    adc #<data__river_edge_pattern_list+$2
    jsr draw_byte_pair_variant
    jsr record_river_edge
    lda #SCREEN_COLUMNS                 // 40 columns: the right bank takes what is left of the line
    sec
    sbc cnt__river_line_char
    tay
    bit state__river_island
    bmi finish_right_bank
    lda state__land_scenery
    beq finish_right_bank
    bmi finish_right_bank
    lda idx__river_block_line
    cmp data__scenery_height
    bcs finish_right_bank
    tya
    sec
    sbc data__scenery_col
    sbc data__scenery_width
    tay
    iny                                 // one more here, as data__scenery_col - 1 columns follow
    jsr draw_river_bank_run
    jsr draw_scenery_line
    lda data__scenery_col
    tay
    dey
finish_right_bank:
    jsr draw_river_bank_run
    lda cnt__bank_variant_lines
    beq !return+
    dec cnt__bank_variant_lines
!return:
    rts

.segment River4

//----------------------------------------------------------------------------------------------------------------------
// Draws one pixel line of a scenery shape into the line of river graphics being built, last byte first.
// Requires:
// - X: any value; it is held in temporary storage during the copy and loaded again before the return
// - ptr__scenery_line_lo: first byte of the shape's line, one byte per character column
// - data__scenery_width: width of the shape in character columns, at least 1
// - ptr__drawing_pos_lo: where the line's leftmost byte goes in the graphics
// - cnt__river_line_char: columns of this line drawn so far
// Mutates:
// - A: the new column count
// - ptr__drawing_pos_lo: moved past the shape, to the next free column of the same pixel line
// - ptr__scenery_line_lo: moved on to the shape's next line
// - cnt__river_line_char: raised by the shape's width
// Notes:
// - The destination moves 8 bytes for each byte written: a character is 8 bytes, so this is the same pixel line of the
//   next character.
// - The bytes are read from the end of the line to its start while the destination moves forward, so the byte order is
//   reversed on screen. The bits within a byte are not.
// - A river block is drawn from its bottom line up, so a shape is stored with its foot first.
//----------------------------------------------------------------------------------------------------------------------
draw_scenery_line:
    ldy data__scenery_width
    dey
    stx temp__saved_x
    ldx #$00
draw_next_shape_byte:
    lda (ptr__scenery_line_lo),y
    sta (ptr__drawing_pos_lo,x)
    lda #CHAR_GFX_BYTES                 // 8 bytes per character: same pixel line, next column
    clc
    adc ptr__drawing_pos_lo
    sta ptr__drawing_pos_lo
    bcc step_to_previous_shape_byte
    inc ptr__drawing_pos_hi
step_to_previous_shape_byte:
    dey
    bpl draw_next_shape_byte
    // Leave the source on the shape's next line, ready for the next call, and count the columns this line now has.
    lda ptr__scenery_line_lo
    clc
    adc data__scenery_width
    sta ptr__scenery_line_lo
    bcc add_shape_width_to_line
    inc ptr__scenery_line_hi
add_shape_width_to_line:
    lda data__scenery_width
    clc
    adc cnt__river_line_char
    sta cnt__river_line_char
    ldx temp__saved_x                   // the caller's X again
    rts

//----------------------------------------------------------------------------------------------------------------------
// Draws a pair of pattern bytes at the drawing position, from the pattern given or, while cnt__bank_variant_lines is
// not zero, from its variant 16 bytes further on.
// Requires:
// - A: low byte of the plain pattern's address
// - cnt__bank_variant_lines: zero for the plain pattern, anything else for the variant
// - ptr__river_pattern_hi: high byte of the pattern's address
// - ptr__drawing_pos_lo: the drawing position, low byte then high byte
// Preserves:
// - X
// Mutates:
// - ptr__river_pattern_lo: low byte of the address of the pattern drawn
// - ptr__drawing_pos_lo: 16 higher, just past the pair
// - cnt__river_line_char: 2 higher, one for each byte drawn
// Notes:
// - The variant is the same edge with its land in pixel color 3.
// - Only the low byte of the address is moved on, so a pattern and its variant must lie in the same 256-byte page.
//----------------------------------------------------------------------------------------------------------------------
draw_byte_pair_variant:
    ldy cnt__bank_variant_lines
    beq draw_byte_pair
    clc
    adc #<data__river_edge_pattern_list+$10  // the variants follow the plain patterns, 16 bytes on
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Draws two neighboring bytes of a pattern at the drawing position, eight bytes apart, and moves the position on past
// them.
// Requires:
// - A: low byte of the pattern's address
// - X: the caller's own value, handed back at the end
// - ptr__river_pattern_hi: high byte of the pattern's address
// - ptr__drawing_pos_lo: the drawing position, low byte then high byte
// Mutates:
// - ptr__river_pattern_lo: low byte of the pattern's address, as given in A
// - ptr__drawing_pos_lo: 16 higher, just past the pair
// - cnt__river_line_char: 2 higher, one for each byte drawn
// Notes:
// - The drawing position lies in the character graphics of a river block, 8 bytes to a character, so a step of 8 bytes
//   leads to the same pixel line of the next character.
//----------------------------------------------------------------------------------------------------------------------
draw_byte_pair:
    ldy #$00
    stx temp__saved_x
    ldx #$00
    sta ptr__river_pattern_lo
    lda (ptr__river_pattern_lo),y
    sta (ptr__drawing_pos_lo,x)
    clc
    lda #CHAR_GFX_BYTES
    adc ptr__drawing_pos_lo
    sta ptr__drawing_pos_lo
    bcc draw_second_byte
    inc ptr__drawing_pos_hi
draw_second_byte:
    ldy #$01
    lda (ptr__river_pattern_lo),y
    sta (ptr__drawing_pos_lo,x)
    clc
    lda #CHAR_GFX_BYTES
    adc ptr__drawing_pos_lo
    sta ptr__drawing_pos_lo
    bcc count_drawn_pair
    inc ptr__drawing_pos_hi
count_drawn_pair:
    inc cnt__river_line_char
    inc cnt__river_line_char
    ldx temp__saved_x                   // the caller's X, kept here while X was the zero index
    rts

//----------------------------------------------------------------------------------------------------------------------
// Moves the 24-bit pseudo-random value on by one bit.
// Preserves:
// - X
// - Y
// Mutates:
// - data__random_lo: shifted left, the new bit enters at bit 0
// - data__random_mid: shifted left, takes the top bit of data__random_lo
// - data__random_hi: shifted left, takes the top bit of data__random_mid
// Notes:
// - The new bit is bit 7 of the high byte exclusive-ored with bit 2 of the same byte. The same start value therefore
//   always gives the same series.
// - This is a linear feedback shift register, one of the usual software sources of random numbers. It would stay at
//   zero for ever from a start value of zero, but it never gets there from any other.
// - The start values come from the cartridge, one set for each starting bridge.
// - The middle byte lies after the high byte in memory, so the shift does not run through the three cells in address
//   order.
//----------------------------------------------------------------------------------------------------------------------
step_random_bits:
    lda data__random_hi
    asl
    asl
    asl
    asl
    asl
    eor data__random_hi                 // bit 7 is now old bit 2 xor old bit 7, the feedback bit
    asl
    rol data__random_lo
    rol data__random_mid
    rol data__random_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Fills one pixel line across a run of neighboring characters with pixel color 3 (every bit pair %11).
// Requires:
// - X: position on the line where the run ends, in pixel pairs; only its low two bits count, for the result in A
// - Y: number of characters to fill; 0 draws nothing
// - ptr__drawing_pos_lo: drawing position, the byte of the first character on this line
// - cnt__river_line_char: characters already drawn on this line
// Mutates:
// - A: the low two bits of X times 4, which selects the edge pattern to draw next
// - ptr__drawing_pos_lo: moved on to the same line of the character after the run
// - cnt__river_line_char: raised by the number of characters filled
// Notes:
// - One of three entries to the same fill, which differ only in the byte written: draw_river_water_run writes pixel
//   color 1, and draw_river_bank_run writes pixel color 2 or 3.
// - The drawing position moves 8 bytes for each byte written, the size of one character, so the run stays on one pixel
//   line.
//----------------------------------------------------------------------------------------------------------------------
fill_char_run_with_color_3:
    lda #FILL_SHORE                     // four multicolor pixels of %11
    bne fill_char_run_with_byte         // always taken

//----------------------------------------------------------------------------------------------------------------------
// Draws a stretch of open river water on the pixel line being built, across a run of neighboring characters.
// Requires:
// - X: position on the line where the water ends, in pixel pairs (four to a character)
// - Y: number of characters to fill; none are filled when it is 0
// - ptr__drawing_pos_lo: drawing position, the byte of the first character on this line
// - cnt__river_line_char: characters already drawn on this line
// Mutates:
// - A: the last two bits of X times 4 (0, 4, 8 or 12), which selects the bank edge pattern to draw next
// - ptr__drawing_pos_lo: moved on past the characters filled
// - cnt__river_line_char: raised by the number of characters filled
// Notes:
// - Only the fill byte is chosen here; the fill itself is code shared with the routines that fill land.
// - An undivided river takes one call for each line. Where land splits the river, there is one call for the water on
//   each side of it.
//----------------------------------------------------------------------------------------------------------------------
draw_river_water_run:
    lda #FILL_WATER                     // water: pixel color 1 in all four bit pairs (%01)
    bne fill_char_run_with_byte         // always taken

//----------------------------------------------------------------------------------------------------------------------
// Draws a stretch of river bank on the pixel line being built, across a run of neighboring characters.
// Requires:
// - X: position on the line where the run ends, in pixel pairs; only its low two bits count, for the result in A
// - Y: number of characters to fill; 0 draws nothing
// - cnt__bank_variant_lines: zero for bank in pixel color 2, green; not zero for pixel color 3, the cyan of the shore
//   line
// - ptr__drawing_pos_lo: drawing position, the byte of the first character on this line
// - cnt__river_line_char: characters already drawn on this line
// Mutates:
// - A: the low two bits of X times 4, which selects the edge pattern to draw next
// - ptr__drawing_pos_lo: moved on to the same line of the character after the run
// - cnt__river_line_char: raised by the number of characters filled
// Notes:
// - The third entry to the shared line fill. The other two always write one color; this one chooses between two.
// - draw_byte_pair_variant tests the same cell, so the bank and its edges change color together.
// - The plain land of an island is drawn here too.
//----------------------------------------------------------------------------------------------------------------------
draw_river_bank_run:
    lda cnt__bank_variant_lines
    bne fill_char_run_with_color_3
    lda #FILL_BANK                      // four pixels of color 2 (%10 pairs)
fill_char_run_with_byte:
    sty data__num_run_chars
    dey
    bmi return_pixel_in_char_times_4
    stx temp__saved_x
    ldx #$00
    clc
fill_next_char_in_run:
    sta (ptr__drawing_pos_lo,x)
    pha
    lda #CHAR_GFX_BYTES
    adc ptr__drawing_pos_lo
    sta ptr__drawing_pos_lo
    pla
    bcc count_filled_char
    clc
    inc ptr__drawing_pos_hi
count_filled_char:
    dey
    bpl fill_next_char_in_run
    lda data__num_run_chars
    adc cnt__river_line_char
    sta cnt__river_line_char
    ldx temp__saved_x
return_pixel_in_char_times_4:
    txa
    and #<data__river_edge_pattern_list+$3
    asl
    asl
    rts

//----------------------------------------------------------------------------------------------------------------------
// Records where a river bank edge lies on the line being drawn, as a limit for the objects placed on the river.
// Requires:
// - A: any value (only the BIT test reads it, and its result is not used)
// - X: horizontal position of the edge just drawn, four steps to a character
// - idx__river_edge: number of edges recorded so far on this line, or negative when this line is not recorded
// Preserves:
// - X
// - Y
// Mutates:
// - data__river_edge_x_pos_list: the entry for this edge holds its limit
// - idx__river_edge: raised by one when an edge was recorded
// Notes:
// - Edges are recorded on every sixteenth river line only; on the others the routine returns at once.
// - Edges come from left to right, so even entries are the left side of a channel and odd entries the right side. A
//   line with land in midstream has four edges, any other line two.
// - The limit is the position plus its offset inside the character, plus 10 for a left side or minus 2 for a right
//   side.
// - The position already contains that offset, so a limit lies up to 3 steps too far right, most likely an oversight.
//----------------------------------------------------------------------------------------------------------------------
record_river_edge:
    bit idx__river_edge
    bmi !return+                        // negative: edges are not wanted on this line
    txa
    pha
    and #CHAR_PIXEL_PAIRS - 1
    sta temp__edge_char_offset          // borrowed for the edge's offset inside its character
    txa
    clc
    adc #EDGE_LIMIT_LEFT_SIDE
    adc temp__edge_char_offset
    pha
    lda idx__river_edge
    lsr                                 // carry set: odd entry, the right side of a channel
    pla
    bcc store_river_edge
    sbc #EDGE_LIMIT_LEFT_SIDE + EDGE_LIMIT_RIGHT_SIDE  // carry is set here, so exactly 12 less: -2 in place of +10
store_river_edge:
    ldx idx__river_edge
    sta data__river_edge_x_pos_list,x
    pla
    tax
    inc idx__river_edge
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Steps to the next section of the river and records the state from which that section is built.
// Requires:
// - state__river_section: number of the section just finished
// - data__section_start_random_1 to _3, data__section_start_left_edge_x_pos: the state that section was built from
// Preserves:
// - Y
// Mutates:
// - state__river_section: the next section, 80 at most
// - data__section_start_random_1 to _3, data__section_start_left_edge_x_pos: the river builder's present state
// - data__prev_section_start_random_1 to _3, data__prev_section_start_left_edge_x_pos: the start state of the section
//   just finished
// - Z: always clear, which one caller uses to branch
// Notes:
// - The river is built from a changing random state, so putting a saved start state back builds the same section again.
// - The older copy lets a caller step back one section when the river has already been built past its start.
// - The number does not stop at 80: from there sections 79 and 80 alternate, so odd and even sections keep taking
//   turns.
//----------------------------------------------------------------------------------------------------------------------
start_next_river_section:
    ldx state__river_section
    cpx #SECTION_LAST
    bcc save_section_start
    ldx #SECTION_LAST - 2               // 78, so section 80 is followed by 79
save_section_start:
    // Keep the start state of the section just finished, then take the builder's present state as the start of the
    // next.
    lda data__section_start_random_1
    sta data__prev_section_start_random_1
    lda data__section_start_random_2
    sta data__prev_section_start_random_2
    lda data__section_start_random_3
    sta data__prev_section_start_random_3
    lda data__section_start_left_edge_x_pos
    sta data__prev_section_start_left_edge_x_pos
    lda data__random_lo
    sta data__section_start_random_1
    lda data__random_hi
    sta data__section_start_random_2
    lda data__random_mid
    sta data__section_start_random_3
    lda data__river_left_edge_x_pos
    sta data__section_start_left_edge_x_pos
    inx                                 // never 0: the caller's BNE after this call is always taken
    stx state__river_section
    rts

.segment River5

//----------------------------------------------------------------------------------------------------------------------
// Clears one pixel line of the river's character graphics across 40 characters, three lines ahead of the current river
// line.
// Requires:
// - idx__river_block: the river block being built, 1 to 5
// - idx__river_block_line: the current line in that block, 0 to 31
// Notes:
// - The five blocks are used in turn, so this is most likely done to keep what is left from a block's last use from
//   showing, or from touching a sprite, above the newest river line. A pass of the main loop draws two lines at most
//   after this, so three lines ahead is far enough.
// - A river block is 32 pixel lines high: four rows of 40 characters, 8 bytes to a character. Line 0 is the bottom line
//   and line 31 the top one.
// - When the line three ahead lies past the top of the block, it is taken from the bottom of the next block. Block 1
//   follows block 5.
//----------------------------------------------------------------------------------------------------------------------
clear_river_line_ahead:
    ldx idx__river_block
    lda idx__river_block_line
    cmp #RIVER_BLOCK_LINES - RIVER_LINES_AHEAD  // from line 29 on, three lines ahead is in the next block
    bcc get_ahead_block_addr
    inx
    cpx #RIVER_BLOCK_COUNT + 1
    bcc get_ahead_block_addr
    ldx #$01
get_ahead_block_addr:
    lda data__river_block_gfx_start_hi_list-1,x
    sta ptr__drawing_pos_hi
    lda idx__river_block_line
    clc
    adc #RIVER_LINES_AHEAD
    cmp #RIVER_BLOCK_LINES
    bcc find_ahead_char_row
    and #$03                            // lines 32 to 34 become lines 0 to 2 of the next block
find_ahead_char_row:
    // Find the character row that holds the line. Each row is 320 bytes, and the top row of the block comes first in
    // memory.
    pha
    cmp #CHAR_PIXEL_LINES * 3
    bcc check_ahead_second_row
    ldx #$00
    ldy #$00
    beq calc_ahead_line_addr            // always taken
check_ahead_second_row:
    cmp #CHAR_PIXEL_LINES * 2
    bcc check_ahead_third_row
    ldx #<(SCREEN_COLUMNS * CHAR_PIXEL_LINES)
    ldy #>(SCREEN_COLUMNS * CHAR_PIXEL_LINES)
    bne calc_ahead_line_addr            // always taken
check_ahead_third_row:
    cmp #CHAR_PIXEL_LINES
    bcc use_ahead_bottom_row
    ldx #<(SCREEN_COLUMNS * CHAR_PIXEL_LINES * 2)
    ldy #>(SCREEN_COLUMNS * CHAR_PIXEL_LINES * 2)
    bne calc_ahead_line_addr            // always taken
use_ahead_bottom_row:
    ldx #<(SCREEN_COLUMNS * CHAR_PIXEL_LINES * 3)
    ldy #>(SCREEN_COLUMNS * CHAR_PIXEL_LINES * 3)
calc_ahead_line_addr:
    stx ptr__drawing_pos_lo
    tya
    clc
    adc ptr__drawing_pos_hi
    sta ptr__drawing_pos_hi
    pla
    and #CHAR_PIXEL_LINES - 1
    eor #CHAR_PIXEL_LINES - 1           // lines count upward, bytes in a character downward
    clc
    adc ptr__drawing_pos_lo
    sta ptr__drawing_pos_lo
    ldx #SCREEN_COLUMNS                 // 40 characters, the full screen width
    ldy #$00
clear_next_line_byte:
    // Blank the same pixel line in each of the 40 characters, 8 bytes apart.
    lda #$00
    sta (ptr__drawing_pos_lo),y
    dex
    bne step_to_next_line_char
    rts
step_to_next_line_char:
    tya
    clc
    adc #CHAR_GFX_BYTES
    tay
    bcc clear_next_line_byte
    inc ptr__drawing_pos_hi
    bne clear_next_line_byte            // always taken: the high byte never reaches 0
    // fall through to river_objects.steer_jet_and_missile

.segment River6

//----------------------------------------------------------------------------------------------------------------------
// Pixel patterns of the river's edges. An entry is two pairs of bytes, each pair two neighboring characters wide: land
// to water, then water to land. The entry is picked by the position of the edge inside its character, 0 to 3.
// - Entries 0 to 3: the usual bank, with a shore line between the land and the water
// - Entries 4 to 7: the variant that draw_byte_pair_variant takes 16 bytes further on, with the land in the color of
//   the shore
//----------------------------------------------------------------------------------------------------------------------
data__river_edge_pattern_list:
    .byte $FD,$55,$7F,$AA               // ######.#.#.#.#.#.########.#.#.#.
    .byte $BF,$55,$5F,$EA               // #.######.#.#.#.#.#.########.#.#.
    .byte $AF,$D5,$57,$FA               // #.#.######.#.#.#.#.#.########.#.
    .byte $AB,$F5,$55,$FE               // #.#.#.######.#.#.#.#.#.########.
    .byte $FD,$55,$FF,$FF               // ######.#.#.#.#.#################
    .byte $FF,$55,$5F,$FF               // ########.#.#.#.#.#.#############
    .byte $FF,$D5,$57,$FF               // ##########.#.#.#.#.#.###########
    .byte $FF,$F5,$55,$FF               // ############.#.#.#.#.#.#########

.segment River7

//----------------------------------------------------------------------------------------------------------------------
// Heights of the scenery shapes in pixel lines, one for each width from 3 to 10 characters. plan_next_river_line reads
// an entry with the width as the index, from a base three bytes before the table, and keeps it in data__scenery_height.
//----------------------------------------------------------------------------------------------------------------------
data__scenery_height_list:
    .byte 12, 12, 20, 14, 14, 22, 22, 30

//----------------------------------------------------------------------------------------------------------------------
// Column of the scenery in even river sections, one byte for each width of the land in characters, for
// data__scenery_col.
// Entries 2 to 15 are for land on the banks: columns from the side of the screen that the bank lies on. On the right
// bank 0 means no scenery. Entries 0 and 1 are never read, as land that narrow gets no scenery.
// Entries 16 to 25 are for an island whose half width is 5 to 14 characters, 11 more than that width: columns from the
// left side of the screen.
// plan_next_river_line takes the smaller land width of this block and the one before, and reads
// data__scenery_width_list with the same index.
//----------------------------------------------------------------------------------------------------------------------
data__land_scenery_col_list:
    .byte 0, 0
    .byte 0, 0, 0, 0, 1, 0, 1, 0, 3, 4, 2, 4, 5, 6
    .byte 19, 18, 17, 16, 15, 17, 15, 14, 16, 17

//----------------------------------------------------------------------------------------------------------------------
// Column of the scenery in odd river sections, eight entries of one byte, for data__scenery_col: columns from the side
// of the screen that the bank lies on. On the right bank 0 means no scenery.
// plan_next_river_line picks an entry with three random bits, and reads data__scenery_width_list with the same index.
// Odd sections have one land width until their last stretch, so the entry need not depend on it.
//----------------------------------------------------------------------------------------------------------------------
data__random_scenery_col_list:
    .byte 3, 0, 4, 2, 2, 0, 1, 0

//----------------------------------------------------------------------------------------------------------------------
// Width in characters of the scenery to stand on the land, one byte each, from 3 to 10.
// plan_next_river_line reads it with the index that gave the scenery its column: 0 to 7 at random in odd river
// sections, as in data__random_scenery_col_list, and 2 to 25 by the width of the land in even ones, as in
// data__land_scenery_col_list.
// The width also stands for the shape: there is one height and one picture for each width, and both are looked up with
// it.
//----------------------------------------------------------------------------------------------------------------------
data__scenery_width_list:
    .byte 5, 8
    .byte 3, 4, 5, 6, 6, 8, 8, 10, 8, 8, 10, 10, 10, 10
    .byte 3, 5, 6, 8, 8, 8, 10, 10, 10, 10

//----------------------------------------------------------------------------------------------------------------------
// Steps that bend the river in the last block of a section, where it does not wander at random: one signed byte for
// each line of the block, 0 to 31, $FF (one step left), $00 (straight on) or $01 (one step right).
// plan_next_river_line adds the entry of the line to data__river_left_edge_x_pos.
// Half of the entries are 0; nine step left and seven step right.
//----------------------------------------------------------------------------------------------------------------------
data__river_left_edge_step_list:
    .byte -1, -1, 0, 1, 0, -1, 0, 1
    .byte -1, 0, 0, 1, 0, 0, 0, -1
    .byte 0, 0, 1, -1, 0, 0, 1, 0
    .byte 0, 0, -1, -1, 1, 1, 0, -1

.segment River8

//----------------------------------------------------------------------------------------------------------------------
// One entry for each line of a section's last river block: 9 when the bank on that line is drawn in cyan, the color of
// the shore line, 0 when it is green. The land beside a bridge gets bands of cyan this way, the widest 14 lines high.
// The index is idx__river_block_line, 0 to 31. plan_next_river_line loads the entry of each line into
// cnt__bank_variant_lines, where only zero or not zero counts.
//----------------------------------------------------------------------------------------------------------------------
data__bank_variant_line_list:
    .byte BANK_LINE_GREEN, BANK_LINE_CYAN, BANK_LINE_GREEN, BANK_LINE_GREEN
    .byte BANK_LINE_CYAN, BANK_LINE_CYAN, BANK_LINE_CYAN, BANK_LINE_CYAN
    .byte BANK_LINE_CYAN, BANK_LINE_CYAN, BANK_LINE_CYAN, BANK_LINE_CYAN
    .byte BANK_LINE_CYAN, BANK_LINE_CYAN, BANK_LINE_CYAN, BANK_LINE_CYAN
    .byte BANK_LINE_CYAN, BANK_LINE_CYAN, BANK_LINE_GREEN, BANK_LINE_GREEN
    .byte BANK_LINE_CYAN, BANK_LINE_CYAN, BANK_LINE_GREEN, BANK_LINE_GREEN
    .byte BANK_LINE_GREEN, BANK_LINE_GREEN, BANK_LINE_GREEN, BANK_LINE_GREEN
    .byte BANK_LINE_GREEN, BANK_LINE_GREEN, BANK_LINE_GREEN, BANK_LINE_GREEN

.segment River9

//----------------------------------------------------------------------------------------------------------------------
// The scenery shapes start here: six pictures that stand on the land beside the river or on an island, in multicolor
// pixels. One byte is one character's pixel line, and one row of bytes is one river line, drawn by draw_scenery_line.
// The first row is the foot of the picture, and the bytes of a row go from right to left on the screen.
// This one is 3 characters wide and 12 lines high.
//----------------------------------------------------------------------------------------------------------------------
data__scenery_shape_width_3:
    .byte $FF,$FF,$0F                   // ################....####
    .byte $FE,$FF,$83                   // ######oo########oo....##
    .byte $FA,$F3,$83                   // ####oooo####..##oo....##
    .byte $EA,$F3,$83                   // ##oooooo####..##oo....##
    .byte $EA,$C3,$A0                   // ##oooooo##....##oooo....
    .byte $AA,$0F,$A0                   // oooooooo....####oooo....
    .byte $AA,$3F,$A0                   // oooooooo..######oooo....
    .byte $AA,$3E,$A8                   // oooooooo..####oooooooo..
    .byte $AA,$3A,$A8                   // oooooooo..##oooooooooo..
    .byte $AA,$3A,$AA                   // oooooooo..##oooooooooooo
    .byte $AA,$2A,$AA                   // oooooooo..oooooooooooooo
    .byte $AA,$2A,$AA                   // oooooooo..oooooooooooooo

// Scenery shape 4 characters wide and 12 lines high.
data__scenery_shape_width_4:
    .byte $D5,$FF,$FF,$FF               // ##------########################
    .byte $56,$FF,$FF,$BF               // ------oo################oo######
    .byte $5A,$FF,$FF,$AF               // ----oooo################oooo####
    .byte $5A,$7F,$FF,$AB               // ----oooo--##############oooooo##
    .byte $6A,$5D,$FF,$AA               // --oooooo----##--########oooooooo
    .byte $6A,$55,$56,$AA               // --oooooo--------------oooooooooo
    .byte $6A,$D5,$AF,$AA               // --oooooo##------oooo####oooooooo
    .byte $AA,$D5,$AF,$AA               // oooooooo##------oooo####oooooooo
    .byte $AA,$F5,$AB,$AA               // oooooooo####----oooooo##oooooooo
    .byte $AA,$F6,$AA,$AA               // oooooooo####--oooooooooooooooooo
    .byte $AA,$B6,$AA,$AA               // oooooooooo##--oooooooooooooooooo
    .byte $AA,$A6,$AA,$AA               // oooooooooooo--oooooooooooooooooo

// Scenery shape 5 characters wide and 20 lines high.
data__scenery_shape_width_5:
    .byte $FF,$FF,$F7,$DF,$FF           // ####################--####--############
    .byte $FE,$FF,$F7,$DF,$BF           // ######oo############--####--####oo######
    .byte $FE,$FF,$F5,$D7,$AF           // ######oo############----##----##oooo####
    .byte $FE,$FF,$FD,$D5,$AF           // ######oo##############--##------oooo####
    .byte $FA,$7F,$FD,$F5,$AF           // ####oooo--############--####----oooo####
    .byte $FA,$7F,$FD,$F5,$AF           // ####oooo--############--####----oooo####
    .byte $FA,$7F,$FF,$FD,$AB           // ####oooo--####################--oooooo##
    .byte $FA,$5F,$FF,$FD,$AB           // ####oooo----##################--oooooo##
    .byte $FA,$DF,$FF,$FE,$AB           // ####oooo##--##################oooooooo##
    .byte $FA,$D7,$FF,$FE,$AB           // ####oooo##----################oooooooo##
    .byte $EA,$FB,$BF,$FA,$AB           // ##oooooo####oo##oo##########oooooooooo##
    .byte $EA,$FB,$BF,$FA,$AB           // ##oooooo####oo##oo##########oooooooooo##
    .byte $EA,$EB,$AF,$EA,$AA           // ##oooooo##oooo##oooo######oooooooooooooo
    .byte $EA,$EA,$AF,$EA,$AA           // ##oooooo##oooooooooo######oooooooooooooo
    .byte $EA,$EA,$AF,$AA,$AA           // ##oooooo##oooooooooo####oooooooooooooooo
    .byte $EA,$EA,$AF,$AA,$AA           // ##oooooo##oooooooooo####oooooooooooooooo
    .byte $AA,$AA,$AB,$AA,$AA           // oooooooooooooooooooooo##oooooooooooooooo
    .byte $AA,$AA,$AB,$AA,$AA           // oooooooooooooooooooooo##oooooooooooooooo
    .byte $AA,$AA,$AB,$AA,$AA           // oooooooooooooooooooooo##oooooooooooooooo
    .byte $AA,$AA,$AB,$AA,$AA           // oooooooooooooooooooooo##oooooooooooooooo

// Scenery shape 6 characters wide and 14 lines high.
data__scenery_shape_width_6:
    .byte $00,$FF,$FF,$FF,$FF,$FF       // ........########################################
    .byte $02,$FF,$F3,$FF,$FF,$BF       // ......oo############..##################oo######
    .byte $02,$FC,$C3,$FF,$FF,$AF       // ......oo######..##....##################oooo####
    .byte $0A,$FC,$0F,$FF,$FC,$AF       // ....oooo######......##################..oooo####
    .byte $0A,$FC,$0F,$3C,$FC,$AB       // ....oooo######......####..####..######..oooooo##
    .byte $2A,$F0,$3F,$0C,$FF,$AB       // ..oooooo####......######....##..########oooooo##
    .byte $AA,$00,$BF,$C0,$FF,$AB       // oooooooo........oo########......########oooooo##
    .byte $AA,$02,$BF,$C2,$FF,$AA       // oooooooo......oooo########....oo########oooooooo
    .byte $AA,$0A,$AC,$02,$FF,$AA       // oooooooo....oooooooo##........oo########oooooooo
    .byte $AA,$2A,$AC,$0A,$BF,$AA       // oooooooo..oooooooooo##......oooooo######oooooooo
    .byte $AA,$AA,$A8,$2A,$AC,$AA       // oooooooooooooooooooooo....oooooooooo##..oooooooo
    .byte $AA,$AA,$A8,$2A,$AC,$AA       // oooooooooooooooooooooo....oooooooooo##..oooooooo
    .byte $AA,$AA,$AA,$AA,$A8,$AA       // oooooooooooooooooooooooooooooooooooooo..oooooooo
    .byte $AA,$AA,$AA,$AA,$A8,$AA       // oooooooooooooooooooooooooooooooooooooo..oooooooo

// Scenery shape 8 characters wide and 22 lines high.
data__scenery_shape_width_8:
    .byte $AA,$AA,$AA,$AA,$EA,$AA,$AA,$AA  // oooooooooooooooo#ooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$FE,$BF,$AA,$BF  // oooooooooooooooo###oo###ooooo###
    .byte $AA,$FD,$7F,$F5,$FF,$FF,$FF,$FF  // oooo###--#####--################
    .byte $6A,$FD,$FF,$F5,$FF,$FF,$FF,$FF  // -ooo###-######--################
    .byte $5A,$FD,$FF,$F5,$FF,$FF,$FF,$BF  // --oo###-######--############o###
    .byte $55,$FD,$FF,$D5,$FF,$FF,$FF,$BF  // ----###-#####---############o###
    .byte $55,$F5,$FF,$D7,$FF,$5F,$FF,$AF  // ----##--#####--#####--######oo##
    .byte $55,$F5,$FF,$D7,$FF,$5F,$FF,$AF  // ----##--#####--#####--######oo##
    .byte $55,$F5,$FF,$5F,$FF,$7F,$FD,$AF  // ----##--####--######-######-oo##
    .byte $56,$F5,$FF,$5F,$FF,$7F,$F5,$AB  // ---o##--####--######-#####--ooo#
    .byte $56,$F5,$FF,$7F,$FF,$FF,$F5,$AA  // ---o##--####-#############--oooo
    .byte $5A,$F5,$FF,$7F,$FD,$FF,$D6,$AA  // --oo##--####-######-#####--ooooo
    .byte $5A,$D5,$FF,$FF,$FD,$FF,$9A,$AA  // --oo#---###########-####o-oooooo
    .byte $5A,$D5,$FF,$FF,$FD,$BF,$9A,$AA  // --oo#---###########-o###o-oooooo
    .byte $6A,$D5,$FF,$FF,$FE,$BF,$AA,$AA  // -ooo#---###########oo###oooooooo
    .byte $AA,$D5,$FF,$BF,$FA,$AF,$AA,$AA  // oooo#---####o#####oooo##oooooooo
    .byte $AA,$D5,$FF,$AF,$EA,$AF,$AA,$AA  // oooo#---####oo###ooooo##oooooooo
    .byte $AA,$D6,$FF,$AA,$AA,$AB,$AA,$AA  // oooo#--o####ooooooooooo#oooooooo
    .byte $AA,$D6,$AB,$AA,$AA,$AB,$AA,$AA  // oooo#--oooo#ooooooooooo#oooooooo
    .byte $AA,$DA,$AB,$AA,$AA,$AA,$AA,$AA  // oooo#-ooooo#oooooooooooooooooooo
    .byte $AA,$DA,$AA,$AA,$AA,$AA,$AA,$AA  // oooo#-oooooooooooooooooooooooooo
    .byte $AA,$9A,$AA,$AA,$AA,$AA,$AA,$AA  // ooooo-oooooooooooooooooooooooooo

// Scenery shape 10 characters wide and 30 lines high.
data__scenery_shape_width_10:
    .byte $AA,$AA,$AA,$AA,$BE,$AA,$AA,$AA,$AA,$AA  // ooooooooooooooooo##ooooooooooooooooooooo
    .byte $AA,$AA,$AA,$EA,$FF,$AF,$AA,$FF,$AA,$AA  // oooooooooooo#ooo####oo##oooo####oooooooo
    .byte $AA,$AA,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF  // oooooooo################################
    .byte $AA,$AA,$FE,$FF,$FF,$FF,$FF,$FF,$FF,$AF  // oooooooo###o########################oo##
    .byte $AA,$AA,$FA,$FF,$FF,$FF,$FF,$FF,$FF,$AB  // oooooooo##oo########################ooo#
    .byte $AA,$AA,$FA,$FF,$FF,$FF,$FF,$FF,$FF,$AB  // oooooooo##oo########################ooo#
    .byte $AA,$AA,$2A,$FF,$FF,$FF,$FF,$FF,$FF,$AA  // oooooooo.ooo########################oooo
    .byte $AA,$AA,$2A,$FF,$FF,$FF,$FF,$FF,$BF,$AA  // oooooooo.ooo####################o###oooo
    .byte $AA,$AA,$2A,$FC,$FF,$FF,$FF,$FF,$BF,$AA  // oooooooo.ooo###.################o###oooo
    .byte $AA,$AA,$AA,$FC,$FF,$FF,$FF,$FF,$AF,$AA  // oooooooooooo###.################oo##oooo
    .byte $AA,$AA,$AA,$FC,$FF,$FF,$FF,$FF,$AF,$AA  // oooooooooooo###.################oo##oooo
    .byte $AA,$AA,$AA,$F0,$FF,$FF,$FF,$FF,$AA,$AA  // oooooooooooo##..################oooooooo
    .byte $02,$F0,$FF,$F3,$FF,$FF,$FF,$BF,$AA,$AA  // ...o##..######.#############o###oooooooo
    .byte $0A,$F0,$FF,$C3,$FF,$FF,$FF,$BF,$AA,$AA  // ..oo##..#####..#############o###oooooooo
    .byte $2A,$F0,$FF,$CF,$3F,$FC,$FF,$AF,$AA,$AA  // .ooo##..#####.##.######.####oo##oooooooo
    .byte $2A,$C0,$FF,$CF,$3F,$FF,$FF,$AB,$AA,$AA  // .ooo#...#####.##.###########ooo#oooooooo
    .byte $AA,$C0,$FF,$0F,$0F,$FF,$FF,$AB,$AA,$AA  // oooo#...####..##..##########ooo#oooooooo
    .byte $AA,$C2,$FF,$3F,$CF,$FF,$FF,$AB,$AA,$AA  // oooo#..o####.####.##########ooo#oooooooo
    .byte $AA,$02,$FF,$3F,$C0,$FF,$FF,$AA,$AA,$AA  // oooo...o####.####...########oooooooooooo
    .byte $AA,$0A,$FF,$FF,$C0,$FF,$97,$AA,$AA,$AA  // oooo..oo#########...####o--#oooooooooooo
    .byte $AA,$0A,$FF,$FF,$C0,$FF,$A5,$AA,$AA,$AA  // oooo..oo#########...####oo--oooooooooooo
    .byte $AA,$2A,$FC,$BF,$C0,$FF,$A9,$AA,$AA,$AA  // oooo.ooo###.o####...####ooo-oooooooooooo
    .byte $AA,$2A,$FC,$AF,$C2,$7F,$A9,$AA,$AA,$AA  // oooo.ooo###.oo###..o-###ooo-oooooooooooo
    .byte $AA,$AA,$FC,$AB,$C2,$7F,$AA,$AA,$AA,$AA  // oooooooo###.ooo##..o-###oooooooooooooooo
    .byte $AA,$AA,$F0,$AA,$C2,$5F,$AA,$AA,$AA,$AA  // oooooooo##..oooo#..o--##oooooooooooooooo
    .byte $AA,$AA,$B2,$AA,$CA,$9F,$AA,$AA,$AA,$AA  // ooooooooo#.ooooo#.ooo-##oooooooooooooooo
    .byte $AA,$AA,$AE,$AA,$CA,$97,$AA,$AA,$AA,$AA  // oooooooooo#ooooo#.ooo--#oooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$2A,$A7,$AA,$AA,$AA,$AA  // oooooooooooooooo.ooooo-#oooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$2A,$A5,$AA,$AA,$AA,$AA  // oooooooooooooooo.ooooo--oooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$2A,$A9,$AA,$AA,$AA,$AA  // oooooooooooooooo.oooooo-oooooooooooooooo
