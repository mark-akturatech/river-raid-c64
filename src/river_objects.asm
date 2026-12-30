#importonce
.filenamespace river_objects
//----------------------------------------------------------------------------------------------------------------------
// The jet, the objects and their collisions
// Moves everything that lies on or flies over the river: the jet and its missile, the twelve object slots, the tank and
// its shell, and the gunner's shot, and acts on what hits what.
//----------------------------------------------------------------------------------------------------------------------

.segment RiverObjects1

//----------------------------------------------------------------------------------------------------------------------
// Moves and animates the tank and the objects in the twelve slots for one frame.
// Mutates:
// - state__tank_shape: the tank's image, flipped between two frames, or the empty image $40 once the tank has left the
//   playfield
// - data__tank_x_pos: moved by one unit of two pixels while the tank drives
// - data__tank_shell_sprite_shape: the empty image $40 when the tank has left the playfield
// - cnt__tank_shell_step: $FF when the tank has left the playfield; from $FF to 0, ready to fire, when a tank that came
//   without a bridge is far enough down
// - data__object_image_list: the next image of each object, or 0 when an explosion is over and the slot is empty
// - data__object_x_pos_list, data__object_motion_list: the new place and direction of each object that moves
// Notes:
// - A tank that comes with a bridge drives on toward it and stops when the bridge is destroyed. One that comes without
//   a bridge stands still and waits until it may fire.
// - Each slot has an image, an X position, a left and a right limit, and motion bits: bit 6 says the object moves, bit
//   3 that it moves left.
// - Images 0, 1 and those from 14 up are left alone. Images 2 to 5 are explosions, which flip between two frames until
//   their countdown empties the slot. Image 7, the enemy jet, crosses the whole river and comes back in at the other
//   side. Images 8 to 11, the helicopters, flip every second frame. Images 8 to 13 go back and forth between their
//   limits. Image 6 would turn into 7, but no object is ever given it.
// - Nothing in the slots moves in river sections 0 and 1.
// - Odd and even slots take turns to move, by bit 0 of the slot number, cnt__frame and data__object_slot_parity
//   together. The enemy jet takes no turns, and the balloon, image 12, also rests while bit 1 of cnt__frame is set.
//----------------------------------------------------------------------------------------------------------------------
move_river_objects:
    lda cnt__frame
    eor data__object_slot_parity
    sta temp__object_turn
    lda cnt__frame
    and #EVERY_SIXTEENTH_FRAME
    bne update_tank
    // Every 16 frames one slot, picked by the running count of CIA 1 timer A, may start to move. It must not be the
    // slot in idx__new_object_slot, and its two limits must lie at least 4 steps apart.
    lda TIMALO
    and #$0F
    cmp #OBJECT_SLOT_COUNT
    bcc try_start_object
    sbc #16 - OBJECT_SLOT_COUNT         // 12-15 become slots 8-11; carry is set here
try_start_object:
    tax
    cpx idx__new_object_slot
    beq update_tank
    lda data__object_max_x_pos_list,x   // the slot's right limit
    sec
    sbc data__object_min_x_pos_list,x   // the slot's left limit
    cmp #X_RANGE_BELOW_ZERO
    bcs update_tank
    cmp #X_RANGE_NEEDED_TO_MOVE
    bcc update_tank
    lda data__object_motion_list,x
    ora #OBJECT_MOVES                   // bit 6: from now on this object moves
    sta data__object_motion_list,x
update_tank:
    // The tank: flip its image and, while cnt__tank_shell_step is negative, either drive it sideways or, if it came
    // without a bridge, let it fire once it is far enough down the river.
    lda #EVERY_SIXTEENTH_FRAME
    ldx state__tank_shape
    cpx #SHAPE_EMPTY
    beq update_object_slots
    cpx #SHAPE_TANK_RIGHT_1
    bcc check_tank_frame_due
    cpx #SHAPE_TANK_LEFT_2 + 1
    bcs check_tank_frame_due
    lda #EVERY_FOURTH_FRAME             // a tank changes every 4 frames, a destroyed one every 16
check_tank_frame_due:
    and cnt__frame
    bne update_object_slots
    bit cnt__tank_shell_step
    bpl flip_tank_image
    bit cnt__frame_and_demo_flag
    bmi check_tank_waits
    lda cnt__play_restart_countdown
    bne flip_tank_image
check_tank_waits:
    bit flag__is_tank_height_checked
    bpl move_tank_sideways
    lda data__tank_y_pos
    cmp #Y_POS_FIRE_ALLOWED             // far enough down the river to fire
    bcc flip_tank_image
    inc cnt__tank_shell_step            // from $FF this gives 0, and the wait is over
    bpl flip_tank_image
move_tank_sideways:
    lda cnt__bridge_destroyed
    bne flip_tank_image                 // the tank stops once the bridge is gone
    lda state__tank_shape
    cmp #SHAPE_TANK_LEFT_1              // images from $B8 up move left, those below move right
    bcs move_tank_left
    inc data__tank_x_pos
    bcc flip_tank_image                 // always taken
move_tank_left:
    dec data__tank_x_pos
flip_tank_image:
    lda state__tank_shape
    eor #ANIMATION_FRAME_BIT
    sta state__tank_shape
update_object_slots:
    // The object slots in use, from the first one to slot 11: animate each by its image, then move it and turn it
    // around at its limits.
    ldx cnt__free_object_slots
    jmp check_last_object_slot
update_object_slot:
    ldy data__object_image_list,x
    cpy #OBJECT_EXPLOSION
    bcs animate_object_by_image
    sec
    bcs check_object_moves              // always taken
animate_object_by_image:
    cpy #OBJECT_BRIDGE
    bcs check_object_moves
    cpy #OBJECT_BALLOON
    bcs check_objects_may_move
    lda #EVERY_SECOND_FRAME
    cpy #OBJECT_ENEMY_JET
    beq check_objects_may_move
    bcs check_object_frame_due
    lda #EVERY_EIGHTH_FRAME
check_object_frame_due:
    and cnt__frame
    bne check_objects_may_move
    tya                                 // the two images of an object are an even number and the next
    eor #ANIMATION_FRAME_BIT
    sta data__object_image_list,x
    cmp #OBJECT_LOW_EXPLOSION + 2
    bcs check_objects_may_move
    dec cnt__object_explosion_step_list,x  // steps left of the explosion
    bne check_objects_may_move
    ldy #OBJECT_NONE
    sty data__object_image_list,x       // countdown over: the slot is empty
check_objects_may_move:
    bit cnt__frame_and_demo_flag
    bmi check_section_moves_objects
    lda cnt__play_restart_countdown
    bne next_object_slot
check_section_moves_objects:
    lda state__river_section
    lsr
    beq next_object_slot                // sections 0 and 1: nothing in the slots moves
    cpy #OBJECT_ENEMY_JET
    beq step_object_sideways
    bcc next_object_slot
    cpy #OBJECT_BALLOON
    bne check_slot_turn
    lda cnt__frame
    and #BALLOON_REST_FRAME_BIT
    bne next_object_slot
check_slot_turn:
    txa
    eor temp__object_turn
    ror                                 // carry: not this slot's turn, odd and even slots alternate
check_object_moves:
    bcs next_object_slot
    lda data__object_motion_list,x
    rol                                 // brings bit 6, the moving flag, up to the sign
    bpl next_object_slot
    lda data__object_motion_list,x
    and #OBJECT_FACES_LEFT
    beq check_right_limit
    lda data__object_x_pos_list,x
    cmp data__object_min_x_pos_list,x   // left limit
    bcs step_object_sideways
    bcc turn_object_around              // always taken
check_right_limit:
    lda data__object_x_pos_list,x
    cmp data__object_max_x_pos_list,x   // right limit
    bcc step_object_sideways
turn_object_around:
    lda data__object_motion_list,x
    eor #OBJECT_FACES_LEFT
    sta data__object_motion_list,x
step_object_sideways:
    lda data__object_motion_list,x
    and #OBJECT_FACES_LEFT
    bne step_object_left
    lda data__object_x_pos_list,x
    clc
    adc #$01
    cmp #X_POS_RIGHT_END
    bcc store_object_x_pos
    lda #X_POS_LEFT_END                 // off the right side, back in at the left
    bne store_object_x_pos              // always taken
step_object_left:
    lda data__object_x_pos_list,x
    sec
    sbc #$01
    cmp #X_POS_LEFT_END
    bcs store_object_x_pos
    lda #X_POS_RIGHT_END
store_object_x_pos:
    sta data__object_x_pos_list,x
next_object_slot:
    inx
check_last_object_slot:
    cpx #OBJECT_SLOT_COUNT
    bcs show_tank
    jmp update_object_slot
show_tank:
    // Show the tank on sprite 5. The pointer goes to all four screens, so it holds whichever one is displayed. From
    // line 206 down the tank is gone: it gets the empty image and the pointers are written once more.
    lda state__tank_shape
    sta data__playfield_screen_0_tank_shape
    sta data__playfield_screen_1_tank_shape
    sta data__playfield_screen_2_tank_shape
    sta data__playfield_screen_3_tank_shape
    cmp #SHAPE_EMPTY
    beq return_tank_shown
    lda data__tank_y_pos
    cmp #Y_POS_TANK_GONE
    bcc place_tank_sprite
    lda #$00
    sta SP5Y
    lda #SHELL_STEP_HOLD_FIRE
    sta cnt__tank_shell_step
    lda #SHAPE_EMPTY
    sta state__tank_shape
    sta data__tank_shell_sprite_shape
    bne show_tank                       // always taken
place_tank_sprite:
    sta SP5Y
    lda data__tank_x_pos
    asl                                 // two pixels a step; carry is bit 8 of the X position
    sta SP5X                            // bits %.......0
    lda MSIGX                           // an interrupt before the write below loses its own change
    and #$FF ^ SPRITE_BIT_TANK
    bcc store_tank_x_msb
    ora #SPRITE_BIT_TANK
store_tank_x_msb:
    sta MSIGX
return_tank_shown:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Moves the tank's shell one step: fires it from the tank, flies it in a low arc, bursts it, then fires again.
// Requires:
// - data__tank_shell_x_speed_hi, data__tank_shell_x_speed_lo: distance flown per step, in units of two pixels and
//   256ths of a unit
// Mutates:
// - cnt__tank_shell_step: 0 fires, 1 to 16 fly, 17 to 55 burst, 56 blanks the shell and goes back to 0; negative holds
//   fire
// - data__tank_shell_x_pos_hi, data__tank_shell_x_pos_lo: half the sprite's X position, and its fraction
// - data__tank_shell_y_pos: the sprite's Y position
// - data__tank_shell_sprite_shape: shape shown on sprite 4
// Notes:
// - The shell is sprite 4. Its shape number goes to all four playfield screens, so it shows whichever one is displayed.
// - The burst is five shapes: the first four are held for eight steps each and the fifth for seven, as the blank shape
//   replaces it on the last step.
// - With no tank, a tank still too near the top, or fire held, the blank shape is shown and the step stands still.
//----------------------------------------------------------------------------------------------------------------------
move_tank_shell:
    ldy #SHAPE_EMPTY                    // blank shape: also what the tank has when there is none
    cpy state__tank_shape
    beq show_shell_sprite
    lda cnt__tank_shell_step
    bmi show_shell_sprite
    bne fly_or_burst_shell
    // Fire: the shell starts four lines above the tank's position and seven units (14 pixels) to the side it fires to.
    lda data__tank_y_pos
    cmp #Y_POS_FIRE_ALLOWED + 1         // no firing until the tank is this far down the screen
    bcc show_shell_sprite
    sec
    sbc #TANK_SHELL_START_HEIGHT
    sta data__tank_shell_y_pos
    lda #$00
    sta data__tank_shell_x_pos_lo
    lda data__tank_x_pos
    ldx state__tank_shape
    cpx #SHAPE_TANK_LEFT_1              // tank shapes from here on fire to the left
    bcs start_shell_left_of_tank
    adc #TANK_SHELL_START_DISTANCE
    bcc store_shell_start_x
start_shell_left_of_tank:
    sbc #TANK_SHELL_START_DISTANCE
store_shell_start_x:
    jmp show_flying_shell
fly_or_burst_shell:
    // In flight for steps 1 to 16: the height follows a table of small rises and falls, while the sideways speed is
    // added or subtracted by the side the tank fires to. The steps count from 1, so the table is read from the byte
    // before it, which is the last byte of the speeds. From step 17 on the shell stays where it is: it bursts up to
    // step 55 and is blanked at step 56.
    tax
    sec
    sbc #SHELL_STEP_BURST
    bcs pick_shell_burst_shape
    lda data__tank_shell_y_pos
    adc data__tank_shell_y_step_list-1,x  // arc: up two lines, then down six (carry is clear after the borrow)
    sta data__tank_shell_y_pos
    lda data__tank_shell_x_pos_lo
    ldx state__tank_shape
    cpx #SHAPE_TANK_LEFT_1
    bcs fly_shell_left
    adc data__tank_shell_x_speed_lo
    sta data__tank_shell_x_pos_lo
    lda data__tank_shell_x_pos_hi
    adc data__tank_shell_x_speed_hi
    jmp show_flying_shell
fly_shell_left:
    sbc data__tank_shell_x_speed_lo
    sta data__tank_shell_x_pos_lo
    lda data__tank_shell_x_pos_hi
    sbc data__tank_shell_x_speed_hi
show_flying_shell:
    sta data__tank_shell_x_pos_hi
    ldy #SHAPE_TANK_SHELL
    bne advance_shell_step              // always taken
pick_shell_burst_shape:
    lsr
    lsr
    lsr
    clc
    adc #SHAPE_SHELL_BURST_1
    tay
advance_shell_step:
    ldx cnt__tank_shell_step
    inx
    cpx #SHELL_STEP_LAST + 1
    bcc store_shell_step
    ldy #SHAPE_EMPTY                    // last step: blank instead of the burst shape just picked
    ldx #$00
    lda cnt__play_restart_countdown
    beq store_shell_step
    ldx #SHELL_STEP_HOLD_FIRE           // negative: holds fire until the step is raised to 0 again
store_shell_step:
    stx cnt__tank_shell_step
show_shell_sprite:
    sty data__tank_shell_sprite_shape
    sty data__playfield_screen_0_tank_shell_shape
    sty data__playfield_screen_1_tank_shell_shape
    sty data__playfield_screen_2_tank_shell_shape
    sty data__playfield_screen_3_tank_shell_shape
    lda data__tank_shell_y_pos
    sta SP4Y
    lda data__tank_shell_x_pos_hi
    clc
    asl                                 // position is kept halved, so doubling leaves X bit 8 in the carry
    sta SP4X                            // bits %.......0
    lda MSIGX
    and #$FF ^ SPRITE_BIT_TANK_SHELL
    bcc store_shell_x_msb
    ora #SPRITE_BIT_TANK_SHELL
store_shell_x_msb:
    sta MSIGX
    rts

.segment RiverObjects2

//----------------------------------------------------------------------------------------------------------------------
// Reads the joystick in port 1 or port 2 and keeps its directions and its fire button apart for the jet's controls.
// Requires:
// - data__curr_player: which port to read (0 = port 1, anything else = port 2)
// Preserves:
// - X
// - Y
// Mutates:
// - data__joystick_direction: bits 0-3 are up, down, left and right; a bit is 0 while the stick is pushed that way
// - data__joystick_fire_button: 0 while the fire button is held, otherwise %0001_0000
// - A: the same value as data__joystick_fire_button
// Notes:
// - The port that is read is first switched to input, because the keyboard scan uses the same two ports.
// - A port 1 reading of 0 (all eight lines low) would fall into the port 2 read. A stick alone cannot cause it, as it
//   pulls only five of the lines low.
//----------------------------------------------------------------------------------------------------------------------
read_player_joystick:
    lda data__curr_player
    bne read_joystick_port_2
    lda #$00
    sta CIDDRB
    lda CIAPRB
    bne split_directions_and_fire       // in effect always taken: a stick leaves the top three bits high
read_joystick_port_2:
    lda #$00
    sta CIDDRA
    lda CIAPRA
split_directions_and_fire:
    pha
    and #JOYSTICK_DIRECTIONS            // up, down, left, right: 0 = pushed
    sta data__joystick_direction
    pla
    and #JOYSTICK_FIRE                  // fire button: 0 = held
    sta data__joystick_fire_button
    rts

.segment RiverObjects3

//----------------------------------------------------------------------------------------------------------------------
// Moves everything on the river down one line and places the next object and the next tank as new river comes in at the
// top.
// Requires:
// - idx__river_block_line: line of the 32-line river block now coming in; objects are placed on lines 0 and 16, a tank
//   on line 0 only
// - data__river_block_kind: bit 7 set when the block holds a bridge
// - state__river_island: bit 7 set when the river is split into two channels
// - data__target_land_columns, data__prev_land_columns, data__land_width, data__river_left_edge_x_pos,
//   data__river_edge_x_pos_list: where the river and its banks lie
// - state__river_section, cnt__section_stretches_left, cnt__stretch_blocks_left: how far the player has come, which
//   decides what may appear
// - data__random_lo, data__random_mid, data__random_hi: the random bits every choice is made from
// Mutates:
// - The object lists (12 slots: Y position, X position, motion bits, image, kind, left limit, right limit, explosion
//   countdown): stepped down one line, the lowest object dropped once it has left the playfield, a new one added in
//   front
// - cnt__free_object_slots: slots not in use; the first object in use stands at this index
// - idx__new_object_slot: slot of the object still coming in at the top, 12 when there is none
// - cnt__new_object_lines: lines until the newest object has come in completely
// - cnt__gunner_object_slot: slot of the gunner, stepped with the slots or set for a new gunner
// - state__tank_shape: for a new tank its sprite shape, one for the left and one for the right bank; 64, which stands
//   for no tank, when the new tank would be off the playfield
// - data__tank_y_pos: one line farther down, or the start position of a new tank
// - data__tank_x_pos: the start position of a new tank
// - data__tank_x_limit: how near to the water a new tank may start
// - data__tank_shell_y_pos: one line farther down
// - data__gunner_shot_y_pos: one line farther down, or the start position for a new gunner
// - data__gunner_shot_x_pos: 0, no shot, for a new gunner
// - data__tank_shell_x_speed_hi, data__tank_shell_x_speed_lo, cnt__tank_shell_step: made ready for a new tank
// - flag__is_tank_height_checked: 0 for a tank that comes with a bridge, 255 for one that comes without
// Notes:
// - Waits first until the raster interrupts have finished the playfield of this frame, so the lists do not move while
//   sprites are being loaded from them.
// - X positions count double pixels, so the playfield is 160 wide.
// - Object kinds: 7 enemy jet, 8 helicopter, 10 gunner, 12 balloon, 13 battleship, 14 bridge, 15 fuel depot. Kinds 0
//   and 1 are empty places: kind 0 takes so many lines that the second half of its block stays empty too, kind 1 leaves
//   the second half free.
// - The first block of a section stays empty: its first half gets kind 0.
// - Fuel depots get rarer with every section up to section 46, and from section 8 on the second half of a block gets an
//   object more and more often.
// - A bridge brings a tank whenever there is none, and that tank starts on the bank beside it. From section 7 on a tank
//   now and then comes without a bridge.
//----------------------------------------------------------------------------------------------------------------------
scroll_river_objects:
    lda cnt__river_block
    cmp #RIVER_BLOCK_COUNT              // 5: the split counter is back at its start, the playfield is drawn
    bne scroll_river_objects
    // Everything that lies on the river moves down one line with it: the tank, its shell, the gunner's shot and the 12
    // objects.
    inc data__tank_y_pos
    inc data__tank_shell_y_pos
    inc data__gunner_shot_y_pos
    inc data__object_y_pos_list
    .for (var i = 0; i < 11; i++) {
        inc data__object_1_y_pos + i
    }
    lda data__object_11_y_pos
    cmp #LINE_STATUS_AREA + 1           // below the playfield: the lowest object can go
    bcc check_entering_object
    ldx cnt__free_object_slots
    cpx #OBJECT_SLOT_COUNT              // 12: every slot is free
    bcs check_entering_object
    // The lowest object has left the playfield: drop it by moving the entries in front of it up one place in every
    // list, and count up the indexes that point into the lists.
    ldx #OBJECT_SLOT_COUNT - 2
shift_object_lists:
    lda data__object_y_pos_list,x
    sta data__object_1_y_pos,x
    lda data__object_x_pos_list,x
    sta data__object_x_pos_list+1,x
    lda data__object_motion_list,x
    sta data__object_motion_list+1,x
    lda data__object_image_list,x
    sta data__object_image_list+1,x
    lda data__object_kind_list,x
    sta data__object_kind_list+1,x
    lda data__object_min_x_pos_list,x   // left limit
    sta data__object_min_x_pos_list+1,x
    lda data__object_max_x_pos_list,x   // right limit
    sta data__object_max_x_pos_list+1,x
    lda cnt__object_explosion_step_list,x  // steps left of an explosion
    sta cnt__object_explosion_step_list+1,x
    dex
    bmi step_object_indexes
    cpx cnt__free_object_slots
    bcs shift_object_lists
step_object_indexes:
    ldx #(RIVER_BLOCK_COUNT + 1) * 2 - 1
step_next_object_index:
    inc data__sprite_7_object_slot_list,x  // 12 passes: six blocks for sprite 7, then six for sprite 6
    inc data__prev_sprite_7_object_slot_list,x
    dex
    bpl step_next_object_index
    lda data__object_slot_parity
    eor #$01
    sta data__object_slot_parity        // every index moved by one, so odd and even objects change places
    inc cnt__free_object_slots
    ldx cnt__gunner_object_slot
    cpx #OBJECT_SLOT_COUNT              // 12: there is no gunner
    bcs step_entering_object
    inc cnt__gunner_object_slot
step_entering_object:
    ldx idx__new_object_slot
    cpx #OBJECT_SLOT_COUNT              // 12: no object is coming in
    bcs check_entering_object
    inc idx__new_object_slot
check_entering_object:
    ldx idx__new_object_slot
    cpx #OBJECT_SLOT_COUNT              // 12: no object is coming in
    bcs check_object_line
    ldy cnt__new_object_lines
    dey
    bpl skip_new_object
    ldy #OBJECT_SLOT_COUNT              // 12: no object is coming in any more
    sty idx__new_object_slot
check_object_line:
    lda idx__river_block_line
    and #RIVER_BLOCK_LINES / 2 - 1      // lines 0 and 16 of the 32-line block
    bne skip_new_object
    ldx cnt__free_object_slots
    bne start_new_object
skip_new_object:
    jmp check_new_tank
start_new_object:
    // Take the free place in front of the first object for a new one, and choose its kind: a bridge, a fuel depot, an
    // enemy or nothing.
    dex
    stx cnt__free_object_slots
    stx idx__new_object_slot
    lda #$00
    sta state__new_object_width         // ordinary width, until the kind is known
    lda data__river_block_kind
    sta data__object_motion_list,x
    bpl check_second_half_object
    ldy #OBJECT_NONE_IN_HALF_BLOCK
    lda idx__river_block_line
    bne store_chosen_object
    lda #NEW_OBJECT_WIDE_BRIDGE
    sta state__new_object_width         // a bridge is a wide object
    ldy #OBJECT_BRIDGE                  // bridge
    lda data__land_width
    sec
    sbc #BRIDGE_BANK_OVERLAP
    bne store_chosen_object
check_second_half_object:
    ldy #OBJECT_NONE_IN_HALF_BLOCK
    lda idx__river_block_line
    beq choose_fuel_depot
    lda state__river_section
    sec
    sbc #SECTION_FIRST_SECOND_OBJECT    // sections below 8 leave the second half of a block empty
    bmi store_chosen_object
    cmp #SECTION_ALWAYS_SECOND_OBJECT - SECTION_FIRST_SECOND_OBJECT
    bcs choose_enemy_kind
    asl
    asl
    asl
    cmp data__random_hi
    bcs choose_enemy_kind
store_chosen_object:
    jmp store_new_object
choose_fuel_depot:
    dey
    lda cnt__section_stretches_left
    clc
    adc cnt__stretch_blocks_left
    cmp #STRETCHES_PER_SECTION + STRETCH_BLOCKS  // 18: first block of a section, which stays empty
    bcs store_chosen_object
    lda state__river_section
    cmp #SECTION_FEWEST_FUEL_DEPOTS     // fuel depots get no rarer after section 46
    bcc calc_fuel_depot_limit
    lda #SECTION_FEWEST_FUEL_DEPOTS
calc_fuel_depot_limit:
    eor #$FF
    sec
    adc #FUEL_DEPOT_CHANCE              // 63 less the section: the chance of a fuel depot falls as the game goes on
    asl
    cmp data__random_hi
    bcc choose_enemy_kind
    bit data__random_lo
    bvs keep_object_place               // half of these places stay empty
    ldy #OBJECT_FUEL_DEPOT              // fuel depot
    bne choose_object_place             // always taken
choose_enemy_kind:
    lda data__random_hi
    and #RANDOM_ENTRY_BITS
    tax
    ldy data__random_object_kind_list,x
    ldx state__river_section
    cpy #OBJECT_ENEMY_JET
    bne check_balloon_allowed
    cpx #SECTION_FIRST_ENEMY_JET        // no enemy jet before section 5
    bcs check_battleship_margin
    ldy #OBJECT_BATTLESHIP              // battleship instead
check_balloon_allowed:
    cpy #OBJECT_BALLOON
    bne check_battleship_margin
    lda idx__river_block_line
    bne use_helicopter
    cpx #SECTION_FIRST_BALLOON          // balloons only on line 0, and not before section 3
    bcs check_battleship_margin
use_helicopter:
    ldy #OBJECT_HELICOPTER              // helicopter
check_battleship_margin:
    cpy #OBJECT_BATTLESHIP
    bne choose_object_place
    lda #NEW_OBJECT_WIDE_BATTLESHIP
    sta state__new_object_width         // a battleship is a wide object
choose_object_place:
    // Choose where across the river the object starts. An odd section whose land keeps its size gives a random place
    // and a random direction. Otherwise the object starts near one side of its channel, and an enemy at the right side
    // sets off to the left.
    lda data__target_land_columns
    cmp data__prev_land_columns
    bne pick_wider_land
    sta data__new_object_land_columns
    lda state__river_section
    lsr
    bcc check_channel_width
    lda #RANDOM_PLACE_LAST
    ldx state__new_object_width
    beq limit_random_place
    lda #RANDOM_PLACE_LAST - WIDE_OBJECT_EXTRA_WIDTH
limit_random_place:
    sbc data__object_bank_margin
    sta temp__new_object_value
    lda data__random_lo
    and #RANDOM_PLACE_LAST
    clc
    adc data__object_bank_margin
    cmp temp__new_object_value
    bcc add_land_width
    lda temp__new_object_value
add_land_width:
    clc
    adc data__land_width
    bit data__random_lo
    bmi start_object_moving_left
keep_object_place:
    jmp store_new_object
pick_wider_land:
    bcs store_wider_land
    lda data__prev_land_columns
store_wider_land:
    sta data__new_object_land_columns
check_channel_width:
    ldx #LAND_COLUMNS_LARGEST - 1
    bit state__river_island
    bpl compare_channel_width
    dex
compare_channel_width:
    cpx data__new_object_land_columns
    bcs check_last_stretch
    cpy #OBJECT_ENEMY_JET               // a narrow channel stops every kind but the enemy jet
    beq check_last_stretch
    ldy #OBJECT_NONE_IN_HALF_BLOCK
    bne store_new_object                // always taken
check_last_stretch:
    ldx cnt__section_stretches_left
    dex
    bne check_battleship_room
    inc data__object_bank_margin
    inc data__object_bank_margin
    bne swap_battleship_for_helicopter
check_battleship_room:
    ldx #LAND_FOR_BATTLESHIP_MAX
    bit state__river_island
    bpl compare_battleship_room
    ldx #LAND_FOR_BATTLESHIP_ISLAND_MAX
compare_battleship_room:
    cpx data__new_object_land_columns
    bcs calc_place_beside_bank
swap_battleship_for_helicopter:
    cpy #OBJECT_BATTLESHIP
    bne calc_place_beside_bank
    lda #$00
    sta state__new_object_width         // a helicopter has the ordinary width
    ldy #OBJECT_HELICOPTER
calc_place_beside_bank:
    lda data__new_object_land_columns
    asl
    asl
    beq pick_river_side
    bit state__river_island
    bpl pick_river_side
    eor #$FF
    adc #RIVER_BAND_WIDTH / 2 + 1
    ldx data__random_lo
    stx data__object_side
    bpl allow_for_object_width
    eor #$FF
    adc #RIVER_BAND_WIDTH
    bne place_at_left_side
pick_river_side:
    bit data__random_lo
    bmi mirror_to_right_side
place_at_left_side:
    sec
    adc data__object_bank_margin
    bne store_new_object
mirror_to_right_side:
    eor #$FF
    adc #RIVER_BAND_WIDTH + 1
allow_for_object_width:
    cpy #OBJECT_FUEL_DEPOT
    sbc #OBJECT_WIDTH_ROOM              // room for the object's own width
    sbc data__object_bank_margin
    ldx state__new_object_width
    beq start_object_moving_left
    sbc #WIDE_OBJECT_EXTRA_WIDTH
start_object_moving_left:
    cpy #OBJECT_FUEL_DEPOT
    beq store_new_object
    pha
    ldx idx__new_object_slot
    lda data__object_motion_list,x
    ora #OBJECT_FACES_LEFT              // bit 3: the object sets off to the left
    sta data__object_motion_list,x
    pla
store_new_object:
    // Enter the new object in the lists. Now and then a helicopter becomes a gunner, one at a time.
    ldx idx__new_object_slot
    sec
    sbc #RIVER_TO_SPRITE_X
    sta data__new_object_x_offset
    lda data__river_left_edge_x_pos
    bit flag__is_river_moving_to_middle
    bpl store_new_object_x_pos
    cmp #LEFT_EDGE_STEERED_MIN
    bcs limit_river_left_edge
    lda #LEFT_EDGE_STEERED_MIN
limit_river_left_edge:
    cmp #LEFT_EDGE_MIDDLE_MAX
    bcc store_new_object_x_pos
    lda #LEFT_EDGE_MIDDLE_MAX
store_new_object_x_pos:
    clc
    adc data__new_object_x_offset
    sta data__object_x_pos_list,x
    tya
    sta data__object_image_list,x
    sta data__object_kind_list,x
    cmp #OBJECT_HELICOPTER
    bne set_object_limits
    lda cnt__section_stretches_left
    cmp #STRETCHES_LEFT_START_OVER      // no gunner in the first three stretches of a section
    bcs set_object_limits
    lda cnt__gunner_object_slot
    cmp #OBJECT_SLOT_COUNT              // below 12: there is a gunner already
    bcc set_object_limits
    lda data__random_mid
    and #CHANCE_BITS_GUNNER             // one helicopter in eight
    bne set_object_limits
    lda state__river_section
    cmp #SECTION_FIRST_GUNNER           // no gunner before section 13
    bcc set_object_limits
    lda #OBJECT_GUNNER                  // gunner
    sta data__object_image_list,x
    sta data__object_kind_list,x
    lda #$00
    sta data__gunner_shot_x_pos
    stx cnt__gunner_object_slot
    sty temp__new_object_value
    lda #Y_POS_LOWER_SHOT_ENTRY
    ldy idx__river_block_line
    beq start_gunner_shot
    lda #Y_POS_UPPER_SHOT_ENTRY
start_gunner_shot:
    sta data__gunner_shot_y_pos
    ldy temp__new_object_value
set_object_limits:
    // A moving object turns round at the edges of its channel: give it the left and right edge as limits. In a split
    // river the X position tells which of the two channels it is in.
    lda data__object_image_list,x
    tay
    cmp #OBJECT_HELICOPTER              // empty places and the enemy jet have no limits
    bcc start_object_entry
    bit state__river_island
    bmi check_second_channel
use_first_channel:
    lda data__river_edge_x_pos_list
    sta data__object_min_x_pos_list,x
    lda data__river_edge_1_x_pos
    sta data__object_max_x_pos_list,x
    jmp narrow_wide_object_limit
check_second_channel:
    lda flag__island_right_edge_x_pos
    bne pick_channel_by_x_pos
    ldy #OBJECT_NONE                    // island still too narrow to be drawn: this place stays empty
    lda idx__river_block_line
    beq clear_new_object
    iny
clear_new_object:
    tya
    sta data__object_x_pos_list,x
    sta data__object_kind_list,x
    sta data__object_image_list,x
    jmp start_object_entry
pick_channel_by_x_pos:
    lda data__object_x_pos_list,x
    cmp #X_POS_RIGHT_CHANNEL
    bcc use_first_channel
    lda flag__island_right_edge_x_pos
    sta data__object_min_x_pos_list,x
    lda data__right_channel_edge_x_pos
    sta data__object_max_x_pos_list,x
narrow_wide_object_limit:
    lda common.flag__is_object_double_width_list,y
    beq start_object_entry
    lda data__object_max_x_pos_list,x
    sec
    sbc #WIDE_OBJECT_EXTRA_WIDTH        // a double-width object turns 8 double pixels earlier
    sta data__object_max_x_pos_list,x
start_object_entry:
    lda data__new_object_lines_list,y
    clc
    adc #ENTRY_LINES_ADDED
    sta cnt__new_object_lines
    lda #Y_POS_LOWER_ENTRY
    ldy idx__river_block_line
    beq store_new_object_y_pos
    lda #Y_POS_UPPER_ENTRY              // second half: for sprite 7, whose pictures lie higher
store_new_object_y_pos:
    sta data__object_y_pos_list,x
    lda data__object_image_list,x
    cmp #OBJECT_GUNNER                  // a gunner with room to move sets off at once
    bne check_new_tank
    lda data__object_max_x_pos_list,x
    sec
    sbc data__object_min_x_pos_list,x
    cmp #X_RANGE_NEEDED_TO_MOVE
    bcc check_new_tank
    lda data__object_motion_list,x
    ora #OBJECT_MOVES
    sta data__object_motion_list,x
check_new_tank:
    // A new tank can come only at the start of a block and only while there is none. A bridge brings one every time.
    lda idx__river_block_line
    ora state__tank_shape
    cmp #SHAPE_EMPTY                    // line 0 of a block, and 64 as the tank's shape: there is no tank
    beq choose_tank_place
skip_new_tank:
    jmp count_entry_line
choose_tank_place:
    bit data__river_block_kind
    bpl check_bank_tank
    lda #Y_POS_LOWER_ENTRY
    sta data__tank_y_pos
    ldx #SHAPE_TANK_RIGHT_1             // tank shape for the left side; two shapes on is the one for the right
    lda #$00
    sta flag__is_tank_height_checked    // this tank drives on toward the bridge
    sta data__tank_shell_x_speed_lo
    lda #BRIDGE_TANK_SHELL_SPEED
    sta data__tank_shell_x_speed_hi
    lda #SHELL_STEP_HOLD_FIRE
    sta cnt__tank_shell_step
    lda data__random_lo
    and #TANK_BRIDGE_RIGHT_FROM * 2 - 1
    cmp #TANK_BRIDGE_RIGHT_FROM
    bcc place_bridge_tank
    inx
    inx
place_bridge_tank:
    stx state__tank_shape
    clc
    adc #TANK_BRIDGE_X_POS_MIN
    sta data__tank_x_pos
    ldy state__tank_shape
    jmp limit_tank_to_bank
check_bank_tank:
    bit state__river_island
    bmi skip_new_tank                   // never a bank tank beside a split river
    // Without a bridge a tank comes only beside an object, on land of middle size and in the middle of a section.
    ldx idx__new_object_slot
    lda data__object_image_list,x
    cmp #OBJECT_HELICOPTER              // from the helicopter up: not an enemy jet or an empty place
    bcc skip_new_tank
    lda state__river_section
    cmp #SECTION_FIRST_BANK_TANK        // not before section 7
    bcc skip_new_tank
    lda cnt__section_stretches_left
    cmp #STRETCHES_LEFT_BANK_TANK       // not in the last four stretches of a section
    bcc skip_new_tank
    cmp #STRETCHES_LEFT_START_OVER      // nor in the first three stretches
    bcs skip_new_tank
    lda data__random_mid
    and #CHANCE_BITS_BANK_TANK          // one chance in four
    bne skip_new_tank
    ldx data__target_land_columns
    cpx data__prev_land_columns
    bcc check_tank_land_size
    ldx data__prev_land_columns
check_tank_land_size:
    cpx #LAND_FOR_TANK_MIN
    bcc skip_new_tank
    cpx #LAND_TOO_LARGE_FOR_TANK
    bcs skip_new_tank
    lda data__random_mid
    lsr
    lsr
    lsr
    ldy state__river_section
    cpy #SECTION_SHELL_SPEEDS_REVERSED  // section 10 takes the speeds in reverse order
    bne choose_shell_speed
    eor #SHELL_SPEED_REVERSE_BITS
choose_shell_speed:
    and #SHELL_SPEED_RANDOM_BITS
    bne store_shell_speed
    bit state__river_island
    bmi store_shell_speed
    cpx #LAND_FOR_SLOWER_SHELL_MIN
    bcs store_shell_speed
    lda #SHELL_SPEED_FASTEST            // little land means a wide river: the fastest shell
store_shell_speed:
    tay
    lda data__tank_shell_x_speed_list,y
    sta data__tank_shell_x_speed_hi
    lda data__tank_shell_x_speed_list+1,y
    sta data__tank_shell_x_speed_lo
    ldy #SHAPE_TANK_RIGHT_1
    bit state__river_island
    bpl choose_tank_bank
    // Would put a tank on the island of a split river, but split rivers have already been turned away above, so this
    // never runs.
    lda state__land_scenery
    bne skip_island_tank
    cpx #LAND_TOO_LARGE_FOR_ISLAND_TANK
    bcs skip_island_tank
    cpx #LAND_FOR_ISLAND_TANK_MIN
    bcc skip_island_tank
    lda data__random_mid
    lsr
    bcc place_island_tank
    iny
    iny
place_island_tank:
    lda #TANK_PLACE_MIDDLE + 8
    bne add_tank_margin                 // always taken
skip_island_tank:
    jmp count_entry_line
choose_tank_bank:
    lda state__river_section
    lsr
    lda data__bank_tank_x_pos_list,x
    bcc choose_tank_bank_in_even_section
    lda data__random_mid
    and #TANK_RANDOM_PLACES * 2 - 1
    cmp #TANK_RANDOM_PLACES
    bcc check_scenery_in_odd_section
    adc #TANK_RANDOM_RIGHT_GAP - 1
    ldx state__land_scenery
    beq use_right_bank_in_odd_section
    bpl mirror_tank_in_odd_section
use_right_bank_in_odd_section:
    iny
    iny
    bne add_river_left_edge             // always taken
check_scenery_in_odd_section:
    ldx state__land_scenery
    bpl add_river_left_edge
    iny
    iny
mirror_tank_in_odd_section:
    eor #$FF
    sec
    adc #RIVER_BAND_WIDTH - TANK_WIDTH_ROOM
add_river_left_edge:
    clc
    adc data__river_left_edge_x_pos
    sec
    sbc #RIVER_TO_SPRITE_X
    jmp store_new_tank
choose_tank_bank_in_even_section:
    cmp #TANK_PLACE_MIDDLE
    bcc check_scenery_in_even_section
    ldx state__land_scenery
    beq use_right_bank_in_even_section
    bpl mirror_tank_in_even_section
use_right_bank_in_even_section:
    iny
    iny
    bne add_tank_margin                 // always taken
check_scenery_in_even_section:
    ldx state__land_scenery
    bpl add_tank_margin
    iny
    iny
mirror_tank_in_even_section:
    eor #$FF
    sec
    adc #PLAYFIELD_WIDTH - TANK_WIDTH_ROOM
add_tank_margin:
    clc
    adc #SCREEN_TO_SPRITE_X
store_new_tank:
    sta data__tank_x_pos
    sty state__tank_shape
    lda #SHELL_STEP_HOLD_FIRE
    sta cnt__tank_shell_step
    sta flag__is_tank_height_checked
    lda #Y_POS_LOWER_ENTRY
    sta data__tank_y_pos
    ldy state__tank_shape
    lda state__river_island
    bpl limit_tank_to_bank
    // The two limits for a tank beside a split river are never used either, as no tank is placed there.
    cpy #SHAPE_TANK_LEFT_1
    bcc limit_tank_to_island
    lda data__river_edge_1_x_pos
    adc #TANK_BANK_GAP
    bne compare_right_bank_limit
limit_tank_to_island:
    lda flag__island_right_edge_x_pos
    sbc #TANK_BANK_GAP
    bne compare_left_bank_limit
limit_tank_to_bank:
    // Keep the tank on dry land: one on the left bank stays left of the river's left edge, one on the right bank stays
    // right of its right edge.
    cpy #SHAPE_TANK_LEFT_1
    bcc limit_tank_to_left_bank
    lda data__river_edge_1_x_pos
    adc #TANK_BANK_GAP
    bne compare_right_bank_limit
limit_tank_to_left_bank:
    lda data__river_edge_x_pos_list
    sbc #TANK_BANK_GAP
compare_left_bank_limit:
    sta data__tank_x_limit
    lda data__tank_x_pos
    cmp data__tank_x_limit
    bcc shift_tank_in_one_section
use_tank_limit:
    lda data__tank_x_limit
    sta data__tank_x_pos
    bne shift_tank_in_one_section
compare_right_bank_limit:
    sta data__tank_x_limit
    cmp data__tank_x_pos
    bcs use_tank_limit
shift_tank_in_one_section:
    // Section 52 alone moves its bank tanks 20 double pixels to the right, after their place has been checked against
    // the bank. It is most likely a repair by hand: a section always looks the same, and a tank most likely stood in a
    // bad place there.
    lda state__river_section
    cmp #SECTION_TANKS_SHIFTED
    bne check_tank_on_playfield
    lda cnt__section_stretches_left
    cmp #STRETCHES_LEFT_TANK_SHIFT      // not in the last three stretches
    bcc check_tank_on_playfield
    clc
    lda #TANK_SHIFT_DISTANCE
    adc data__tank_x_pos
    sta data__tank_x_pos
check_tank_on_playfield:
    lda data__tank_x_pos
    sec
    sbc #TANK_X_POS_MIN
    cmp #PLAYFIELD_WIDTH
    bcc count_entry_line
    ldx #SHAPE_EMPTY                    // off the side of the playfield: no tank after all
    stx state__tank_shape
    ldx #$00
    sta data__tank_x_pos                // A, not the 0 just loaded into X; no tank is left to show it
    sta data__tank_y_pos
count_entry_line:
    dec cnt__new_object_lines
    rts

.segment RiverObjects4

//----------------------------------------------------------------------------------------------------------------------
// Turns the joystick into the jet's flight for one step: its sideways position, its banking image and its speed, and
// fires or flies on its missile.
// Requires:
// - data__curr_player: which joystick port to read (0 = port 1, anything else = port 2)
// - data__jet_x_step_mode: bit 7 set would make every step to the right a full one
// Mutates:
// - data__jet_x_speed: sideways speed, 0 with the stick centered, 16 more on each step it is held left or right, up to
//   240
// - data__jet_x_pos: the jet's sideways position, in units of two pixels
// - data__jet_x_pos_fraction: the part of the position below one unit, in 1/256
// - state__jet_sprite_shape: the jet's sprite image ($9D level, $9E banking right, $9F banking left)
// - data__jet_speed: the jet's speed, $40 (slowest) to $FE (fastest)
// - data__missile_y_pos: the missile's sprite line, 0 while no missile flies
// - cnt__missile_sound: 32 when a missile is fired, counted down by the sound routine
// - Y: the missile's sprite image ($D5, or $40 with no missile)
// Notes:
// - Sideways movement speeds up the longer the stick is held. Once the speed can rise no further, the jet moves one
//   whole unit on every step.
// - Stick forward raises the speed by 2 and stick back lowers it by 2. With neither, the speed drifts back by 2 to the
//   cruising speed of $80.
// - Only one missile flies at a time. It climbs 4 lines a step, and a held fire button fires the next one as soon as it
//   is gone.
// - No instruction stores to data__jet_x_step_mode by its own address, so the full step to the right is most likely a
//   leftover.
//----------------------------------------------------------------------------------------------------------------------
steer_jet_and_missile:
    jsr read_player_joystick
    // Sideways: pick the banking image, raise the side speed, and add it to or take it from the position.
    ldx #SHAPE_JET
    lda data__joystick_direction
    tay
    and #JOYSTICK_LEFT | JOYSTICK_RIGHT
    eor #JOYSTICK_LEFT | JOYSTICK_RIGHT
    bne raise_side_speed
    sta data__jet_x_speed               // A is 0: the stick is centered
    sta data__jet_x_pos_fraction
    beq keep_jet_image                  // always taken: the stick is centered
raise_side_speed:
    lda data__jet_x_speed
    clc
    adc #JET_SIDE_SPEED_STEP
    bcs pick_bank_direction             // top speed: keep it, and carry set now means a whole unit
    sta data__jet_x_speed
pick_bank_direction:
    inx
    tya
    and #JOYSTICK_RIGHT
    beq bank_jet_right
    inx
    bcs step_jet_left
    lda data__jet_x_pos_fraction
    sec
    sbc data__jet_x_speed
    bcs keep_jet_x_fraction
step_jet_left:
    dec data__jet_x_pos
    bne keep_jet_x_fraction             // a position of 0 runs on into the move to the right
bank_jet_right:
    bcs step_jet_right
    lda data__jet_x_pos_fraction
    bit data__jet_x_step_mode
    bpl add_side_speed
    lda #$FF                            // adding any side speed to this carries: a full step
add_side_speed:
    adc data__jet_x_speed
    bcc keep_jet_x_fraction
step_jet_right:
    inc data__jet_x_pos
keep_jet_x_fraction:
    sta data__jet_x_pos_fraction
keep_jet_image:
    stx state__jet_sprite_shape
    // Forward speed: faster with the stick forward, slower with it back, otherwise back toward the cruising speed.
    ldx data__jet_speed
    tya
    lsr
    bcs check_stick_back
speed_up_jet:
    txa
    adc #JET_SPEED_STEP
    bcc keep_jet_speed
    bcs update_missile                  // always taken
check_stick_back:
    lsr
    bcc slow_down_jet
    txa
    asl
    bcc speed_up_jet
    beq update_missile
slow_down_jet:
    txa
    cmp #JET_SPEED_SLOWEST + 1          // slowest speed is $40
    bcc update_missile
    sbc #JET_SPEED_STEP
keep_jet_speed:
    sta data__jet_speed
update_missile:
    // Missile: fly on the one in the air, or fire a new one if the button is held. All four screens get its image.
    lda data__missile_y_pos
    bne move_missile_up
    lda data__joystick_fire_button
    bne hide_missile
    lda #WHITE
    sta SP1COL
    lda #SOUND_STEPS_MISSILE
    sta cnt__missile_sound
    lda #Y_POS_MISSILE_START            // first line shown is 4 less, just below the jet's top line
move_missile_up:
    sec
    sbc #MISSILE_CLIMB_LINES
    sta SP1Y
    ldy #SHAPE_MISSILE
    cmp #Y_POS_MISSILE_GONE             // above this line the missile has left the river
    bcs show_missile_image
hide_missile:
    lda #$00
    ldy #SHAPE_EMPTY
show_missile_image:
    sta data__missile_y_pos
    sty data__playfield_screen_0_missile_shape
    sty data__playfield_screen_1_missile_shape
    sty data__playfield_screen_2_missile_shape
    sty data__playfield_screen_3_missile_shape
    rts

//----------------------------------------------------------------------------------------------------------------------
// Acts on the frame's sprite collisions: what the missile hit, what the jet touched, and what the tank's shell burst
// on.
// Requires:
// - Y: any value; every path that uses Y loads it with an object slot first
// - state__jet_sprite_shape: the jet is tested only while this is one of its three flying images
// - cnt__tank_shell_step: the shell is tested only from step 17 on
// Mutates:
// - data__missile_y_pos: 0 when the missile hit something or the jet flew into a bridge, which ends the missile's
//   flight
// - cnt__tank_shell_step: stepped by one, which lets the tank fire, when a bridge falls, the bridge number has reached
//   5 and the tank is close enough to the water: less than 41 units from data__tank_x_limit on the left bank, less than
//   65 on the right one
// - state__tank_shape: $D8, the destroyed tank, when a bridge falls with the tank on it
// - idx__hit_object_type: the image number of the object shot, or 16 for a bridge with the tank on it; a bridge the jet
//   flew into gives no points
// - state__collision_event: what destroyed the jet: 4 river bank, 14 bridge, 31 enemy, 255 tank's shell; left alone
//   when the jet is safe
// - data__curr_bridge_lo, flag__curr_bridge_hi: one more, in decimal, for each bridge destroyed
// - cnt__bridge_destroyed, cnt__bridge_flash: one more, and 23 frames of color flash, for each bridge destroyed
// - cnt__fuel: 3 more for each call in which the jet touches a fuel depot, up to 255
// - data__fuel_fraction: 255 when the fuel reaches its top
// - state__voice_1_sound, cnt__voice_1_sound: the sound of refueling, 4, or 3 once the fuel is at its top
// - data__object_image_list: 2 or 4, an explosion, for an object that was hit, with a countdown of 6
// - cnt__explosion_sound: 31 when the missile or the jet hits an object
// Notes:
// - The collision registers are saved once for each of the six river blocks on the screen, because sprites 6 and 7 show
//   other objects in each block. A block's record is paired with the object slots those two sprites showed there.
// - The records say which sprites were in a collision, not which pairs, so the object is taken to be the one on sprite
//   7, or else the one on sprite 6.
// - Images below 7 are passed over: 0 and 1 stand for no object, 2 to 5 are an explosion, and 6 is never used.
// - Images 7 to 15 are the enemy jet, the helicopter (8 and 9), the gunner (10 and 11), the balloon, the battleship,
//   the bridge and the fuel depot.
// - The jet stays at one height, so only the two lowest blocks are tested for it.
//----------------------------------------------------------------------------------------------------------------------
handle_collisions:
    // The missile against the river bank, in all six blocks. A hit ends the missile's flight and skips the test against
    // objects.
    ldx #RIVER_BLOCK_COUNT
check_missile_hit_bank:
    lda data__prev_sprite_hit_bg_list,x
    and #SPRITE_BIT_MISSILE             // sprite 1, the missile, against the river bank
    beq next_missile_bank_block
remove_missile:
    lda #$00
    sta data__missile_y_pos
    sta SP1Y
    lda #SHAPE_EMPTY                    // sprite image used while no missile is in flight
    sta data__playfield_screen_0_missile_shape
    sta data__playfield_screen_1_missile_shape
    sta data__playfield_screen_2_missile_shape
    sta data__playfield_screen_3_missile_shape
    jmp check_jet_is_flying
next_missile_bank_block:
    dex
    bpl check_missile_hit_bank
    // The missile against the objects on sprites 6 and 7. The first object found with image 7 or higher explodes and is
    // passed on for scoring.
    ldx #RIVER_BLOCK_COUNT
check_missile_hit_object:
    lda data__prev_sprite_hit_sprite_list,x
    and #SPRITE_BIT_MISSILE
    beq test_shot_object_image
    lda data__prev_sprite_hit_sprite_list,x
    asl
    bcc check_missile_hit_sprite_6
    ldy data__prev_sprite_7_object_slot_list,x
    lda #OBJECT_EXPLOSION               // explosion image for an object on sprite 7; sprite 6 gets 4
    bne get_shot_object                 // always taken
check_missile_hit_sprite_6:
    asl
    bcc skip_if_nothing_to_hit
    ldy data__prev_sprite_6_object_slot_list,x
    lda #OBJECT_LOW_EXPLOSION
get_shot_object:
    sta data__explosion_image
    cpy #OBJECT_SLOT_COUNT              // only slots 0 to 11 hold an object
    bcs next_missile_object_block
    lda data__object_image_list,y
test_shot_object_image:
    cmp #OBJECT_ENEMY_JET               // A is 0 here when the block had no hit, so that is rejected too
skip_if_nothing_to_hit:
    bcc next_missile_object_block
    cmp #OBJECT_BRIDGE                  // the bridge
    bne score_shot_object
destroy_bridge:
    // A bridge is destroyed, by the missile or by the jet flying into it: count it, and either score the tank that was
    // on it or, from a bridge count of 5 on, let a tank close by start firing. Both ways end the missile's flight.
    lda #BRIDGE_FLASH_FRAMES
    sta cnt__bridge_flash               // frames of color flash
    sed
    clc
    lda data__curr_bridge_lo
    adc #$01
    sta data__curr_bridge_lo
    lda flag__curr_bridge_hi
    adc #$00
    sta flag__curr_bridge_hi
    cld
    inc cnt__bridge_destroyed
    lda data__prev_sprite_hit_sprite_list,x
    and #SPRITE_BIT_TANK                // sprite 5, the tank, was in a collision in this block too
    beq check_tank_may_fire
    lda data__prev_sprite_hit_sprite_list,x
    and #SPRITE_BIT_LOWER_OBJECT | SPRITE_BIT_UPPER_OBJECT
    beq check_tank_may_fire
    lda #SHAPE_LOW_EXPLOSION_1          // the destroyed tank
    sta state__tank_shape
    lda #OBJECT_BRIDGE_WITH_TANK        // scoring event 16: bridge with the tank on it
    ldx state__collision_event
    beq store_scoring_event
    lda #OBJECT_NONE                    // no points when the jet has crashed
    beq store_scoring_event             // always taken
check_tank_may_fire:
    lda flag__curr_bridge_hi
    bne measure_tank_distance
    lda data__curr_bridge_lo
    cmp #TANK_FIRES_FROM_BRIDGE         // a falling bridge starts no shell before the bridge count is 5
    bcc score_shot_object
measure_tank_distance:
    lda state__tank_shape
    cmp #SHAPE_TANK_LEFT_1
    bcs measure_right_bank_tank_distance
    lda data__tank_x_limit
    sec
    sbc data__tank_x_pos
    cmp #TANK_LEFT_FIRING_DISTANCE
    jmp start_tank_shell_if_close
measure_right_bank_tank_distance:
    lda data__tank_x_pos
    sbc data__tank_x_limit
    cmp #TANK_RIGHT_FIRING_DISTANCE
start_tank_shell_if_close:
    bcs score_shot_object
    inc cnt__tank_shell_step
score_shot_object:
    lda state__collision_event
    bne start_object_explosion
    lda data__object_image_list,y
store_scoring_event:
    sta idx__hit_object_type
start_object_explosion:
    lda data__explosion_image
    sta data__object_image_list,y
    lda #OBJECT_EXPLOSION_STEPS
    sta cnt__object_explosion_step_list,y  // steps the explosion lasts, 8 frames each
    lda #SOUND_STEPS_EXPLOSION
    sta cnt__explosion_sound
    jmp remove_missile
next_missile_object_block:
    dex
    bmi check_jet_is_flying
    jmp check_missile_hit_object
check_jet_is_flying:
    // The jet, while it is flying: a fuel depot fills the tank, a bridge or an enemy destroys the jet, and so does the
    // river bank.
    lda state__jet_sprite_shape
    sec
    sbc #SHAPE_JET
    cmp #SHAPE_JET_BANKING_LEFT - SHAPE_JET + 1
    bcc check_jet_blocks
    jmp check_tank_shell_burst
check_jet_blocks:
    ldx #BLOCKS_AT_JET_HEIGHT - 1
check_jet_hit_object:
    lda data__prev_sprite_hit_sprite_list,x
    and #SPRITE_BIT_GUNNER_SHOT         // sprite 3 in a collision: only the river bank is tested here
    bne check_jet_bank_blocks
    lda data__prev_sprite_hit_sprite_list,x
    and #SPRITE_BIT_JET
    beq next_jet_object_block
    lda data__prev_sprite_hit_sprite_list,x
    asl
    bcc check_jet_hit_sprite_6
    ldy data__prev_sprite_7_object_slot_list,x
    lda #OBJECT_EXPLOSION
    bne get_touched_object              // always taken
check_jet_hit_sprite_6:
    asl
    bcc next_jet_object_block
    lda #OBJECT_LOW_EXPLOSION
    ldy data__prev_sprite_6_object_slot_list,x
get_touched_object:
    sta data__explosion_image
    cpy #OBJECT_SLOT_COUNT
    bcs next_jet_object_block
    lda data__object_image_list,y
    cmp #OBJECT_FUEL_DEPOT              // fuel depot
    bcc check_jet_hit_bridge
    bne check_jet_bank_blocks
    lda cnt__fuel
    adc #FUEL_REFUEL_STEP - 1           // carry is set by the image compare above, so this adds 3
    ldx #SOUND_REFUELING
    bcc store_fuel_level
    lda #FUEL_FULL
    sta data__fuel_fraction
    ldx #SOUND_FUEL_FULL                // another sound once the tank is full
store_fuel_level:
    sta cnt__fuel
    cpx state__voice_1_sound
    beq finish_refuel
    stx state__voice_1_sound
    lda #SOUND_STEPS_REFUEL
    sta cnt__voice_1_sound
finish_refuel:
    jmp end_collision_checks
check_jet_hit_bridge:
    cmp #OBJECT_BRIDGE
    bcc check_jet_hit_enemy
    sta state__collision_event
    jmp destroy_bridge
check_jet_hit_enemy:
    cmp #OBJECT_ENEMY_JET
    bcc check_jet_bank_blocks
    lda data__explosion_image
    sta data__object_image_list,y
    lda #OBJECT_EXPLOSION_STEPS
    sta cnt__object_explosion_step_list,y  // steps the explosion lasts, 8 frames each
    lda #SOUND_STEPS_EXPLOSION
    sta cnt__explosion_sound
    sta state__collision_event
    jmp end_collision_checks
next_jet_object_block:
    dex
    bpl check_jet_hit_object
check_jet_bank_blocks:
    ldx #BLOCKS_AT_JET_HEIGHT - 1
check_jet_hit_bank:
    lda data__prev_sprite_hit_bg_list,x
    and #SPRITE_BIT_JET_OVERLAY         // sprite 2, the bar in the middle of the jet: a wing over land does no harm
    beq next_jet_bank_block
    sta state__collision_event          // A is 4, the event code for the river bank
    jmp end_collision_checks
next_jet_bank_block:
    dex
    bpl check_jet_hit_bank
check_tank_shell_burst:
    // The tank's shell, once it has burst: it destroys the jet, or else blows up an object it touches, a bridge or a
    // fuel depot too. That gives no points, and a bridge lost this way is not counted.
    lda cnt__tank_shell_step
    bmi end_collision_checks
    cmp #SHELL_STEP_BURST               // step 17: the shell bursts, and only then can it do harm
    bcc end_collision_checks
    ldx #RIVER_BLOCK_COUNT
check_shell_hit_object:
    lda data__prev_sprite_hit_sprite_list,x
    and #SPRITE_BIT_TANK_SHELL          // sprite 4, the tank's shell
    beq next_shell_block
    lda data__prev_sprite_hit_sprite_list,x
    lsr
    bcc check_shell_hit_sprite_7
    lda #COLLISION_WITH_SHELL
    sta state__collision_event
    bne end_collision_checks            // always taken
check_shell_hit_sprite_7:
    asl
    asl
    bcc check_shell_hit_sprite_6
    ldy data__prev_sprite_7_object_slot_list,x
    lda #OBJECT_EXPLOSION
    bne start_explosion_from_shell      // always taken
check_shell_hit_sprite_6:
    asl
    bcc next_shell_block
    ldy data__prev_sprite_6_object_slot_list,x
    lda #OBJECT_LOW_EXPLOSION
    bne start_explosion_from_shell      // always taken
next_shell_block:
    dex
    bpl check_shell_hit_object
    bmi end_collision_checks            // always taken
start_explosion_from_shell:
    sta data__explosion_image
    cpy #OBJECT_SLOT_COUNT
    bcs end_collision_checks
    lda data__object_image_list,y
    cmp #OBJECT_ENEMY_JET               // below 7: no object, or one already exploding
    bcc next_shell_block
    lda data__explosion_image
    sta data__object_image_list,y
    lda #OBJECT_EXPLOSION_STEPS
    sta cnt__object_explosion_step_list,y  // steps the explosion lasts, 8 frames each
end_collision_checks:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Moves the helicopter gunner's shot one step across the river, fires the next one when it is gone, and checks whether
// it hit the jet.
// Mutates:
// - data__gunner_shot_x_pos: the flying shot's X position in steps of two pixels; 0 once the shot touches the river
//   bank or leaves at the bottom; left as it is while the shot is only hidden
// - data__gunner_shot_y_pos: 0 once the shot has reached Y 211, otherwise unchanged
// - cnt__gunner_shot_sound: 8 when a new shot is fired, which starts its sound
// - state__collision_event: 9 when the shot hit the jet, otherwise unchanged
// Notes:
// - The shot is sprite 3. A new one starts 16 pixels to the side the gunner faces. It flies four pixels a step, each
//   time the way the gunner faces then, so it turns round when the gunner does.
// - Only the sideways flight is done here: the shot's Y position is stepped where the river scrolls, so the shot moves
//   down with the river.
// - A shot that touches the river bank is gone. The next one waits until the sound of the last shot has ended.
// - With no gunner, with the gunner's slot no longer holding one, with the shot still above Y 59 or while play holds it
//   back, the shot is only hidden: sprite 3 gets X 0 and data__gunner_shot_x_pos keeps its value. So after the gunner
//   is destroyed in mid-shot the cell stays non-zero, sprite 3 keeps the shot's image and the hit test still runs,
//   until the shot's Y reaches 211 or the next gunner is placed. A hidden shot cannot hit the jet, which never comes to
//   X 0; only a hit already recorded still counts.
// - A hit on the jet means that sprite 0 and sprite 3 are both marked in one of the saved collision records of the two
//   lowest blocks.
//----------------------------------------------------------------------------------------------------------------------
move_gunner_shot:
    ldx cnt__gunner_object_slot
    cpx #OBJECT_SLOT_COUNT              // 12 object slots; 12 means there is no gunner
    bcs hide_gunner_shot
    lda data__object_image_list,x
    and #$0F ^ ANIMATION_FRAME_BIT
    cmp #OBJECT_GUNNER                  // images 10 and 11 are the gunner; a destroyed one has another
    bne hide_gunner_shot
    lda data__gunner_shot_y_pos
    cmp #Y_POS_FIRE_ALLOWED             // no shot until its Y, which scrolls with the river, reaches 59
    bcs check_gunner_shot_allowed
hide_gunner_shot:
    lda #$00                            // X 0 for the sprite only: the X position cell keeps its value
    jmp show_gunner_shot
check_gunner_shot_allowed:
    bit cnt__frame_and_demo_flag
    bmi check_gunner_shot_hit_bank
    lda cnt__play_restart_countdown
    bne hide_gunner_shot
check_gunner_shot_hit_bank:
    lda data__prev_block_5_sprite_hit_bg
    ora data__prev_block_4_sprite_hit_bg
    ora data__prev_block_3_sprite_hit_bg
    ora data__prev_block_2_sprite_hit_bg
    ora data__prev_block_1_sprite_hit_bg
    ora data__prev_sprite_hit_bg_list
    and #SPRITE_BIT_GUNNER_SHOT         // bit 3: sprite 3 met background in one of the six saved records
    beq fire_or_fly_gunner_shot
    lda #$00
    sta data__gunner_shot_x_pos
    beq show_gunner_shot                // always taken
fire_or_fly_gunner_shot:
    lda data__gunner_shot_x_pos
    bne fly_gunner_shot
    lda cnt__gunner_shot_sound
    bne !return+
    ldy #GUNNER_SHOT_START_DISTANCE
    sty cnt__gunner_shot_sound
    lda data__object_motion_list,x
    and #OBJECT_FACES_LEFT
    beq place_new_gunner_shot
    ldy #256 - GUNNER_SHOT_START_DISTANCE  // -8: the gunner faces left
place_new_gunner_shot:
    tya
    clc
    adc data__object_x_pos_list,x
    sta data__gunner_shot_x_pos
    jmp show_gunner_shot
fly_gunner_shot:
    ldy #GUNNER_SHOT_SPEED
    lda data__object_motion_list,x
    and #OBJECT_FACES_LEFT
    beq step_gunner_shot
    ldy #256 - GUNNER_SHOT_SPEED
step_gunner_shot:
    tya
    clc
    adc data__gunner_shot_x_pos
    sta data__gunner_shot_x_pos
show_gunner_shot:
    // Shows the shot, or hides it at X 0, under the left border. The image number goes to all four playfield screens,
    // because the scrolling changes which of them is shown; it is the shot's image for as long as the X position cell
    // is not 0, also while the shot is hidden.
    asl                                 // two pixels a unit; bit 8 of X stays in the carry until the BCC
    sta SP3X                            // bits %.......0
    lda MSIGX                           // an interrupt before the write below loses its own change
    and #$FF ^ SPRITE_BIT_GUNNER_SHOT
    bcc write_gunner_shot_x_high_bit
    ora #SPRITE_BIT_GUNNER_SHOT
write_gunner_shot_x_high_bit:
    sta MSIGX
    lda data__gunner_shot_y_pos
    cmp #LINE_STATUS_AREA               // Y 211 and beyond: the shot has left at the bottom
    bcc write_gunner_shot_y_pos
    lda #$00
    sta data__gunner_shot_x_pos
    sta data__gunner_shot_y_pos
write_gunner_shot_y_pos:
    sta SP3Y
    ldy #SHAPE_GUNNER_SHOT
    lda data__gunner_shot_x_pos
    bne write_gunner_shot_image
    ldy #SHAPE_EMPTY                    // the image that sprites with nothing to show get
write_gunner_shot_image:
    sty data__playfield_screen_0_gunner_shot_shape
    sty data__playfield_screen_1_gunner_shot_shape
    sty data__playfield_screen_2_gunner_shot_shape
    sty data__playfield_screen_3_gunner_shot_shape
    // Looks for a hit on the jet in two of the saved sprite collision records: sprite 0 (the jet) and sprite 3 (the
    // shot) must both be marked in the same record. Skipped only when the X position cell is 0.
    lda data__gunner_shot_x_pos
    beq !return+
    ldy #BLOCKS_AT_JET_HEIGHT - 1
    ldy #BLOCKS_AT_JET_HEIGHT - 1       // loaded twice, to no effect
check_gunner_shot_hit_jet:
    lda data__prev_sprite_hit_sprite_list,y
    and #SPRITE_BIT_JET | SPRITE_BIT_GUNNER_SHOT
    cmp #SPRITE_BIT_JET | SPRITE_BIT_GUNNER_SHOT
    bne next_gunner_shot_block
    sta state__collision_event          // A is 9, the event code for the gunner's shot
    beq !return+                        // always taken
next_gunner_shot_block:
    dey
    bpl check_gunner_shot_hit_jet
!return:
    rts

.segment RiverObjects5

//----------------------------------------------------------------------------------------------------------------------
// Lines that each kind of new object takes to come in at the top of the river, less 4: scroll_river_objects adds the 4
// and places no other object until that many lines have scrolled.
// Indexed by the kind of object, 0 to 15: 0 and 1 empty places, 7 enemy jet, 8 helicopter, 10 gunner, 12 balloon, 13
// battleship, 14 bridge, 15 fuel depot. The entries of 19 and 23 are still running 16 lines later, so an empty place of
// kind 0, a balloon, a bridge and a fuel depot also keep the second half of their river block empty.
//----------------------------------------------------------------------------------------------------------------------
data__new_object_lines_list:
    .byte entry_lines(27), entry_lines(9)
    .byte entry_lines(9), entry_lines(9), entry_lines(9)
    .byte entry_lines(9), entry_lines(9), entry_lines(9)
    .byte entry_lines(13), entry_lines(13), entry_lines(13), entry_lines(13)
    .byte entry_lines(23)
    .byte entry_lines(11)
    .byte entry_lines(23)
    .byte entry_lines(27)

//----------------------------------------------------------------------------------------------------------------------
// Kinds of river object, picked with the low three bits of data__random_hi for the next new object: 13 a battleship, 8
// a helicopter, 7 an enemy jet, 12 a balloon. scroll_river_objects puts a battleship in place of the jet before river
// section 5, and a helicopter in place of a balloon before section 3 or in the second half of a river block.
//----------------------------------------------------------------------------------------------------------------------
data__random_object_kind_list:
    .byte OBJECT_BATTLESHIP,OBJECT_HELICOPTER,OBJECT_BATTLESHIP,OBJECT_HELICOPTER
    .byte OBJECT_ENEMY_JET,OBJECT_BATTLESHIP,OBJECT_HELICOPTER,OBJECT_BALLOON

.segment RiverObjects6

//----------------------------------------------------------------------------------------------------------------------
// Sideways speeds of the tank's shell: five entries of two bytes, the whole part first and then the fraction in 256ths,
// in steps of two pixels. The speeds are 1.5, 1.5, 1.5, 2 and 4.
// scroll_river_objects reads both bytes with one even index, 0 to 8, when it places a tank without a bridge: random
// bits pick one of the first four, and the fastest is for a wide river.
//----------------------------------------------------------------------------------------------------------------------
data__tank_shell_x_speed_list:
    .byte >shell_speed(1.5), <shell_speed(1.5)
    .byte >shell_speed(1.5), <shell_speed(1.5)
    .byte >shell_speed(1.5), <shell_speed(1.5)
    .byte >shell_speed(2), <shell_speed(2)
    .byte >shell_speed(4), <shell_speed(4)

//----------------------------------------------------------------------------------------------------------------------
// Height steps of the tank's shell, added to its Y position: $FF is one line up, 1 is one line down. The index is
// cnt__tank_shell_step, 1 to 16, from a base one byte before the table.
//----------------------------------------------------------------------------------------------------------------------
data__tank_shell_y_step_list:
    .byte -1, 0, -1, 0
    .byte 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0

.segment RiverObjects7

//----------------------------------------------------------------------------------------------------------------------
// Place of a new tank on the bank, in steps of two pixels before 12 is added. The index is the width of the land in
// character columns, the smaller one of two neighboring river blocks; no tank is placed on land narrower than 5 columns
// or wider than 13. A place of 80 or more is on the right bank. Read in even river sections; in odd ones the place is
// random.
//----------------------------------------------------------------------------------------------------------------------
data__bank_tank_x_pos_list:
    .byte 0, 0
    .byte right_bank_place(2), 4
    .byte right_bank_place(12), 16
    .byte right_bank_place(10), 12
    .byte right_bank_place(28), 32
    .byte right_bank_place(18), 20
    .byte right_bank_place(44), 48
