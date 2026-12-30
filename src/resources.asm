#importonce
// Graphics, text and music

.segment Resources1
#import "../assets/shapes-scenery.asm"
#import "../assets/sprites.asm"

.segment Resources2

//----------------------------------------------------------------------------------------------------------------------
// 56 multicolor characters of 8 bytes, copied into the status area's character set as codes $A0 to $D7.
// - $A0-$AD: the fuel gauge, two characters high, marked E, 1/2 and F
// - $AE-$BF: the words GAME, BRIDGE and PLANES
// - $C0-$C9: the digits 0 to 9
// - $CA-$CE: P, 1, 2, H and I, for the score labels
// - $CF-$D7: the Activision name
// The copy moves three whole pages, so the data after these characters is copied along with them.
// show_blank_playfield shows this set on the playfield too: its codes $00 to $9F, the only ones there, are empty.
//----------------------------------------------------------------------------------------------------------------------
data__status_area_char_list:
    .import binary "../assets/charset-status-area.bin"

//----------------------------------------------------------------------------------------------------------------------
// Three rows of 40 character codes, drawn with the status area characters and copied to a buffer in RAM when play is
// set up.
// - Row 0: GAME, BRIDGE, the upper half of the fuel gauge, P1 with the last digit of its score, PLANES
// - Row 1: the lower half of the fuel gauge, HI with the last digit of the high score
// - Row 2: the Activision name
// Code 0 is a blank. The seven blanks before each last digit leave room for the rest of the score.
//----------------------------------------------------------------------------------------------------------------------
data__status_area_screen:
    .import binary "../assets/screen-status-area.bin"

.segment Resources3

//----------------------------------------------------------------------------------------------------------------------
// 65 hires characters of 8 bytes, copied to the start of the title's character set as codes $00 to $40. Code $00 is the
// blank and $03 a solid block; the others are the edges and corners of the large letters of RIVER RAID. The logo is
// drawn in red on black.
//----------------------------------------------------------------------------------------------------------------------
data__title_logo_char_list:
    .import binary "../assets/charset-title-logo.bin"

//----------------------------------------------------------------------------------------------------------------------
// 25 rows of 40 character codes, copied whole to the title's screen memory. Codes $00 to $40 are the logo characters;
// the text uses codes $41 to $5A for the letters, $70 to $79 for the digits, $67 for the apostrophe and $6C for the
// comma.
// - Row 1: CAROL SHAW'S
// - Rows 3-7: RIVER in large letters
// - Rows 9-13: RAID in large letters, with TM beside it
// - Row 16: COPYRIGHT 1982,1984
// - Row 19: ADAPTED BY MICRO PROJECTS ENGINEERING
// - Row 22: PRESS F1 FOR OPTION SCREEN
// - Row 23: THEN PRESS F3 TO SELECT OPTION
// The text is white and the logo red.
//----------------------------------------------------------------------------------------------------------------------
data__title_screen:
    title_text("                                        ")
    title_text("              CAROL SHAW'S              ")
    title_text("                                        ")
    .byte $00,$00,$00,$00,$00,$00,$00,$15,$03,$35,$03,$17,$3E,$03,$40,$15,$03,$20,$21,$03
    .byte $22,$3E,$03,$2B,$2C,$03,$2D,$15,$03,$35,$03,$17,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$18,$03,$36,$37,$38,$2E,$03,$2D,$23,$03,$24,$25,$03
    .byte $12,$2E,$03,$1A,$2F,$11,$14,$18,$03,$36,$37,$38,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$18,$03,$39,$03,$3A,$2E,$03,$2D,$26,$03,$27,$28,$29
    .byte $00,$2E,$03,$30,$31,$32,$00,$18,$03,$39,$03,$3A,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$1B,$03,$3B,$03,$3C,$3F,$03,$3C,$00,$15,$2A,$03,$22
    .byte $00,$3F,$03,$33,$34,$03,$2D,$1B,$03,$3B,$03,$3C,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$10,$11,$14,$11,$3D,$13,$11,$3D,$00,$13,$11,$11,$12
    .byte $00,$13,$11,$11,$11,$11,$14,$10,$11,$14,$11,$3D,$00,$00,$00,$00,$00,$00,$00,$00
    title_text("                                        ")
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$15,$03,$35,$03,$17,$00,$01,$02,$03,$04
    .byte $00,$3E,$03,$40,$15,$03,$16,$03,$17
    title_text("TM         ")
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$03,$36,$37,$38,$00,$05,$06,$07,$08
    .byte $00,$2E,$03,$2D,$18,$03,$19,$1E,$1A,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$03,$39,$03,$3A,$09,$03,$0A,$0B,$0C
    .byte $0D,$2E,$03,$2D,$18,$03,$19,$18,$1A,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$1B,$03,$3B,$03,$3C,$01,$03,$0E,$0F,$03
    .byte $04,$3F,$03,$3C,$1B,$03,$1C,$1D,$38,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$10,$11,$14,$11,$3D,$10,$11,$12,$13,$11
    .byte $14,$13,$11,$3D,$10,$11,$11,$11,$1F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    title_text("                                        ")
    title_text("                                        ")
    title_text("     COPYRIGHT 1982,1984                ")
    title_text("                                        ")
    title_text("                                        ")
    title_text("  ADAPTED BY MICRO PROJECTS ENGINEERING ")
    title_text("                                        ")
    title_text("                                        ")
    title_text("       PRESS F1 FOR OPTION SCREEN       ")
    title_text("     THEN PRESS F3 TO SELECT OPTION     ")
    title_text("                                        ")

.segment Resources4
#import "../assets/sprites-title-activision.asm"
