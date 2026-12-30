#importonce
.filenamespace game_flow
//----------------------------------------------------------------------------------------------------------------------
// Main loop and game flow
// Starts the cartridge, runs the title screen and the main loop, and takes a game from the selected option through each
// lost jet to the end.
//----------------------------------------------------------------------------------------------------------------------

.segment GameFlow1

//----------------------------------------------------------------------------------------------------------------------
// Starts the cartridge: puts the chips in a known quiet state, finds out whether the machine is PAL or NTSC, and runs
// on into the title and the game.
// Mutates:
// - cnt__ntsc_detected: 0 on a PAL machine, 1 on an NTSC machine
// Notes:
// - Never returns: after the set-up it runs on into the start-up code that leads to the title and the main loop.
// - The RESTORE key and one path of the bottom-of-frame interrupt join just after this set-up, so the machine test is
//   made only when the cartridge starts.
// - The machine test uses raster line 310, which exists on PAL only: the VIC notes a match with that line only there.
// - The note of an earlier raster match is not cleared before the test, so an NTSC machine that still holds one is
//   taken for PAL.
//----------------------------------------------------------------------------------------------------------------------
start_cartridge:
    // Quiet the machine: no interrupts from the VIC or the CIAs, all four CIA timers stopped, the ROMs and the I/O
    // chips visible, and every VIC register from SP0Y up to the last sprite color cleared.
    lda #$00
    sta SCROLX                          // MCM off, 38 columns, XSCROLL 0
    sta IRQMASK                         // light pen IRQ off, sprite-sprite IRQ off, sprite-bg IRQ off, raster IRQ off
    lda #$7F
    sta CIAICR                          // clear all masks (TA, TB, ALRM, SP, FLAG)
    sta CI2ICR                          // clear all masks (TA, TB, ALRM, SP, FLAG)
    sta CIAPRA
    lda #$08
    // one-shot, TOD 60 Hz, serial in, count clock, PB6 pulse, PB6 normal, Timer A stop
    sta CIACRA
    // one-shot, TOD 60 Hz, serial in, count clock, PB6 pulse, PB6 normal, Timer A stop
    sta CI2CRA
    sta CIACRB                          // one-shot, TOD writes clock, count clock, PB7 pulse, PB7 normal, Timer B stop
    sta CI2CRB                          // one-shot, TOD writes clock, count clock, PB7 pulse, PB7 normal, Timer B stop
    ldx #$00
    stx CIDDRB
    stx C2DDRB
    lda #$07
    sta CI2PRA                          // RS-232 TXD 1, DATA released, CLK released, ATN released
    lda #$3F
    sta C2DDRA
    lda #$37
    sta R6510
    lda #$2F
    sta D6510
    ldy #SP7COL-SP0X
    lda #$00
clear_vic_register:
    sta SP0X,y                          // the raster latch in VICIRQ stays set: only a 1 clears it
    dey
    bne clear_vic_register
    // PAL or NTSC? With the screen blanked, ask the VIC to note a match with raster line 310, wait for several frames,
    // then look whether the match came. The result picks the timer length that the KERNAL uses for its 60 Hz clock on
    // that kind of machine, and is kept for later.
    lda #$8B
    sta SCROLY                          // RST8 1, 25 rows, YSCROLL 3, ECM off, text mode, screen blanked
    lda #$36
    sta RASTER                          // with bit 7 of SCROLY this is line 310, which only PAL has
    lda #$00
    sta cnt__ntsc_detected
wait_raster_low_byte_zero:
    lda RASTER
    bne wait_raster_low_byte_zero
    ldy #$00
wait_several_frames:
    dex                                 // X from $00, step -1; Y from $00 down to $01, 256 passes
    bne wait_several_frames             // 65536 passes, about a third of a second: many whole frames
    dey
    bne wait_several_frames
    lda VICIRQ
    sta VICIRQ
    and #$01
    beq use_ntsc_timer_length           // no match with line 310: an NTSC machine
    ldx #TIMER_PAL_LO
    ldy #TIMER_PAL_HI
    bne start_free_running_timer        // always taken
use_ntsc_timer_length:
    ldx #TIMER_NTSC_LO
    ldy #TIMER_NTSC_HI
    inc cnt__ntsc_detected
start_free_running_timer:
    // Start CIA 1 timer A with the chosen length and turn the SID volume up full. The timer's interrupt is enabled and
    // then disabled again; what stays is a running timer that the object and sound routines read.
    stx TIMALO
    sty TIMAHI
    lda #$0F
    sta SIGVOL                          // VOL 15, voice 3 audible, high-pass off, band-pass off, low-pass off
    lda #$81
    sta CIAICR                          // set mask TA
    lda CIACRA
    and #$80
    ora #$11
    // force load latch to timer (strobe), Timer A start, TOD 60 Hz, serial in, count clock, continuous (+2 more)
    sta CIACRA
    lda #$7F
    sta CIAICR                          // timer A runs on without interrupts, as a free counter
show_title_screen:
    lda #$00
    sta IRQMASK                         // light pen IRQ off, sprite-sprite IRQ off, sprite-bg IRQ off, raster IRQ off
    sta SCROLY                          // RST8 0, ECM off, text mode, screen blanked, 24 rows, YSCROLL 0
    sta SPENA
    sta cnt__title_key_poll_delay
    sta cnt__title_key_poll
    ldy #SIGVOL-FRELO1-1
clear_sid_register:
    // writes 24 registers $D400-$D417; Y from $17 down to $00, 24 passes; fills 24 bytes at FRELO1 with $00
    sta FRELO1,y
    dey
    bpl clear_sid_register
    lda #$08
    sta SCROLX                          // 40 columns, MCM off, XSCROLL 0
    lda #$32
    sta VMCSB                           // VM +$0C00, CB +$0800
    lda #TITLE_WAIT_ROUNDS
    sta cnt__title_wait_round
    lda #$03
    sta C2DDRA
    lda CI2PRA
    and #$FF ^ VIC_BANK_BITS
    ora #VIC_BANK_BITS
    sta CI2PRA
    // Build the title's character set in RAM. The plain letters come from the character ROM, which is switched in at
    // the addresses of the I/O chips for the copy; the characters of the large River Raid words come from the
    // cartridge.
    lda #$33
    sta R6510
    ldy #$00
copy_rom_characters:
    lda CHARGEN,y                       // Y from $00 up to $FF, 256 passes
    sta data__title_text_char_buf_list,y  // copies 512 bytes from CHARGEN to data__title_text_char_buf_list
    lda CHARGEN+256,y
    sta data__title_text_char_buf_list+256,y
    iny
    bne copy_rom_characters
    lda #$37
    sta R6510
copy_title_characters:
    lda data__title_logo_char_list,y    // Y from $00 up to $FF, 256 passes
    // copies 512 bytes from data__title_logo_char_list to data__title_logo_char_buf_list
    sta data__title_logo_char_buf_list,y
    lda data__title_logo_char_list+256,y
    sta data__title_logo_char_buf_list+256,y
    cpy #CHAR_GFX_BYTES
    bcs next_title_character_byte
    lda data__title_logo_char_list+512,y
    // copies 8 bytes from data__title_logo_char_list+512 to data__title_text_char_buf_list
    sta data__title_text_char_buf_list,y
next_title_character_byte:
    iny
    bne copy_title_characters
    lda #BLACK
    sta EXTCOL
    sta BGCOL0
    lda #WHITE
fill_title_colors_white:
    sta COLRAM,y                        // Y from $00 up to $FF, 256 passes; fills 256 bytes at COLRAM with WHITE
    sta COLRAM+256,y                    // fills 256 bytes at COLRAM+256 with WHITE
    sta COLRAM+512,y                    // fills 256 bytes at COLRAM+512 with WHITE
    sta COLRAM+768,y                    // fills 256 bytes at COLRAM+768 with WHITE
    iny
    bne fill_title_colors_white
copy_title_screen:
    lda data__title_screen,y            // Y from $00 up to $FF, 256 passes
    sta data__title_screen_buf,y        // copies 1024 bytes from data__title_screen to data__title_screen_buf
    lda data__title_screen+256,y
    sta data__title_screen_buf+6*40+16,y
    lda data__title_screen+512,y
    sta data__title_screen_buf+12*40+32,y
    lda data__title_screen+768,y
    sta data__title_screen_buf+19*40+8,y
    iny
    bne copy_title_screen
    ldy #SPRITE_COUNT - 1
    lda #$00
clear_title_sprite_pointer:
    // Y from $07 down to $00, 8 passes; fills 8 bytes at data__title_sprite_0_shape with $00
    sta data__title_sprite_0_shape,y
    dey
    bpl clear_title_sprite_pointer
    ldx #data__title_sprite_ram_list/64
    stx data__title_sprite_2_shape
    inx
    stx data__title_sprite_0_shape
    inx
    stx data__title_sprite_1_shape
    inx
    stx data__title_sprite_3_shape
    inx
    stx data__title_sprite_4_shape
    inx
    stx data__title_sprite_5_shape
    ldy #$00
    tya
clear_title_sprite_images:
    // Y from $00 up to $FF, 256 passes; fills 256 bytes at data__title_sprite_ram_list with $00
    sta data__title_sprite_ram_list,y
    sta data__title_sprite_ram_list+256,y  // fills 256 bytes at data__title_sprite_ram_list+256 with $00
    iny
    bne clear_title_sprite_images
    ldy #TITLE_SPRITE_BYTES - 1
copy_title_sprite_images:
    .for (var i = 0; i < 6; i++) {
        lda data__title_activision_sprite_list + 21*i,y
        sta data__title_sprite_ram_list + 64*i,y
    }
    dey
    bpl copy_title_sprite_images
    ldy #$00
    lda #RED
color_title_rows_red:
    sta COLRAM+120,y                    // Y from $00 up to $FF, 256 passes; fills 256 bytes at COLRAM+120 with RED
    iny
    bne color_title_rows_red
    ldy #TITLE_LOGO_LAST_CELLS
color_lower_title_rows_red:
    sta COLRAM+375,y                    // Y from $B7 down to $01, 183 passes; fills 183 bytes at COLRAM+376 with RED
    dey
    bne color_lower_title_rows_red
    lda #$E4
    sta SP0X
    sta SP1X
    sta SP2X
    lda #$F0
    sta SP3X
    lda #$08
    sta SP4X
    lda #$20
    sta SP5X
    lda #$AE
    .for (var i = 0; i < 6; i++) {
        sta SP0Y + 2*i
    }
    lda #$30
    sta MSIGX                           // S0-7X8 $30
    lda #WHITE
    sta SP3COL
    sta SP4COL
    sta SP5COL
    lda #ORANGE
    sta SP0COL
    lda #YELLOW
    sta SPMC0
    lda #BLUE
    sta SPMC1
    lda #GREEN
    sta SP1COL
    lda #RED
    sta SP2COL
    lda #$3F
    sta SPENA
    sta SPMC
    sta YXPAND
    lda #$1B
    sta SCROLY                          // screen on, 25 rows, YSCROLL 3, RST8 0, ECM off, text mode
    ldx #$FF
    stx CIDDRA
    inx
    stx CIDDRB                          // set to $00
    stx CIAPRA                          // set to $00
    lda #$00
    sta state__key_press
wait_title_keys_released:
    // Wait until all keys are up, then wait for F1, for 20 rounds of 256 passes at most. Both F1 and the end of the
    // time lead on to the game; the other keys do nothing here.
    jsr scan_function_and_stop_keys
    lda state__key_press
    bne wait_title_keys_released
wait_title_key_or_timeout:
    jsr scan_function_and_stop_keys
    lda state__key_press
    and #KEY_PRESS_FUNCTION
    beq count_down_title_time
    bit state__function_key_press
    bpl wait_start_key_released
count_down_title_time:
    dec cnt__title_key_poll_delay
    bne count_down_title_time
    dec cnt__title_key_poll
    bne wait_title_key_or_timeout
    dec cnt__title_wait_round
    bne wait_title_key_or_timeout
wait_start_key_released:
    jsr scan_function_and_stop_keys
    lda state__key_press
    beq leave_title_screen
delay_next_key_scan:
    dex
    bne delay_next_key_scan
    beq wait_start_key_released         // always taken
leave_title_screen:
    lda #$7F
    sta CIAICR                          // clear all masks (TA, TB, ALRM, SP, FLAG)
    lda #$00
    sta SPMC
    sta SPENA
    sta YXPAND
wait_raster_below_title:
    lda RASTER
    cmp #LINE_BELOW_TITLE
    bne wait_raster_below_title
    lda #$0B
blank_title_screen:
    sta SCROLY                          // 25 rows, YSCROLL 3, RST8 0, ECM off, text mode, screen blanked
    jmp set_up_game_display

.segment GameFlow2
set_up_game_display:
    cli
    lda #$00
    sta EXTCOL                          // black
    sta BGCOL0                          // black
    sta SCROLY                          // RST8 0, ECM off, text mode, screen blanked, 24 rows, YSCROLL 0
    sta IRQMASK                         // light pen IRQ off, sprite-sprite IRQ off, sprite-bg IRQ off, raster IRQ off
    // Most likely a trap for copies: in a copy that runs from RAM this puts a JMP over the first byte of the frame-end
    // handler, which then crashes at the first frame.
    lda #OPCODE_JMP
    sta display.set_up_next_frame       // a JMP opcode, but the cartridge ROM does not change
    lda C2DDRA
    ora #VIC_BANK_BITS
    sta C2DDRA                          // bits %......11
    lda CI2PRA
    and #$FF ^ VIC_BANK_BITS
    ora #VIC_BANK_GAME
    sta CI2PRA
    lda #$18
    sta SCROLX                          // MCM on, 40 columns, XSCROLL 0
    lda #CELL_MULTICOLOR_CYAN           // multicolor characters, with cyan for pixel color 3
    ldy #$00
fill_game_colors:
    sta COLRAM,y                        // Y from $00 down to $01, 256 passes
    sta COLRAM+256,y
    sta COLRAM+512,y
    cpy #PLAYFIELD_ROWS * SCREEN_COLUMNS - 768
    bcc store_bottom_rows_color
    lda #CELL_MULTICOLOR_BLACK          // rows 21 to 24, the status area: black for pixel color 3
store_bottom_rows_color:
    sta COLRAM+768,y
    lda #CELL_MULTICOLOR_CYAN
    dey
    bne fill_game_colors
    lda #>data__first_river_screen
    sta ptr__clear_dst_hi
    lda #<data__first_river_screen
    sta ptr__clear_dst_lo
    tay
clear_game_video_memory:
    sta (ptr__clear_dst_lo),y
    iny
    bne clear_game_video_memory
    inc ptr__clear_dst_hi
    ldx ptr__clear_dst_hi
    cpx #>(data__first_river_screen+$4000)
    bcc clear_game_video_memory
    ldy #SPRITE_COUNT - 1
    lda #SHAPE_EMPTY
blank_status_sprite_pointer:
    sta data__fuel_gauge_needle_shape,y  // Y from $07 down to $01, 7 passes; fills 7 bytes with SHAPE_EMPTY
    dey
    bne blank_status_sprite_pointer
    lda #SHAPE_FUEL_GAUGE_NEEDLE
    sta data__fuel_gauge_needle_shape
    // Lay out the four playfield screens. Each has 21 rows of 40 characters, numbered on from row to row and starting
    // over after four rows, the height of a river block. Each screen starts one row earlier in that order than the one
    // before it, so that showing the next screen moves the river by a whole row.
    lda #$00
    sta ptr__init_data_lo
    lda #>data__first_river_screen
    sta ptr__init_dst_hi
    lda #SCREEN_COLUMNS * 3
    sta temp__first_char_of_screen
fill_next_river_screen:
    lda #PLAYFIELD_ROWS
    sta cnt__screen_fill_row
    lda temp__first_char_of_screen
    sta temp__first_char_of_row
    lda ptr__init_dst_hi
    sta ptr__init_data_hi
    ldy #$00
fill_next_river_screen_row:
    ldx #SCREEN_COLUMNS
    lda temp__first_char_of_row
    clc
fill_next_river_screen_cell:
    sta (ptr__init_data_lo),y           // X from $28 down to $01, 40 passes
    adc #$01
    iny
    bne count_river_screen_cell
    inc ptr__init_data_hi
count_river_screen_cell:
    dex
    bne fill_next_river_screen_cell
    lda temp__first_char_of_row
    adc #SCREEN_COLUMNS
    cmp #SCREEN_COLUMNS * 3 + 1
    bcc store_row_first_character
    lda #$00
store_row_first_character:
    sta temp__first_char_of_row
    dec cnt__screen_fill_row
    bne fill_next_river_screen_row
    lda ptr__init_dst_hi
    clc
    adc #SCREEN_PAGES
    cmp #>(data__first_river_screen+$1000)
    beq unpack_game_graphics
    sta ptr__init_dst_hi
    lda temp__first_char_of_screen
    sec
    sbc #SCREEN_COLUMNS
    sta temp__first_char_of_screen
    jmp fill_next_river_screen
unpack_game_graphics:
    // Unpack the game's graphics into video memory. Each block of the list starts with the address it goes to and its
    // length in bytes; $FF in place of an address ends the list.
    lda #<common.data__sprite_bridge
    sta ptr__init_data_lo
    lda #>common.data__sprite_bridge
    sta ptr__init_data_hi
next_graphics_block:
    ldy #$00
    lda (ptr__init_data_lo),y
    cmp #END_OF_SPRITE_RECORDS
    beq copy_status_graphics
    sta ptr__init_dst_lo
    iny
    lda (ptr__init_data_lo),y
    sta ptr__init_dst_hi
    iny
    lda (ptr__init_data_lo),y
    tax
    lda ptr__init_data_lo
    clc
    adc #SPRITE_RECORD_HEAD_BYTES
    sta ptr__init_data_lo
    bcc copy_graphics_block
    inc ptr__init_data_hi
copy_graphics_block:
    ldy #$00
copy_graphics_byte:
    lda (ptr__init_data_lo),y
    sta (ptr__init_dst_lo),y
    iny
    dex
    bne copy_graphics_byte
    tya
    clc
    adc ptr__init_data_lo
    sta ptr__init_data_lo
    bcc next_graphics_block
    inc ptr__init_data_hi
    bne next_graphics_block
copy_status_graphics:
    ldy #$00
copy_status_characters:
    lda data__status_area_char_list,y   // Y from $00 up to $FF, 256 passes
    // copies 768 bytes from data__status_area_char_list to data__status_area_char_ram_list
    sta data__status_area_char_ram_list,y
    lda data__status_area_char_list+256,y
    sta data__status_area_char_ram_list+256,y
    lda data__status_area_screen+64,y
    sta data__status_area_char_ram_list+512,y
    iny
    bne copy_status_characters
    ldy #SCREEN_COLUMNS * 3 - 1
copy_status_text:
    lda data__status_area_screen,y      // Y from $77 down to $00, 120 passes
    sta data__status_area_buf_list,y    // copies 120 bytes from data__status_area_screen to data__status_area_buf_list
    dey
    bpl copy_status_text
    lda #<handle_restore_key
    sta NMINV
    lda #>handle_restore_key
    sta NMINV_hi
    lda #LINE_FRAME_END + 1
    sta RASTER
    lda #<display.set_up_next_frame
    sta CINV
    lda #>display.set_up_next_frame
    sta CINV_hi
    lda #$01
    sta IRQMASK                         // raster IRQ on, light pen IRQ off, sprite-sprite IRQ off, sprite-bg IRQ off
    // Keep the high scores that are still in memory after a restart, but only if all 16 checksums over them are right.
    // If one is wrong, clear the scores and the checksums.
    ldy #HIGH_SCORE_CHECKSUM_COUNT - 1
check_high_score_checksum:
    sty param__high_score_checksum_mask
    jsr score.calc_high_score_checksum
    cmp data__high_score_checksum_list,y  // checksum Y of the 16 stored after the high scores
    beq next_high_score_checksum
    bne reset_high_scores               // always taken
next_high_score_checksum:
    dey
    bpl check_high_score_checksum
    bmi set_up_game_sprites             // always taken
reset_high_scores:
    ldy #param__high_score_checksum_mask-data__high_score_list
    lda #$00
clear_high_score_byte:
    // Y from $20 down to $00, 33 passes; fills 33 bytes at data__high_score_list with $00
    sta data__high_score_list,y
    dey
    bpl clear_high_score_byte
set_up_game_sprites:
    lda #$FF
    sta SPMC
    sta SPENA
    lda #OBJECT_SLOT_COUNT
    sta cnt__gunner_object_slot
    lda #SHAPE_EMPTY
    ldy #SPRITE_COUNT - 1
blank_river_sprite_pointers:
    // Y from $07 down to $00, 8 passes; fills 8 bytes at data__playfield_screen_0_jet_shape with SHAPE_EMPTY
    sta data__playfield_screen_0_jet_shape,y
    sta data__playfield_screen_1_jet_shape,y  // fills 8 bytes at data__playfield_screen_1_jet_shape with SHAPE_EMPTY
    sta data__playfield_screen_2_jet_shape,y  // fills 8 bytes at data__playfield_screen_2_jet_shape with SHAPE_EMPTY
    sta data__playfield_screen_3_jet_shape,y  // fills 8 bytes at data__playfield_screen_3_jet_shape with SHAPE_EMPTY
    dey
    bpl blank_river_sprite_pointers
    ldx #STATUS_CHAR_ZERO
    stx data__status_plane_digit_char
    inx
    stx data__status_bridge_digit_char
    ldy #temp__saved_x
set_up_new_game:
    // Set up a game. Y is the first zero page cell to clear, up to the last sound cell: 2 after the title, which clears
    // all of them, and $89 for a later game or the demo, which clears only the sound cells and so keeps the selected
    // option, the demo flag and the player whose turn it is. The scores do not survive: reset_play_state gives both
    // players their start values below.
    lda #PLAY_START_DELAY
    sta cnt__play_start_delay
    lda #$01
    sta idx__river_block
    lda #$00
    sta state__river_screen
    sta data__river_fine_scroll
    sta idx__river_block_line
    tya
    pha
    jsr score.draw_status_area
    pla
    tay
    lda #$00
clear_game_variables:
    sta ZERO_PAGE,y
    iny
    cpy #data__object_image_list
    bcc clear_game_variables
    jsr river.clear_playfield
    lda #$10
    sta SCROLY                          // screen on, RST8 0, ECM off, text mode, 24 rows, YSCROLL 0
    ldy #MSIGX-SP0X
    lda #$00
clear_sprite_positions:
    // writes 17 registers $D000-$D010; Y from $10 down to $00, 17 passes; fills 17 bytes at SP0X with $00
    sta SP0X,y
    dey
    bpl clear_sprite_positions
    ldx #RESET_FOR_NEW_GAME
    jsr reset_play_state
    jsr set_up_selected_option
    // The first time after the title, let the demo countdown run out at once, so that the demo starts.
    ldy cnt__play_start
    bne show_planes_left_unless_demo
    inc cnt__play_start
    lda #$01
    sta state__demo_countdown
    ldx #RESTART_NO_GAME
    stx cnt__play_restart_countdown
    bne show_selected_option            // always taken
show_planes_left_unless_demo:
    bit cnt__frame_and_demo_flag
    bmi show_selected_option
    jsr score.add_points_to_score
    lda data__planes_left
    clc
    adc #STATUS_CHAR_ZERO
    sta data__status_plane_digit_char
show_selected_option:
    ldx #$FF
    stx cnt__frame
    lda data__selected_option
    clc
    adc #STATUS_CHAR_ZERO + 1
    sta data__option_digit_char
wait_first_game_frame:
    lda cnt__frame
    bmi wait_first_game_frame
run_game_frame:
    // The main loop. While cnt__play_start_delay runs from 15 to 0, the river scrolls at a speed set here; after that
    // the speed is 254 in a game and 128 in the demo, until the jet starts.
    lda cnt__play_start_delay
    beq wait_raster_upper_screen
    cmp #PLAY_START_DELAY
    bne check_opening_scroll_end
    lda #JET_SPEED_FASTEST
    sta data__jet_speed
    bne count_down_opening_scroll       // always taken
check_opening_scroll_end:
    cmp #$01
    bne count_down_opening_scroll
    ldx #JET_SPEED_CRUISING
    bit cnt__frame_and_demo_flag
    bmi set_speed_after_opening_scroll
    ldx #JET_SPEED_FASTEST
set_speed_after_opening_scroll:
    stx data__jet_speed
count_down_opening_scroll:
    dec cnt__play_start_delay
wait_raster_upper_screen:
    lda RASTER
    bmi wait_raster_upper_screen
    lda data__river_fine_scroll
    ora #SCREEN_ON_BIT
    sta SCROLY                          // screen on
    lda #RIVER_BLOCK_COUNT
    sta cnt__river_block
    lda #LINE_FIRST_RIVER_SPLIT
    clc
    adc idx__river_block_line
    sta RASTER
    sta data__next_split_raster_line
    ldx idx__river_block
    lda state__river_screen
    ora river.data__river_block_charset_bits_list-1,x  // character set bits of block X, counted from 1
    sta VMCSB
    dex
    bne store_lower_river_block
    ldx #RIVER_BLOCK_COUNT
store_lower_river_block:
    stx idx__next_river_block
    jsr display.start_sprite_reuse_pass
    jsr sound.play_sound_effects
    lda #$00
    sta CIDDRA
    lda CIAPRB
    and CIAPRA
    and #JOYSTICK_DIRECTIONS | JOYSTICK_FIRE
    cmp #JOYSTICK_DIRECTIONS | JOYSTICK_FIRE
    bne cancel_pause_and_idle_time
    jsr scan_function_and_stop_keys
    lda state__key_press
    and #KEY_PRESS_FUNCTION
    beq check_pause_key
cancel_pause_and_idle_time:
    ldy #$00
    sty cnt__pause_step
    sty cnt__screen_blank_delay
check_pause_key:
    lda state__key_press
    and #KEY_PRESS_RUN_STOP
    beq update_pause_state
    ldx #$00
    stx cnt__screen_blank_delay
update_pause_state:
    // RUN/STOP holds the game. cnt__pause_step goes from 3, the press that starts the pause, to 2, where the game is
    // held until RUN/STOP is pressed again, to 1 for that second press, and to 0 when play goes on. Either joystick or
    // a function key ends the pause too.
    ldx cnt__pause_step
    bne handle_paused_game
    tax
    beq update_game_unless_idle
    lda #PAUSE_KEY_PRESSED
    sta cnt__pause_step
    jsr score.draw_status_area
wait_raster_lower_screen:
    lda RASTER
    bpl wait_raster_lower_screen
    jmp run_game_frame
handle_paused_game:
    cpx #PAUSE_GAME_HELD
    bcc finish_pause
    beq wait_pause_end_key
    tax
    bne wait_raster_lower_screen
    dec cnt__pause_step
    bne wait_raster_lower_screen
wait_pause_end_key:
    tax
    beq wait_raster_lower_screen
    dec cnt__pause_step
    bne wait_raster_lower_screen
finish_pause:
    tax
    bne update_game_unless_idle
    dec cnt__pause_step
update_game_unless_idle:
    lda cnt__screen_blank_delay
    bmi wait_raster_lower_screen        // never taken: the interrupt clears the count at 128
    jsr river_objects.move_river_objects
    // With no game on, step the demo countdown on every eighth frame. When it runs out, set bit 7 of
    // cnt__frame_and_demo_flag, the mark of the demo, and set up the river for it.
    ldx state__demo_countdown
    beq read_jet_start_joystick
    lda cnt__frame
    and #EVERY_EIGHTH_FRAME
    bne read_jet_start_joystick
    dex
    bne store_demo_countdown
    dex
    lda cnt__frame_and_demo_flag
    bmi store_demo_countdown
    ora #DEMO_RUNS_BIT
    sta cnt__frame_and_demo_flag
    stx state__demo_countdown
    jmp start_selected_game
store_demo_countdown:
    stx state__demo_countdown
read_jet_start_joystick:
    lda #$00
    sta CIDDRA
    lda CIAPRB
    ldx data__curr_player
    beq start_jet_on_joystick
    lda CIAPRA
start_jet_on_joystick:
    and #JOYSTICK_DIRECTIONS | JOYSTICK_FIRE
    cmp #JOYSTICK_DIRECTIONS | JOYSTICK_FIRE
    beq check_jet_phase
    lda cnt__play_restart_countdown
    sec
    sbc #RESTART_WAIT_FOR_JOYSTICK
    bne check_jet_phase
    sta cnt__play_restart_countdown
    lda #$00
    sta state__collision_event
    sta cnt__jet_explosion
    ldx #JET_SPEED_SLOWEST
    stx data__jet_speed
check_jet_phase:
    // cnt__play_restart_countdown says how far the change to the next jet has come. From 254 to 128 the lost jet
    // explodes. From 127 to 50 the new river scrolls in, and at 50 the next jet appears and is taken from the planes
    // left. At 49 the jet waits for the joystick, which sets 0: a jet in play. 255 means that no game is being played.
    ldx cnt__play_restart_countdown
    bmi animate_jet_explosion
    bne prepare_next_jet
    jmp check_jet_crash
prepare_next_jet:
    cpx #RESTART_NEXT_JET_APPEARS
    bcc skip_jet_steering
    bne count_down_jet_start
    lda #SHAPE_JET
    sta state__jet_sprite_shape
    ldy #$00
    sty cnt__jet_sound_rise
    sty data__tank_y_pos
    sty SP5Y
    sty data__tank_shell_y_pos          // SP4Y = $00: S4Y $00 (copied to SP4Y)
    sty SP4Y
    sty data__missile_y_pos
    sty SP1Y
    sty data__gunner_shot_y_pos
    sty SP3Y
    ldy data__planes_left
    dey
    sty data__planes_left
    tya
    clc
    adc #STATUS_CHAR_ZERO
    sta data__status_plane_digit_char
count_down_jet_start:
    dec cnt__play_restart_countdown
    bne skip_jet_steering
animate_jet_explosion:
    inx
    beq skip_jet_steering
    txa
    and #EVERY_EIGHTH_FRAME
    bne count_down_jet_explosion
    lda #SHAPE_EMPTY
    ldy cnt__jet_explosion
    beq store_explosion_image
    dec cnt__jet_explosion
    lda state__jet_sprite_shape
    eor #ANIMATION_FRAME_BIT
store_explosion_image:
    sta state__jet_sprite_shape
count_down_jet_explosion:
    dec cnt__play_restart_countdown
    bmi skip_jet_steering
    // The explosion is over. With two players, the other one takes the turn if a plane is left there; with one,
    // switch_player returns at once. When no plane is left to go on with, both scores are tried as the high score and
    // the game ends.
    lda flag__is_other_player_plane_left
    beq check_planes_left
    jsr switch_player
check_planes_left:
    lda data__planes_left
    bne restart_river_section
    lda #data__score_upper_digits       // zero page address of the current player's score
    jsr score.record_high_score
    lda #data__other_player_score_upper_digits  // zero page address of the other player's score
    jsr score.record_high_score
    lda data__selected_option
    lsr
    bcs return_to_first_player
    jsr score.draw_high_score
    jmp finish_last_plane
return_to_first_player:
    lda data__curr_player
    beq finish_last_plane
    jsr switch_player
finish_last_plane:
    jsr end_game
skip_jet_steering:
    jmp update_collisions_and_shots
restart_river_section:
    lda RASTER
    cmp #LINE_PLAYFIELD_RESET
    bcc restart_river_section
    lda #PLAY_START_DELAY
    sta cnt__play_start_delay
    lda #$01
    sta idx__river_block
    lda #$00
    sta state__river_screen
    sta data__river_fine_scroll
    sta idx__river_block_line
    jsr score.draw_status_area
    jsr river.clear_playfield
    ldx #RESET_FOR_NEXT_PLANE
    jsr reset_play_state
    lda data__section_start_random_1
    sta data__random_lo
    lda data__section_start_random_2
    sta data__random_hi
    lda data__section_start_random_3
    sta data__random_mid
    lda data__section_start_left_edge_x_pos
    sta data__river_left_edge_x_pos
    sec
    sbc #$01
    adc data__land_width                // the middle of the narrow channel where a section starts
    sta data__jet_x_pos
    bit cnt__frame_and_demo_flag
    bpl update_collisions_and_shots
    jsr end_game
    jmp update_collisions_and_shots
check_jet_crash:
    lda state__collision_event
    beq burn_fuel
    lda #$00
    sta state__collision_event
    lda #JET_EXPLOSION_STEPS
    sta cnt__jet_explosion
    lda state__tank_shape
    and #$F0
    cmp #SHAPE_TANK_RIGHT_1 & $F0
    beq set_crash_sound
    lda #SHAPE_EMPTY
    sta state__tank_shape
set_crash_sound:
    ldy #SOUND_STEPS_JET_LOSS
    lda #SOUND_JET_CRASH
start_jet_loss:
    jsr start_jet_loss_and_set_restart_section
    jmp update_collisions_and_shots
burn_fuel:
    // Burn fuel. Each pass takes 39 (NTSC) or 32 (PAL) 256ths of a unit from data__fuel_fraction, whatever the jet's
    // speed, and each borrow uses up one unit of cnt__fuel. With no unit left, the jet is lost.
    lda cnt__ntsc_detected
    lsr
    lda data__fuel_fraction
    bcs subtract_ntsc_fuel_step
    sec
    sbc #FUEL_BURN_PAL
    jmp check_fuel_unit_burned
subtract_ntsc_fuel_step:
    sbc #FUEL_BURN_NTSC
check_fuel_unit_burned:
    bcs move_jet_and_missile
    ldy cnt__fuel
    bne use_fuel_unit
    lda #SOUND_FUEL_OUT
    ldy #SOUND_STEPS_JET_LOSS
    bne start_jet_loss                  // always taken
use_fuel_unit:
    dec cnt__fuel
move_jet_and_missile:
    sta data__fuel_fraction
    jsr river_objects.steer_jet_and_missile
update_collisions_and_shots:
    jsr river_objects.handle_collisions
    jsr river_objects.move_tank_shell
    jsr river_objects.move_gunner_shot
    jsr score.draw_status_area
    jsr score.add_points_to_score
    // While no jet is in play, F1 starts a game with the selected option and any other function key selects the next
    // option.
    ldy #$00
    lda state__key_press
    and #KEY_PRESS_FUNCTION
    beq check_river_scrolling
    lda cnt__play_restart_countdown
    beq check_river_scrolling
    bit state__function_key_press
    bmi select_next_option
    ldx #SOUND_STEPS_START
    stx cnt__voice_1_start_sound
    sty cnt__frame_and_demo_flag
    sty state__demo_countdown
start_selected_game:
    lda data__selected_option
    and #GAME_OPTION_TWO_PLAYERS
    sta data__curr_player               // 1 with two players: the switch before the first jet makes it 0
wait_raster_before_new_game:
    lda RASTER
    cmp #LINE_PLAYFIELD_RESET
    bcc wait_raster_before_new_game
    ldy #state__voice_1_sound
    jmp set_up_new_game
select_next_option:
    ldx data__selected_option
    inx
    cpx #GAME_OPTION_COUNT
    bcc store_selected_option
    ldx #$00
store_selected_option:
    stx data__selected_option
    txa
    clc
    adc #STATUS_CHAR_ZERO + 1
    sta data__option_digit_char
    lda #$00
    sta cnt__screen_blank_delay
    sta cnt__frame_and_demo_flag
    sta data__planes_left
    sta flag__is_other_player_plane_left
    sta data__curr_player
    ldx #SOUND_STEPS_START
    stx cnt__voice_1_start_sound
clear_player_scores:
    // X from $02 down to $00, 3 passes; fills 3 bytes at data__score_upper_digits with $00
    sta data__score_upper_digits,x
    sta data__other_player_score_upper_digits,x  // fills 3 bytes at data__other_player_score_upper_digits with $00
    dex
    bpl clear_player_scores
    stx cnt__tank_shell_step
    jsr set_up_selected_option
    jsr end_game
    ldx #DEMO_WAIT_STEPS
    stx state__demo_countdown           // 37 steps of 8 frames until the demo
check_river_scrolling:
    lda cnt__play_restart_countdown
    bmi scroll_river_in_demo
    cmp #RESTART_WAIT_FOR_JOYSTICK
    bne wait_raster_before_scroll
keep_river_still:
    jmp wait_raster_lower_screen
scroll_river_in_demo:
    bit cnt__frame_and_demo_flag
    bpl keep_river_still
    // The test of the option has no effect: both ways load the same value, and the wait below overwrites it at once.
    lda #$80
    ldx data__selected_option
    cpx #$04
    bcc wait_raster_before_scroll
    lda #$80
wait_raster_before_scroll:
    lda RASTER
    cmp #LINE_RIVER_SCROLL
    bcc wait_raster_before_scroll
    lda #RIVER_SCROLL_STEPS
    sta cnt__river_scroll_step
next_river_scroll_step:
    dec cnt__river_scroll_step
    bpl add_river_scroll_speed
    jmp run_game_frame
add_river_scroll_speed:
    lda data__jet_speed
    cmp #JET_SPEED_FASTEST
    bcs scroll_river_one_line           // speed 254: one line on every step
    adc data__river_scroll_fraction
    sta data__river_scroll_fraction
    bcc next_river_scroll_step
scroll_river_one_line:
    jsr river.plan_next_river_line
    jsr river.draw_river_line
    jsr river_objects.scroll_river_objects
    lda idx__river_block_line
    and #CHAR_PIXEL_LINES - 1
    sta data__river_fine_scroll
    bne finish_river_scroll_step
    // The fine scroll has started over, so move the river by a whole character row: each of the four screens serves for
    // 8 of a river block's 32 lines.
    lda #PLAYFIELD_SCREEN_0_BITS
    ldy idx__river_block_line
    cpy #$00
    beq store_river_screen_select
    lda #PLAYFIELD_SCREEN_1_BITS
    cpy #CHAR_PIXEL_LINES
    beq store_river_screen_select
    lda #PLAYFIELD_SCREEN_2_BITS
    cpy #CHAR_PIXEL_LINES * 2
    beq store_river_screen_select
    lda #PLAYFIELD_SCREEN_3_BITS
store_river_screen_select:
    sta state__river_screen
finish_river_scroll_step:
    jmp next_river_scroll_step

.segment GameFlow3

//----------------------------------------------------------------------------------------------------------------------
// Handles the RESTORE key: goes back to the title screen when RUN/STOP or a function key is held with it, or on RESTORE
// alone while play starts, and otherwise ignores it.
// Requires:
// - A: any value; it is kept on the stack for the return
// - state__key_press: 0 when no key press is being followed, anything else to restart
// Preserves:
// - A
// - X
// - Y
// Notes:
// - This is the program's NMI handler. The start-up code puts its address in the NMI vector.
// - Only zero or not zero is tested. The key scan also leaves the state not zero for a function key, so RUN/STOP is not
//   the only key that works with RESTORE. While play starts, show_blank_playfield keeps the state at 2, and no other
//   key is needed.
// - The restart never returns to the interrupted code: it jumps into the start-up code, past the first hardware setup,
//   and leaves the saved A and the interrupt's return data on the stack. That does no harm, as nothing old on the stack
//   is used again.
//----------------------------------------------------------------------------------------------------------------------
handle_restore_key:
    pha
    lda state__key_press                // not 0 from a key press until the keys are up
    bne restart_at_title
    pla
    rti
restart_at_title:
    lda #$00
    sta IRQMASK                         // light pen IRQ off, sprite-sprite IRQ off, sprite-bg IRQ off, raster IRQ off
    cld
    cli                                 // the restart runs as main program, not inside an interrupt
    jmp show_title_screen

.segment GameFlow4

//----------------------------------------------------------------------------------------------------------------------
// Sets up the selected option: labels the second status line HI or P2 and gives both players the option's starting
// bridge.
// Requires:
// - data__selected_option: the option, counted from 0: even for one player, odd for two
// - cnt__frame_and_demo_flag: bit 7 clear to have the second player's score written with a two-player option
// Mutates:
// - the status area text: HI and the high score, or P2 and the second player's score
// - state__river_section: number of the starting bridge, in binary
// - data__curr_bridge_lo, flag__curr_bridge_hi: the same number in packed decimal, high byte 0
// - data__section_start_random_1, data__section_start_random_2, data__section_start_random_3,
//   data__section_start_left_edge_x_pos: what the river is built from at that bridge
// - the other player's copy of all of these cells: the same values
// - the lists of collisions and of the objects shown by sprites 6 and 7, for the present pass down the river and the
//   last one: 0
// Notes:
// - Options go in pairs that share a starting bridge: 1, 5, 20 or 50. The lowest bit of the option only chooses between
//   one player and two.
// - The bridge number is kept twice, in binary for building the river and in packed decimal for the status area.
// - The other player's copy is filled for a one-player option too.
//----------------------------------------------------------------------------------------------------------------------
set_up_selected_option:
    lda data__selected_option
    lsr
    bcs label_two_player_status         // odd option: two players
    jsr score.draw_high_score
    lda #STATUS_CHAR_LETTER_H           // characters H and I
    ldx #STATUS_CHAR_LETTER_I
    bne write_status_label              // always taken
label_two_player_status:
    bit cnt__frame_and_demo_flag
    bmi choose_p2_label                 // the demo runs: the last score stays
    jsr score.draw_second_player_score
choose_p2_label:
    lda #STATUS_CHAR_LETTER_P           // characters P and 2
    ldx #STATUS_CHAR_PLAYER_TWO
write_status_label:
    sta data__second_status_line_label_left_char
    stx data__second_status_line_label_right_char
    // Both players start alike: each value from the option pair's tables goes to the player whose turn it is and to the
    // copy kept for the other player.
    lda data__selected_option
    lsr
    tax                                 // option pair, 0 to 3
    lda data__option_start_random_1_list,x
    sta data__section_start_random_1
    sta data__other_player_section_start_random_1
    lda data__option_start_random_2_list,x
    sta data__section_start_random_2
    sta data__other_player_section_start_random_2
    lda data__option_start_random_3_list,x
    sta data__section_start_random_3
    sta data__other_player_section_start_random_3
    lda data__option_start_left_edge_x_pos_list,x
    sta data__section_start_left_edge_x_pos
    sta data__other_player_section_start_left_edge_x_pos
    lda data__option_start_section_list,x
    sta state__river_section
    sta data__other_player_river_section
    ldy #data__river_block_kind-data__sprite_hit_sprite_list-1
    lda #$00
clear_collision_and_slot_lists:
    // Y from $17 down to $00, 24 passes; fills 24 bytes at data__sprite_hit_sprite_list with $00
    sta data__sprite_hit_sprite_list,y
    sta data__prev_sprite_hit_sprite_list,y  // fills 24 bytes at data__prev_sprite_hit_sprite_list with $00
    dey
    bpl clear_collision_and_slot_lists
    lda data__option_start_bridge_lo_list,x  // still the option pair: the clearing loop counts in Y
    sta data__curr_bridge_lo
    sta data__other_player_bridge_lo
    lda #$00                            // no option starts beyond bridge 99
    sta flag__curr_bridge_hi
    sta data__other_player_bridge_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Puts the state of play back to its starting values, for a new game or for the next plane.
// Requires:
// - X: index of the last start value to copy: 40 also resets what is kept for both players, 17 leaves that alone
// Preserves:
// - Y
// Mutates:
// - A
// - X
// - idx__river_block: 5
// - data__river_block_kind: $84
// Notes:
// - The start values are a table in the cartridge that is copied to zero page. Its first 18 bytes are the state of the
//   plane in play; the 23 after them hold the score, the planes left and the like, first for the player whose turn it
//   is and then for the other one, and end with cnt__play_restart_countdown.
// - The cleared memory holds the motion bits, the limits and the explosion countdowns of the twelve object slots, and
//   with them state__key_press and state__collision_event. The images and kinds of the slots are emptied by
//   clear_playfield, which runs before.
//----------------------------------------------------------------------------------------------------------------------
reset_play_state:
    lda data__play_state_init_list,x
    sta cnt__free_object_slots,x
    dex
    bpl reset_play_state
    stx data__object_y_pos_end          // X is $FF here, left over from the copy loop
    // Clear the 37 working cells just below the copied state, then the object slot tables up to the end of their page.
    lda #$00
    ldx #cnt__free_object_slots-data__jet_x_speed-1
clear_working_cell:
    // X from $24 down to $00, 37 passes; fills 37 bytes at data__jet_x_speed with $00
    sta data__jet_x_speed,x
    dex
    bpl clear_working_cell
    ldx #SCREEN_COLUMNS * 3
clear_object_slot_byte:
    sta data__status_area_buf_list,x    // X from $78 up to $FF, 136 passes; fills 136 bytes with $00
    inx
    bne clear_object_slot_byte
    // Give the cells that do not start at zero their values. Three of them, cnt__free_object_slots,
    // idx__new_object_slot and state__jet_sprite_shape, were just copied from the table and are overwritten here.
    lda #ENTRY_LINES_AT_START
    sta cnt__new_object_lines
    lda #OBJECT_SLOT_COUNT - 1
    sta cnt__free_object_slots
    sta idx__new_object_slot
    lda #RIVER_BLOCK_COUNT
    sta idx__river_block
    lda #BLOCK_HAS_BRIDGE | BLOCK_ENDS_EVEN_SECTION
    sta data__river_block_kind
    sta data__last_object_motion
    lda #SHAPE_EMPTY
    sta state__tank_shape
    sta data__tank_shell_sprite_shape
    sta data__unused_sprite_shape
    sta state__jet_sprite_shape
    lda #BLUE
    sta SP0COL
    sta SP2COL
    lda #Y_POS_JET                      // sprites 0 and 2 share one height, raster line 191
    sta SP0Y
    sta SP2Y
    ldx #$00
    stx data__unused_reset_value
    stx SP5COL                          // black
    inx
    stx SP4COL                          // white
    sta SP3COL                          // A is still the height $BF; its low four bits give light grey
    rts

//----------------------------------------------------------------------------------------------------------------------
// Switches play to the other player in a two-player option, by exchanging the two players' saved game values.
// Preserves:
// - Y
// Mutates:
// - data__curr_player: toggled between 0 (first player) and 1 (second player)
// - state__river_section: this and the 10 bytes after it now hold the values of the player whose turn it is, the score
//   among them
// - data__other_player_river_section: 11 bytes, now the values of the player who waits
// Notes:
// - Bit 0 of the selected option is clear for one player; nothing is exchanged then.
// - The game always works on the same 11 cells, whoever plays. A second call puts everything back.
//----------------------------------------------------------------------------------------------------------------------
switch_player:
    lda data__selected_option
    and #GAME_OPTION_TWO_PLAYERS
    beq !return+
    eor data__curr_player               // A is 1 here, so this flips the player number
    sta data__curr_player
    ldx #data__other_player_river_section-state__river_section-1
swap_player_value:
    lda state__river_section,x          // X from $0A down to $00, 11 passes
    pha
    lda data__other_player_river_section,x
    sta state__river_section,x          // copies 11 bytes from data__other_player_river_section to state__river_section
    pla
    sta data__other_player_river_section,x
    dex
    bpl swap_player_value
!return:
    rts

.segment GameFlow5

//----------------------------------------------------------------------------------------------------------------------
// Checks the keyboard for a new press of a function key or RUN/STOP and reports each press once.
// Requires:
// - state__key_press: the result of the last call; anything but 0 makes this call only check whether the keys are up
// Mutates:
// - state__key_press: 0 when no key of interest is down, 2 while waiting for all keys to be released, 4 for a new
//   function key press, 8 for a new RUN/STOP press
// - state__function_key_press: written only with a function key press; bit 7 is clear for F1, bit 6 is clear for F7,
//   both are set for F3 or F5
// - A, X, Y: used as scratch
// Notes:
// - A press is reported by one call only: the next call finds the state not 0 and turns it into 2 (a key is still down)
//   or 0 (all keys are up).
// - Keyboard matrix scanning: a 0 written to a bit of port A drives one column low, and port B reads the eight rows, 0
//   for a key that is down.
// - Joystick port 1 shares the row lines with the keyboard, so a new key is not looked for while that stick is in use.
// - F3 and F5 cannot be told apart by the caller: their two bits are shifted out before the result is kept.
//----------------------------------------------------------------------------------------------------------------------
scan_function_and_stop_keys:
    lda state__key_press
    beq look_for_new_key
    // A press was reported or is still held: drive every column low at once and see whether any key is down.
    ldx #$FF
    stx CIDDRA
    inx
    stx CIAPRA                          // set to $00
    ldx CIAPRB
    ldy #KEY_PRESS_WAIT_RELEASE
    inx                                 // wraps to 0 only when all eight rows read high: no key is down
    bne store_release_state
    ldy #KEY_PRESS_NONE
store_release_state:
    sty state__key_press
return_without_new_key:
    rts
look_for_new_key:
    sta CIDDRA                          // A is 0: no column is driven, so a low row is joystick 1
    ldx CIAPRB
    inx
    bne return_without_new_key
    dex
    // Joystick 1 is at rest. Test all columns together first, and look at single keys only when something is down.
    stx CIDDRA
    inx
    stx CIAPRA
    ldx CIAPRB
    inx
    beq return_without_new_key
    lda #$FE
    sta CIAPRA
    lda CIAPRB
    and #FUNCTION_KEY_ROWS              // rows of F7, F1, F3 and F5 in column 0
    cmp #FUNCTION_KEY_ROWS
    beq check_run_stop_key
    asl                                 // three shifts: F1 ends in bit 7, F7 in bit 6, F3 and F5 drop out
    asl
    asl
    sta state__function_key_press
    ldx #KEY_PRESS_FUNCTION
store_key_press:
    stx state__key_press
    rts
check_run_stop_key:
    ldx #KEY_PRESS_NONE
    lda #$7F
    sta CIAPRA
    lda CIAPRB
    and #$80                            // row of RUN/STOP in column 7
    bne store_key_press
    ldx #KEY_PRESS_RUN_STOP
    bne store_key_press                 // always taken

.segment GameFlow6

//----------------------------------------------------------------------------------------------------------------------
// Starts the loss of the jet and settles which river section the next plane restarts from.
// Requires:
// - A: number of the sound to play on voice 1: 1 for a crash, 2 when the fuel has run out
// - Y: length of that sound, 24 from the one caller
// - cnt__section_stretches_left: how much of the present section is still to be built
// - cnt__bridge_destroyed: not 0 when the last bridge that was built has been destroyed: early in a section that is the
//   bridge of the section before, in the last block the one that ends this section
// - data__river_block_kind: bit 7 is tested to tell which side of a section's end the river builder is on
// - state__river_section: the section being built
// Preserves:
// - Y
// Mutates:
// - state__river_section: one section back, one section on, or left as it is
// - data__section_start_random_1, data__section_start_random_2, data__section_start_random_3,
//   data__section_start_left_edge_x_pos: the start state that goes with that section
// - state__jet_sprite_shape: 214, the first image of the explosion
// - cnt__play_restart_countdown: $FE, which starts the explosion
// - state__demo_countdown: 0, no demo countdown
// - data__missile_y_pos: 0, which takes the missile off the river
// - A: $FE
// - X: 0
// Notes:
// - The river is built ahead of the jet, so near a section's end the section being built may not be the one the jet is
//   in. Only then is the section number corrected.
// - The bridge decides: while it still stands the jet is before it, so the section that it ends is flown again; once it
//   is gone play goes on from the section after it.
// - The last steps are shared with end_game, which passes $FF where this one passes $FE.
//----------------------------------------------------------------------------------------------------------------------
start_jet_loss_and_set_restart_section:
    sty cnt__voice_1_sound
    sta state__voice_1_sound
    lda #SHAPE_EXPLOSION_1              // sprite image that replaces the jet's own
    sta state__jet_sprite_shape
    // Only the first stretches of a section and its last one need a correction. In between, the section being built is
    // the one to start again.
    ldx cnt__section_stretches_left
    cpx #STRETCHES_LEFT_SECTION_BEGUN   // 11 or more left: the builder has only just begun this section
    bcs correct_section_near_its_end
    dex
    bne begin_jet_loss
correct_section_near_its_end:
    lda cnt__bridge_destroyed
    beq check_step_back_section
    bit data__river_block_kind
    bpl begin_jet_loss
    jsr river.start_next_river_section
    bne begin_jet_loss                  // always taken: the call returns with Z clear
check_step_back_section:
    // Go back one section, unless bit 7 of the block kind is set, and restore the start state kept for it, so that the
    // river builds that section again.
    bit data__river_block_kind
    bmi begin_jet_loss
    ldx state__river_section
    dex
    cpx #SECTION_LAST - 2
    bne restore_prev_section_start
    ldx #SECTION_LAST                   // sections 79 and 80 alternate at the end, so 80 comes before 79
restore_prev_section_start:
    stx state__river_section
    lda data__prev_section_start_random_1
    sta data__section_start_random_1
    lda data__prev_section_start_random_2
    sta data__section_start_random_2
    lda data__prev_section_start_random_3
    sta data__section_start_random_3
    lda data__prev_section_start_left_edge_x_pos
    sta data__section_start_left_edge_x_pos
begin_jet_loss:
    lda #RESTART_JET_LOST
    ldx #$00
set_game_state_and_remove_missile:
    sta cnt__play_restart_countdown
    stx state__demo_countdown
    ldx #$00
    stx data__missile_y_pos
    stx SP1Y
    rts

//----------------------------------------------------------------------------------------------------------------------
// Puts the program in the state in which no game is being played, and takes the missile off the river.
// Preserves:
// - Y
// Mutates:
// - A: $FF
// - X: 0
// - cnt__frame: $FF, so that the next frame counts as frame 0
// - cnt__play_restart_countdown: $FF, no game being played (0 is normal play)
// - state__demo_countdown: $FF, the longest wait before the demo
// - data__missile_y_pos: 0, no missile in flight
// Notes:
// - The missile's sprite goes to vertical position 0, above the visible picture.
// - The main loop calls it when no planes are left, after it has set up a newly selected option, and once at the start
//   of the demo, when the river is set up.
// - Shares its ending with start_jet_loss_and_set_restart_section, which leaves $FE, from where the main loop counts
//   down to the next jet.
//----------------------------------------------------------------------------------------------------------------------
end_game:
    lda #RESTART_NO_GAME
    sta cnt__frame                      // one below 0: the next frame steps it to 0
    tax
    bne set_game_state_and_remove_missile  // always taken

.segment GameFlow7

//----------------------------------------------------------------------------------------------------------------------
// Start values of 41 zero page cells in a row that hold the state of play, one byte for each cell.
// reset_play_state copies them, last byte first, to the cells that begin at cnt__free_object_slots: all 41 for a new
// game, only the first 18 for the next plane. An index is the offset of the cell from there.
// - Byte 13 gives the jet full fuel (cnt__fuel = $FF).
// - Bytes 28 and 39 are the planes left of the two players, 4 each. The first jet is taken from them as it comes up, so
//   3 are shown.
// - Byte 40 starts cnt__play_restart_countdown at 128, the last step of an explosion, so the main loop goes straight on
//   to the first jet.
// - Bytes 0, 1 and 16 have no effect: reset_play_state gives those three cells other values right after the copy.
//----------------------------------------------------------------------------------------------------------------------
data__play_state_init_list:
    .byte OBJECT_SLOT_COUNT, OBJECT_SLOT_COUNT
    .byte 2
    .byte SHELL_STEP_HOLD_FIRE, OBJECT_SLOT_COUNT
    .byte LEFT_EDGE_AT_START, RIVER_BAND_WIDTH - 2*LAND_WIDTH_SECTION_END, LAND_WIDTH_SECTION_END
    .byte 1, 0, 0
    .byte JET_SPEED_FASTEST
    .byte 1
    .byte FUEL_FULL, 255
    .byte STRETCHES_PER_SECTION + 1
    .byte 0
    .byte LAND_COLUMNS_SECTION_END
    .byte 1, 0, 0
    .byte 0, 0, 0
    .byte 0, 0, 0, 0
    .byte PLANES_AT_START
    .byte 1, 0, 0
    .byte 0, 0, 0
    .byte 0, 0, 0, 0
    .byte PLANES_AT_START
    .byte RESTART_EXPLOSION_LAST

.segment GameFlow8

//----------------------------------------------------------------------------------------------------------------------
// First of the three random number bytes the river starts from, one byte for each of the four starting bridges (1, 5,
// 20 and 50).
// set_up_selected_option copies the entry of the selected option to both players' section start values, so an option
// always begins with the same random numbers. The second and third bytes are in the two tables that follow.
//----------------------------------------------------------------------------------------------------------------------
data__option_start_random_1_list:
    .byte $E3,$20,$80,$B4

//----------------------------------------------------------------------------------------------------------------------
// Second of the three random number bytes the river starts from, one byte for each of the four starting bridges (1, 5,
// 20 and 50).
// set_up_selected_option copies the entry of the selected option to both players' section start values.
//----------------------------------------------------------------------------------------------------------------------
data__option_start_random_2_list:
    .byte $D4,$83,$C1,$6D

//----------------------------------------------------------------------------------------------------------------------
// Third of the three random number bytes the river starts from, one byte for each of the four starting bridges (1, 5,
// 20 and 50).
// set_up_selected_option copies the entry of the selected option to both players' section start values.
//----------------------------------------------------------------------------------------------------------------------
data__option_start_random_3_list:
    .byte $F7,$B5,$7F,$C0

//----------------------------------------------------------------------------------------------------------------------
// Sideways position of the left edge of the river at the start of play, one byte for each of the four starting bridges
// (1, 5, 20 and 50). The values are 32 and 33 in turn.
// set_up_selected_option copies the entry of the selected option to both players' section start values.
//----------------------------------------------------------------------------------------------------------------------
data__option_start_left_edge_x_pos_list:
    .byte LEFT_EDGE_AT_START, LEFT_EDGE_AT_START + 1, LEFT_EDGE_AT_START, LEFT_EDGE_AT_START + 1

//----------------------------------------------------------------------------------------------------------------------
// Number of the river section where play starts, one binary byte for each of the four starting bridges: 1, 5, 20 and
// 50.
// set_up_selected_option copies the entry of the selected option to the section number of both players. The table that
// follows holds the same four numbers as decimal digits for the bridge count.
//----------------------------------------------------------------------------------------------------------------------
data__option_start_section_list:
    .byte START_BRIDGE_FIRST_PAIR, START_BRIDGE_SECOND_PAIR
    .byte START_BRIDGE_THIRD_PAIR, START_BRIDGE_FOURTH_PAIR

//----------------------------------------------------------------------------------------------------------------------
// Low two decimal digits of the bridge number where play starts, one BCD byte for each of the four starting bridges: 1,
// 5, 20 and 50.
// set_up_selected_option copies the entry of the selected option to the bridge count of both players. The table before
// it holds the same four numbers in binary.
//----------------------------------------------------------------------------------------------------------------------
data__option_start_bridge_lo_list:
    .byte packed_digits(START_BRIDGE_FIRST_PAIR), packed_digits(START_BRIDGE_SECOND_PAIR)
    .byte packed_digits(START_BRIDGE_THIRD_PAIR), packed_digits(START_BRIDGE_FOURTH_PAIR)

.segment GameFlow9

// Spare byte after the status area layout; only copied along with the status area characters.
data__status_area_unused_byte:
    .byte $00

.segment GameFlow10

// Three spare bytes after the title screen; only copied along with it, past the last visible row.
data__title_screen_unused_list:
    .byte $00,$00,$00
