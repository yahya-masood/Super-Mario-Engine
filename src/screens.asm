; screens.asm - owner: Yahya Masood - stub, filled in later
; ==========================================================================
; FILE    : src/screens.asm
; OWNER   : Yahya Masood (Module 14)
; PURPOSE : The screens of the game (PDF 5.12): Title, Pause box, Life lost,
;           Level complete and Game over. They are drawn into the frame
;           buffer with FillRect, DrawText, DrawNumber and DrawSprite; the
;           state handlers (states.asm) copy the frame buffer to the screen.
;           Texts are in data_game.asm. Letters are 8 x 8 pixels, so a text
;           of N letters is 8*N pixels wide: x = (320 - 8*N) / 2 centres it.
;           Parameters go on the stack. Only basic 8086 instructions are used.
; ==========================================================================

; --------------------------------------------------------------------------
; Procedure : DrawBox
; Purpose   : A rectangle with a 2 pixel border: border colour outside, fill
;             colour inside.
; Inputs    : push x, push y, push width, push height, push border colour,
;             push fill colour
;             [bp+14] = x   [bp+12] = y   [bp+10] = width   [bp+8] = height
;             [bp+6] = border colour   [bp+4] = fill colour
; Outputs   : the frame buffer
; Registers : none changed (AX, BP saved and restored)
; Note      : "ret 12" removes the 6 parameter words from the stack.
; --------------------------------------------------------------------------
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

; --------------------------------------------------------------------------
; Procedure : DrawTextBold
; Purpose   : Big headline text: the letters are drawn black 2 pixels down
;             and right (shadow), then twice in the text colour, 1 pixel
;             apart (thick strokes).
; Inputs    : push x, push y, push colour, push address of the text
;             [bp+10] = x   [bp+8] = y   [bp+6] = colour   [bp+4] = text
; Outputs   : the frame buffer
; Registers : none changed (AX, BP saved and restored)
; Note      : "ret 8" removes the 4 parameter words from the stack.
; --------------------------------------------------------------------------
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
        call DrawText

        mov  ax, [bp+10]                ; letters at x
        push ax
        mov  ax, [bp+8]
        push ax
        mov  ax, [bp+6]
        push ax
        mov  ax, [bp+4]
        push ax
        call DrawText

        mov  ax, [bp+10]                ; letters at x + 1
        inc  ax
        push ax
        mov  ax, [bp+8]
        push ax
        mov  ax, [bp+6]
        push ax
        mov  ax, [bp+4]
        push ax
        call DrawText

        pop  ax
        pop  bp
        ret  8

; --------------------------------------------------------------------------
; Procedure : DrawTitleScreen
; Purpose   : The Title screen (Figure 1): brick border, sky, ground, game
;             name, menu box with START GAME and EXIT (the choice in
;             menu_choice gets a ">" and yellow letters), team names, Mario
;             and a Goomba on the ground.
; Inputs    : none (reads menu_choice)
; Outputs   : the frame buffer
; Registers : none changed (AX, DX saved and restored)
; --------------------------------------------------------------------------
DrawTitleScreen:
        push ax
        push dx

        PUSH_WORD 0                     ; brick coloured border: the whole
        PUSH_WORD 0                     ; picture first, the sky on top
        PUSH_WORD SCREEN_WIDTH
        PUSH_WORD SCREEN_HEIGHT
        PUSH_WORD COLOUR_BLACK
        call FillRect
        PUSH_WORD 0
        PUSH_WORD 0
        PUSH_WORD SCREEN_WIDTH
        PUSH_WORD 192
        PUSH_WORD COLOUR_RED
        call FillRect
        PUSH_WORD 16                    ; sky
        PUSH_WORD 16
        PUSH_WORD 288
        PUSH_WORD 160
        PUSH_WORD COLOUR_SKY
        call FillRect
        PUSH_WORD 16                    ; ground: brown with a green top
        PUSH_WORD 160
        PUSH_WORD 288
        PUSH_WORD 16
        PUSH_WORD COLOUR_BROWN
        call FillRect
        PUSH_WORD 16
        PUSH_WORD 160
        PUSH_WORD 288
        PUSH_WORD 3
        PUSH_WORD COLOUR_GREEN
        call FillRect

        PUSH_WORD 116                   ; "SUPER MARIO" (11 letters)
        PUSH_WORD 36
        PUSH_WORD COLOUR_LIGHT_RED
        PUSH_WORD txt_title
        call DrawTextBold
        PUSH_WORD 116                   ; "E N G I N E" (11 letters)
        PUSH_WORD 54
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
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : DrawPauseBox
; Purpose   : The box "P A U S E D / Press P to resume" (Figure 12) on top of
;             the picture that is already in the frame buffer.
; Inputs    : none
; Outputs   : the frame buffer
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
DrawPauseBox:
        push ax

        PUSH_WORD 80
        PUSH_WORD 72
        PUSH_WORD 160
        PUSH_WORD 48
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD COLOUR_BLACK
        call DrawBox
        PUSH_WORD 116                   ; "P A U S E D" (11 letters)
        PUSH_WORD 84
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD txt_paused
        call DrawText
        PUSH_WORD 92                    ; "Press P to resume" (17 letters)
        PUSH_WORD 102
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_press_p
        call DrawText

        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : DrawLifeLostScreen
; Purpose   : The Life-lost screen (Figure 7b): black, "WORLD 1-1", Mario,
;             "x" and the lives left, "LIVES LEFT".
; Inputs    : none (reads lives)
; Outputs   : the frame buffer
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
DrawLifeLostScreen:
        push ax

        PUSH_WORD 0
        PUSH_WORD 0
        PUSH_WORD SCREEN_WIDTH
        PUSH_WORD SCREEN_HEIGHT
        PUSH_WORD COLOUR_BLACK
        call FillRect

        PUSH_WORD 124                   ; "WORLD 1-1" (9 letters)
        PUSH_WORD 48
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD txt_world_11
        call DrawText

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

; --------------------------------------------------------------------------
; Procedure : DrawGameOverScreen
; Purpose   : The Game over screen (Figure 11): red frame, "GAME OVER", final
;             score, coins, time and "Press ENTER for the title".
; Inputs    : none (reads score, coins, time_left)
; Outputs   : the frame buffer
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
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

        PUSH_WORD 124                   ; "GAME OVER" (9 letters)
        PUSH_WORD 56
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

; --------------------------------------------------------------------------
; Procedure : DrawLevelCompleteScreen
; Purpose   : The Level complete screen (Figure 10): score before the bonus,
;             coins, time left x 50, the bonus and the final score.
; Inputs    : none (reads lc_score_lo/hi, lc_bonus, coins, time_left, score)
; Outputs   : the frame buffer
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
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

        PUSH_WORD 100                   ; "LEVEL COMPLETE!" (15 letters)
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
        