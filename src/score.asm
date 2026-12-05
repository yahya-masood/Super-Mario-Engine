
AddScore:
        push bp
        mov  bp, sp
        push ax

        mov  ax, [bp+4]                 ; AX = points
        add  [score_lo], ax             ; low word + points (may carry)
        adc  word [score_hi], 0         ; high word + carry

        cmp  word [score_hi], MAX_SCORE_HI
        jb   .done                      ; below the limit: fine
        ja   .clamp                     ; above it: cut
        cmp  word [score_lo], MAX_SCORE_LO ; same high word: compare low words
        jbe  .done
.clamp:
        mov  word [score_hi], MAX_SCORE_HI
        mov  word [score_lo], MAX_SCORE_LO
.done:
        pop  ax
        pop  bp
        ret  2


ResetScoreboard:                        ; new game: score 0, coins 0, lives 3
        mov  word [score_lo], 0
        mov  word [score_hi], 0
        mov  byte [coins], 0
        mov  byte [lives], START_LIVES
        ret