
DrawBox:
        push bp
        mov  bp, sp
        push ax

        mov  ax, [bp+14]                ; the whole rectangle in the border colour
        push ax
        mov  ax, [bp+12]
        push ax
        mov  ax, [bp+10]
        push ax
        mov  ax, [bp+8]
        push ax
        mov  ax, [bp+6]
        push ax
        call FillRect

        mov  ax, [bp+14]                ; the inside, 2 pixels smaller on
        add  ax, 2                      ; every side, in the fill colour
        push ax
        mov  ax, [bp+12]
        add  ax, 2
        push ax
        mov  ax, [bp+10]
        sub  ax, 4
        push ax
        mov  ax, [bp+8]
        sub  ax, 4
        push ax
        mov  ax, [bp+4]
        push ax
        call FillRect

        pop  ax
        pop  bp
        ret  12


DrawTextBold:
        push bp
        mov  bp, sp
        push ax

        mov  ax, [bp+10]                ; shadow
        add  ax, 2
        push ax
        mov  ax, [bp+8]
        add  ax, 2
        push ax
        PUSH_WORD COLOUR_BLACK
        mov  ax, [bp+4]
        push ax
        call DrawTextBig

        mov  ax, [bp+10]                ; letters
        push ax
        mov  ax, [bp+8]
        push ax
        mov  ax, [bp+6]
        push ax
        mov  ax, [bp+4]
        push ax
        call DrawTextBig

        pop  ax
        pop  bp
        ret  8


DrawTitleScreen:
        push ax
        push bx
        push dx

        PUSH_WORD 0                     ; sky behind everything
        PUSH_WORD 0
        PUSH_WORD SCREEN_WIDTH
        PUSH_WORD VISIBLE_HEIGHT
        PUSH_WORD COLOUR_SKY
        call FillRect
        PUSH_WORD 0                     ; the bottom 8 rows stay black
        PUSH_WORD VISIBLE_HEIGHT
        PUSH_WORD SCREEN_WIDTH
        PUSH_WORD SCREEN_HEIGHT-VISIBLE_HEIGHT
        PUSH_WORD COLOUR_BLACK
        call FillRect

        mov  bx, 0                      ; BX = tile column 0 to 19
.top_bottom:
        mov  ax, bx
        shl  ax, 1                      ; x = column * 16
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        push ax                         ; brick on the top row
        mov  dx, 0
        push dx
        mov  dx, TILE_BRICK
        push dx
        call DrawTile
        mov  ax, bx
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        push ax                         ; brick on the bottom row (row 11)
        mov  dx, 11*TILE_SIZE
        push dx
        mov  dx, TILE_BRICK
        push dx
        call DrawTile
        cmp  bx, 0
        je   .no_ground
        cmp  bx, 19
        je   .no_ground
        mov  ax, bx
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        push ax                         ; ground with grass on row 10
        mov  dx, 10*TILE_SIZE
        push dx
        mov  dx, TILE_GROUND
        push dx
        call DrawTile
.no_ground:
        inc  bx
        cmp  bx, 20
        jb   .top_bottom

        mov  bx, 1                      ; rows 1 to 10: bricks left and right
.sides:
        mov  dx, 0
        push dx
        mov  ax, bx
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        push ax
        mov  dx, TILE_BRICK
        push dx
        call DrawTile
        mov  dx, SCREEN_WIDTH-TILE_SIZE
        push dx
        mov  ax, bx
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        push ax
        mov  dx, TILE_BRICK
        push dx
        call DrawTile
        inc  bx
        cmp  bx, 11
        jb   .sides

        PUSH_WORD 72                    ; "SUPER MARIO" (11 big letters)
        PUSH_WORD 32
        PUSH_WORD COLOUR_LIGHT_RED
        PUSH_WORD txt_title
        call DrawTextBold
        PUSH_WORD 116                   ; "E N G I N E" (11 letters)
        PUSH_WORD 60
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_engine
        call DrawText

        PUSH_WORD 96                    ; menu box
        PUSH_WORD 80
        PUSH_WORD 128
        PUSH_WORD 52
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD COLOUR_BLACK
        call DrawBox

        PUSH_WORD 112                   ; START GAME
        PUSH_WORD 92
        mov  ax, COLOUR_WHITE
        mov  dx, txt_start_off
        cmp  byte [menu_choice], MENU_START
        jne  .start_drawn
        mov  ax, COLOUR_YELLOW          ; chosen: yellow and with ">"
        mov  dx, txt_start_on
.start_drawn:
        push ax
        push dx
        call DrawText

        PUSH_WORD 112                   ; EXIT
        PUSH_WORD 110
        mov  ax, COLOUR_WHITE
        mov  dx, txt_exit_off
        cmp  byte [menu_choice], MENU_EXIT
        jne  .exit_drawn
        mov  ax, COLOUR_YELLOW
        mov  dx, txt_exit_on
.exit_drawn:
        push ax
        push dx
        call DrawText

        PUSH_WORD 60                    ; team (25 letters)
        PUSH_WORD 164
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_team
        call DrawText

        PUSH_WORD 28                    ; Mario and a Goomba on the ground
        PUSH_WORD 144
        PUSH_WORD sprite_mario_stand
        PUSH_WORD 0
        call DrawSprite
        PUSH_WORD 276
        PUSH_WORD 144
        PUSH_WORD sprite_goomba_walk
        PUSH_WORD 0
        call DrawSprite

        pop  dx
        pop  bx
        pop  ax
        ret


DrawPauseBox:
        push ax

        PUSH_WORD 80
        PUSH_WORD 72
        PUSH_WORD 160
        PUSH_WORD 56
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD COLOUR_BLACK
        call DrawBox
        PUSH_WORD 112                   ; "PAUSED" (6 big letters)
        PUSH_WORD 82
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD txt_paused
        call DrawTextBold
        PUSH_WORD 92                    ; "Press P to resume" (17 letters)
        PUSH_WORD 108
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_press_p
        call DrawText

        pop  ax
        ret


DrawLifeLostScreen:
        push ax

        PUSH_WORD 0
        PUSH_WORD 0
        PUSH_WORD SCREEN_WIDTH
        PUSH_WORD SCREEN_HEIGHT
        PUSH_WORD COLOUR_BLACK
        call FillRect

        PUSH_WORD 88                    ; "WORLD 1-1" (9 big letters)
        PUSH_WORD 40
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_world_11
        call DrawTextBold

        PUSH_WORD 112                   ; Mario
        PUSH_WORD 80
        PUSH_WORD sprite_mario_stand
        PUSH_WORD 0
        call DrawSprite
        PUSH_WORD 144                   ; "x"
        PUSH_WORD 88
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_x
        call DrawText
        PUSH_WORD 164                   ; lives left (1 digit)
        PUSH_WORD 88
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD 0
        mov  al, [lives]
        mov  ah, 0
        push ax
        PUSH_WORD 1
        call DrawNumber

        PUSH_WORD 120                   ; "LIVES LEFT" (10 letters)
        PUSH_WORD 124
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD txt_lives_left
        call DrawText

        pop  ax
        ret


DrawGameOverScreen:
        push ax

        PUSH_WORD 0
        PUSH_WORD 0
        PUSH_WORD SCREEN_WIDTH
        PUSH_WORD SCREEN_HEIGHT
        PUSH_WORD COLOUR_BLACK
        call FillRect
        PUSH_WORD 40
        PUSH_WORD 24
        PUSH_WORD 240
        PUSH_WORD 144
        PUSH_WORD COLOUR_RED
        PUSH_WORD COLOUR_BLACK
        call DrawBox

        PUSH_WORD 88                    ; "GAME OVER" (9 big letters)
        PUSH_WORD 50
        PUSH_WORD COLOUR_LIGHT_RED
        PUSH_WORD txt_game_over
        call DrawTextBold

        PUSH_WORD 88                    ; "Final Score:" and 6 digits
        PUSH_WORD 88
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_final_score
        call DrawText
        PUSH_WORD 192
        PUSH_WORD 88
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD [score_hi]
        PUSH_WORD [score_lo]
        PUSH_WORD 6
        call DrawNumber

        PUSH_WORD 88                    ; "Coins:" and 2 digits
        PUSH_WORD 108
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD txt_coins
        call DrawText
        PUSH_WORD 144
        PUSH_WORD 108
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD 0
        mov  al, [coins]
        mov  ah, 0
        push ax
        PUSH_WORD 2
        call DrawNumber
        PUSH_WORD 176                   ; "Time:" and 3 digits
        PUSH_WORD 108
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD txt_time
        call DrawText
        PUSH_WORD 216
        PUSH_WORD 108
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD 0
        PUSH_WORD [time_left]
        PUSH_WORD 3
        call DrawNumber

        PUSH_WORD 60                    ; "Press ENTER for the title" (25)
        PUSH_WORD 140
        PUSH_WORD COLOUR_GREEN
        PUSH_WORD txt_enter_title
        call DrawText

        pop  ax
        ret


DrawLevelCompleteScreen:
        push ax

        PUSH_WORD 0
        PUSH_WORD 0
        PUSH_WORD SCREEN_WIDTH
        PUSH_WORD SCREEN_HEIGHT
        PUSH_WORD COLOUR_BLACK
        call FillRect
        PUSH_WORD 24
        PUSH_WORD 12
        PUSH_WORD 272
        PUSH_WORD 168
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD COLOUR_BLUE
        call DrawBox

        PUSH_WORD 40                    ; "LEVEL COMPLETE!" (15 big letters)
        PUSH_WORD 28
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD txt_level_complete
        call DrawTextBold

        PUSH_WORD 48                    ; SCORE (before the bonus)
        PUSH_WORD 60
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_score
        call DrawText
        PUSH_WORD 152
        PUSH_WORD 60
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD [lc_score_hi]
        PUSH_WORD [lc_score_lo]
        PUSH_WORD 6
        call DrawNumber

        PUSH_WORD 48                    ; COINS
        PUSH_WORD 76
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_coins_label
        call DrawText
        PUSH_WORD 152
        PUSH_WORD 76
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_x
        call DrawText
        PUSH_WORD 168
        PUSH_WORD 76
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD 0
        mov  al, [coins]
        mov  ah, 0
        push ax
        PUSH_WORD 2
        call DrawNumber

        PUSH_WORD 48                    ; TIME LEFT   187 x50= 9350
        PUSH_WORD 92
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_time_left
        call DrawText
        PUSH_WORD 152
        PUSH_WORD 92
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD 0
        PUSH_WORD [time_left]
        PUSH_WORD 3
        call DrawNumber
        PUSH_WORD 184
        PUSH_WORD 92
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_x50
        call DrawText
        PUSH_WORD 216
        PUSH_WORD 92
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD 0
        PUSH_WORD [lc_bonus]
        PUSH_WORD 5
        call DrawNumber

        PUSH_WORD 48                    ; TIME BONUS  + 9350
        PUSH_WORD 108
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_time_bonus
        call DrawText
        PUSH_WORD 152
        PUSH_WORD 108
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_plus
        call DrawText
        PUSH_WORD 168
        PUSH_WORD 108
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD 0
        PUSH_WORD [lc_bonus]
        PUSH_WORD 5
        call DrawNumber

        PUSH_WORD 48                    ; FINAL SCORE (the score now)
        PUSH_WORD 132
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD txt_final_label
        call DrawText
        PUSH_WORD 152
        PUSH_WORD 132
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD [score_hi]
        PUSH_WORD [score_lo]
        PUSH_WORD 6
        call DrawNumber

        PUSH_WORD 68                    ; "Press ENTER to continue" (23)
        PUSH_WORD 156
        PUSH_WORD COLOUR_GREEN
        PUSH_WORD txt_enter_continue
        call DrawText

        pop  ax
        ret