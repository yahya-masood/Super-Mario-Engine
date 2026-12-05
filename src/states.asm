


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
        mov  byte [hud_dirty], 1        ; a screen may have painted over the HUD strip
        mov  byte [hero_hidden], 0
        mov  byte [win_phase], WIN_PHASE_SLIDE
        mov  byte [space_was_down], 0

        mov  word [time_left], GAME_TIME_START
        mov  byte [ticks_this_second], 0
        mov  byte [clock_running], 0
        ret


NewGame:
        call ResetScoreboard
        call ResetLevel
        ret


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


StartDying:
        mov  byte [clock_running], 0    ; the clock stops
        call StartDeathAnimation        ; Module 15: hop (not after a pit)
        mov  word [state_timer], DYING_FRAMES
        mov  byte [game_state], STATE_DYING
        ret


StartWin:
        mov  byte [clock_running], 0
        call StartWinSequence           ; Module 15: flag points, snap to the pole
        mov  word [state_timer], WIN_FRAMES
        mov  byte [game_state], STATE_WIN_SEQUENCE
        ret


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


StateExit:
        mov  byte [exit_requested], 1
        ret