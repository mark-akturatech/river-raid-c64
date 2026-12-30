#importonce
.filenamespace sound
//----------------------------------------------------------------------------------------------------------------------
// Sound effects
// Plays the sound effects on the three SID voices, one step at a time.
//----------------------------------------------------------------------------------------------------------------------

.segment Sound

//----------------------------------------------------------------------------------------------------------------------
// The engine's sound for each position of the joystick, as sound bytes: the high digit 8 is noise, the low digit is the
// loudness.
// play_sound_effects takes the entry from the up and down bits of data__joystick_direction, which are 0 when pressed.
// - Entry 0: both pressed, which a joystick cannot do: silence.
// - Entry 1: down, loudness 1.
// - Entry 2: up, loudness 4.
// - Entry 3: neither, loudness 2.
//----------------------------------------------------------------------------------------------------------------------
data__engine_sound_list:
    .byte 0, SOUND_NOISE | 1, SOUND_NOISE | 4, SOUND_NOISE | 2

//----------------------------------------------------------------------------------------------------------------------
// Pitches of the four notes of the extra plane's tune, as high bytes of the SID frequency.
// play_sound_effects takes the entry from data__extra_plane_sound_step, which counts down, so the last entry is played
// first and the notes rise.
//----------------------------------------------------------------------------------------------------------------------
data__extra_plane_note_list:
    .byte EXTRA_PLANE_LOWEST_PITCH * 2, EXTRA_PLANE_LOWEST_PITCH * 3/2
    .byte round(EXTRA_PLANE_LOWEST_PITCH * 6/5), EXTRA_PLANE_LOWEST_PITCH

//----------------------------------------------------------------------------------------------------------------------
// Pitch of the tank shell's whistle at each step of its flight, as high bytes of the SID frequency. Each is about five
// sixths of the one before.
// play_sound_effects takes the entry by cnt__tank_shell_step, 1 to 16; entry 0 is never read, because a shell at step 0
// makes no sound. Entries 12 to 16 are the five bytes of data__tank_shell_pitch_tail_list, which follows directly.
//----------------------------------------------------------------------------------------------------------------------
data__tank_shell_pitch_list:
    .for (var i = 0; i < 12; i++) {
        .byte round(SHELL_WHISTLE_PITCH * pow(5/6, i))
    }

//----------------------------------------------------------------------------------------------------------------------
// Entries 12 to 16 of data__tank_shell_pitch_list: the lowest pitches of the falling whistle that voice 3 plays while
// the tank's shell flies. The index is cnt__tank_shell_step, 1 to 16.
//----------------------------------------------------------------------------------------------------------------------
data__tank_shell_pitch_tail_list:
    .for (var i = 0; i < 5; i++) {
        .byte round(SHELL_WHISTLE_PITCH * pow(5/6, 12 + i))
    }

//----------------------------------------------------------------------------------------------------------------------
// Plays one step of the game's sound effects on the three SID voices: the jet on voice 1, the missile, explosions and
// the extra plane's tune on voice 2, the gunner's shot and the tank's shell on voice 3.
// Requires:
// - cnt__pause_step: 2 or 3 silences all three voices
// - cnt__play_restart_countdown: not 0 while no jet is in play, which silences the siren and the engine
// - cnt__fuel: below 64 the low-fuel siren sounds
// - data__fuel_fraction: its top two bits make the last tone of the siren sink in finer steps
// - data__jet_speed: sets the pitch of the engine
// - data__joystick_direction: up and down choose how loud the engine is
// - cnt__tank_shell_step: step of the tank's shell, 1 to 16 in flight, 17 and up while it bursts, 0 or negative for no
//   sound
// - cnt__frame_and_demo_flag: bit 7 set, while the demo runs, silences voice 3
// Mutates:
// - cnt__voice_1_start_sound: steps left of the start sound, counted down
// - state__voice_1_sound: back to 0 when the sound it selects has ended
// - cnt__voice_1_sound: steps left of that sound, or the place in the siren's cycle
// - cnt__jet_sound_rise: pitch of the starting engine, counted up to 21
// - cnt__missile_sound: steps left of the missile's sound, counted down
// - cnt__explosion_sound: steps left of the explosion, counted down
// - data__extra_plane_sound_step: steps left of the extra plane's tune, counted down
// - cnt__gunner_shot_sound: steps left of the gunner's shot, counted down
// - data__prev_voice_1_sustain, data__prev_voice_2_sustain, data__prev_voice_3_sustain: sustain level each voice was
//   given, for the next step to compare
// Notes:
// - Other code starts an effect by storing its length in that effect's counter; pitch, loudness and waveform are worked
//   out here from the count. Lengths are in calls of this routine.
// - Each voice's sound is worked out as one byte in X: the high digit is the waveform (8 noise, A triangle, anything
//   else silence) and the low digit is the loudness, used as the sustain level.
// - Voice 1 plays, in this order of choice: the start sound, the loss of the jet or refueling, the low-fuel siren, the
//   engine.
// - The start sound is the short tone that answers F1 when it starts a game, and any other function key when it selects
//   the next option.
// - On voice 2 an extra plane's tune covers an explosion, and an explosion covers the missile. On voice 3 the tank's
//   shell covers the gunner's shot. The covered counters still run down.
//----------------------------------------------------------------------------------------------------------------------
play_sound_effects:
    lda cnt__voice_1_start_sound
    beq check_sound_pause
    cmp #SOUND_STEPS_START
    bne hold_start_sound
    ldx #SOUND_TRIANGLE | 15            // start sound: a tone at full loudness, which the next step leaves sounding
    ldy #PITCH_START_AND_REFUEL
    dec cnt__voice_1_start_sound
    jmp write_voice_1_pitch
hold_start_sound:
    dec cnt__voice_1_start_sound
    ldx #$00
    beq silence_voices_2_and_3          // always taken
check_sound_pause:
    lda cnt__pause_step
    cmp #PAUSE_GAME_HELD                // 2 or 3: the game is paused, so all three voices fall silent
    bcc choose_voice_1_sound
    ldx #$00
    stx VCREG1                          // gate off (release)
silence_voices_2_and_3:
    stx VCREG2                          // gate off (release)
    jmp write_voice_3_sound
choose_voice_1_sound:
    // Voice 1: sounds 1 and 2 are the loss of the jet, a low noise that fades; 3 and 4 are the two refueling tones.
    ldy #PITCH_JET_LOSS
    lda cnt__voice_1_sound
    ldx state__voice_1_sound
    beq choose_siren_or_engine
    dex
    beq make_jet_loss_noise
    ldy #PITCH_FUEL_FULL
    cpx #SOUND_FUEL_FULL - 1
    bcs choose_refuel_pitch
    ldy #PITCH_JET_LOSS
make_jet_loss_noise:
    sec
    ror                                 // half the steps left is the loudness, bit 7 picks the noise
    tax
    bne count_down_voice_1_sound
choose_refuel_pitch:
    beq make_refuel_tone                // zero flag is still from the compare: sound 3 keeps the higher pitch
    ldy #PITCH_START_AND_REFUEL
make_refuel_tone:
    clc
    adc #SOUND_TRIANGLE
    tax
count_down_voice_1_sound:
    dec cnt__voice_1_sound
    bne write_voice_1_pitch
    lda #$00
    sta state__voice_1_sound
    beq write_voice_1_pitch             // always taken
choose_siren_or_engine:
    lda cnt__play_restart_countdown
    bne write_voice_1_sound             // no jet in play: X is 0 here, so voice 1 falls silent
    // Low-fuel siren: a tone that rises for 35 steps, then 28 steps of engine. With fewer than 4 units of fuel left it
    // becomes one unbroken tone that sinks as the fuel runs out: its pitch is 16, plus 8 for each unit, plus twice the
    // top two bits of data__fuel_fraction.
    lda cnt__fuel
    cmp #FUEL_LOW_WARNING               // fuel is low below 64: the siren takes turns with the engine
    bcs make_engine_sound
    ldy cnt__voice_1_sound
    bne step_low_fuel_siren
    ldy #SOUND_STEPS_SIREN_CYCLE
step_low_fuel_siren:
    dey
    sty cnt__voice_1_sound
    ldx data__fuel_fraction
    stx temp__fuel_fraction_bits
    cmp #FUEL_NEARLY_EMPTY
    bcs raise_siren_pitch
    rol temp__fuel_fraction_bits
    rol
    rol temp__fuel_fraction_bits
    rol
    adc #PITCH_SIREN_LOWEST / 2
    asl
    bne play_low_fuel_tone
raise_siren_pitch:
    cpy #SOUND_STEPS_SIREN_REST         // last 28 steps of the siren's cycle: the engine is heard instead
    bcc make_engine_sound
    tya
    eor #$FF
    sbc #255 - PITCH_SIREN_LESS_STEP
play_low_fuel_tone:
    tay
    ldx #SOUND_TRIANGLE | 15
    bne write_voice_1_pitch             // always taken
make_engine_sound:
    lda data__jet_speed
    lsr
    lsr
    lsr
    lsr
    sec
    adc #PITCH_ENGINE_LOWEST - 1        // engine pitch is 14 plus a sixteenth of the jet's speed
    tay
    lda cnt__jet_sound_rise
    cmp #SOUND_STEPS_ENGINE_RISE        // starting engine: the pitch climbs from 0 to 20 first
    bcs choose_engine_loudness
    inc cnt__jet_sound_rise
    tay
choose_engine_loudness:
    lda data__joystick_direction
    and #JOYSTICK_UP | JOYSTICK_DOWN    // up and down, 0 when pressed: up is louder, down is quieter
    tax
    lda data__engine_sound_list,x
    tax
write_voice_1_pitch:
    sty FREHI1
write_voice_1_sound:
    // Voice 1's loudness and waveform from the sound byte in X. The same steps follow for voices 2 and 3.
    txa
    and #$0F
    asl
    asl
    asl
    asl
    cmp data__prev_voice_1_sustain
    beq write_voice_1_level
    bcc write_voice_1_level
    ldy #$00
    sty VCREG1                          // louder than the last step: the envelope must attack again
write_voice_1_level:
    sta data__prev_voice_1_sustain
    sta SUREL1                          // loudness as the sustain level, release 0
    ldy #VOICE_NOISE_ON
    txa
    and #$F0
    cmp #SOUND_NOISE
    beq write_voice_1_waveform
    ldy #VOICE_TRIANGLE_ON
    cmp #SOUND_TRIANGLE
    beq write_voice_1_waveform
    ldy #$00
write_voice_1_waveform:
    sty VCREG1
    // Voice 2: the missile, then an explosion, then an extra plane's four rising notes. Each one that is running
    // replaces the one before.
    ldx cnt__missile_sound
    beq check_explosion_sound
    dec cnt__missile_sound
    txa
    ldx #SOUND_TRIANGLE | 10
check_explosion_sound:
    ldy cnt__explosion_sound
    beq check_extra_plane_sound
    dec cnt__explosion_sound
    tya
    lsr
    and #$0F
    clc
    adc #SOUND_NOISE
    tax
    lda TIMALO
    and #$01                            // timer's low bit as a random choice between pitch 1 and 2
    clc
    adc #$01
check_extra_plane_sound:
    ldy data__extra_plane_sound_step
    beq write_voice_2_sound
    dey
    sty data__extra_plane_sound_step
    tya
    and #$0F                            // 16 steps to a note, each fading from 15 to 0
    clc
    adc #SOUND_TRIANGLE
    tax
    tya
    lsr
    lsr
    lsr
    lsr
    tay
    lda data__extra_plane_note_list,y   // the notes are stored last one first
write_voice_2_sound:
    sta FREHI2
    txa
    and #$0F
    asl
    asl
    asl
    asl
    cmp data__prev_voice_2_sustain
    beq write_voice_2_level
    bcc write_voice_2_level
    ldy #$00
    sty VCREG2                          // louder than the last step: attack again
write_voice_2_level:
    sta data__prev_voice_2_sustain
    sta SUREL2                          // loudness as the sustain level, release 0
    ldy #VOICE_NOISE_ON
    txa
    and #$F0
    cmp #SOUND_NOISE
    beq write_voice_2_waveform
    ldy #VOICE_TRIANGLE_ON
    cmp #SOUND_TRIANGLE
    beq write_voice_2_waveform
    ldy #$00
write_voice_2_waveform:
    sty VCREG2
    // Voice 3: the gunner's shot, a short noise, replaced by the tank's shell while one is flying or bursting.
    ldx cnt__gunner_shot_sound
    beq check_tank_shell_sound
    dec cnt__gunner_shot_sound
    bit cnt__frame_and_demo_flag
    bmi write_voice_3_sound             // the demo runs: the bare count in X selects no waveform, so voice 3 is silent
    txa
    clc
    adc #SOUND_NOISE + 6                // loudness 14 falling to 7, used as the pitch as well
    tax
    and #$0F
check_tank_shell_sound:
    bit cnt__frame_and_demo_flag
    bmi write_voice_3_sound
    ldy cnt__tank_shell_step
    bmi write_voice_3_pitch
    beq write_voice_3_pitch
    cpy #SHELL_STEP_BURST
    bcs make_shell_burst_noise
    lda data__tank_shell_pitch_list,y   // a pitch for each step of the flight, falling like a whistle
    ldx #SOUND_TRIANGLE | 12
    bne write_voice_3_pitch             // always taken
make_shell_burst_noise:
    ldx #SOUND_NOISE | 12
    lda TIMALO
    and #PITCH_SHELL_BURST_BITS
write_voice_3_pitch:
    sta FREHI3
write_voice_3_sound:
    txa
    and #$0F
    asl
    asl
    asl
    asl
    cmp data__prev_voice_3_sustain
    beq write_voice_3_level
    bcc write_voice_3_level
    ldy #$00
    sty VCREG3                          // louder than the last step: attack again
write_voice_3_level:
    sta data__prev_voice_3_sustain
    sta SUREL3                          // loudness as the sustain level, release 0
    ldy #VOICE_NOISE_ON
    txa
    and #$F0
    cmp #SOUND_NOISE
    beq write_voice_3_waveform
    ldy #VOICE_TRIANGLE_ON
    cmp #SOUND_TRIANGLE
    beq write_voice_3_waveform
    ldy #$00
write_voice_3_waveform:
    sty VCREG3
    rts
