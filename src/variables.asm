#importonce
// Cells outside the program, and every zero-page name
// module display
.label idx__next_sprite_object_slot = $D7
// module game_flow
.label data__object_y_pos_end = $16
.label cnt__play_start = $36
.label state__demo_countdown = $38
.label data__river_scroll_fraction = $3E
.label data__unused_sprite_shape = $50
.label data__other_player_river_section = $7B
.label data__other_player_bridge_hi = $7C
.label data__other_player_bridge_lo = $7D
.label data__other_player_section_start_random_1 = $81
.label data__other_player_section_start_random_2 = $82
.label data__other_player_section_start_random_3 = $83
.label data__other_player_section_start_left_edge_x_pos = $84
.label flag__is_other_player_plane_left = $85
.label ptr__clear_dst_lo = $B0
.label ptr__clear_dst_hi = $B1
.label cnt__river_scroll_step = $B8
.label cnt__screen_fill_row = $C1
.label data__unused_reset_value = $DF
.label NMINV = $0318
.label NMINV_hi = $0319
.label state__function_key_press = $05A4
.label cnt__jet_explosion = $05A6
.label cnt__ntsc_detected = $0701
.label cnt__title_key_poll_delay = $0702
.label cnt__title_key_poll = $0703
.label cnt__title_wait_round = $0704
.label data__title_logo_char_buf_list = $0800
.label data__title_text_char_buf_list = $0A00
.label data__title_screen_buf = $0C00
.label data__title_sprite_0_shape = $0FF8
.label data__title_sprite_1_shape = $0FF9
.label data__title_sprite_2_shape = $0FFA
.label data__title_sprite_3_shape = $0FFB
.label data__title_sprite_4_shape = $0FFC
.label data__title_sprite_5_shape = $0FFD
.label data__title_sprite_ram_list = $2000
.label data__first_river_screen = $4000
.label data__status_area_char_ram_list = $5500
.label data__fuel_gauge_needle_shape = $7FF8
// module river
.label temp__saved_x = $02
.label cnt__bank_variant_lines = $60
.label data__open_water_width = $64
.label cnt__river_line_char = $C3
.label data__num_run_chars = $C5
// Shared: every use of this cell.
// - plan_next_river_line: the edge of the land coming closer, which the object coming in at the top must stay clear of.
// - draw_river_line: the edge just drawn, to which the width of the water or the island is added to reach the next
//   edge.
// - draw_river_line, on an island with scenery: for a few instructions, the columns of plain land left of the scenery.
.label data__curr_river_edge_x_pos = $C6
.label ptr__scenery_line_lo = $CA
.label ptr__scenery_line_hi = $CB
.label data__scenery_width = $CC
.label data__scenery_col = $CD
.label data__scenery_height = $CE
.label state__river_drift = $D1
.label state__river_left_edge_min = $D2
.label state__river_left_edge_max = $D3
.label data__min_water_width = $D5
.label data__max_land_width = $D6
.label idx__river_edge = $D9
.label data__river_block_char_gfx_list = $5800
// module river_objects
.label data__joystick_fire_button = $19
.label data__jet_x_pos_fraction = $68
.label data__new_object_x_offset = $C7
.label state__new_object_width = $C8
.label data__jet_x_step_mode = $C9
.label data__gunner_shot_x_pos = $CF
.label data__river_edge_1_x_pos = $DB
.label data__tank_x_limit = $DE
// module sound
.label data__prev_voice_1_sustain = $E1
.label data__prev_voice_2_sustain = $E2
.label data__prev_voice_3_sustain = $E3
// shared by several modules
// Block of river character graphics being built, 1 to 5. It is the index both of the block's character graphics and of
// the character set bits that show them.
.label idx__river_block = $03
.label data__next_split_raster_line = $04
.label idx__next_river_block = $05
// Shared: every use of this cell.
// - blocks of the river left to show: set to 5 for each frame, one taken at each split down the screen
// - index of the current block in the saved sprite collisions and in the lists of objects that sprites 6 and 7 show
// - signal to scroll_river_objects, which waits for 5, the value set once the river has been drawn, before it moves the
//   objects
.label cnt__river_block = $06
.label state__river_screen = $07
.label data__river_fine_scroll = $08
.label data__selected_option = $09
.label data__object_y_pos_list = $0A
.label data__object_1_y_pos = $0B
.label data__object_2_y_pos = $0C
.label data__object_3_y_pos = $0D
.label data__object_4_y_pos = $0E
.label data__object_5_y_pos = $0F
.label data__object_6_y_pos = $10
.label data__object_7_y_pos = $11
.label data__object_8_y_pos = $12
.label data__object_9_y_pos = $13
.label data__object_10_y_pos = $14
.label data__object_11_y_pos = $15
// Shared: every use of this cell.
// - the frame count, whose low bits time the movement and animation of the river objects
// - a wait for the next frame: the main line sets it to 255 and loops while bit 7 is set, until the interrupt wraps it
//   to 0
// - set to 255 when the game ends, so that the next frame starts the count again from 0
.label cnt__frame = $17
.label data__joystick_direction = $18
.label data__sprite_hit_sprite_list = $1A
.label data__block_1_sprite_hit_sprite = $1B
.label data__sprite_hit_bg_list = $20
.label data__block_1_sprite_hit_bg = $21
.label data__sprite_7_object_slot_list = $26
.label data__sprite_6_object_slot_list = $2C
.label data__river_block_kind = $32
.label cnt__pause_step = $33
// Shared: every use of this cell.
// - bits 0 to 2: a slow count, stepped once every 256 frames, when cnt__frame comes back to 0; each time these bits
//   come back to 0 the idle count goes up by one
// - bit 7: set while the demo runs; scoring returns at once then, voice 3 is silent, and the river objects move
//   although no jet is in play
// - bit 6: kept by the frame handler, but nothing sets or tests it
.label cnt__frame_and_demo_flag = $37
.label data__jet_x_speed = $39
.label data__prev_land_columns = $3A
.label state__river_island = $3B
.label cnt__bridge_destroyed = $3C
// Shared: every use of this cell.
// - the pixel line of the river block to draw or clear
// - the index into the tables read for each river line
// - how far the river has scrolled: its low three bits are the fine scroll, and it is added in to place the raster
//   split
// - the test for the start of a block, and for the line at which new scenery and objects are set up
.label idx__river_block_line = $3D
.label cnt__bridge_flash = $3F
.label cnt__new_object_lines = $40
.label data__object_slot_parity = $41
.label data__target_land_width = $42
.label data__land_width_step = $43
.label state__land_scenery = $44
.label data__object_side = $45
.label state__tank_shape = $46
.label data__tank_x_pos = $47
.label data__tank_y_pos = $48
.label data__tank_shell_sprite_shape = $49
.label data__tank_shell_x_pos_hi = $4A
.label data__tank_shell_x_pos_lo = $4B
.label data__tank_shell_x_speed_hi = $4C
.label data__tank_shell_x_speed_lo = $4D
.label data__tank_shell_y_pos = $4E
.label flag__is_tank_height_checked = $4F
// Shared: every use of this cell.
// - Bit 6: the object moves sideways; while it is clear the object stands still
// - Bit 3: the direction, set for left and clear for right; it is flipped when the object reaches the limit on that
//   side
// - Bit 3 again: picks the way the sprite faces and the side the helicopter gunner's shot leaves from
.label data__object_motion_list = $51
.label data__last_object_motion = $5C
// Shared: every use of this cell.
// - count of free object slots: one less for each object placed, one more when the lowest object leaves
// - first object slot in use: where the shift of the slots ends and where the sprite reuse pass starts
.label cnt__free_object_slots = $5E
.label idx__new_object_slot = $5F
.label cnt__tank_shell_step = $61
.label cnt__gunner_object_slot = $62
.label data__river_left_edge_x_pos = $63
.label data__land_width = $65
.label data__missile_y_pos = $66
.label data__jet_x_pos = $67
.label data__jet_speed = $69
.label cnt__stretch_blocks_left = $6A
.label cnt__fuel = $6B
.label data__fuel_fraction = $6C
.label cnt__section_stretches_left = $6D
.label state__jet_sprite_shape = $6E
.label data__target_land_columns = $6F
.label state__river_section = $70
.label flag__curr_bridge_hi = $71
.label data__curr_bridge_lo = $72
.label data__score_upper_digits = $73
.label data__score_middle_digits = $74
.label data__score_lower_digits = $75
.label data__section_start_random_1 = $76
.label data__section_start_random_2 = $77
.label data__section_start_random_3 = $78
.label data__section_start_left_edge_x_pos = $79
.label data__planes_left = $7A
.label data__other_player_score_upper_digits = $7E
.label cnt__play_restart_countdown = $86
.label data__curr_player = $87
.label cnt__screen_blank_delay = $88
.label state__voice_1_sound = $89
// Shared: every use of this cell.
// - steps left of a jet loss or refuel sound, after which the jet's own sound returns
// - step of the low-fuel siren while the fuel is below 64 and no other sound has voice 1: it goes round from 62 to 0,
//   and below 28 the jet's own sound is heard, unless the fuel is below 4
.label cnt__voice_1_sound = $8A
.label cnt__explosion_sound = $8B
.label cnt__missile_sound = $8C
.label data__extra_plane_sound_step = $8D
// Shared: every use of this cell.
// - length of the gunner's shot sound, one step taken off each time the sound routine plays it
// - hold on the gunner's next shot while it is not 0
.label cnt__gunner_shot_sound = $8E
.label cnt__jet_sound_rise = $8F
.label data__object_image_list = $90
.label data__object_kind_list = $9C
.label data__object_x_pos_list = $A8
// Start-up steps this pointer through the playfield screens, then along the sprite records: past the three bytes at the
// head of each one and past its picture.
.label ptr__init_data_lo = $B4
// High byte of ptr__init_data_lo.
.label ptr__init_data_hi = $B5
// Position in the river's character graphics while a pixel line is drawn, or while the line ahead is cleared across 40
// characters.
.label ptr__drawing_pos_lo = $B6
// High byte of ptr__drawing_pos_lo.
.label ptr__drawing_pos_hi = $B7
.label data__random_lo = $B9
.label data__random_hi = $BA
.label data__random_mid = $BB
.label data__prev_section_start_random_1 = $BC
.label data__prev_section_start_random_2 = $BD
.label data__prev_section_start_random_3 = $BE
.label data__prev_section_start_left_edge_x_pos = $BF
// Shared: every use of this cell.
// - the upper limit for the random place of a new river object, after the bank margin is taken off
// - the kind of the new object, kept while the helicopter gunner's shot is set up
.label temp__new_object_value = $C0
// Land width in character columns beside a new object, the larger of this river block's and the one before.
.label data__new_object_land_columns = $C2
.label data__object_bank_margin = $C4
.label data__gunner_shot_y_pos = $D0
.label cnt__voice_1_start_sound = $D4
.label data__river_edge_x_pos_list = $DA
// Shared: every use of this cell.
// - tested for zero: whether an island splits the river into two channels
// - the left limit of a new object in the right-hand channel
// - the limit for a tank on the island, in code that never runs
.label flag__island_right_edge_x_pos = $DC
.label data__right_channel_edge_x_pos = $DD
// First explosion image given to the river object that was hit.
.label data__explosion_image = $E0
.label data__prev_sprite_hit_sprite_list = $E4
.label data__prev_sprite_hit_bg_list = $EA
.label data__prev_block_1_sprite_hit_bg = $EB
.label data__prev_block_2_sprite_hit_bg = $EC
.label data__prev_block_3_sprite_hit_bg = $ED
.label data__prev_block_4_sprite_hit_bg = $EE
.label data__prev_block_5_sprite_hit_bg = $EF
.label data__prev_sprite_7_object_slot_list = $F0
.label data__prev_sprite_6_object_slot_list = $F6
.label CINV = $0314
.label CINV_hi = $0315
.label data__status_area_buf_list = $0500
.label data__option_digit_char = $052A
.label data__status_bridge_digit_char = $0531
.label data__second_status_line_label_left_char = $053F
.label data__second_status_line_label_right_char = $0540
.label data__status_plane_digit_char = $054D
// What was just hit, stored by handle_collisions and used by add_points_to_score as the index of its points: the image
// number of the object, or 16 for a bridge with the tank on it.
.label idx__hit_object_type = $057D
.label data__object_min_x_pos_list = $057E
.label data__object_max_x_pos_list = $058A
.label cnt__object_explosion_step_list = $0596
.label flag__is_river_moving_to_middle = $05A2
// Shared: every use of this cell.
// - the key code that the keyboard scan stores and the title and main loop test
// - the value 2 that show_blank_playfield stores every time it runs: no new press is reported then, and the RESTORE key
//   goes back to the title on its own
.label state__key_press = $05A3
.label state__collision_event = $05A5
.label data__high_score_list = $0600
.label data__high_score_checksum_list = $0610
.label param__high_score_checksum_mask = $0620
.label cnt__play_start_delay = $0700
.label data__playfield_screen_0_jet_shape = $43F8
.label data__playfield_screen_0_missile_shape = $43F9
.label data__playfield_screen_0_jet_overlay_shape = $43FA
.label data__playfield_screen_0_gunner_shot_shape = $43FB
.label data__playfield_screen_0_tank_shell_shape = $43FC
.label data__playfield_screen_0_tank_shape = $43FD
.label data__playfield_screen_0_sprite_6_shape = $43FE
.label data__playfield_screen_0_sprite_7_shape = $43FF
.label data__playfield_screen_1_jet_shape = $47F8
.label data__playfield_screen_1_missile_shape = $47F9
.label data__playfield_screen_1_jet_overlay_shape = $47FA
.label data__playfield_screen_1_gunner_shot_shape = $47FB
.label data__playfield_screen_1_tank_shell_shape = $47FC
.label data__playfield_screen_1_tank_shape = $47FD
.label data__playfield_screen_1_sprite_6_shape = $47FE
.label data__playfield_screen_1_sprite_7_shape = $47FF
.label data__playfield_screen_2_jet_shape = $4BF8
.label data__playfield_screen_2_missile_shape = $4BF9
.label data__playfield_screen_2_jet_overlay_shape = $4BFA
.label data__playfield_screen_2_gunner_shot_shape = $4BFB
.label data__playfield_screen_2_tank_shell_shape = $4BFC
.label data__playfield_screen_2_tank_shape = $4BFD
.label data__playfield_screen_2_sprite_6_shape = $4BFE
.label data__playfield_screen_2_sprite_7_shape = $4BFF
.label data__playfield_screen_3_jet_shape = $4FF8
.label data__playfield_screen_3_missile_shape = $4FF9
.label data__playfield_screen_3_jet_overlay_shape = $4FFA
.label data__playfield_screen_3_gunner_shot_shape = $4FFB
.label data__playfield_screen_3_tank_shell_shape = $4FFC
.label data__playfield_screen_3_tank_shape = $4FFD
.label data__playfield_screen_3_sprite_6_shape = $4FFE
.label data__playfield_screen_3_sprite_7_shape = $4FFF
.label data__status_area_screen_memory = $7C00
// names for one use of a cell whose other uses never share its value
.label ZERO_PAGE = $00
.label ptr__player_score_lo = $B4
.label ptr__playfield_buf_lo = $B4
.label ptr__river_pattern_lo = $B4
.label ptr__score_char_lo = $B4
.label temp__fuel_fraction_bits = $B4
.label ptr__player_score_hi = $B5
.label ptr__playfield_buf_hi = $B5
.label ptr__river_pattern_hi = $B5
.label ptr__score_char_hi = $B5
.label ptr__high_score_lo = $B6
.label ptr__init_dst_lo = $B6
.label ptr__high_score_hi = $B7
.label ptr__init_dst_hi = $B7
.label temp__first_char_of_row = $C0
.label temp__land_columns_max = $C0
.label temp__object_turn = $C0
.label temp__prev_ten_thousands = $C0
.label temp__first_char_of_screen = $C2
.label temp__edge_char_offset = $E0
.label flag__was_digit_drawn = $057D
.label CHARGEN = $D000
