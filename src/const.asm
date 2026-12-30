#importonce
// Named constants
.const TITLE_LETTERS = " ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~@ABCDEFGHIJKLMNOPQRSTUVWXYZ[~]~~~!~#$%&'()*+,-./0123456789"
.function charset_bits(address) { .return (address & $3fff) / $400 }
.function entry_lines(lines) { .return lines - ENTRY_LINES_ADDED }
.function hit_points(points) { .return packed_digits(points / 10) }
.function letter_code(letters, first, char) { .for (var i = 0; i < letters.size(); i++) { .if (letters.charAt(i) == char) { .return first + i } } .error "no such letter: " + char }
.function packed_digits(number) { .return floor(number / 10) * 16 + mod(number, 10) }
.function right_bank_place(place) { .return PLAYFIELD_WIDTH - TANK_WIDTH_ROOM - place }
.function shell_speed(units) { .return units * 256 }
.function sprite_shape(number) { .return $4000 + number * 64 }
.macro title_text(text) { .for (var i = 0; i < text.size(); i++) { .byte letter_code(TITLE_LETTERS, $00, text.charAt(i)) } }

// kinds of river object, also used as its image number and to look up its points
.const OBJECT_NONE = 0
.const OBJECT_NONE_IN_HALF_BLOCK = 1
.const OBJECT_EXPLOSION = 2
.const OBJECT_LOW_EXPLOSION = 4
.const OBJECT_ENEMY_JET = 7
.const OBJECT_HELICOPTER = 8
.const OBJECT_GUNNER = 10
.const OBJECT_BALLOON = 12
.const OBJECT_BATTLESHIP = 13
.const OBJECT_BRIDGE = 14
.const OBJECT_FUEL_DEPOT = 15
.const OBJECT_BRIDGE_WITH_TANK = 16

// motion bits of a river object
.const OBJECT_FACES_LEFT = $08
.const OBJECT_MOVES = $40

// object slots; as a slot number the count means that there is no object
.const OBJECT_SLOT_COUNT = 12

// sideways range of the river objects, in steps of two pixels
.const X_POS_LEFT_END = 2
.const X_RANGE_NEEDED_TO_MOVE = 4
.const OBJECT_WIDTH_ROOM = 8
.const X_POS_RIGHT_CHANNEL = 87
.const X_POS_RIGHT_END = 172
.const X_RANGE_BELOW_ZERO = 224

// how far from a left and from a right edge of the river an object turns, in steps of two pixels
.const EDGE_LIMIT_RIGHT_SIDE = 2
.const EDGE_LIMIT_LEFT_SIDE = 10

// mark that the edges of a river line are not recorded
.const EDGES_NOT_RECORDED = $F0

// extra width of a wide object, and the last random place of an ordinary one, in steps of two pixels
.const WIDE_OBJECT_EXTRA_WIDTH = 8
.const RANDOM_PLACE_LAST = 63

// marks of a wide new object; only 0 or not 0 counts
.const NEW_OBJECT_WIDE_BATTLESHIP = 5
.const NEW_OBJECT_WIDE_BRIDGE = 7

// sprite drawn at double width, in the table of the kinds of object
.const OBJECT_DOUBLE_WIDTH = 1

// lines a new object takes to come in: added to the entry of its kind, and the count that reset_play_state starts with
.const ENTRY_LINES_ADDED = 4
.const ENTRY_LINES_AT_START = 19

// sprite shapes of the game; the low ones lie lower in the sprite block, for sprite 6 and the tank
.const SHAPE_EMPTY = 64
.const SHAPE_BRIDGE = 117
.const SHAPE_FUEL_DEPOT = 118
.const SHAPE_HELICOPTER_LEFT_1 = 119
.const SHAPE_HELICOPTER_LEFT_2 = 120
.const SHAPE_HELICOPTER_RIGHT_1 = 121
.const SHAPE_HELICOPTER_RIGHT_2 = 122
.const SHAPE_BATTLESHIP_LEFT = 123
.const SHAPE_BATTLESHIP_RIGHT = 124
.const SHAPE_BALLOON = 125
.const SHAPE_ENEMY_JET_LEFT = 126
.const SHAPE_ENEMY_JET_RIGHT = 127
.const SHAPE_LOW_HELICOPTER_LEFT_1 = 149
.const SHAPE_LOW_HELICOPTER_LEFT_2 = 150
.const SHAPE_LOW_HELICOPTER_RIGHT_1 = 151
.const SHAPE_LOW_HELICOPTER_RIGHT_2 = 152
.const SHAPE_LOW_BATTLESHIP_LEFT = 153
.const SHAPE_LOW_BATTLESHIP_RIGHT = 154
.const SHAPE_LOW_ENEMY_JET_LEFT = 155
.const SHAPE_LOW_ENEMY_JET_RIGHT = 156
.const SHAPE_JET = 157
.const SHAPE_JET_BANKING_RIGHT = 158
.const SHAPE_JET_BANKING_LEFT = 159
.const SHAPE_JET_OVERLAY = 181
.const SHAPE_TANK_RIGHT_1 = 182
.const SHAPE_TANK_RIGHT_2 = 183
.const SHAPE_TANK_LEFT_1 = 184
.const SHAPE_TANK_LEFT_2 = 185
.const SHAPE_TANK_SHELL = 186
.const SHAPE_SHELL_BURST_1 = 187
.const SHAPE_SHELL_BURST_2 = 188
.const SHAPE_SHELL_BURST_3 = 189
.const SHAPE_SHELL_BURST_4 = 190
.const SHAPE_SHELL_BURST_5 = 191
.const SHAPE_MISSILE = 213
.const SHAPE_EXPLOSION_1 = 214
.const SHAPE_EXPLOSION_2 = 215
.const SHAPE_LOW_EXPLOSION_1 = 216
.const SHAPE_LOW_EXPLOSION_2 = 217
.const SHAPE_FUEL_GAUGE_NEEDLE = 218
.const SHAPE_GUNNER_LEFT_1 = 219
.const SHAPE_GUNNER_LEFT_2 = 220
.const SHAPE_GUNNER_RIGHT_1 = 221
.const SHAPE_GUNNER_RIGHT_2 = 222
.const SHAPE_LOW_GUNNER_LEFT_1 = 223
.const SHAPE_LOW_GUNNER_LEFT_2 = 245
.const SHAPE_LOW_GUNNER_RIGHT_1 = 246
.const SHAPE_LOW_GUNNER_RIGHT_2 = 247
.const SHAPE_GUNNER_SHOT = 248

// hardware sprites
.const SPRITE_COUNT = 8

// the title: bytes kept of each Activision sprite, seven rows of three, and cells of the red logo after the first 256
.const TITLE_SPRITE_BYTES = 21
.const TITLE_LOGO_LAST_CELLS = 183

// the bit in which the two pictures of a moving object, a tank or an explosion differ
.const ANIMATION_FRAME_BIT = 1

// the bit of each sprite in the VIC's registers; sprite 0 is also the fuel needle, 6 and 7 show the objects
.const SPRITE_BIT_JET = $01
.const SPRITE_BIT_MISSILE = $02
.const SPRITE_BIT_JET_OVERLAY = $04
.const SPRITE_BIT_GUNNER_SHOT = $08
.const SPRITE_BIT_TANK_SHELL = $10
.const SPRITE_BIT_TANK = $20
.const SPRITE_BIT_LOWER_OBJECT = $40
.const SPRITE_BIT_UPPER_OBJECT = $80

// collision event for the tank's shell; the others are the number the code has at hand
.const COLLISION_WITH_SHELL = $FF

// raster lines at which the display is split or the main loop waits
.const LINE_BLANK_PLAYFIELD = 32
.const LINE_FIRST_RIVER_SPLIT = 55
.const LINE_RIVER_SCROLL = 168
.const LINE_LAST_SPLIT_LATE = 204
.const LINE_STATUS_AREA = 211
.const LINE_FUEL_GAUGE = 220
.const LINE_PLAYFIELD_RESET = 238
.const LINE_FRAME_END = 251
.const LINE_BELOW_TITLE = 255

// delay after a raster interrupt that moves the change past the visible part of the line, in loop passes
.const SPLIT_DELAY_LOOPS = 2

// fine scroll of the river from which the text of the status area stands one row higher, in play and while play starts
.const STATUS_SCROLL_LIMIT_AT_START = 1
.const STATUS_SCROLL_LIMIT = 4

// vertical sprite positions; the lower and the upper place are for the first and the second half of a river block
.const Y_POS_LOWER_ENTRY = 33
.const Y_POS_UPPER_SHOT_ENTRY = 40
.const Y_POS_LOWER_SHOT_ENTRY = 41
.const Y_POS_UPPER_ENTRY = 43
.const Y_POS_MISSILE_GONE = 49
.const Y_POS_FIRE_ALLOWED = 59
.const Y_POS_JET = 191
.const Y_POS_MISSILE_START = 196
.const Y_POS_TANK_GONE = 206
.const Y_POS_EMPTY_SLOT = 224
.const Y_POS_FUEL_NEEDLE = 230

// size of the playfield and of the river blocks it is drawn in
.const RIVER_LINES_AHEAD = 3
.const CHAR_PIXEL_PAIRS = 4
.const RIVER_BLOCK_COUNT = 5
.const CHAR_PIXEL_LINES = 8
.const PLAYFIELD_ROWS = 21
.const RIVER_BLOCK_LINES = 32
.const SCREEN_COLUMNS = 40

// sizes in pages of 256 bytes: a screen, and the graphics of a river block
.const SCREEN_PAGES = 4
.const RIVER_BLOCK_GFX_PAGES = 5

// river blocks, from the bottom of the playfield, in which the jet can touch something
.const BLOCKS_AT_JET_HEIGHT = 2

// sideways sizes, and offsets between places on the river, on the screen and of sprites, in two-pixel steps
.const RIVER_TO_SPRITE_X = 4
.const TANK_WIDTH_ROOM = 8
.const SCREEN_TO_SPRITE_X = 12
.const SPRITE_X_TO_RIGHT_SIDE = 13
.const RIVER_TO_SCREEN_X = 16
.const RIVER_BAND_WIDTH = 128
.const PLAYFIELD_WIDTH = 160

// bytes of one character's graphics: the distance to the same pixel line of the next character
.const CHAR_GFX_BYTES = 8

// the four playfield screens, as their bits in VMCSB
.const PLAYFIELD_SCREEN_0_BITS = $00
.const PLAYFIELD_SCREEN_1_BITS = $10
.const PLAYFIELD_SCREEN_2_BITS = $20
.const PLAYFIELD_SCREEN_3_BITS = $30

// the VIC's memory bank in CI2PRA: the bits that select it, all set for the title, and the game's bank
.const VIC_BANK_GAME = $02
.const VIC_BANK_BITS = $03

// the bit of SCROLY that turns the screen on
.const SCREEN_ON_BIT = $10

// bits of a river block's kind
.const BLOCK_ENDS_EVEN_SECTION = $04
.const BLOCK_IS_ORDINARY = $10
.const BLOCK_HAS_BRIDGE = $80

// shapes of the river: land on both sides, an island, or open water while it changes from one to the other
.const RIVER_HAS_BANKS = $00
.const RIVER_OPEN_BEFORE_ISLAND = $40
.const RIVER_OPEN_BEFORE_BANKS = $80
.const RIVER_HAS_ISLAND = $C0

// river sections from which the river changes its course, and the last section
.const SECTION_RIVER_MIDDLE_LIMITS = 3
.const SECTION_OBJECT_MARGIN_ENDS = 9
.const SECTION_RIVER_WIDE_LIMITS = 10
.const SECTION_RIVER_FULL_RANGE = 20
.const SECTION_LAST = 80

// river sections that decide which objects and tanks appear
.const SECTION_FIRST_BALLOON = 3
.const SECTION_FIRST_ENEMY_JET = 5
.const SECTION_FIRST_BANK_TANK = 7
.const SECTION_FIRST_SECOND_OBJECT = 8
.const SECTION_SHELL_SPEEDS_REVERSED = 10
.const SECTION_FIRST_GUNNER = 13
.const SECTION_ALWAYS_SECOND_OBJECT = 40
.const SECTION_FEWEST_FUEL_DEPOTS = 46
.const SECTION_TANKS_SHIFTED = 52

// random bits that decide by chance: scenery comes when its bit is set, the others happen when all their bits are 0
.const CHANCE_BITS_SCENERY = $20
.const CHANCE_BITS_SHAPE_CHANGE = $30
.const CHANCE_BITS_GUNNER = $70
.const CHANCE_BITS_BANK_TANK = $C0

// random bits that pick one of the eight entries of a table
.const RANDOM_ENTRY_BITS = $07

// chance of a fuel depot in 128: this number less the river section
.const FUEL_DEPOT_CHANCE = 63

// stretches of a river section: how many there are, and how many are left where something begins or ends
.const STRETCH_BLOCKS = 2
.const STRETCHES_LEFT_TANK_SHIFT = 4
.const STRETCHES_LEFT_BANK_TANK = 5
.const STRETCHES_LEFT_SECTION_BEGUN = 11
.const STRETCHES_LEFT_START_OVER = 14
.const STRETCHES_PER_SECTION = 16

// width of the land in steps of two pixels, on each side or half an island
.const LAND_WIDTH_ISLAND_DRAWN = 6
.const LAND_WIDTH_ISLAND_FILLED = 8
.const LAND_WIDTH_SECTION_END = 54

// step of the land width for each line; the carry of the compare before it adds 1
.const LAND_STEP_GROW = 1
.const LAND_STEP_SHRINK = 254

// size of the land in character columns, as the river builder chooses it
.const LAND_COLUMNS_SMALLEST = 2
.const LAND_COLUMNS_ODD_SECTION = 7
.const LAND_COLUMNS_EARLY_LARGEST = 8
.const LAND_COLUMNS_SECTION_END = 13
.const LAND_COLUMNS_LARGEST = 15

// land sizes, in character columns, that a tank, a battleship or a slower shell needs
.const LAND_FOR_ISLAND_TANK_MIN = 4
.const LAND_FOR_TANK_MIN = 5
.const LAND_FOR_SLOWER_SHELL_MIN = 8
.const LAND_FOR_BATTLESHIP_ISLAND_MAX = 10
.const LAND_TOO_LARGE_FOR_ISLAND_TANK = 11
.const LAND_FOR_BATTLESHIP_MAX = 13
.const LAND_TOO_LARGE_FOR_TANK = 14

// scenery: smallest land that gets any, in columns, and how much farther on the entries for islands are
.const SCENERY_MIN_BANK_COLUMNS = 2
.const SCENERY_MIN_ISLAND_COLUMNS = 5
.const SCENERY_ISLAND_ENTRIES = 11

// the bit of the scenery state that puts the scenery on the left bank
.const SCENERY_ON_LEFT_BANK = $80

// limits for the left edge of the river, in steps of two pixels
.const LEFT_EDGE_FULL_MIN = 1
.const LEFT_EDGE_WIDE_MIN = 13
.const LEFT_EDGE_STEERED_MIN = 24
.const LEFT_EDGE_MIDDLE_MIN = 25
.const LEFT_EDGE_EARLY_MIN = 28
.const LEFT_EDGE_AT_START = 32
.const LEFT_EDGE_EARLY_MAX = 36
.const LEFT_EDGE_MIDDLE_MAX = 40
.const LEFT_EDGE_WIDE_MAX = 52
.const LEFT_EDGE_FULL_MAX = 64

// sideways steps of the river: added to its left edge on each line
.const DRIFT_RIGHT = $01
.const DRIFT_LEFT = $FF

// random values for a drifting river: it stays below the first, turns at one, may be held at the last
.const DRIFT_RANDOM_MOVES = 8
.const DRIFT_RANDOM_TURNS = 13
.const DRIFT_RANDOM_LAND_HOLDS = 15
.const DRIFT_RANDOM_VALUES = 16

// room between objects and banks, and the overlap of a bridge with the land, in steps of two pixels
.const OBJECT_BANK_CLEARANCE = 2
.const BRIDGE_BANK_OVERLAP = 3
.const EARLY_OBJECT_BANK_MARGIN = 6

// four pixels of water, green bank or cyan shore, as one byte of graphics
.const FILL_WATER = $55
.const FILL_BANK = $AA
.const FILL_SHORE = $FF

// color RAM of the game: multicolor characters, with the color of pixel color 3 for the river and for the status area
.const CELL_MULTICOLOR_BLACK = $08
.const CELL_MULTICOLOR_CYAN = $0B

// offsets into the river edge patterns: the pair with land on the right, and the variant with cyan land
.const EDGE_PATTERN_LAND_ON_RIGHT = 2
.const EDGE_PATTERN_CYAN_LAND = 16

// color of the bank on each line of a section's last block
.const BANK_LINE_GREEN = 0
.const BANK_LINE_CYAN = 9

// speeds of the jet and its missile, in 256ths of a line for each scroll step, of a position for each step, and in lines
.const JET_SPEED_STEP = 2
.const MISSILE_CLIMB_LINES = 4
.const JET_SIDE_SPEED_STEP = 16
.const JET_SPEED_SLOWEST = 64
.const JET_SPEED_CRUISING = 128
.const JET_SPEED_FASTEST = 254

// scroll steps of the river in one pass of the main loop
.const RIVER_SCROLL_STEPS = 2

// fuel: 255 units when full, burned in 256ths of a unit
.const FUEL_REFUEL_STEP = 3
.const FUEL_NEARLY_EMPTY = 4
.const FUEL_BURN_PAL = 32
.const FUEL_BURN_NTSC = 39
.const FUEL_LOW_WARNING = 64
.const FUEL_FULL = 255

// place of the fuel gauge's needle with no fuel left, in steps of two pixels
.const NEEDLE_X_POS_EMPTY = 64

// planes a player starts with, the first jet among them, and the most that can be left
.const PLANES_AT_START = 4
.const PLANES_LEFT_MAX = 9

// steps of the tank's shell: it flies, bursts from one step on, and holds fire while the step is negative
.const SHELL_STEP_BURST = 17
.const SHELL_STEP_LAST = 56
.const SHELL_STEP_HOLD_FIRE = 255

// distances of the tank and its shell, in steps of two pixels, and the bridge from which it may fire
.const BRIDGE_TANK_SHELL_SPEED = 2
.const TANK_SHELL_START_HEIGHT = 4
.const TANK_FIRES_FROM_BRIDGE = 5
.const TANK_SHELL_START_DISTANCE = 7
.const TANK_BANK_GAP = 13
.const TANK_X_POS_MIN = 16
.const TANK_SHIFT_DISTANCE = 20
.const TANK_LEFT_FIRING_DISTANCE = 41
.const TANK_RIGHT_FIRING_DISTANCE = 65

// places of a new tank, in steps of two pixels: at random, beside a bridge, and the middle of the playfield
.const TANK_RANDOM_PLACES = 16
.const TANK_BRIDGE_X_POS_MIN = 28
.const TANK_BRIDGE_RIGHT_FROM = 64
.const TANK_PLACE_MIDDLE = 80
.const TANK_RANDOM_RIGHT_GAP = 88

// index of the tank shell's speed: the random bits that pick it, those that reverse the order, the fastest
.const SHELL_SPEED_RANDOM_BITS = 6
.const SHELL_SPEED_REVERSE_BITS = 7
.const SHELL_SPEED_FASTEST = 8

// the gunner's shot, in steps of two pixels; its start distance is also the length of its sound
.const GUNNER_SHOT_SPEED = 2
.const GUNNER_SHOT_START_DISTANCE = 8

// lengths of the explosions, in changes of their image, and of the bridge's flash, in frames
.const JET_EXPLOSION_STEPS = 4
.const OBJECT_EXPLOSION_STEPS = 6
.const BRIDGE_FLASH_FRAMES = 23

// points in the countdown from a lost jet to the next one; 0 is a jet in play
.const RESTART_WAIT_FOR_JOYSTICK = 49
.const RESTART_NEXT_JET_APPEARS = 50
.const RESTART_EXPLOSION_LAST = 128
.const RESTART_JET_LOST = 254
.const RESTART_NO_GAME = 255

// last start value that reset_play_state copies: all of them, or only those of the plane in play
.const RESET_FOR_NEXT_PLANE = 17
.const RESET_FOR_NEW_GAME = 40

// waits: frames of the opening scroll, rounds of the title, and steps of 8 frames before the demo
.const PLAY_START_DELAY = 15
.const TITLE_WAIT_ROUNDS = 20
.const DEMO_WAIT_STEPS = 37

// how often something is done: frame count bits that must all be 0
.const EVERY_SECOND_FRAME = 1
.const BALLOON_REST_FRAME_BIT = 2
.const EVERY_FOURTH_FRAME = 3
.const EVERY_EIGHTH_FRAME = 7
.const EVERY_SIXTEENTH_FRAME = 15

// parts of cnt__frame_and_demo_flag: the slow count, a bit that nothing uses, and the mark of the demo
.const SLOW_COUNT_BITS = $07
.const UNUSED_FLAG_BIT = $40
.const DEMO_RUNS_BIT = $80

// steps of a pause that RUN/STOP started
.const PAUSE_GAME_HELD = 2
.const PAUSE_KEY_PRESSED = 3

// game options: even for one player, odd for two; a pair shares its starting bridge and its high score
.const GAME_OPTION_TWO_PLAYERS = 1
.const GAME_OPTION_COUNT = 8
.const GAME_OPTION_PAIR_BITS = 14

// starting bridge of each pair of options
.const START_BRIDGE_FIRST_PAIR = 1
.const START_BRIDGE_SECOND_PAIR = 5
.const START_BRIDGE_THIRD_PAIR = 20
.const START_BRIDGE_FOURTH_PAIR = 50

// results of the key scan
.const KEY_PRESS_NONE = 0
.const KEY_PRESS_WAIT_RELEASE = 2
.const KEY_PRESS_FUNCTION = 4
.const KEY_PRESS_RUN_STOP = 8

// keyboard rows of F7, F1, F3 and F5, all in column 0
.const FUNCTION_KEY_ROWS = $78

// joystick bits, 0 while the stick is pushed that way or the button is held
.const JOYSTICK_UP = $01
.const JOYSTICK_DOWN = $02
.const JOYSTICK_LEFT = $04
.const JOYSTICK_RIGHT = $08
.const JOYSTICK_DIRECTIONS = $0F
.const JOYSTICK_FIRE = $10

// sounds of voice 1 that take the place of the engine
.const SOUND_JET_CRASH = 1
.const SOUND_FUEL_OUT = 2
.const SOUND_FUEL_FULL = 3
.const SOUND_REFUELING = 4

// lengths of the sounds, in steps of the sound routine
.const SOUND_STEPS_START = 2
.const SOUND_STEPS_REFUEL = 8
.const SOUND_STEPS_ENGINE_RISE = 21
.const SOUND_STEPS_JET_LOSS = 24
.const SOUND_STEPS_SIREN_REST = 28
.const SOUND_STEPS_EXPLOSION = 31
.const SOUND_STEPS_MISSILE = 32
.const SOUND_STEPS_SIREN_CYCLE = 63
.const SOUND_STEPS_EXTRA_PLANE = 64

// waveform in the high digit of a sound byte, whose low digit is the loudness, and the SID control byte that plays it
.const VOICE_TRIANGLE_ON = $11
.const SOUND_NOISE = $80
.const VOICE_NOISE_ON = $81
.const SOUND_TRIANGLE = $A0

// pitches of the sounds, as high bytes of the SID frequency; the rising siren is a number less its step
.const PITCH_JET_LOSS = 3
.const PITCH_SHELL_BURST_BITS = 7
.const PITCH_ENGINE_LOWEST = 14
.const PITCH_SIREN_LOWEST = 16
.const PITCH_START_AND_REFUEL = 32
.const PITCH_FUEL_FULL = 63
.const PITCH_SIREN_LESS_STEP = 87

// lowest note of the extra plane's tune, and first pitch of the shell's whistle, as high frequency bytes
.const EXTRA_PLANE_LOWEST_PITCH = 32
.const SHELL_WHISTLE_PITCH = 222

// characters of the status area
.const STATUS_CHAR_ZERO = $C0
.const STATUS_CHAR_LETTER_P = $CA
.const STATUS_CHAR_PLAYER_TWO = $CC
.const STATUS_CHAR_LETTER_H = $CD
.const STATUS_CHAR_LETTER_I = $CE

// checksums kept over the high scores
.const HIGH_SCORE_CHECKSUM_COUNT = 16

// sizes in bytes of the bridge number, a score and the table of high scores; a byte holds two digits
.const BRIDGE_COUNT_BYTES = 2
.const SCORE_BYTES = 3
.const HIGH_SCORE_TABLE_BYTES = 15

// two digits of the score when it has overflowed
.const SCORE_ALL_NINES = $99

// records of the sprite list: bytes at the head of each (address and length), and the end mark in place of an address
.const SPRITE_RECORD_HEAD_BYTES = $03
.const END_OF_SPRITE_RECORDS = $FF

// slot number that stands for no object in the lists of what sprites 6 and 7 showed
.const NO_OBJECT_SHOWN = $FF

// length of CIA 1 timer A, the KERNAL's own for 60 interrupts a second on a PAL and an NTSC machine
.const TIMER_PAL_LO = $25
.const TIMER_PAL_HI = $40
.const TIMER_NTSC_HI = $42
.const TIMER_NTSC_LO = $95

// the JMP instruction, which the trap for copies writes
.const OPCODE_JMP = $4C

// the letters and digits of the mark CBM80, as the KERNAL looks for them
.const PETSCII_DIGIT_ZERO = $30
.const PETSCII_DIGIT_EIGHT = $38
.const PETSCII_SHIFTED_B = $C2
.const PETSCII_SHIFTED_C = $C3
.const PETSCII_SHIFTED_M = $CD
