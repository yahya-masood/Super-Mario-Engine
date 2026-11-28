; ==========================================================================
; FILE    : src/hud.asm
; OWNER   : Sami Ahsan (Module 13)
; PURPOSE : The HUD (PDF 5.14): the black strip at the top of the screen
;           (map row 0, HUD_HEIGHT = 16 pixels). Two text lines of 8 pixels:
;           yellow labels on top, white values below:
;               SCORE   COINS  WORLD  TIME  LIVES  HEALTH
;               000000  x07    1-1    300   x3     <3 <3
;           Score, coins, lives and hp are changed by AddScore, AddCoin, the
;           stomp code and the damage code; time_left by the clock (Module 8).
;           The HUD only READS them. Positions are the HUD_ constants
;           (const_game.asm), texts are in data_game.asm.
; ==========================================================================

; PUSH_WORD value : push a constant or a variable as one parameter word
; (8086 cannot push a constant directly). AX is used as a helper.
%macro PUSH_WORD 1
        mov  ax, %1
        push ax
%endmacro

; --------------------------------------------------------------------------
; Procedure : DrawHud
; Purpose   : Draw the HUD into the frame buffer. Call it every frame after
;             the level and Mario are drawn and before CopyFrameToScreen.
; Inputs    : none
; Outputs   : the frame buffer
; Registers : none changed (AX, DX saved and restored)
; --------------------------------------------------------------------------
DrawHud:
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

        ; ---- HEALTH: two hearts (character 3 of the BIOS font) ----
        ; The first heart is always filled. The second one is filled only
        ; for Super Mario (hp = 2), otherwise it is drawn dark grey (empty).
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