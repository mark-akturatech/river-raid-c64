#importonce
.filenamespace common
// Code and data that several modules share

.segment Common1

//----------------------------------------------------------------------------------------------------------------------
// The cartridge header: the cold start address and the warm start address, low byte first and both start_cartridge,
// then the mark CBM80.
// The KERNAL looks for the mark at reset and, when it is there, jumps to the cold start address.
//----------------------------------------------------------------------------------------------------------------------
data__cartridge_header:
    .word game_flow.start_cartridge
    .word game_flow.start_cartridge
    .byte PETSCII_SHIFTED_C,PETSCII_SHIFTED_B,PETSCII_SHIFTED_M
    .byte PETSCII_DIGIT_EIGHT,PETSCII_DIGIT_ZERO

.segment Common2

//----------------------------------------------------------------------------------------------------------------------
// Unused: eight addresses, low byte first, each exactly 8K below the entry of ptr__scenery_shape_list in the same
// place. Most likely left from a build whose data lay 8K lower.
//----------------------------------------------------------------------------------------------------------------------
data__unused_scenery_ptr_list:
    .word game_flow.clear_title_sprite_pointer+5
    .word game_flow.clear_title_sprite_images+7
    .word game_flow.color_title_rows_red+1
    .word game_flow.color_lower_title_rows_red+93
    .word game_flow.color_lower_title_rows_red+93
    .word game_flow.leave_title_screen
    .word game_flow.leave_title_screen
    .word game_flow.fill_next_river_screen+10

.segment Common3

// End of the sprite records: 255 where the next record's head would be.
data__sprite_record_end_list:
    .byte END_OF_SPRITE_RECORDS,END_OF_SPRITE_RECORDS,END_OF_SPRITE_RECORDS

.segment Common4

//----------------------------------------------------------------------------------------------------------------------
// One byte for each of the 16 kinds of river object: 1 when the sprite is drawn at double width, 0 at normal width.
// Only kinds 13 and 14, the battleship and the bridge, are wide.
// Indexed by the kind of object, like the three sprite color tables before it. The code that loads sprites 6 and 7
// clears the sprite's bit of XXPAND and then tests this entry; scroll_river_objects takes 8 units off the right limit
// of a wide object.
// plan_next_river_line reads it too, but with the slot number, 0 to 11, in place of the kind, so there the entry is
// always 0. That is most likely an oversight.
//----------------------------------------------------------------------------------------------------------------------
flag__is_object_double_width_list:
    .byte 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
    .byte OBJECT_DOUBLE_WIDTH, OBJECT_DOUBLE_WIDTH
    .byte 0
