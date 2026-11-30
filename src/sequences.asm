; sequences.asm - owner: Sami Ahsan - stub, filled in later
; ==========================================================================
; FILE    : src/sequences.asm
; OWNER   : Sami Ahsan (Module 15, death and win sequences)
; PURPOSE : The two animations between PLAYING and the next screen.
;           DEATH (PDF 5.8 step 2), shown in the DYING state:
;             Mario shows the jumping pose, hops up about 48 pixels and then
;             falls off the bottom of the screen with gravity and NO tile
;             collision. After a pit death there is no hop: he just keeps
;             falling. Enemies, clock and keys are frozen (the state handler
;             does not update them). Lives - 1 is done by StateDying.
;           WIN (PDF 5.11), shown in the WIN SEQUENCE state:
;             1. the flag points for the height of the contact are added
;             2. Mario snaps to the pole and slides down to its base block
;             3. Mario disappears for about 1 second (the PDF allows
;                "walks to the castle door (or simply disappears)")
;             Then StateWinSequence adds the time bonus and starts LEVEL
;             COMPLETE.
;           Parameters go on the stack. Only basic 8086 instructions are used.
; ==========================================================================

; --------------------------------------------------------------------------
; Procedure : StartDeathAnimation
; Purpose   : Prepare Mario's death: jumping pose, no sideways speed. After a
;             pit death (top of Mario at y >= PIT_Y) he only falls; otherwise
;             he gets the hop speed DEATH_HOP_SPEED (upwards, about 48 pixels).
; Inputs    : none
; Outputs   : hero_pose, hero_vx, hero_vy, on_ground
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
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

; --------------------------------------------------------------------------
; Procedure : UpdateDeathAnimation
; Purpose   : One frame of the death animation: gravity is added to the
;             vertical speed (not above the maximum fall speed) and the speed
;             to the position. There is NO tile collision, so Mario falls
;             through the floor and out of the screen. Once he is far below
;             the screen he stops moving (hero_y is 8.8 and must not wrap).
; Inputs    : none
; Outputs   : hero_vy, hero_y
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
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

; --------------------------------------------------------------------------
; Procedure : AddFlagPoints
; Purpose   : Points for touching the flag pole (PDF 5.4), by the map row of
;             Mario's feet (flag_touch_row): rows 2-3 = 5000, 4 = 2000,
;             5 = 800, 6-7 = 400, 8 (and 9) = 100.
; Inputs    : none (reads flag_touch_row)
; Outputs   : score
; Registers : none changed (AX saved and restored)
; --------------------------------------------------------------------------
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

; --------------------------------------------------------------------------
; Procedure : StartWinSequence
; Purpose   : Mario touched the flag pole: add the flag points, snap Mario to
;             the pole (x = FLAG_POLE_X) and start the slide.
; Inputs    : none
; Outputs   : score, hero_x, hero_vx, hero_vy, hero_pose, win_phase
; Registers : none changed
; --------------------------------------------------------------------------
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

; --------------------------------------------------------------------------
; Procedure : UpdateWinSequence
; Purpose   : One frame of the win sequence.
;             SLIDE: Mario goes down WIN_SLIDE_SPEED pixels per frame until
;             his feet stand on the pole base block (top at FLAG_BASE_Y);
;             then WAIT: he disappears and state_timer counts about 1 second.
; Inputs    : none
; Outputs   : AX = 1 when the sequence is finished, otherwise 0
;             hero_y, win_phase, hero_hidden, state_timer
; Registers : only AX changed (BX saved and restored)
; Logic     : BX = the top of Mario when his feet are on the base block
; --------------------------------------------------------------------------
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