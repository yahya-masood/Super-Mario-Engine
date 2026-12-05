
%macro PUSH_WORD 1
        mov  ax, %1
        push ax
%endmacro


DrawHud:
        push ax

        cmp  byte [hud_dirty], 0
        jne  .redraw
        mov  ax, [score_lo]
        cmp  ax, [hud_old_score_lo]
        jne  .redraw
        mov  ax, [score_hi]
        cmp  ax, [hud_old_score_hi]
        jne  .redraw
        mov  ax, [time_left]
        cmp  ax, [hud_old_time]
        jne  .redraw
        mov  al, [coins]
        cmp  al, [hud_old_coins]
        jne  .redraw
        mov  al, [lives]
        cmp  al, [hud_old_lives]
        jne  .redraw
        mov  al, [hp]
        cmp  al, [hud_old_hp]
        jne  .redraw
        pop  ax
        ret                             ; nothing changed: the strip is right

.redraw:
        mov  byte [hud_dirty], 0
        mov  ax, [score_lo]             ; remember what is drawn now
        mov  [hud_old_score_lo], ax
        mov  ax, [score_hi]
        mov  [hud_old_score_hi], ax
        mov  ax, [time_left]
        mov  [hud_old_time], ax
        mov  al, [coins]
        mov  [hud_old_coins], al
        mov  al, [lives]
        mov  [hud_old_lives], al
        mov  al, [hp]
        mov  [hud_old_hp], al
        call RedrawHud
        pop  ax
        ret


RedrawHud:
        push ax
        push dx

        PUSH_WORD 0                     ; black strip: x, y,
        PUSH_WORD 0
        PUSH_WORD SCREEN_WIDTH          ; width,
        PUSH_WORD HUD_HEIGHT            ; height,
        PUSH_WORD COLOUR_HUD_BG         ; colour
        call FillRect

        ; ---- the six labels (yellow, upper line) ----
        PUSH_WORD HUD_SCORE_X
        PUSH_WORD HUD_LABEL_Y
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD hud_text_score
        call DrawText
        PUSH_WORD HUD_COIN_X
        PUSH_WORD HUD_LABEL_Y
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD hud_text_coins
        call DrawText
        PUSH_WORD HUD_WORLD_X
        PUSH_WORD HUD_LABEL_Y
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD hud_text_world
        call DrawText
        PUSH_WORD HUD_TIME_X
        PUSH_WORD HUD_LABEL_Y
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD hud_text_time
        call DrawText
        PUSH_WORD HUD_LIFE_X
        PUSH_WORD HUD_LABEL_Y
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD hud_text_lives
        call DrawText
        PUSH_WORD HUD_HEALTH_X
        PUSH_WORD HUD_LABEL_Y
        PUSH_WORD COLOUR_YELLOW
        PUSH_WORD hud_text_health
        call DrawText

        ; ---- SCORE: 6 digits ----
        PUSH_WORD HUD_SCORE_X
        PUSH_WORD HUD_VALUE_Y
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD [score_hi]
        PUSH_WORD [score_lo]
        PUSH_WORD 6
        call DrawNumber

        ; ---- COINS: "x" and 2 digits ----
        PUSH_WORD HUD_COIN_X
        PUSH_WORD HUD_VALUE_Y
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD hud_text_x
        call DrawText
        PUSH_WORD HUD_COIN_X+8
        PUSH_WORD HUD_VALUE_Y
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD 0                     ; high word 0
        mov  al, [coins]                ; low word = coins (a byte)
        mov  ah, 0
        push ax
        PUSH_WORD 2
        call DrawNumber

        ; ---- WORLD: fixed text ----
        PUSH_WORD HUD_WORLD_X
        PUSH_WORD HUD_VALUE_Y
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD hud_text_world_no
        call DrawText

        ; ---- TIME: 3 digits ----
        PUSH_WORD HUD_TIME_X
        PUSH_WORD HUD_VALUE_Y
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD 0
        PUSH_WORD [time_left]
        PUSH_WORD 3
        call DrawNumber

        ; ---- LIVES: "x" and the number ----
        PUSH_WORD HUD_LIFE_X
        PUSH_WORD HUD_VALUE_Y
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD hud_text_x
        call DrawText
        PUSH_WORD HUD_LIFE_X+8
        PUSH_WORD HUD_VALUE_Y
        PUSH_WORD COLOUR_WHITE
        PUSH_WORD 0
        mov  al, [lives]
        mov  ah, 0
        push ax
        PUSH_WORD 2
        call DrawNumber

        
        PUSH_WORD HUD_HEALTH_X
        PUSH_WORD HUD_VALUE_Y
        PUSH_WORD COLOUR_LIGHT_RED
        PUSH_WORD HEART_CHAR
        call DrawChar
        mov  ax, COLOUR_DARK_GREY       ; assume: empty heart
        cmp  byte [hp], HP_SUPER
        jne  .second_heart
        mov  ax, COLOUR_LIGHT_RED       ; Super Mario: filled heart
.second_heart:
        mov  dx, HUD_HEALTH_X+16        ; parameter 1: x of the second heart
        push dx
        mov  dx, HUD_VALUE_Y            ; parameter 2: y
        push dx
        push ax                         ; parameter 3: colour chosen above
        PUSH_WORD HEART_CHAR            ; parameter 4: the heart character
        call DrawChar

        pop  dx
        pop  ax
        ret