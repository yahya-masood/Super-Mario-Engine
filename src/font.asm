; ==========================================================================
; FILE    : src/font.asm
; OWNER   : Sami Ahsan (Module 13, text part)
; PURPOSE : Text on the screen. The 8 x 8 letter shapes are not stored in
;           our program: the BIOS has them in ROM (character 0 to 127).
;           InitFont asks the BIOS where they are (INT 10h, AX = 1130h,
;           BH = 3). Every character is 8 bytes, one byte per pixel row, and
;           the highest bit is the left pixel.
;           Letters are written straight into the frame buffer (no PutPixel
;           call per pixel), so the HUD is fast enough to redraw every frame.
;           The text must be inside the screen (the HUD is).
;           Parameters go on the stack (pushed left to right).
; ==========================================================================

; --------------------------------------------------------------------------
; Procedure : InitFont
; Purpose   : Find the BIOS 8 x 8 font. Call it once at program start.
; Inputs    : none
; Outputs   : fontseg, fontoff (data_engine.asm)
; Registers : none changed (AX, BX, CX, DX, BP, ES saved and restored)
; --------------------------------------------------------------------------
InitFont:
        push ax
        push bx
        push cx
        push dx
        push bp
        push es

        mov  ax, 1130h                  ; get a pointer to a font table
        mov  bh, 3                      ; 3 = the 8 x 8 ROM font
        int  10h                        ; returns ES:BP = font table
        mov  [fontoff], bp
        mov  [fontseg], es

        pop  es
        pop  bp
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        ret

; --------------------------------------------------------------------------
; Procedure : DrawChar
; Purpose   : Draw one 8 x 8 character with its top-left corner at (x, y).
;             Only the pixels of the letter are drawn (no background).
; Inputs    : push x, push y, push colour, push character (ASCII code)
;             [bp+10] = x   [bp+8] = y   [bp+6] = colour   [bp+4] = character
; Outputs   : the frame buffer
; Registers : none changed (AX, BX, CX, DX, SI, DI, DS, ES, BP saved and
;             restored)
; Logic     : SI = address of the character in the font (fontoff + code*8)
;             DI = offset in the frame buffer = y*320 + x = y*256 + y*64 + x
;             DS is changed to the font segment while the pixels are drawn,
;             so every value from our own data is read BEFORE that.
; Note      : "ret 8" removes the 4 parameter words from the stack.
; --------------------------------------------------------------------------
DrawChar:
        push bp
        mov  bp, sp
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        push ds
        push es

        cld
        mov  ax, [bp+4]                 ; AX = character code
        mov  cl, 3
        shl  ax, cl                     ; * 8 bytes per character
        add  ax, [fontoff]
        mov  si, ax                     ; SI = first byte of the character

        mov  ax, [bp+8]                 ; AX = y
        mov  bx, ax
        mov  cl, 6
        shl  ax, cl                     ; AX = y * 64
        mov  bh, bl
        mov  bl, 0                      ; BX = y * 256
        add  ax, bx
        add  ax, [bp+10]                ; + x
        mov  di, ax                     ; DI = offset of the first pixel

        mov  dl, [bp+6]                 ; DL = colour
        mov  ax, [framebuffer_segment]
        mov  es, ax                     ; ES = frame buffer
        mov  ax, [fontseg]
        mov  ds, ax                     ; DS = font (our data is hidden now)

        mov  ch, 8                      ; 8 pixel rows
.row:
        lodsb                           ; AL = pixel bits of this row
        mov  ah, al
        mov  cl, 8                      ; 8 pixels in the row
.pixel:
        shl  ah, 1                      ; highest bit -> carry flag
        jnc  .skip                      ; bit 0: no pixel
        mov  [es:di], dl                ; bit 1: draw the pixel
.skip:
        inc  di
        dec  cl
        jnz  .pixel
        add  di, SCREEN_WIDTH-8         ; start of the next pixel row
        dec  ch
        jnz  .row

        pop  es
        pop  ds
        pop  di
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        pop  bp
        ret  8

; --------------------------------------------------------------------------
; Procedure : DrawText
; Purpose   : Draw a text that ends with a 0 byte, 8 pixels per letter.
; Inputs    : push x, push y, push colour, push address of the text
;             [bp+10] = x   [bp+8] = y   [bp+6] = colour   [bp+4] = text
; Outputs   : the frame buffer
; Registers : none changed (AX, BX, SI, BP saved and restored)
; Note      : "ret 8" removes the 4 parameter words from the stack.
; --------------------------------------------------------------------------
DrawText:
        push bp
        mov  bp, sp
        push ax
        push bx
        push si

        mov  si, [bp+4]                 ; SI = next letter
        mov  bx, [bp+10]                ; BX = x of the next letter
.next:
        mov  al, [si]
        cmp  al, 0
        je   .done                      ; end of the text
        push bx                         ; DrawChar parameter 1: x
        mov  ax, [bp+8]
        push ax                         ; parameter 2: y
        mov  ax, [bp+6]
        push ax                         ; parameter 3: colour
        mov  al, [si]
        mov  ah, 0
        push ax                         ; parameter 4: character
        call DrawChar
        add  bx, 8                      ; next letter, 8 pixels right
        inc  si
        jmp  .next
.done:
        pop  si
        pop  bx
        pop  ax
        pop  bp
        ret  8

; --------------------------------------------------------------------------
; Procedure : DrawNumber
; Purpose   : Draw a number (up to 999999) with leading zeros.
;             The number is 32 bits = high word : low word, like the score.
;             DIV can only divide a 32 bit number by 10 when the high part
;             is below 10, so it is done in two steps: first the high word
;             / 10 (the remainder goes into DX), then DX:low word / 10. The
;             remainder of the second step is the last digit. The digits come
;             out last digit first, so each remainder is PUSHED on the stack
;             and afterwards POPPED: the first digit comes out first.
; Inputs    : push x, push y, push colour, push high word, push low word,
;             push digits (1 to 6, how many digits are shown)
;             [bp+14] = x   [bp+12] = y   [bp+10] = colour
;             [bp+8] = high word   [bp+6] = low word   [bp+4] = digits
; Outputs   : the frame buffer
; Registers : none changed (AX, BX, CX, DX, SI, DI, BP saved and restored)
; Note      : "ret 12" removes the 6 parameter words from the stack.
; --------------------------------------------------------------------------
DrawNumber:
        push bp
        mov  bp, sp
        push ax
        push bx
        push cx
        push dx
        push si
        push di

        mov  bx, [bp+8]                 ; BX = high word
        mov  cx, [bp+6]                 ; CX = low word
        mov  si, 10                     ; divisor
        mov  di, [bp+4]                 ; DI = digits still to split off
.divide:
        mov  ax, bx
        mov  dx, 0
        div  si                         ; AX = high / 10, DX = remainder
        mov  bx, ax
        mov  ax, cx
        div  si                         ; DX:AX / 10 -> AX, DX = the digit
        mov  cx, ax
        push dx                         ; digit on the stack (last digit first)
        dec  di
        jnz  .divide

        mov  bx, [bp+14]                ; BX = x of the next digit
        mov  di, [bp+4]                 ; DI = digits left to draw
.draw:
        pop  si                         ; the first digit comes out first
        add  si, '0'                    ; digit -> ASCII
        push bx                         ; DrawChar parameter 1: x
        mov  ax, [bp+12]
        push ax                         ; parameter 2: y
        mov  ax, [bp+10]
        push ax                         ; parameter 3: colour
        push si                         ; parameter 4: the digit character
        call DrawChar
        add  bx, 8
        dec  di
        jnz  .draw

        pop  di
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        pop  bp
        ret  12