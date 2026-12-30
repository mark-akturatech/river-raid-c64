#importonce
// Shapes

//----------------------------------------------------------------------------------------------------------------------
// The scenery shapes start here: six pictures that stand on the land beside the river or on an island, in multicolor
// pixels. One byte is one character's pixel line, and one row of bytes is one river line, drawn by draw_scenery_line.
// The first row is the foot of the picture, and the bytes of a row go from right to left on the screen.
// This one is 3 characters wide and 12 lines high.
//----------------------------------------------------------------------------------------------------------------------
data__scenery_shape_width_3:
    // the smallest mountain, a single peak:
    //           ..
    //           ..
    //           ..##
    //         ....##
    //         ....####
    //       ......######
    //       ........####
    //       ....##....####
    //     ....######..####
    //     ....######..######
    //     ....################
    //   ....####################
    .byte $FF,$FF,$0F                   // ....####################
    .byte $FE,$FF,$83                   // oo....################oo
    .byte $FA,$F3,$83                   // oo....######..######oooo
    .byte $EA,$F3,$83                   // oo....######..####oooooo
    .byte $EA,$C3,$A0                   // oooo....##....####oooooo
    .byte $AA,$0F,$A0                   // oooo........####oooooooo
    .byte $AA,$3F,$A0                   // oooo......######oooooooo
    .byte $AA,$3E,$A8                   // oooooo....####oooooooooo
    .byte $AA,$3A,$A8                   // oooooo....##oooooooooooo
    .byte $AA,$3A,$AA                   // oooooooo..##oooooooooooo
    .byte $AA,$2A,$AA                   // oooooooo..oooooooooooooo
    .byte $AA,$2A,$AA                   // oooooooo..oooooooooooooo

// Scenery shape 4 characters wide and 12 lines high.
data__scenery_shape_width_4:
    // a small mountain with a lower shoulder on its left:
    //                       --
    //                     ##--
    //                   ####--
    //                 ######----
    //               ######------
    //               ######--------
    //           ------  ----------
    //           ########----##----
    //         ##########--######----
    //       ####################----
    //     ######################------
    //   ##########################------
    .byte $D5,$FF,$FF,$FF               // ##########################------
    .byte $56,$FF,$FF,$BF               // oo######################------oo
    .byte $5A,$FF,$FF,$AF               // oooo####################----oooo
    .byte $5A,$7F,$FF,$AB               // oooooo##########--######----oooo
    .byte $6A,$5D,$FF,$AA               // oooooooo########----##----oooooo
    .byte $6A,$55,$56,$AA               // oooooooo------oo----------oooooo
    .byte $6A,$D5,$AF,$AA               // oooooooooooo######--------oooooo
    .byte $AA,$D5,$AF,$AA               // oooooooooooo######------oooooooo
    .byte $AA,$F5,$AB,$AA               // oooooooooooooo######----oooooooo
    .byte $AA,$F6,$AA,$AA               // oooooooooooooooo####--oooooooooo
    .byte $AA,$B6,$AA,$AA               // oooooooooooooooooo##--oooooooooo
    .byte $AA,$A6,$AA,$AA               // oooooooooooooooooooo--oooooooooo

// Scenery shape 5 characters wide and 20 lines high.
data__scenery_shape_width_5:
    // a steep mountain with a lower peak on each side:
    //                         ##
    //                         ##
    //                         ##
    //                         ##
    //                       ######      ##
    //                       ######      ##
    //           ##          ######      ##
    //           ##          ######    ####
    //         ######      ##########  ####
    //         ######      ##########  ####
    //         ########  ##########----######
    //         ########  ##########--########
    //         ########--########----########
    //         ########--########--##########
    //       ########----######----##########
    //       ########----######----##########
    //       ######------######--##############
    //       ######----######----##############
    //     ########--########--################
    //   ##########--########--##################
    .byte $FF,$FF,$F7,$DF,$FF           // ##########--########--##################
    .byte $FE,$FF,$F7,$DF,$BF           // oo########--########--################oo
    .byte $FE,$FF,$F5,$D7,$AF           // oooo######----######----##############oo
    .byte $FE,$FF,$FD,$D5,$AF           // oooo######------######--##############oo
    .byte $FA,$7F,$FD,$F5,$AF           // oooo########----######----##########oooo
    .byte $FA,$7F,$FD,$F5,$AF           // oooo########----######----##########oooo
    .byte $FA,$7F,$FF,$FD,$AB           // oooooo########--########--##########oooo
    .byte $FA,$5F,$FF,$FD,$AB           // oooooo########--########----########oooo
    .byte $FA,$DF,$FF,$FE,$AB           // oooooo########oo##########--########oooo
    .byte $FA,$D7,$FF,$FE,$AB           // oooooo########oo##########----######oooo
    .byte $EA,$FB,$BF,$FA,$AB           // oooooo######oooooo##########oo####oooooo
    .byte $EA,$FB,$BF,$FA,$AB           // oooooo######oooooo##########oo####oooooo
    .byte $EA,$EB,$AF,$EA,$AA           // oooooooo##oooooooooo######oooo####oooooo
    .byte $EA,$EA,$AF,$EA,$AA           // oooooooo##oooooooooo######oooooo##oooooo
    .byte $EA,$EA,$AF,$AA,$AA           // oooooooooooooooooooo######oooooo##oooooo
    .byte $EA,$EA,$AF,$AA,$AA           // oooooooooooooooooooo######oooooo##oooooo
    .byte $AA,$AA,$AB,$AA,$AA           // oooooooooooooooooooooo##oooooooooooooooo
    .byte $AA,$AA,$AB,$AA,$AA           // oooooooooooooooooooooo##oooooooooooooooo
    .byte $AA,$AA,$AB,$AA,$AA           // oooooooooooooooooooooo##oooooooooooooooo
    .byte $AA,$AA,$AB,$AA,$AA           // oooooooooooooooooooooo##oooooooooooooooo

// Scenery shape 6 characters wide and 14 lines high.
data__scenery_shape_width_6:
    // a low, wide mountain with two peaks:
    //                 ..
    //                 ..
    //               ##....            ..
    //               ##....            ..
    //             ######....        ##....
    //           ########......      ##......
    //           ##########....    ######......
    //         ############......  ######........
    //         ##########....##....##########......
    //         ########....####......##########......
    //       ##########..########....##########......
    //       ######################....########........
    //     ##########################..##########......
    //   ########################################........
    .byte $00,$FF,$FF,$FF,$FF,$FF       // ########################################........
    .byte $02,$FF,$F3,$FF,$FF,$BF       // oo##########################..##########......oo
    .byte $02,$FC,$C3,$FF,$FF,$AF       // oooo######################....########........oo
    .byte $0A,$FC,$0F,$FF,$FC,$AF       // oooo##########..########....##########......oooo
    .byte $0A,$FC,$0F,$3C,$FC,$AB       // oooooo########....####......##########......oooo
    .byte $2A,$F0,$3F,$0C,$FF,$AB       // oooooo##########....##....##########......oooooo
    .byte $AA,$00,$BF,$C0,$FF,$AB       // oooooo############......oo######........oooooooo
    .byte $AA,$02,$BF,$C2,$FF,$AA       // oooooooo##########....oooo######......oooooooooo
    .byte $AA,$0A,$AC,$02,$FF,$AA       // oooooooo########......oooooo##......oooooooooooo
    .byte $AA,$2A,$AC,$0A,$BF,$AA       // oooooooooo######....oooooooo##....oooooooooooooo
    .byte $AA,$AA,$A8,$2A,$AC,$AA       // oooooooooooo##....oooooooooooo..oooooooooooooooo
    .byte $AA,$AA,$A8,$2A,$AC,$AA       // oooooooooooo##....oooooooooooo..oooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$A8,$AA       // oooooooooooooo..oooooooooooooooooooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$A8,$AA       // oooooooooooooo..oooooooooooooooooooooooooooooooo

// Scenery shape 8 characters wide and 22 lines high.
data__scenery_shape_width_8:
    // a large mountain with two lower peaks on its left:
    //                                                     --
    //                                                   ##--
    //                                                 ####--
    //                         ##                      ####----
    //                         ##                ##########----
    //                       ######          ##############------
    //                       ########      ################------
    //                     ############  ##################--------
    //             --      ############--##################----------
    //             --    ##############--##################----------
    //           ##----  ##############----##################--------
    //           ####----################--##################----------
    //         ######------##############----################----------
    //       ##########----##############----################------------
    //       ############----##############----##############------------
    //       ############----##############----##############------------
    //     ################################------##############----------
    //     ##################################----##############------
    //   ####################################----##############----
    //   ####################################------############--
    //     ######          ############
    //                           ##
    .byte $AA,$AA,$AA,$AA,$EA,$AA,$AA,$AA  // oooooooooooo#ooooooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$FE,$BF,$AA,$BF  // o###ooooo######ooooooooooooooooo
    .byte $AA,$FD,$7F,$F5,$FF,$FF,$FF,$FF  // ##################---######-oooo
    .byte $6A,$FD,$FF,$F5,$FF,$FF,$FF,$FF  // ##################--#######--ooo
    .byte $5A,$FD,$FF,$F5,$FF,$FF,$FF,$BF  // o#################--#######---oo
    .byte $55,$FD,$FF,$D5,$FF,$FF,$FF,$BF  // o################---#######-----
    .byte $55,$F5,$FF,$D7,$FF,$5F,$FF,$AF  // oo######--#######--#######------
    .byte $55,$F5,$FF,$D7,$FF,$5F,$FF,$AF  // oo######--#######--#######------
    .byte $55,$F5,$FF,$5F,$FF,$7F,$FD,$AF  // oo#####--#######--########------
    .byte $56,$F5,$FF,$5F,$FF,$7F,$F5,$AB  // ooo###---#######--########-----o
    .byte $56,$F5,$FF,$7F,$FF,$FF,$F5,$AA  // oooo##--########-#########-----o
    .byte $5A,$F5,$FF,$7F,$FD,$FF,$D6,$AA  // oooo#--o#######--#########----oo
    .byte $5A,$D5,$FF,$FF,$FD,$FF,$9A,$AA  // ooooo-oo#######-#########-----oo
    .byte $5A,$D5,$FF,$FF,$FD,$BF,$9A,$AA  // ooooo-ooo######-#########-----oo
    .byte $6A,$D5,$FF,$FF,$FE,$BF,$AA,$AA  // ooooooooo######o#########----ooo
    .byte $AA,$D5,$FF,$BF,$FA,$AF,$AA,$AA  // oooooooooo####ooo########---oooo
    .byte $AA,$D5,$FF,$AF,$EA,$AF,$AA,$AA  // oooooooooo###ooooo#######---oooo
    .byte $AA,$D6,$FF,$AA,$AA,$AB,$AA,$AA  // ooooooooooo#oooooooo#####--ooooo
    .byte $AA,$D6,$AB,$AA,$AA,$AB,$AA,$AA  // ooooooooooo#ooooooooooo##--ooooo
    .byte $AA,$DA,$AB,$AA,$AA,$AA,$AA,$AA  // ooooooooooooooooooooooo##-oooooo
    .byte $AA,$DA,$AA,$AA,$AA,$AA,$AA,$AA  // oooooooooooooooooooooooo#-oooooo
    .byte $AA,$9A,$AA,$AA,$AA,$AA,$AA,$AA  // ooooooooooooooooooooooooo-oooooo

// Scenery shape 10 characters wide and 30 lines high.
data__scenery_shape_width_10:
    // the largest mountain, a high peak with a lower one on its right:
    //                                         --..
    //                                       ----..
    //                                       --##..
    //                                     ----####..                ##
    //                                     --######..              ##..
    //                                   ----######....          ####....
    //                                   --########....        ########..
    //                                 ----########....      ##########....
    //                                 --##########......  ############....
    //                               ----##########......################....
    //                             ----############......################....
    //                           ##################........##############......
    //                         ####################..####..################....
    //                         ##################....####....##############......
    //                         ##################..########..##############........
    //                       ##################....########..################......
    //                     ################################....##############........
    //                     ##################################..##############..........
    //                   ####################################....
    //               ##########################################..
    //               ##########################################..
    //             ############################################....
    //             ##############################################..
    //           ################################################..
    //         ######################################################
    //         ######################################################
    //       ##########################################################
    //   ################################################################
    //                   ########            ##############
    //                                             ####
    .byte $AA,$AA,$AA,$AA,$BE,$AA,$AA,$AA,$AA,$AA  // ooooooooooooooooooooo##ooooooooooooooooo
    .byte $AA,$AA,$AA,$EA,$FF,$AF,$AA,$FF,$AA,$AA  // oooooooo####oooooo#######ooooooooooooooo
    .byte $AA,$AA,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF  // ################################oooooooo
    .byte $AA,$AA,$FE,$FF,$FF,$FF,$FF,$FF,$FF,$AF  // oo#############################ooooooooo
    .byte $AA,$AA,$FA,$FF,$FF,$FF,$FF,$FF,$FF,$AB  // ooo###########################oooooooooo
    .byte $AA,$AA,$FA,$FF,$FF,$FF,$FF,$FF,$FF,$AB  // ooo###########################oooooooooo
    .byte $AA,$AA,$2A,$FF,$FF,$FF,$FF,$FF,$FF,$AA  // oooo########################.ooooooooooo
    .byte $AA,$AA,$2A,$FF,$FF,$FF,$FF,$FF,$BF,$AA  // ooooo#######################.ooooooooooo
    .byte $AA,$AA,$2A,$FC,$FF,$FF,$FF,$FF,$BF,$AA  // ooooo######################..ooooooooooo
    .byte $AA,$AA,$AA,$FC,$FF,$FF,$FF,$FF,$AF,$AA  // oooooo#####################.oooooooooooo
    .byte $AA,$AA,$AA,$FC,$FF,$FF,$FF,$FF,$AF,$AA  // oooooo#####################.oooooooooooo
    .byte $AA,$AA,$AA,$F0,$FF,$FF,$FF,$FF,$AA,$AA  // oooooooo##################..oooooooooooo
    .byte $02,$F0,$FF,$F3,$FF,$FF,$FF,$BF,$AA,$AA  // ooooooooo#################.#######.....o
    .byte $0A,$F0,$FF,$C3,$FF,$FF,$FF,$BF,$AA,$AA  // ooooooooo################..#######....oo
    .byte $2A,$F0,$FF,$CF,$3F,$FC,$FF,$AF,$AA,$AA  // oooooooooo#########..####.########...ooo
    .byte $2A,$C0,$FF,$CF,$3F,$FF,$FF,$AB,$AA,$AA  // ooooooooooo#########.####.#######....ooo
    .byte $AA,$C0,$FF,$0F,$0F,$FF,$FF,$AB,$AA,$AA  // ooooooooooo#########..##..#######...oooo
    .byte $AA,$C2,$FF,$3F,$CF,$FF,$FF,$AB,$AA,$AA  // ooooooooooo##########.##.########..ooooo
    .byte $AA,$02,$FF,$3F,$C0,$FF,$FF,$AA,$AA,$AA  // oooooooooooo#########....#######...ooooo
    .byte $AA,$0A,$FF,$FF,$C0,$FF,$97,$AA,$AA,$AA  // ooooooooooooo--######...########..oooooo
    .byte $AA,$0A,$FF,$FF,$C0,$FF,$A5,$AA,$AA,$AA  // oooooooooooooo--#####...########..oooooo
    .byte $AA,$2A,$FC,$BF,$C0,$FF,$A9,$AA,$AA,$AA  // ooooooooooooooo-#####...o######..ooooooo
    .byte $AA,$2A,$FC,$AF,$C2,$7F,$A9,$AA,$AA,$AA  // ooooooooooooooo--####..ooo#####..ooooooo
    .byte $AA,$AA,$FC,$AB,$C2,$7F,$AA,$AA,$AA,$AA  // oooooooooooooooo-####..oooo####.oooooooo
    .byte $AA,$AA,$F0,$AA,$C2,$5F,$AA,$AA,$AA,$AA  // oooooooooooooooo--###..ooooo##..oooooooo
    .byte $AA,$AA,$B2,$AA,$CA,$9F,$AA,$AA,$AA,$AA  // ooooooooooooooooo-###.ooooooo#.ooooooooo
    .byte $AA,$AA,$AE,$AA,$CA,$97,$AA,$AA,$AA,$AA  // ooooooooooooooooo--##.oooooooo#ooooooooo
    .byte $AA,$AA,$AA,$AA,$2A,$A7,$AA,$AA,$AA,$AA  // oooooooooooooooooo-#.ooooooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$2A,$A5,$AA,$AA,$AA,$AA  // oooooooooooooooooo--.ooooooooooooooooooo
    .byte $AA,$AA,$AA,$AA,$2A,$A9,$AA,$AA,$AA,$AA  // ooooooooooooooooooo-.ooooooooooooooooooo
