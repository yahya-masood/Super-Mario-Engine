; ==========================================================================
; FILE    : src/mario.asm
; PROJECT : Super Mario Engine (COAL semester project)
; OWNER   : Yahya Masood (Module 1)
; PURPOSE : Main program. Only this file is given to NASM. It includes all
;           other source files so that one MARIO.COM is produced.
; BUILD   : build.bat
; ==========================================================================

bits 16
       org  100h

; ---- 1. Constants --------------------------------------------------------
%include "const_engine.asm"
%include "const_game.asm"

; ---- 2. Program entry point ---------------------------------------------
start:
       call InitFrameBuffer
       call InitFont                   ; Module 13: BIOS 8x8 letters
       call InstallKeyboardHandler     ; Module 7: our own INT 09h routine
       call InstallTimerHandler        ; Module 8: timer tick and game clock
       call SetVideoMode13
       call ClearFrameBuffer           ; the bottom 8 rows stay black
       mov  byte [game_state], STATE_TITLE

        ; ---- Main loop (Module 14): wait for the timer tick (PDF 5.13 step
        ;      1), run ONE frame of the current state through the jump table,
        ;      remember the keys, leave when a state asks for EXIT. ----------
.main_loop:
        call WaitForTick
        call ReadKeyState               ; step 2: keys of this frame
        mov  bl, [game_state]
        mov  bh, 0
        shl  bx, 1                      ; BX = state * 2 (word table)
        call word [state_table+bx]      ; the handler of this state
        call SaveKeyState               ; key_prev = key_table
        cmp  byte [exit_requested], 0
        je   .main_loop
        call ExitToDos                  ; restores vectors and text mode

; ---- 3. Module 1 procedures ---------------------------------------------

; Procedure: SetTextMode
; Purpose: Switch to 80x25 text mode.
SetTextMode:
       push ax
       push bp
       push si
       push di
       mov  ax, BIOS_TEXT_MODE
       int  10h
       pop  di
       pop  si
       pop  bp
       pop  ax
       ret

; Procedure: PrintString
; Input: [bp+4] = address of text ending with '$'
PrintString:
       push bp
       mov  bp, sp
       push ax
       push dx
       mov  dx, [bp+4]
       mov  ah, DOS_PRINT_STRING
       int  21h
       pop  dx
       pop  ax
       pop  bp
       ret  2

; Procedure: ExitToDos
; Purpose: Return control to DOS.
; --------------------------------------------------------------------------
; Procedure : ExitToDos
; Purpose   : End the program and return to the DOS prompt (INT 21h, 4Ch).
;             Every exit path of the game ends here.
; Inputs    : none
; Outputs   : never returns
; Registers : AX changed (program ends, so it does not matter)
; Note      : Restores the keyboard vector (Module 7) and text mode.
;             The timer vector and PIT rate are also restored here.
; --------------------------------------------------------------------------
ExitToDos:
       call RemoveTimerHandler
       call RemoveKeyboardHandler      ; give INT 09h back to the BIOS
       call SetTextMode                ; always leave in text mode
       mov  ah, DOS_EXIT_FUNCTION
       mov  al, 0
       int  21h

; ---- 4. Code files -------------------------------------------------------
%include "video.asm"
%include "map.asm"
%include "framebuf.asm"
%include "camera.asm"
%include "keyboard.asm"
%include "timer.asm"
%include "blocks.asm"
%include "sprites.asm"
%include "font.asm"
%include "score.asm"
%include "hud.asm"
%include "states.asm"
%include "screens.asm"
%include "exit.asm"
%include "hero.asm"
%include "collision.asm"
%include "enemies.asm"
%include "sequences.asm"

; ---- 5. Data files -------------------------------------------------------
%include "tile_data.asm"
%include "level_data.asm"
%include "sprite_data.asm"
%include "data_engine.asm"
%include "data_game.asm"