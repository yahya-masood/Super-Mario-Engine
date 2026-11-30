; states.asm - owner: Yahya Masood - stub, filled in later
; ==========================================================================
; FILE    : src/states.asm
; OWNER   : Yahya Masood (Module 14)
; PURPOSE : The game state machine (PDF 5.12) and the frame order of the
;           PLAYING state (PDF 5.13).
;           game_state holds the state number (STATE_ constants). The main
;           loop in mario.asm waits for a timer tick, then calls the handler
;           of the current state through the jump table state_table
;           (data_engine.asm, indexed by game_state). Every handler does ONE
;           frame of its state. A handler changes game_state to leave.
;               TITLE          Up/Down, Enter -> PLAYING or EXIT, Esc -> EXIT
;               PLAYING        P -> PAUSED, Esc -> TITLE, death -> DYING,
;                              flag -> WIN SEQUENCE
;               PAUSED         P -> PLAYING, Esc -> TITLE
;               DYING          frozen picture, then lives - 1 -> LIFE LOST
;                              or GAME OVER
;               LIFE LOST      about 2 s, then ResetLevel -> PLAYING
;               WIN SEQUENCE   frozen picture, then -> LEVEL COMPLETE
;               LEVEL COMPLETE Enter -> TITLE
;               GAME OVER      Enter -> TITLE
;               EXIT           the main loop leaves to DOS
;           The screens themselves are drawn by screens.asm.
;           NOTE: the death animation, the flag slide and the flag points
;           (Module 15) are not here yet. DYING and WIN SEQUENCE only wait
;           a moment with the frozen picture, so every arrow of the state
;           table already works.
;           Parameters go on the stack. Only basic 8086 instructions are used.
; ==========================================================================

; --------------------------------------------------------------------------
; Procedure : KeyJustPressed
; Purpose   : Was this key pressed in THIS frame (held now, not held in the
;             previous frame)? Menus and P / Esc need this, otherwise a key
;             that stays down would act again in every frame. It reads key_now,
;             the copy of the key table taken at the start of the frame
;             (ReadKeyState), because the keyboard interrupt can change
;             key_table at any moment during a frame.
; Inputs    : push scan code
;             [bp+4] = scan code (0 to 127)
; Outputs   : AX = 1 if the key was just pressed, otherwise 0
; Registers : only AX changed (BX, BP saved and restored)
; Note      : "ret 2" removes the 1 parameter word from the stack.
; --------------------------------------------------------------------------
KeyJustPressed:
        push bp
        mov  bp, sp
        push bx

        mov  bx, [bp+4]                 ; BX = scan code
        mov  ax, 0                      ; assume: not just pressed
        cmp  byte [key_now+bx], 0
        je   .done                      ; not held now
        cmp  byte [key_prev+bx], 0
        jne  .done                      ; was already held in the last frame
        mov  ax, 1
.done:
        pop  bx
        pop  bp
        ret  2

; --------------------------------------------------------------------------
; Procedure : ReadKeyState
; Purpose   : Copy key_table to key_now (128 bytes, REP MOVSW) at the START of
;             every frame (PDF 5.13 step 2), so every state sees the same
;             keys during the whole frame.
; Inputs    : none
; Outputs   : key_now
; Registers : none changed except the direction flag (CLD clears it)
;             (CX, SI, DI, ES saved and restored)
; --------------------------------------------------------------------------
ReadKeyState:
        push cx
        push si
        push di
        push es

        push ds
        pop  es                         ; ES = DS = our data segment
        mov  si, key_table
        mov  di, key_now
        mov  cx, 64                     ; 64 words = 128 bytes
        cld
        rep  movsw

        pop  es
        pop  di
        pop  si
        pop  cx
        ret

; --------------------------------------------------------------------------
; Procedure : SaveKeyState
; Purpose   : Copy key_now to key_prev (128 bytes, REP MOVSW). The main loop
;             calls it at the end of every frame.
; Inputs    : none
; Outputs   : key_prev
; Registers : none changed except the direction flag (CLD clears it)
;             (CX, SI, DI, ES saved and restored)
; --------------------------------------------------------------------------
SaveKeyState:
        push cx
        push si
        push di
        push es

        push ds
        pop  es                         ; ES = DS = our data segment
        mov  si, key_now
        mov  di, key_prev
        mov  cx, 64                     ; 64 words = 128 bytes
        cld
        rep  movsw

        pop  es
        pop  di
        pop  si
        pop  cx
        ret

; --------------------------------------------------------------------------
; Procedure : ResetLevel
; Purpose   : Start the level again (PDF 5.8): working map restored from the
;             original, enemies and mushrooms at their start, camera at 0,
;             Mario at the start as Small Mario (hp 1), clock at 300.
;             Score, coins and lives are NOT changed (see NewGame).
;             The clock stays frozen; the caller starts it with
;             clock_running = 1 when PLAYING begins.
; Inputs    : none
; Outputs   : map, enemies, mushrooms, camera, hero and clock variables
; Registers : none changed (the procedures it calls keep their registers)
; --------------------------------------------------------------------------
ResetLevel:
        call ResetMap                   ; working map = original map
        call ResetEnemies               ; enemies back at their start
        call ResetBlockItems            ; no mushroom, no coin pop-up
        call ResetCamera                ; camera_x = 0

        mov  word [hero_x], HERO_START_X
        mov  byte [hero_x_frac], 0
        mov  word [hero_y], HERO_START_Y*256
        mov  word [hero_prev_feet_y], (HERO_START_Y+SMALL_HEIGHT)*256
        mov  word [hero_vx], 0
        mov  word [hero_vy], 0
        mov  byte [hero_facing], FACING_RIGHT
        mov  byte [hero_pose], POSE_STAND
        mov  byte [on_ground], 1
        mov  byte [form], FORM_SMALL    ; always Small Mario after a reset
        mov  byte [hp], HP_SMALL
        mov  word [invuln_timer], 0
        mov  byte [stomp_chain], 0
        mov  byte [head_hit], 0
        mov  byte [hero_hidden], 0
        mov  byte [win_phase], WIN_PHASE_SLIDE
        mov  byte [space_was_down], 0

        mov  word [time_left], GAME_TIME_START
        mov  byte [ticks_this_second], 0
        mov  byte [clock_running], 0
        ret

; --------------------------------------------------------------------------
; Procedure : NewGame
; Purpose   : Everything for a new game: score 0, coins 0, lives 3 and the
;             level (ResetLevel).
; Inputs    : none
; Outputs   : see ResetScoreboard and ResetLevel
; Registers : none changed
; --------------------------------------------------------------------------
NewGame:
        call ResetScoreboard
        call ResetLevel
        ret

; --------------------------------------------------------------------------
; Procedure : DrawGameFrame
; Purpose   : Draw the level, items, enemies, Mario and the HUD into the
;             frame buffer (PDF 5.13 step 9). Mario is drawn only in every
;             second frame while invuln_timer is above 0 (blinking, 5.7).
; Inputs    : none
; Outputs   : the frame buffer
; Registers : none changed (AX, BX, DX saved and restored)
; --------------------------------------------------------------------------
DrawGameFrame:
        push ax
        push bx
        push dx

        mov  ax, [camera_x]
        push ax
        call DrawMap
        call DrawCoinTiles              ; coins lying in the map
        call DrawPopCoin                ; coin jumping out of a block
        call DrawMushrooms
        call DrawEnemies

        cmp  byte [hero_hidden], 0
        jne  .no_hero                   ; win sequence: Mario has disappeared
        cmp  word [invuln_timer], 0
        je   .draw_hero                 ; not blinking
        test byte [tick_counter], 1
        jnz  .no_hero                   ; blinking: skip every second frame
.draw_hero:
        mov  bh, [hero_pose]            ; BX = pose * 256: the sprites are in
        mov  bl, 0                      ; the order stand, run, jump
        mov  ax, sprite_mario_stand
        mov  dx, 0                      ; flags: facing right
        cmp  byte [form], FORM_SUPER
        jne  .small_sprite
        shl  bx, 1                      ; Super sprites have 32 rows: pose * 512
        mov  ax, sprite_super_stand
        mov  dx, SPRITE_TALL            ; flags: 32 rows
.small_sprite:
        add  ax, bx                     ; AX = address of the sprite
        cmp  byte [hero_facing], FACING_LEFT
        jne  .face_done
        or   dx, SPRITE_MIRROR          ; facing left: mirrored
.face_done:
        mov  bx, [hero_x]               ; screen x = world x - camera x
        sub  bx, [camera_x]
        push bx
        mov  bx, [hero_y]               ; y = high byte of the 8.8 value
        mov  bl, bh
        mov  bh, 0
        push bx
        push ax                         ; sprite address
        push dx                         ; flags
        call DrawSprite
.no_hero:
        call DrawHud

        pop  dx
        pop  bx
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : StartDying
; Purpose   : Mario dies (PDF 5.8 step 1): freeze the clock, switch to DYING.
; Inputs    : none
; Outputs   : clock_running, game_state, state_timer
; Registers : none changed
; --------------------------------------------------------------------------
StartDying:
        mov  byte [clock_running], 0    ; the clock stops
        call StartDeathAnimation        ; Module 15: hop (not after a pit)
        mov  word [state_timer], DYING_FRAMES
        mov  byte [game_state], STATE_DYING
        ret

; --------------------------------------------------------------------------
; Procedure : StartWin
; Purpose   : Mario touched the flag pole (PDF 5.11 step 1): freeze the
;             clock, switch to WIN SEQUENCE.
; Inputs    : none
; Outputs   : clock_running, game_state, state_timer
; Registers : none changed
; --------------------------------------------------------------------------
StartWin:
        mov  byte [clock_running], 0
        call StartWinSequence           ; Module 15: flag points, snap to the pole
        mov  word [state_timer], WIN_FRAMES
        mov  byte [game_state], STATE_WIN_SEQUENCE
        ret

; --------------------------------------------------------------------------
; Procedure : StateTitle
; Purpose   : One frame of the TITLE state. Up / Down move the highlight,
;             Enter starts the game (START) or leaves (EXIT), Esc leaves.
; Inputs    : none (keys)
; Outputs   : menu_choice, game_state
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
StateTitle:
        push ax

        call DrawTitleScreen
        call CopyFrameToScreen

        mov  ax, KEY_UP
        push ax
        call KeyJustPressed
        cmp  ax, 0
        jne  .toggle
        mov  ax, KEY_DOWN
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .no_move
.toggle:
        xor  byte [menu_choice], 1      ; START <-> EXIT
.no_move:
        mov  ax, KEY_ENTER
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .no_enter
        cmp  byte [menu_choice], MENU_START
        jne  .exit
        call NewGame                    ; Enter on START
        mov  byte [clock_running], 1
        mov  byte [game_state], STATE_PLAYING
        jmp  .done
.no_enter:
        mov  ax, KEY_ESC
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .done
.exit:
        mov  byte [game_state], STATE_EXIT
.done:
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : StatePlaying
; Purpose   : One frame of the PLAYING state, in the order of PDF 5.13
;             (step 1, waiting for the tick, is done by the main loop):
;             2 keys (P, Esc), 3 Mario, 4 enemies and mushrooms, 5 Mario
;             against enemies, items and blocks, 6 invulnerability and coin
;             pop-up (the clock is counted by the timer interrupt),
;             7 death and flag pole, 8 camera, 9 draw, 10 copy to the screen.
; Inputs    : none
; Outputs   : everything the game changes; game_state when the state ends
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
StatePlaying:
        push ax

        mov  ax, KEY_P                  ; step 2: pause?
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .no_pause
        mov  byte [clock_running], 0    ; frozen: updates and clock
        mov  byte [game_state], STATE_PAUSED
        call DrawPauseBox               ; the picture stays, PAUSED on top
        call CopyFrameToScreen
        jmp  .done
.no_pause:
        mov  ax, KEY_ESC                ; Esc: back to the title
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .play
        mov  byte [clock_running], 0
        mov  byte [game_state], STATE_TITLE
        jmp  .done

.play:
        call UpdateHero                 ; step 3
        call HandleHeadHit              ; Module 12: head hits a block
        call CollectCoins               ; Module 12: coins in the map

        call UpdateEnemies              ; step 4
        call UpdateMushrooms

        call ResolveHeroEnemies         ; step 5
        call ResolveHeroMushrooms

        call UpdateInvulnerability      ; step 6
        call UpdatePopCoin

        call CheckHeroPit               ; step 7: pit
        cmp  ax, 0
        jne  .die
        cmp  byte [hp], 0               ; hurt while Small
        je   .die
        cmp  word [time_left], 0        ; clock at 0
        je   .die
        call CheckHeroFlag              ; AX = row of the flag contact or 0
        cmp  ax, 0
        je   .checks_done
        mov  [flag_touch_row], al       ; Module 15 gives points by this row
        call StartWin
        jmp  .checks_done
.die:
        call StartDying
.checks_done:

        mov  ax, [hero_x]               ; step 8: camera
        push ax
        call UpdateCamera
        mov  ax, [hero_x]
        push ax
        call KeepInsideLeftEdge         ; AX = x, not left of the screen edge
        cmp  ax, [hero_x]
        je   .wall_done
        mov  [hero_x], ax               ; pushed back by the left screen wall
        mov  byte [hero_x_frac], 0
        mov  word [hero_vx], 0
.wall_done:
        call DrawGameFrame              ; step 9
        call CopyFrameToScreen          ; step 10
.done:
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : StatePaused
; Purpose   : One frame of the PAUSED state: nothing moves, nothing is drawn
;             (the picture with PAUSED stays on the screen). P resumes and
;             starts the clock again, Esc goes to the title.
; Inputs    : none (keys)
; Outputs   : game_state, clock_running
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
StatePaused:
        push ax

        mov  ax, KEY_P
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .no_resume
        mov  byte [clock_running], 1
        mov  byte [game_state], STATE_PLAYING
        jmp  .done
.no_resume:
        mov  ax, KEY_ESC
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .done
        mov  byte [game_state], STATE_TITLE
.done:
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : StateDying
; Purpose   : One frame of the DYING state: enemies, clock and keys are
;             frozen, the last picture is shown. When state_timer is over,
;             lives - 1 (PDF 5.8 step 3). Lives left: LIFE LOST, none:
;             GAME OVER. (Module 15 puts the death animation in here.)
; Inputs    : none
; Outputs   : state_timer, lives, game_state
; Registers : none changed
; --------------------------------------------------------------------------
StateDying:
        call UpdateDeathAnimation       ; Module 15: hop and fall
        call DrawGameFrame
        call CopyFrameToScreen

        dec  word [state_timer]
        jnz  .done                      ; still waiting
        dec  byte [lives]               ; one life lost
        jz   .game_over                 ; no lives left
        mov  word [state_timer], LIFE_LOST_FRAMES
        mov  byte [game_state], STATE_LIFE_LOST
        jmp  .done
.game_over:
        mov  byte [game_state], STATE_GAME_OVER
.done:
        ret

; --------------------------------------------------------------------------
; Procedure : StateLifeLost
; Purpose   : One frame of the LIFE LOST state: the Life-lost screen for
;             about 2 seconds, then ResetLevel and PLAYING again.
; Inputs    : none
; Outputs   : state_timer, game_state, the level variables
; Registers : none changed
; --------------------------------------------------------------------------
StateLifeLost:
        call DrawLifeLostScreen
        call CopyFrameToScreen

        dec  word [state_timer]
        jnz  .done
        call ResetLevel                 ; Small Mario, clock 300, map restored
        mov  byte [clock_running], 1
        mov  byte [game_state], STATE_PLAYING
.done:
        ret

; --------------------------------------------------------------------------
; Procedure : StateWinSequence
; Purpose   : One frame of the WIN SEQUENCE state: the last picture is shown
;             for a moment (Module 15 puts the slide down the pole and the
;             walk to the castle in here). Then the time bonus is added to
;             the score (time left * 50, PDF 5.4) and LEVEL COMPLETE starts.
;             The score before the bonus and the bonus are kept for the
;             Level Complete screen.
; Inputs    : none
; Outputs   : state_timer, lc_score_lo/hi, lc_bonus, score, game_state
; Registers : none changed (AX, CX, DX saved and restored)
; --------------------------------------------------------------------------
StateWinSequence:
        push ax
        push cx
        push dx

        call UpdateWinSequence          ; Module 15: slide down, disappear
        push ax                         ; AX = 1 when the sequence is finished
        call DrawGameFrame
        call CopyFrameToScreen
        pop  ax
        cmp  ax, 0
        je   .done                      ; still sliding or waiting
        mov  ax, [score_lo]             ; the score before the bonus
        mov  [lc_score_lo], ax
        mov  ax, [score_hi]
        mov  [lc_score_hi], ax
        mov  ax, [time_left]            ; bonus = time left * 50 (max 15000)
        mov  cx, TIME_BONUS_PER_SECOND
        mul  cx                         ; DX:AX = AX * CX (DX is 0 here)
        mov  [lc_bonus], ax
        push ax
        call AddScore
        mov  byte [game_state], STATE_LEVEL_COMPLETE
.done:
        pop  dx
        pop  cx
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : StateLevelComplete
; Purpose   : One frame of the LEVEL COMPLETE state: the screen with score,
;             coins and time bonus. Enter goes to the title.
; Inputs    : none (keys)
; Outputs   : game_state
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
StateLevelComplete:
        push ax

        call DrawLevelCompleteScreen
        call CopyFrameToScreen
        mov  ax, KEY_ENTER
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .done
        mov  byte [game_state], STATE_TITLE
.done:
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : StateGameOver
; Purpose   : One frame of the GAME OVER state: the Game Over screen with
;             the final score. Enter goes to the title.
; Inputs    : none (keys)
; Outputs   : game_state
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
StateGameOver:
        push ax

        call DrawGameOverScreen
        call CopyFrameToScreen
        mov  ax, KEY_ENTER
        push ax
        call KeyJustPressed
        cmp  ax, 0
        je   .done
        mov  byte [game_state], STATE_TITLE
.done:
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : StateExit
; Purpose   : The EXIT state: tell the main loop to leave to DOS.
; Inputs    : none
; Outputs   : exit_requested = 1
; Registers : none changed
; --------------------------------------------------------------------------
StateExit:
        mov  byte [exit_requested], 1
        ret