#importonce
.filenamespace display
//----------------------------------------------------------------------------------------------------------------------
// Raster splits and sprite reuse
// Shows the play screen in each frame: the chain of raster interrupts that splits the river from the status area, and
// the reuse of sprites 6 and 7 down the river.
//----------------------------------------------------------------------------------------------------------------------

.segment Display1

//----------------------------------------------------------------------------------------------------------------------
// Switches the display to the character set of the next 32-line block of the river, partway down the screen, and gives
// sprites 6 and 7 their next objects.
// Mutates:
// - idx__next_river_block: stepped down to the block after this one, from 1 back round to 5
// - data__next_split_raster_line: moved on 32 lines at each of the first four splits; at a fifth it becomes 211, or
//   stays as it is when that split is late
// - cnt__river_block: counted down by one at each split; after the river's last split it is 0, or 1 when only four
//   splits fit; a late fifth split ends with it back at 5, put there by the switch to the status area
// - idx__next_sprite_object_slot: stepped on through the river objects
// - data__sprite_7_object_slot_list: slot of the object now given to sprite 7, in the entry that cnt__river_block
//   selects
// - data__sprite_6_object_slot_list: slot of the object now given to sprite 6, in the entry that cnt__river_block
//   selects
// - data__block_1_sprite_hit_sprite: list of sprite-to-sprite collision masks, the entry for the part of the screen
//   just drawn
// - data__block_1_sprite_hit_bg: list of sprite-to-background collision masks, the entry for the part of the screen
//   just drawn
// - CINV: after the river's last split, the switch to the status area, due at raster line 211; after a late fifth split
//   that switch has already been made, and it is the handler that follows it, due at line 220
// Notes:
// - One link in a chain of raster interrupts, which change VIC registers partway down the frame. It interrupts again
//   every 32 lines until the river ends.
// - The river's blocks have five character sets between them, used in turn, so the table of them is read as a ring.
// - The splits move with the river: the first is at raster line 55 plus the line within the block (0 to 31). A fifth
//   split fits only while that line is below 28; from 28 on it would fall at line 211 or lower, where the status area
//   takes over, so the fourth split is the last.
// - A fifth split is late when it falls at lines 204 to 210, which leaves no time for another interrupt: the routine
//   waits for line 212 itself and runs straight on into the switch to the status area. Sprites 6 and 7 are then not
//   given new objects, and only the sprite-to-sprite mask is saved here.
//----------------------------------------------------------------------------------------------------------------------
show_next_river_block:
    nop
    nop
    ldx idx__next_river_block
    lda state__river_screen
    // the block's character set bits; X is 1 to 5, so the base is one byte early
    ora river.data__river_block_charset_bits_list-1,x
    sta VMCSB
    cld
    dex
    bne keep_next_river_char_set
    ldx #RIVER_BLOCK_COUNT              // five character sets, used in turn
keep_next_river_char_set:
    stx idx__next_river_block
    lda data__next_split_raster_line
    dec cnt__river_block
    beq end_river_splits
    clc
    adc #RIVER_BLOCK_LINES              // a river block is 32 lines, four character rows
    sta data__next_split_raster_line
    cmp #LINE_STATUS_AREA               // line 211, where the status area takes over
    bcs reuse_sprites_before_status_area
    sta RASTER
    jsr save_collisions_and_reuse_sprites
    ldx cnt__river_block
    dex
    bne leave_river_split               // no effect: both ways lead to the next instruction
leave_river_split:
    jmp acknowledge_raster_irq_and_return
end_river_splits:
    // Fifth split, always the river's last. With enough lines left, the next interrupt is the switch to the status area
    // at line 211; from line 204 on that is too close, and the routine waits for the line instead.
    cmp #LINE_LAST_SPLIT_LATE
    bcs save_last_river_sprite_hits
    lda #LINE_STATUS_AREA
    sta data__next_split_raster_line
reuse_sprites_before_status_area:
    jsr save_collisions_and_reuse_sprites
schedule_status_area_switch:
    lda #<switch_to_status_area
    sta CINV
    lda #>switch_to_status_area
    sta CINV_hi
    lda #LINE_STATUS_AREA
    sta RASTER
    jmp acknowledge_raster_irq_and_return
save_last_river_sprite_hits:
    lda SPSPCL
    sta data__block_1_sprite_hit_sprite
wait_status_area_line:
    lda RASTER
    cmp #LINE_STATUS_AREA + 1
    bcc wait_status_area_line
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Switches the display from the river to the status area below it, partway down the screen.
// Mutates:
// - cnt__river_block: back to 5, ready for the river blocks of the next frame
// - data__sprite_hit_sprite_list: first entry, the sprites that touched another sprite since the last reading
// - data__sprite_hit_bg_list: first entry, the sprites that touched foreground graphics since the last reading
// - CINV: the handler that shows the fuel gauge, due at raster line 220
// Notes:
// - One link in a chain of raster interrupts, which change VIC registers partway down the frame. It runs at raster line
//   211, or straight on from the river's own handler at line 212.
// - The status area has a screen of its own, shown here on a black background; the next handler changes the background
//   color.
// - Leaves through the exit that the raster handlers share.
//----------------------------------------------------------------------------------------------------------------------
switch_to_status_area:
    cld
    ldx #SPLIT_DELAY_LOOPS              // short delay: the switch then falls past the visible part of the line
delay_status_area_switch:
    dex                                 // X from $02 down to $01, 2 passes
    bne delay_status_area_switch
    lda #$F4
    sta VMCSB                           // VM +$3C00, CB +$1000
    lda #BLACK
    sta BGCOL0
    lda #$1B                            // fixed fine scroll: the status area does not move with the river
    sta SCROLY                          // screen on, 25 rows, YSCROLL 3, RST8 0, ECM off, text mode
    // Keep the collisions of the lowest part of the river. Reading either register also clears it, so the next reading
    // holds only what touched after this point.
    lda SPSPCL
    sta data__sprite_hit_sprite_list
    lda SPBGCL
    sta data__sprite_hit_bg_list
    lda #RIVER_BLOCK_COUNT
    sta cnt__river_block                // river blocks to count down in the next frame
    lda #<show_fuel_gauge
    sta CINV
    lda #>show_fuel_gauge
    sta CINV_hi
    lda #LINE_FUEL_GAUGE                // line 220, nine lines below this split
    sta RASTER
    jmp acknowledge_raster_irq_and_return

//----------------------------------------------------------------------------------------------------------------------
// Shows the fuel gauge in the status area: colors its band of the screen and places sprite 0 as the needle.
// Requires:
// - cnt__fuel: the fuel left, 0 to 255
// Mutates:
// - CINV: the handler for the bottom of the frame, which runs next
// - RASTER: line 251, where that handler starts
// Notes:
// - Raster interrupt handler for line 220, one link in the chain that splits the play screen. It leaves through the
//   ending that the handlers share.
// - The needle has 32 places, 2 pixels apart, from X 128 at no fuel to X 190 at the highest count, so it moves once for
//   every 8 units of fuel.
// - Sprite 0 is used twice in a frame: the handler at the bottom of the frame puts it back at its height in the
//   playfield.
//----------------------------------------------------------------------------------------------------------------------
show_fuel_gauge:
    cld
    ldx #SPLIT_DELAY_LOOPS              // short delay: the color then changes past the visible part of the line
delay_fuel_gauge_colors:
    dex                                 // X from $02 down to $01, 2 passes
    bne delay_fuel_gauge_colors
    lda #GRAY
    sta BGCOL0
    lda #$1B
    sta SCROLY                          // screen on, 25 rows, YSCROLL 3, RST8 0, ECM off, text mode
    lda #LINE_FRAME_END
    sta RASTER
    lda #<set_up_next_frame
    sta CINV
    lda #>set_up_next_frame
    sta CINV_hi
    lda #WHITE
    sta BGCOL1
    sta BGCOL2
    // Place the needle: the fuel left, in steps of 8, becomes the X position of sprite 0. The highest X is 190, so the
    // ninth X bit is always clear.
    lda cnt__fuel
    lsr                                 // 8 units of fuel to one step of the needle
    lsr
    lsr
    clc
    adc #NEEDLE_X_POS_EMPTY             // the empty mark: 64, doubled below to X 128
    asl
    sta SP0X                            // bits %10.....0
    lda MSIGX
    and #$FF ^ SPRITE_BIT_JET
    sta MSIGX                           // bits %.......0
    lda #Y_POS_FUEL_NEEDLE
    sta SP0Y
    lda #YELLOW
    sta SP0COL
    lda #$01                            // needle passes behind the characters
    sta SPBGPR
    jmp acknowledge_raster_irq_and_return

//----------------------------------------------------------------------------------------------------------------------
// Ends each frame below the status area: counts the frame and puts the jet and the river's colors back for the next
// one.
// Requires:
// - state__jet_sprite_shape: the jet's sprite image, 64 for a hidden jet
// - data__jet_x_pos: the jet's sideways position, in units of two pixels
// - data__curr_player: 0 gives a blue jet, anything else a yellow one
// - idx__river_block_line: line within the river block
// - cnt__pause_step: a bridge flash is shown and counted only while this is below 2
// - cnt__play_start_delay: while it is not zero, the playfield of the next frame is blanked
// Mutates:
// - cnt__frame: one more, back to 0 after 255
// - cnt__frame_and_demo_flag: bits 0 to 2 step each time cnt__frame comes back to 0; bits 6 and 7 are kept, bits 3 to 5
//   are cleared
// - cnt__screen_blank_delay: one more each time those three bits come back to 0, which is every 2048 frames; 0 once it
//   has reached 128
// - cnt__bridge_flash: one lower, unless it was 0 already
// - data__next_split_raster_line: 55 plus the line within the river block, the raster line that the objects' Y
//   positions are compared with when sprites 6 and 7 are placed
// - CINV: the first interrupt handler of the next frame
// Notes:
// - One link of the chain of raster interrupts that splits the play screen. It runs at line 251.
// - The status area uses sprite 0 as the needle of the fuel gauge, so the jet's position, color and priority are
//   written again here.
// - Sprite 2 stands behind sprite 0 at the same place, as a thin bar that shows through the gap down the middle of the
//   jet's pictures. Only this bar is tested against the river bank, so a wing over the land does no harm.
// - The missile, sprite 1, gets the jet's X position, so a missile in flight moves sideways with the jet.
// - When nobody has touched a joystick, a function key or RUN/STOP for 128 steps of 2048 frames, a little over an hour,
//   the routine never returns: it blanks the screen, waits for a key, drops the stack and jumps to the code that shows
//   the title screen.
// - While cnt__play_start_delay is not zero, the next frame begins with show_blank_playfield instead of
//   show_next_river_block.
//----------------------------------------------------------------------------------------------------------------------
set_up_next_frame:
    cld
    lda #BLACK
    sta BGCOL0
    lda #LINE_FIRST_RIVER_SPLIT
    clc
    adc idx__river_block_line
    sta data__next_split_raster_line
    lda #<show_next_river_block
    sta CINV
    lda #>show_next_river_block
    sta CINV_hi
    inc cnt__frame
    bne clear_status_area_collisions    // the slower counts below move only when this one wraps to 0
    inc cnt__frame_and_demo_flag
    lda cnt__frame_and_demo_flag
    // bit 7, the mark of the demo, must survive; bits 0 to 2 count here
    and #DEMO_RUNS_BIT | UNUSED_FLAG_BIT | SLOW_COUNT_BITS
    sta cnt__frame_and_demo_flag
    and #SLOW_COUNT_BITS
    bne clear_status_area_collisions
    inc cnt__screen_blank_delay
    bit cnt__screen_blank_delay
    bpl clear_status_area_collisions    // 128 steps of 2048 frames: 73 minutes at 60 frames a second
    // Nobody has played for over an hour: blank the screen, turn the VIC's interrupts off and wait for any key. A stick
    // in joystick port 1 shares the row lines and ends the wait too. Then the title screen comes back.
    lda #$00
    sta cnt__screen_blank_delay         // the idle count starts again
    sta SCROLY                          // RST8 0, ECM off, text mode, screen blanked, 24 rows, YSCROLL 0
    sta SPENA
    sta IRQMASK                         // light pen IRQ off, sprite-sprite IRQ off, sprite-bg IRQ off, raster IRQ off
    sta EXTCOL                          // black
    lda VICIRQ
    sta VICIRQ
    ldx #$FF
    stx CIDDRA
    inx
    stx CIDDRB                          // set to $00
    stx CIAPRA                          // all eight columns low, so any key shows in the rows
wait_key_after_idle_time:
    ldx CIAPRB
    cpx CIAPRB
    bne wait_key_after_idle_time
    inx
    beq wait_key_after_idle_time        // $FF plus one is 0: no key is down yet
    ldx #$FF
    txs
    jmp game_flow.show_title_screen
clear_status_area_collisions:
    // Reading the two collision registers empties them, so whatever touched in the status area does not count in the
    // next frame.
    lda SPSPCL
    lda SPBGCL
    lda #$00
    sta SPBGPR                          // the status area had put sprite 0 behind the characters
    ldx #LIGHT_BLUE
    lda cnt__pause_step
    cmp #PAUSE_GAME_HELD                // from 2 on, a pause holds the bridge flash
    bcs color_river_and_banks
    lda cnt__bridge_flash
    beq color_river_and_banks
    dec cnt__bridge_flash
    lsr                                 // odd counts show red, so the color flickers from frame to frame
    bcc color_river_and_banks
    ldx #RED
color_river_and_banks:
    stx BGCOL1                          // the water: light blue, or red for a frame of the bridge flash
    ldx #GREEN
    stx BGCOL2
    ldx #BLUE
    lda data__curr_player
    beq color_and_place_jet
    ldx #YELLOW
color_and_place_jet:
    stx SP0COL
    stx SP2COL
    lda #Y_POS_JET
    sta SP0Y
    sta SP2Y
    lda state__jet_sprite_shape
    sta data__playfield_screen_0_jet_shape
    sta data__playfield_screen_1_jet_shape
    sta data__playfield_screen_2_jet_shape
    sta data__playfield_screen_3_jet_shape
    cmp #SHAPE_EMPTY
    beq show_second_jet_sprite
    cmp #SHAPE_JET_BANKING_LEFT + 1
    bcs show_second_jet_sprite
    lda #SHAPE_JET_OVERLAY              // one image for sprite 2 goes with all three flying jet images
show_second_jet_sprite:
    sta data__playfield_screen_0_jet_overlay_shape
    sta data__playfield_screen_1_jet_overlay_shape
    sta data__playfield_screen_2_jet_overlay_shape
    sta data__playfield_screen_3_jet_overlay_shape
    lda data__jet_x_pos
    asl
    sta SP0X                            // bits %.......0
    sta SP1X                            // the missile keeps to the jet's column
    sta SP2X                            // bits %.......0
    lda MSIGX
    and #$FF ^ (SPRITE_BIT_JET | SPRITE_BIT_MISSILE | SPRITE_BIT_JET_OVERLAY)
    bcc hide_reused_sprites             // carry is still bit 8 of the doubled jet position
    ora #SPRITE_BIT_JET | SPRITE_BIT_MISSILE | SPRITE_BIT_JET_OVERLAY
hide_reused_sprites:
    sta MSIGX
    // Sprites 6 and 7 get the hidden image on all four playfield screens until the river's objects are given to them
    // again.
    lda #SHAPE_EMPTY
    .for (var screen = 0; screen < 4; screen++) {
        sta data__playfield_screen_0_sprite_7_shape + $0400*screen
        sta data__playfield_screen_0_sprite_6_shape + $0400*screen
    }
    lda cnt__play_start_delay
    beq acknowledge_raster_irq_and_return
    lda #<show_blank_playfield
    sta CINV
    lda #>show_blank_playfield
    sta CINV_hi
    lda #LINE_BLANK_PLAYFIELD
    sta RASTER                          // holds until the main loop sets its own line, 55 or lower
acknowledge_raster_irq_and_return:
    lda VICIRQ
    sta VICIRQ
    pla
    tay
    pla
    tax
    pla
    rti

//----------------------------------------------------------------------------------------------------------------------
// Blanks the playfield for one frame while play starts and plays a step of the sound effects, in place of the handler
// that shows the moving river.
// Mutates:
// - state__key_press: always 2, which stands for keys that are not up yet
// - cnt__bridge_destroyed: always 1
// - CINV: the handler that switches to the status area, due at raster line 211
// Notes:
// - First raster interrupt of a frame while cnt__play_start_delay is not zero. The handler at the bottom of the frame
//   before installs it for line 32; once the main loop runs, it moves the line to the first split of the river, so the
//   river lines already built show above it.
// - The playfield is black from there down: the character set selected here has nothing in the characters that the
//   playfield screens use.
// - With cnt__bridge_destroyed at 1, a jet lost early in the section starts again in that same section and not in the
//   one before.
// - With state__key_press at 2, the RESTORE key goes back to the title screen on its own, and no new press of a
//   function key or RUN/STOP is reported until play has started.
// - Ends in code it shares with the handler for the moving river, which arms the switch to the status area.
//----------------------------------------------------------------------------------------------------------------------
show_blank_playfield:
    lda #$04
    sta VMCSB                           // CB +$1000, VM +$0000
    lda #$10
    sta SCROLY                          // screen on, RST8 0, ECM off, text mode, 24 rows, YSCROLL 0
    lda #KEY_PRESS_WAIT_RELEASE
    sta state__key_press                // keys count as not up yet, so RESTORE works by itself
    lda #$01
    sta cnt__bridge_destroyed           // the bridge behind the start counts as destroyed
    jsr sound.play_sound_effects
    jmp schedule_status_area_switch

.segment Display2

//----------------------------------------------------------------------------------------------------------------------
// Saves the collision records of the last pass down the river for the game logic, empties them, and gives sprites 6 and
// 7 their first objects of the new pass.
// Requires:
// - cnt__free_object_slots: the first object slot in use, 12 when there is no object
// - cnt__river_block: entry of the object slot lists that the first objects are recorded in
// - idx__river_block_line: line within the river block; below 16 only sprite 6 gets an object here
// - data__next_split_raster_line: raster line of the first split; an object at or below it is left for a later reuse
// Mutates:
// - data__prev_sprite_hit_sprite_list: 12 bytes, the saved collision masks: 6 for sprite against sprite, then 6 for
//   sprite against background
// - data__prev_sprite_7_object_slot_list: 12 bytes, the saved object slots that go with those masks: 6 for sprite 7,
//   then 6 for sprite 6
// - data__sprite_hit_sprite_list: 12 bytes of collision masks, all emptied to 0
// - data__sprite_7_object_slot_list: 12 bytes of object slots, all emptied to $FF before the first objects are placed
// - idx__next_sprite_object_slot: slot of the next object to place, restarted from cnt__free_object_slots
// Notes:
// - The raster interrupts fill the emptied records again as sprites 6 and 7 are reused down the screen.
// - A river block holds two objects: the lower one belongs to sprite 6, whose pictures lie lower in the sprite block,
//   and the upper one to sprite 7. In the first 16 lines of a block the upper one has not come in yet, so sprite 7 is
//   passed over.
// - The end of the routine, which places the sprites, is shared with the routine the playfield interrupt calls for each
//   later reuse.
//----------------------------------------------------------------------------------------------------------------------
start_sprite_reuse_pass:
    // Hand the records over: both 12-byte tables are copied for the game logic and emptied in the same loop.
    ldy #(RIVER_BLOCK_COUNT + 1) * 2 - 1
save_collision_records:
    lda data__sprite_7_object_slot_list,y  // Y from $0B down to $00, 12 passes
    // copies 24 bytes from data__sprite_hit_sprite_list to data__prev_sprite_hit_sprite_list
    sta data__prev_sprite_7_object_slot_list,y
    lda data__sprite_hit_sprite_list,y
    sta data__prev_sprite_hit_sprite_list,y
    lda #NO_OBJECT_SHOWN                // $FF: no object recorded
    sta data__sprite_7_object_slot_list,y  // fills 12 bytes at data__sprite_7_object_slot_list with NO_OBJECT_SHOWN
    lda #$00
    sta data__sprite_hit_sprite_list,y  // fills 12 bytes at data__sprite_hit_sprite_list with $00
    dey
    bpl save_collision_records
    // Start the new pass: go back to the first object, drop collisions latched so far, and place the first objects.
    ldy cnt__free_object_slots
    sty idx__next_sprite_object_slot
    lda SPSPCL                          // reading clears old collisions; the values are not used
    lda SPBGCL
    ldx cnt__river_block
    lda idx__river_block_line
    cmp #RIVER_BLOCK_LINES / 2          // first 16 lines of a block: only sprite 6 gets an object here
    bcs place_object_in_sprite_7
    jmp check_object_for_sprite_6

//----------------------------------------------------------------------------------------------------------------------
// Saves the sprite collisions of the part of the screen just drawn, then reuses sprites 6 and 7 for river objects
// farther down.
// Requires:
// - cnt__river_block: number of the screen part, counted down by the raster interrupt before the call
// - data__next_split_raster_line: line of the next split; an object is given a sprite when its Y position is smaller
// - idx__next_sprite_object_slot: slot of the next river object to show
// Mutates:
// - data__block_1_sprite_hit_sprite: list of sprite-to-sprite collision masks, one entry for each screen part
// - data__block_1_sprite_hit_bg: list of sprite-to-background collision masks, one entry for each screen part
// - data__sprite_7_object_slot_list: slot of the object now given to sprite 7, in the entry that cnt__river_block
//   selects
// - data__sprite_6_object_slot_list: slot of the object now given to sprite 6, in the entry that cnt__river_block
//   selects
// - idx__next_sprite_object_slot: stepped on by one for each object placed
// Notes:
// - One mask of each kind is kept for each screen part because sprites 6 and 7 stand for different objects in each; a
//   single mask for the whole frame could not tell which object was hit.
// - With no object left, or the next one at or below the split, the sprites keep the object they had, and their entries
//   stay at 255, no object. The end of the frame hides both sprites until the next pass.
// - Each object placed brings the two shared sprite colors of its kind, SPMC0 and SPMC1. They serve every multicolor
//   sprite, so from there down all sprites show those of the object placed last.
// - Runs on into the code that loads the two sprites, which the main line's routine for the first pair of the frame
//   shares.
//----------------------------------------------------------------------------------------------------------------------
save_collisions_and_reuse_sprites:
    ldx cnt__river_block
    lda SPSPCL                          // reading clears the register, so each mask covers one screen part only
    sta data__block_1_sprite_hit_sprite,x
    lda SPBGCL
    sta data__block_1_sprite_hit_bg,x
place_object_in_sprite_7:
    ldy idx__next_sprite_object_slot
    cpy #OBJECT_SLOT_COUNT              // 12: no object left to show
    bcs place_object_in_sprite_6
    lda data__object_y_pos_list,y
    cmp data__next_split_raster_line
    bcs place_object_in_sprite_6
    sty data__sprite_7_object_slot_list,x
    sta SP7Y
    lda data__object_x_pos_list,y
    clc
    asl
    sta SP7X                            // bits %.......0
    lda MSIGX
    and #$FF ^ SPRITE_BIT_UPPER_OBJECT
    bcc store_sprite_7_x_high_bit
    ora #SPRITE_BIT_UPPER_OBJECT
store_sprite_7_x_high_bit:
    sta MSIGX
    lda data__object_motion_list,y
    and #OBJECT_FACES_LEFT
    asl
    clc
    adc data__object_image_list,y
    tax
    lda data__object_sprite_7_shape_list,x
    sta data__playfield_screen_0_sprite_7_shape
    sta data__playfield_screen_1_sprite_7_shape
    sta data__playfield_screen_2_sprite_7_shape
    sta data__playfield_screen_3_sprite_7_shape
    ldx data__object_kind_list,y
    lda data__object_sprite_color_list,x
    sta SP7COL
    lda data__object_multicolor_0_list,x
    sta SPMC0
    lda data__object_multicolor_1_list,x
    sta SPMC1
    lda XXPAND
    and #$FF ^ SPRITE_BIT_UPPER_OBJECT
    ldy common.flag__is_object_double_width_list,x
    beq store_sprite_7_width
    ora #SPRITE_BIT_UPPER_OBJECT
store_sprite_7_width:
    sta XXPAND
    nop
    nop
    inc idx__next_sprite_object_slot
check_object_for_sprite_6:
    ldy idx__next_sprite_object_slot
    cpy #OBJECT_SLOT_COUNT              // 12: no object left to show
    bcs place_object_in_sprite_6
    ldx cnt__river_block
    lda data__object_y_pos_list,y
    cmp data__next_split_raster_line
place_object_in_sprite_6:
    bcs end_sprite_placement            // no object left, or the next one lies at or below the split
    sty data__sprite_6_object_slot_list,x
    sta SP6Y
    lda data__object_x_pos_list,y
    clc
    asl
    sta SP6X                            // bits %.......0
    lda MSIGX
    and #$FF ^ SPRITE_BIT_LOWER_OBJECT
    bcc store_sprite_6_x_high_bit
    ora #SPRITE_BIT_LOWER_OBJECT
store_sprite_6_x_high_bit:
    sta MSIGX
    ldx data__object_kind_list,y
    lda data__object_sprite_color_list,x
    sta SP6COL
    lda data__object_multicolor_0_list,x
    sta SPMC0
    lda data__object_multicolor_1_list,x
    sta SPMC1
    lda XXPAND
    and #$FF ^ SPRITE_BIT_LOWER_OBJECT
    ldy common.flag__is_object_double_width_list,x
    beq store_sprite_6_width
    ora #SPRITE_BIT_LOWER_OBJECT
store_sprite_6_width:
    sta XXPAND
    ldy idx__next_sprite_object_slot
    lda data__object_motion_list,y
    and #OBJECT_FACES_LEFT
    asl
    clc
    adc data__object_image_list,y
    tax
    lda data__object_sprite_6_shape_list,x
    sta data__playfield_screen_0_sprite_6_shape
    sta data__playfield_screen_1_sprite_6_shape
    sta data__playfield_screen_2_sprite_6_shape
    sta data__playfield_screen_3_sprite_6_shape
    inc idx__next_sprite_object_slot
end_sprite_placement:
    rts

.segment Display3

//----------------------------------------------------------------------------------------------------------------------
// Sprite color of each kind of river object, one byte a kind (16 kinds), indexed by the kind held in
// data__object_kind_list.
// Written to SP6COL or SP7COL when sprite 6 or 7 is loaded with an object. The two tables that follow give the shared
// sprite colors for the same kind.
// Kinds 0 to 6 have 0 (black) in all three tables; kinds 7 to 11 share one set of colors.
//----------------------------------------------------------------------------------------------------------------------
data__object_sprite_color_list:
    .byte BLACK,BLACK,BLACK,BLACK,BLACK,BLACK,BLACK,WHITE,WHITE,WHITE,WHITE,WHITE,BLUE
    .byte BLACK,LIGHT_GRAY,WHITE

//----------------------------------------------------------------------------------------------------------------------
// First shared sprite color (SPMC0) of each kind of river object, one byte a kind (16 kinds), indexed by the kind held
// in data__object_kind_list.
// Read together with the sprite color and the second shared color when sprite 6 or 7 is loaded with an object.
//----------------------------------------------------------------------------------------------------------------------
data__object_multicolor_0_list:
    .byte BLACK,BLACK,BLACK,BLACK,BLACK,BLACK,BLACK,RED,RED,RED,RED,RED,YELLOW,RED
    .byte GRAY,BLACK

//----------------------------------------------------------------------------------------------------------------------
// Second shared sprite color (SPMC1) of each kind of river object, one byte a kind (16 kinds), indexed by the kind held
// in data__object_kind_list.
// Read together with the sprite color and the first shared color when sprite 6 or 7 is loaded with an object.
//----------------------------------------------------------------------------------------------------------------------
data__object_multicolor_1_list:
    .byte BLACK,BLACK,BLACK,BLACK,BLACK,BLACK,BLACK,BLUE,BLUE,BLUE,BLUE,BLUE,PURPLE
    .byte BLUE,DARK_GRAY,LIGHT_RED

.segment Display4

//----------------------------------------------------------------------------------------------------------------------
// Sprite pointers for sprite 7, one byte each: two rows of 16, a column for each image number held in
// data__object_image_list. The first row is for an object that faces right, the second for one that faces left (bit 3
// of its motion bits). The value read is written to the sprite 7 pointer of every playfield screen. The two rows differ
// only in columns 7 to 11 and 13, the images that have a picture for each direction. The table for sprite 6 follows and
// has the same layout.
//----------------------------------------------------------------------------------------------------------------------
data__object_sprite_7_shape_list:
    .byte SHAPE_EMPTY,SHAPE_EMPTY,SHAPE_EXPLOSION_1,SHAPE_EXPLOSION_2,SHAPE_LOW_EXPLOSION_1
    .byte SHAPE_LOW_EXPLOSION_2,SHAPE_EMPTY,SHAPE_ENEMY_JET_RIGHT,SHAPE_HELICOPTER_RIGHT_1
    .byte SHAPE_HELICOPTER_RIGHT_2,SHAPE_GUNNER_RIGHT_1,SHAPE_GUNNER_RIGHT_2,SHAPE_BALLOON
    .byte SHAPE_BATTLESHIP_RIGHT,SHAPE_BRIDGE,SHAPE_FUEL_DEPOT,SHAPE_EMPTY,SHAPE_EMPTY
    .byte SHAPE_EXPLOSION_1,SHAPE_EXPLOSION_2,SHAPE_LOW_EXPLOSION_1,SHAPE_LOW_EXPLOSION_2
    .byte SHAPE_EMPTY,SHAPE_ENEMY_JET_LEFT,SHAPE_HELICOPTER_LEFT_1,SHAPE_HELICOPTER_LEFT_2
    .byte SHAPE_GUNNER_LEFT_1,SHAPE_GUNNER_LEFT_2,SHAPE_BALLOON,SHAPE_BATTLESHIP_LEFT
    .byte SHAPE_BRIDGE,SHAPE_FUEL_DEPOT

//----------------------------------------------------------------------------------------------------------------------
// Sprite pointers for sprite 6, one byte each: two rows of 16, a column for each image number held in
// data__object_image_list. The first row is for an object that faces right, the second for one that faces left (bit 3
// of its motion bits). The value read is written to the sprite 6 pointer of every playfield screen. The two rows differ
// only in columns 7 to 11 and 13, the images that have a picture for each direction. The other columns hold the same
// pointers as in the table for sprite 7.
//----------------------------------------------------------------------------------------------------------------------
data__object_sprite_6_shape_list:
    .byte SHAPE_EMPTY,SHAPE_EMPTY,SHAPE_EXPLOSION_1,SHAPE_EXPLOSION_2,SHAPE_LOW_EXPLOSION_1
    .byte SHAPE_LOW_EXPLOSION_2,SHAPE_EMPTY,SHAPE_LOW_ENEMY_JET_RIGHT
    .byte SHAPE_LOW_HELICOPTER_RIGHT_1,SHAPE_LOW_HELICOPTER_RIGHT_2,SHAPE_LOW_GUNNER_RIGHT_1
    .byte SHAPE_LOW_GUNNER_RIGHT_2,SHAPE_BALLOON,SHAPE_LOW_BATTLESHIP_RIGHT,SHAPE_BRIDGE
    .byte SHAPE_FUEL_DEPOT,SHAPE_EMPTY,SHAPE_EMPTY,SHAPE_EXPLOSION_1,SHAPE_EXPLOSION_2
    .byte SHAPE_LOW_EXPLOSION_1,SHAPE_LOW_EXPLOSION_2,SHAPE_EMPTY,SHAPE_LOW_ENEMY_JET_LEFT
    .byte SHAPE_LOW_HELICOPTER_LEFT_1,SHAPE_LOW_HELICOPTER_LEFT_2,SHAPE_LOW_GUNNER_LEFT_1
    .byte SHAPE_LOW_GUNNER_LEFT_2,SHAPE_BALLOON,SHAPE_LOW_BATTLESHIP_LEFT,SHAPE_BRIDGE
    .byte SHAPE_FUEL_DEPOT
