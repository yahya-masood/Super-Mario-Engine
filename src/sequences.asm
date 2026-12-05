
StartDeathAnimation:
        push ax

        mov  byte [hero_pose], POSE_JUMP
        mov  word [hero_vx], 0
        mov  byte [on_ground], 0
        call CheckHeroPit               ; AX = 1 after a pit death
        cmp  ax, 0
        jne  .pit                       ; pit: no hop, keep the fall speed
        mov  word [hero_vy], DEATH_HOP_SPEED
        jmp  .done
.pit:
        cmp  word [hero_vy], 0
        jge  .done                      ; already falling
        mov  word [hero_vy], 0          ; (never rising after a pit death)
.done:
        pop  ax
        ret


UpdateDeathAnimation:
        push ax

        cmp  byte [hero_y+1], DEATH_Y_STOP
        jae  .done                      ; far below the screen: stop
        add  word [hero_vy], PHYS_GRAVITY
        cmp  word [hero_vy], PHYS_MAX_FALL
        jle  .move
        mov  word [hero_vy], PHYS_MAX_FALL
.move:
        mov  ax, [hero_vy]
        add  [hero_y], ax               ; y = y + vy (8.8)
.done:
        pop  ax
        ret


AddFlagPoints:
        push ax

        mov  al, [flag_touch_row]
        mov  ah, 0
        cmp  al, 3
        jbe  .top                       ; rows 0 to 3
        cmp  al, 4
        je   .row4
        cmp  al, 5
        je   .row5
        cmp  al, 7
        jbe  .rows67
        mov  ax, FLAG_POINTS_BOTTOM     ; row 8 or 9
        jmp  .add
.top:
        mov  ax, FLAG_POINTS_TOP
        jmp  .add
.row4:
        mov  ax, FLAG_POINTS_ROW4
        jmp  .add
.row5:
        mov  ax, FLAG_POINTS_ROW5
        jmp  .add
.rows67:
        mov  ax, FLAG_POINTS_ROW67
.add:
        push ax
        call AddScore

        pop  ax
        ret


StartWinSequence:
        call AddFlagPoints              ; 5000 ... 100

        mov  word [hero_x], FLAG_POLE_X ; snap to the pole
        mov  byte [hero_x_frac], 0
        mov  word [hero_vx], 0
        mov  word [hero_vy], 0
        mov  byte [hero_pose], POSE_STAND
        mov  byte [hero_hidden], 0
        mov  byte [win_phase], WIN_PHASE_SLIDE
        ret


UpdateWinSequence:
        push bx

        cmp  byte [win_phase], WIN_PHASE_SLIDE
        jne  .wait

        call GetHeroHeight              ; AX = 16 or 32
        mov  bx, FLAG_BASE_Y
        sub  bx, ax                     ; BX = final top of Mario
        mov  ax, [hero_y]               ; AX = whole pixels of y
        mov  al, ah
        mov  ah, 0
        add  ax, WIN_SLIDE_SPEED        ; one step down
        cmp  ax, bx
        jb   .slide_store               ; not at the base yet
        mov  ax, bx                     ; at the base: stop exactly there
        mov  byte [win_phase], WIN_PHASE_WAIT
        mov  byte [hero_hidden], 1      ; Mario disappears (5.11 step 3)
        mov  word [state_timer], WIN_WAIT_FRAMES
.slide_store:
        mov  ah, al                     ; back to 8.8: whole pixels = high byte
        mov  al, 0
        mov  [hero_y], ax
        mov  ax, 0                      ; not finished
        jmp  .done

.wait:
        dec  word [state_timer]
        mov  ax, 0
        jnz  .done                      ; time is not over
        mov  ax, 1                      ; finished
.done:
        pop  bx
        ret