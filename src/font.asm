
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


DrawChar2x:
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

        mov  ch, 8                      ; 8 letter rows
.row:
        lodsb                           ; AL = pixel bits of this row
        mov  ah, al
        mov  cl, 8                      ; 8 letter pixels
.pixel:
        shl  ah, 1
        jnc  .skip
        mov  [es:di], dl                ; the 2 x 2 block of this pixel
        mov  [es:di+1], dl
        mov  [es:di+SCREEN_WIDTH], dl
        mov  [es:di+SCREEN_WIDTH+1], dl
.skip:
        add  di, 2
        dec  cl
        jnz  .pixel
        add  di, 2*SCREEN_WIDTH-16      ; start of the next double row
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


DrawTextBig:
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
        push bx                         ; DrawChar2x parameter 1: x
        mov  ax, [bp+8]
        push ax                         ; parameter 2: y
        mov  ax, [bp+6]
        push ax                         ; parameter 3: colour
        mov  al, [si]
        mov  ah, 0
        push ax                         ; parameter 4: character
        call DrawChar2x
        add  bx, 16                     ; next letter, 16 pixels right
        inc  si
        jmp  .next
.done:
        pop  si
        pop  bx
        pop  ax
        pop  bp
        ret  8