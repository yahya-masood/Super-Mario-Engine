
; ==========================================================================
; FILE    : src/data_engine.asm
; OWNER   : Yahya Masood (Module 1)
; PURPOSE : Engine variables grouped by purpose.
; ==========================================================================

; ---- Game state ----------------------------------------------------------
game_state          db STATE_TITLE
exit_requested      db 0

; ---- Camera --------------------------------------------------------------
camera_x            dw 0
; ---- Frame buffer (Module 5) ---------------------------------------------
framebuffer_segment dw 0                ; segment of the off-screen buffer,
                                        ; set by InitFrameBuffer

; ---- Message printed if the buffer cannot be allocated -------------------
msg_no_memory       db 'Not enough memory for the frame buffer.', 13, 10, '$'
; ---- Clock ---------------------------------------------------------------
tick_counter        dw 0                ; increased by the timer interrupt
time_left           dw 300              ; level clock, counts down to 0
ticks_this_second   db 0                ; ticks counted towards one second
last_tick_seen      dw 0                ; tick_counter value WaitForTick saw last
clock_running       db 0                ; 1 = clock counts, 0 = frozen

; ---- Keyboard ------------------------------------------------------------
key_table           times 128 db 0

; ---- Saved interrupt vectors ---------------------------------------------
old_kbd_offset      dw 0
old_kbd_segment     dw 0
old_timer_offset    dw 0
old_timer_segment   dw 0

; ---- Messages ------------------------------------------------------------
msg_module1_ok      db 'Super Mario Engine - Module 1 OK. Returning to DOS.', 13, 10, '$'
; ---- Text (Module 13) ----------------------------------------------------
fontseg             dw 0                ; segment of the BIOS 8x8 font
fontoff             dw 0                ; offset of the BIOS 8x8 font
; ---- States and menu (Module 14) -----------------------------------------
menu_choice         db MENU_START       ; Title menu: MENU_START or MENU_EXIT
state_timer         dw 0                ; frames left in DYING, LIFE LOST, WIN
key_now             times 128 db 0      ; key_table copied at the frame start
key_prev            times 128 db 0      ; key_now of the previous frame
state_table         dw StateTitle, StatePlaying, StatePaused, StateDying
                    dw StateLifeLost, StateWinSequence, StateLevelComplete
                    dw StateGameOver, StateExit