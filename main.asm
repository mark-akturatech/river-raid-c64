// River Raid: a Commodore 64 game by Carol Shaw (adapted by Micro Projects Engineering)
// Assembles to the program without the bytes it does not need; README.md says more.
// README.md says how to build it, docs/WORKINGS.md how it works.

#import "src/layout.asm"                // where each piece lies in memory
#import "src/io.asm"                    // chip registers and ROM entries
#import "src/const.asm"                 // named constants
#import "src/variables.asm"             // cells outside the program and every zero-page name
#import "src/game_flow.asm"             // Main loop and game flow
#import "src/display.asm"               // Raster splits and sprite reuse
#import "src/river.asm"                 // Building the river
#import "src/river_objects.asm"         // The jet, the objects and their collisions
#import "src/score.asm"                 // Score and status area
#import "src/sound.asm"                 // Sound effects
#import "src/common.asm"                // code and data that several modules share
#import "src/resources.asm"             // graphics, text and music
