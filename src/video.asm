
SetVideoMode13:
        push ax
        push bp                         ; same safety saves as SetTextMode
        push si
        push di
        mov  ax, BIOS_VGA_MODE          ; AH = 00h set mode, AL = 13h
        int  10h                        ; BIOS video service
        pop  di
        pop  si
        pop  bp
        pop  ax
        ret


PutPixel:
        push bp
        mov  bp, sp
        push ax
        push bx
        push dx
        push es

        mov  ax, [bp+8]                 ; AX = x
        mov  bx, [bp+6]                 ; BX = y
        cmp  ax, SCREEN_WIDTH           ; x >= 320 ? (unsigned compare)
        jae  .done                      ; yes: outside the screen, skip
        cmp  bx, SCREEN_HEIGHT          ; y >= 200 ?
        jae  .done                      ; yes: outside the screen, skip

        mov  dx, bx                     ; DX = y (copy)
        shl  dx, 1                      ; DX = y * 2
        shl  dx, 1                      ; DX = y * 4
        shl  dx, 1                      ; DX = y * 8
        shl  dx, 1                      ; DX = y * 16
        shl  dx, 1                      ; DX = y * 32
        shl  dx, 1                      ; DX = y * 64   (6 shifts)

        shl  bx, 1                      ; BX = y * 2
        shl  bx, 1                      ; BX = y * 4
        shl  bx, 1                      ; BX = y * 8
        shl  bx, 1                      ; BX = y * 16
        shl  bx, 1                      ; BX = y * 32
        shl  bx, 1                      ; BX = y * 64
        shl  bx, 1                      ; BX = y * 128
        shl  bx, 1                      ; BX = y * 256  (8 shifts)

        add  bx, dx                     ; BX = y*256 + y*64 = y * 320
        add  bx, ax                     ; BX = y*320 + x = pixel offset

        mov  ax, [framebuffer_segment]  ; ES = segment of the frame buffer
        mov  es, ax                     ; (a segment cannot be loaded directly)
        mov  al, [bp+4]                 ; AL = colour
        mov  [es:bx], al                ; write the pixel into the buffer

.done:
        pop  es
        pop  dx
        pop  bx
        pop  ax
        pop  bp
        ret  6


FillRect:
        push bp
        mov  bp, sp
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        push es

        mov  bx, [bp+12]                ; BX = x
        mov  cx, [bp+8]                 ; CX = width
        cmp  bx, 0
        jge  .left_ok                   ; x >= 0 (signed compare)
        add  cx, bx                     ; x is negative: cut the width
        mov  bx, 0                      ; and start at the left edge
.left_ok:
        mov  ax, SCREEN_WIDTH
        sub  ax, bx                     ; AX = pixels from x to the right edge
        cmp  cx, ax
        jle  .width_ok
        mov  cx, ax                     ; too wide: cut at the right edge
.width_ok:
        cmp  cx, 0
        jle  .done                      ; nothing of it is on the screen

        mov  dx, [bp+10]                ; DX = y
        mov  si, [bp+6]                 ; SI = height = rows to fill
        cmp  dx, 0
        jge  .top_ok
        add  si, dx                     ; y is negative: cut the height
        mov  dx, 0                      ; and start at the top edge
.top_ok:
        mov  ax, SCREEN_HEIGHT
        sub  ax, dx                     ; AX = rows from y to the bottom edge
        cmp  si, ax
        jle  .height_ok
        mov  si, ax                     ; too high: cut at the bottom edge
.height_ok:
        cmp  si, 0
        jle  .done                      ; nothing of it is on the screen

        mov  di, dx                     ; DI = y
        shl  di, 1                      ; y * 2
        shl  di, 1                      ; y * 4
        shl  di, 1                      ; y * 8
        shl  di, 1                      ; y * 16
        shl  di, 1                      ; y * 32
        shl  di, 1                      ; y * 64
        mov  ax, dx
        shl  ax, 1                      ; y * 2
        shl  ax, 1                      ; y * 4
        shl  ax, 1                      ; y * 8
        shl  ax, 1                      ; y * 16
        shl  ax, 1                      ; y * 32
        shl  ax, 1                      ; y * 64
        shl  ax, 1                      ; y * 128
        shl  ax, 1                      ; y * 256
        add  di, ax                     ; y*64 + y*256 = y * 320
        add  di, bx                     ; DI = y*320 + x = first pixel

        mov  ax, [framebuffer_segment]  ; ES = segment of the frame buffer
        mov  es, ax
        mov  al, [bp+4]                 ; AL = colour
        mov  ah, al                     ; AX = two pixels of the colour
        cld                             ; direction flag = 0: DI goes up
        mov  dx, cx                     ; DX = width (CX is used by REP)
.row_loop:
        push di                         ; remember the start of this row
        mov  cx, dx                     ; CX = pixels in the row
        shr  cx, 1                      ; two pixels per store: width / 2
        rep  stosw                      ; fill the row, 2 pixels at a time
        test dx, 1
        jz   .row_filled                ; even width: nothing left
        stosb                           ; odd width: one pixel left
.row_filled:
        pop  di
        add  di, SCREEN_WIDTH           ; next row: 320 bytes further
        dec  si
        jnz  .row_loop

.done:
        pop  es
        pop  di
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        pop  bp
        ret  10


DrawTestScreen:
        push ax

        ; ---- row 1 (y = 0) ------------------------------------------------
        mov  ax, 0                      ; tile 1: sky
        push ax                         ;   x
        mov  ax, 0
        push ax                         ;   y
        mov  ax, 80
        push ax                         ;   width
        mov  ax, 64
        push ax                         ;   height
        mov  ax, COLOUR_SKY
        push ax                         ;   colour
        call FillRect

        mov  ax, 80                     ; tile 2: green
        push ax
        mov  ax, 0
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_GREEN
        push ax
        call FillRect

        mov  ax, 160                    ; tile 3: brown
        push ax
        mov  ax, 0
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_BROWN
        push ax
        call FillRect

        mov  ax, 240                    ; tile 4: pipe green
        push ax
        mov  ax, 0
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_PIPE_GREEN
        push ax
        call FillRect

        ; ---- row 2 (y = 64) -----------------------------------------------
        mov  ax, 0                      ; tile 5: red
        push ax
        mov  ax, 64
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_RED
        push ax
        call FillRect

        mov  ax, 80                     ; tile 6: black
        push ax
        mov  ax, 64
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_BLACK
        push ax
        call FillRect

        mov  ax, 160                    ; tile 7: yellow
        push ax
        mov  ax, 64
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_YELLOW
        push ax
        call FillRect

        mov  ax, 240                    ; tile 8: light red
        push ax
        mov  ax, 64
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_LIGHT_RED
        push ax
        call FillRect

        ; ---- row 3 (y = 128) ----------------------------------------------
        mov  ax, 0                      ; tile 9: blue
        push ax
        mov  ax, 128
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_BLUE
        push ax
        call FillRect

        mov  ax, 80                     ; tile 10: light grey
        push ax
        mov  ax, 128
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_LIGHT_GREY
        push ax
        call FillRect

        mov  ax, 160                    ; tile 11: dark grey
        push ax
        mov  ax, 128
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_DARK_GREY
        push ax
        call FillRect

        mov  ax, 240                    ; tile 12: white
        push ax
        mov  ax, 128
        push ax
        mov  ax, 80
        push ax
        mov  ax, 64
        push ax
        mov  ax, COLOUR_WHITE
        push ax
        call FillRect

        pop  ax
        ret


SetGamePalette:
        push ax
        push bx
        push cx
        push dx
        push es

        push ds
        pop  es                         ; ES:DX points into our data
        mov  ax, 1012h
        mov  bx, COLOUR_SKY             ; first colour register: 9
        mov  cx, 1                      ; one colour
        mov  dx, palette_sky
        int  10h
        mov  ax, 1012h
        mov  bx, PALETTE_OWN_FIRST      ; first colour register: 32
        mov  cx, PALETTE_OWN_COUNT      ; 10 colours
        mov  dx, palette_own
        int  10h

        pop  es
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        ret