#importonce
// Where each piece lies in memory
//
// Pieces follow one another; one with a start address must stay there, for the reason
// beside it. Code may grow: the pieces behind it move up into the next free bytes.
// The assembler reports an overlap when there are too few.

.segmentdef Common1 [start=$8000]        // data__cartridge_header; fixed: cartridge memory
.segmentdef GameFlow1 [start=$8009]      // start_cartridge; fixed: cartridge memory
.segmentdef River1 [start=$8271]         // ptr__scenery_shape_list; fixed: cartridge memory
.segmentdef GameFlow2 [start=$8281]      // set_up_game_display; fixed: cartridge memory
.segmentdef River2 [start=$8748]         // clear_playfield; fixed: cartridge memory
.segmentdef Display1 [start=$8788]       // show_next_river_block; fixed: cartridge memory
.segmentdef GameFlow3 [start=$898F]      // handle_restore_key; fixed: cartridge memory
.segmentdef River3 [start=$89A1]         // plan_next_river_line; fixed: cartridge memory
.segmentdef RiverObjects1 [start=$8DDA]  // move_river_objects; fixed: cartridge memory
.segmentdef River4 [start=$8FCD]         // draw_scenery_line; fixed: cartridge memory
.segmentdef GameFlow4 [start=$90C8]      // set_up_selected_option; fixed: cartridge memory
.segmentdef RiverObjects2 [start=$919B]  // read_player_joystick; fixed: cartridge memory
.segmentdef GameFlow5 [start=$91BC]      // scan_function_and_stop_keys; fixed: cartridge memory
.segmentdef Score1 [start=$921B]         // draw_status_area; fixed: cartridge memory
.segmentdef GameFlow6 [start=$9250]      // start_jet_loss_and_set_restart_section; fixed: cartridge memory
.segmentdef Score2 [start=$92A4]         // add_points_to_score; fixed: cartridge memory
.segmentdef RiverObjects3 [start=$940D]  // scroll_river_objects; fixed: cartridge memory
.segmentdef Display2 [start=$9819]       // start_sprite_reuse_pass; fixed: cartridge memory
.segmentdef River5 [start=$9926]         // clear_river_line_ahead; fixed: cartridge memory
.segmentdef RiverObjects4 [start=$9991]  // steer_jet_and_missile; fixed: cartridge memory
.segmentdef Sound [start=$9C76]          // data__engine_sound_list; fixed: cartridge memory
.segmentdef River6 [start=$A000]         // data__river_edge_pattern_list; fixed: cartridge memory
.segmentdef GameFlow7 [start=$A020]      // data__play_state_init_list; fixed: cartridge memory
.segmentdef RiverObjects5 [start=$A049]  // data__new_object_lines_list; fixed: cartridge memory
.segmentdef River7 [start=$A061]         // data__scenery_height_list; fixed: cartridge memory
.segmentdef GameFlow8 [start=$A0C5]      // data__option_start_random_1_list; fixed: cartridge memory
.segmentdef RiverObjects6 [start=$A0DD]  // data__tank_shell_x_speed_list; fixed: cartridge memory
.segmentdef River8 [start=$A0F7]         // data__bank_variant_line_list; fixed: cartridge memory
.segmentdef RiverObjects7 [start=$A117]  // data__bank_tank_x_pos_list; fixed: cartridge memory
.segmentdef Score3 [start=$A125]         // data__object_points_list; fixed: cartridge memory
.segmentdef Common2 [start=$A136]        // data__unused_scenery_ptr_list; fixed: cartridge memory
.segmentdef River9 [start=$A146]         // data__scenery_shape_width_3; fixed: cartridge memory
.segmentdef Resources1 [start=$A42E]     // data__sprite_bridge; fixed: cartridge memory
.segmentdef Common3 [start=$AA38]        // data__sprite_record_end_list; fixed: cartridge memory
.segmentdef Display3 [start=$AA3B]       // data__object_sprite_color_list; fixed: cartridge memory
.segmentdef Common4 [start=$AA6B]        // flag__is_object_double_width_list; fixed: cartridge memory
.segmentdef Display4 [start=$AA7B]       // data__object_sprite_7_shape_list; fixed: cartridge memory
.segmentdef Resources2 [start=$AABB]     // data__status_area_char_list; fixed: cartridge memory
.segmentdef GameFlow9 [start=$ACF3]      // data__status_area_unused_byte; fixed: cartridge memory
.segmentdef Resources3 [start=$ACF4]     // data__title_logo_char_list; fixed: cartridge memory
.segmentdef GameFlow10 [start=$B2E4]     // data__title_screen_unused_list; fixed: cartridge memory
.segmentdef Resources4 [start=$B2E7]     // data__title_activision_sprite_list; fixed: cartridge memory

// the program: every piece in one file
.var SEGMENTS = ""
.eval SEGMENTS += "Common1,GameFlow1,River1,GameFlow2,River2,Display1,"
.eval SEGMENTS += "GameFlow3,River3,RiverObjects1,River4,GameFlow4,"
.eval SEGMENTS += "RiverObjects2,GameFlow5,Score1,GameFlow6,Score2,"
.eval SEGMENTS += "RiverObjects3,Display2,River5,RiverObjects4,Sound,River6,"
.eval SEGMENTS += "GameFlow7,RiverObjects5,River7,GameFlow8,RiverObjects6,"
.eval SEGMENTS += "River8,RiverObjects7,Score3,Common2,River9,Resources1,"
.eval SEGMENTS += "Common3,Display3,Common4,Display4,Resources2,GameFlow9,"
.eval SEGMENTS += "Resources3,GameFlow10,Resources4"
#if !RUN
*=$8000
.segmentout [segments=SEGMENTS]
#endif
