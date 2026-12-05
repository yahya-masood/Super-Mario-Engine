

; ---- Constants used only in this file ------------------------------------
TIMER_INT           equ 1Ch             ; interrupt number of the timer hook
PIT_COMMAND_PORT    equ 43h             ; timer chip command port
PIT_CHANNEL0_PORT   equ 40h             ; timer chip channel 0 data port
PIT_MODE_COMMAND    equ 36h             ; channel 0, low byte then high byte,
                                        ; mode 3 (square wave), binary count
PIT_DIVISOR_GAME    equ 39773           ; 1193182 / 39773 = 29.9998 ticks/s
PIT_DIVISOR_DEFAULT equ 0               ; 0 means 65536 = 18.2 ticks/s (BIOS)


InstallTimerHandler:
        push ax
        push bx
        push dx
        push es

        cmp  word [old_timer_segment], 0 ; already installed?
        jne  .done                      ; yes: do nothing

        mov  ah, DOS_GET_VECTOR         ; get the current INT 1Ch address
        mov  al, TIMER_INT
        int  21h                        ; DOS returns it in ES:BX
        mov  [old_timer_offset], bx     ; save the offset
        mov  [old_timer_segment], es    ; save the segment (next to the offset)

        mov  dx, TimerHandler           ; DS:DX = address of our routine
        mov  ah, DOS_SET_VECTOR         ; set INT 1Ch to our routine
        mov  al, TIMER_INT
        int  21h

        mov  ax, PIT_DIVISOR_GAME       ; about 30 ticks per second
        push ax
        call SetTimerRate

.done:
        pop  es
        pop  dx
        pop  bx
        pop  ax
        ret


RemoveTimerHandler:
        push ax
        push dx

        mov  ax, [old_timer_segment]    ; AX = saved segment
        cmp  ax, 0                      ; 0 = we never installed our routine
        je   .done
        mov  dx, [old_timer_offset]     ; DX = saved offset

        push ds                         ; keep our own DS
        mov  ds, ax                     ; DS:DX = the old INT 1Ch routine
        mov  ah, DOS_SET_VECTOR
        mov  al, TIMER_INT
        int  21h                        ; INT 1Ch is the old routine again
        pop  ds                         ; our DS again

        mov  word [old_timer_segment], 0 ; mark: not installed

        mov  ax, PIT_DIVISOR_DEFAULT    ; back to 18.2 ticks per second
        push ax
        call SetTimerRate

.done:
        pop  dx
        pop  ax
        ret


SetTimerRate:
        push bp
        mov  bp, sp
        push ax
        pushf                           ; save the flags (interrupt flag)
        cli                             ; no interrupt between the 3 writes

        mov  al, PIT_MODE_COMMAND
        out  PIT_COMMAND_PORT, al       ; tell the chip what comes next
        mov  ax, [bp+4]                 ; AX = divisor
        out  PIT_CHANNEL0_PORT, al      ; low byte of the divisor
        mov  al, ah
        out  PIT_CHANNEL0_PORT, al      ; high byte of the divisor

        popf                            ; interrupts as they were before
        pop  ax
        pop  bp
        ret  2


TimerHandler:
        inc  word [cs:tick_counter]     ; one more tick

        cmp  byte [cs:clock_running], 0 ; is the game clock running?
        je   .chain                     ; no: the clock stays frozen

        inc  byte [cs:ticks_this_second]
        cmp  byte [cs:ticks_this_second], TICKS_PER_SECOND
        jb   .chain                     ; less than one second so far
        mov  byte [cs:ticks_this_second], 0 ; a full second has passed
        cmp  word [cs:time_left], 0     ; time already at 0?
        je   .chain                     ; yes: do not go below 0
        dec  word [cs:time_left]        ; one second less on the clock

.chain:
        jmp  far [cs:old_timer_offset]  ; go on with the old INT 1Ch routine


WaitForTick:
        push ax
.wait:
        mov  ax, [tick_counter]         ; AX = ticks so far
        cmp  ax, [last_tick_seen]       ; same value as last time?
        je   .wait                      ; yes: no new tick yet, keep waiting
        mov  [last_tick_seen], ax       ; remember it, so this tick counts once
        pop  ax
        ret