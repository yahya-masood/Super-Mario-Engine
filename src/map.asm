
DrawTile:
        push bp
        mov  bp, sp
        push ax

        push word [bp+8]                ; DrawPicture parameter 1: x
        push word [bp+6]                ; parameter 2: y
        mov  ax, [bp+4]                 ; AL = tile code
        mov  ah, al
        mov  al, 0                      ; AX = code * 256
        add  ax, tile_graphics
        push ax                         ; parameter 3: picture of this tile
        call DrawPicture

        pop  ax
        pop  bp
        ret  6


DrawPicture:
        push bp
        mov  bp, sp
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        push es

        cld
        mov  si, [bp+4]                 ; SI = the picture

        mov  bx, [bp+8]                 ; BX = x
        mov  dx, TILE_SIZE              ; DX = pixels per row to copy
        cmp  bx, 0
        jge  .right_check
        mov  ax, bx
        neg  ax                         ; AX = pixels cut off on the left
        add  si, ax                     ; start inside the picture row
        mov  dx, TILE_SIZE
        sub  dx, ax                     ; fewer pixels to copy
        mov  bx, 0                      ; draw from the left screen edge
        jmp  .clip_done
.right_check:
        cmp  bx, SCREEN_WIDTH-TILE_SIZE
        jle  .clip_done                 ; fully inside
        mov  dx, SCREEN_WIDTH
        sub  dx, bx                     ; only the pixels left of x = 320
.clip_done:
        cmp  dx, 0
        jle  .done                      ; nothing of the tile is visible

        mov  ax, [bp+6]                 ; AX = y
        mov  di, ax
        mov  cl, 6
        shl  di, cl                     ; DI = y * 64
        mov  ah, al
        mov  al, 0                      ; AX = y * 256
        add  di, ax
        add  di, bx                     ; DI = y*320 + x
        mov  ax, [framebuffer_segment]
        mov  es, ax                     ; ES = frame buffer

        mov  bx, SCREEN_WIDTH
        sub  bx, dx                     ; BX = frame buffer bytes to skip
        mov  ax, TILE_SIZE
        sub  ax, dx                     ; AX = source bytes to skip
        mov  cx, TILE_SIZE
        push cx                         ; row counter on the stack
.row:
        mov  cx, dx
        cmp  cx, TILE_SIZE
        jne  .copy_bytes
        mov  cx, TILE_SIZE/2            ; a whole row: 8 words (faster)
        rep  movsw
        jmp  .row_copied
.copy_bytes:
        rep  movsb                      ; a cut row (screen edge): bytes
.row_copied:
        add  si, ax                     ; next row of the picture
        add  di, bx                     ; next row of the frame buffer
        pop  cx
        dec  cx
        push cx                         ; (PUSH does not change the flags)
        jnz  .row
        pop  cx
.done:
        pop  es
        pop  di
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        pop  bp
        ret  6


DrawDecorations:
        push ax
        push bx
        push si

        mov  si, decor_table
.next:
        mov  ax, [si]                   ; AX = sprite address, 0 = end
        cmp  ax, 0
        je   .done
        mov  bx, [si+2]
        sub  bx, [camera_x]             ; BX = screen x
        cmp  bx, -TILE_SIZE
        jle  .skip                      ; left of the screen
        cmp  bx, SCREEN_WIDTH
        jge  .skip                      ; right of the screen
        push bx                         ; DrawPicture parameter 1: x
        mov  bx, [si+4]
        push bx                         ; parameter 2: y
        push ax                         ; parameter 3: picture address
        call DrawPicture
.skip:
        add  si, 6                      ; next entry (3 words)
        jmp  .next
.done:
        pop  si
        pop  bx
        pop  ax
        ret


DrawMap:
        push bp
        mov  bp, sp
        push ax
        push bx
        push cx
        push dx
        push si
        push di

        mov  ax, 0                      ; fill the visible area BELOW the HUD strip
        push ax                         ; with the sky colour first (one fast
        mov  ax, HUD_HEIGHT             ; FillRect): x = 0, y = 16 (the HUD
        push ax                         ; strip keeps its picture, see DrawHud),
        mov  ax, SCREEN_WIDTH
        push ax                         ; width = 320,
        mov  ax, VISIBLE_HEIGHT-HUD_HEIGHT
        push ax                         ; height = 176,
        mov  al, [tile_colours+TILE_SKY]
        mov  ah, 0
        push ax                         ; colour of the sky tile
        call FillRect                   ; so the sky tiles need no drawing
        call DrawDecorations            ; clouds and bushes, behind the tiles

        mov  ax, [bp+4]                 ; AX = camera_x
        shr  ax, 1                      ; divide by 16 = shift right 4 times
        shr  ax, 1
        shr  ax, 1
        shr  ax, 1                      ; AX = first map column to draw
        mov  si, working_map            ; SI = start of row 0 of the map
        add  si, ax                     ; SI = tile (first column, row 0)
        mov  dx, 0                      ; DX = screen y of the first row
        mov  di, LEVEL_ROWS             ; DI = rows left (12)
.row_loop:
        mov  bx, [bp+4]                 ; BX = camera_x
        and  bx, 15                     ; BX = camera_x mod 16
        neg  bx                         ; BX = screen x of the first tile
        mov  cx, VISIBLE_COLS           ; CX = columns left (20)
        test word [bp+4], 15            ; is camera_x mod 16 not zero?
        jz   .col_loop                  ; zero: 20 columns are enough
        inc  cx                         ; not zero: draw 1 extra column
.col_loop:
        mov  al, [si]                   ; AL = tile code from the map
        mov  ah, 0
        cmp  al, TILE_SKY               ; sky is already drawn: skip it
        je   .next_tile
        push bx                         ; DrawTile parameter 1: x
        push dx                         ; DrawTile parameter 2: y
        push ax                         ; DrawTile parameter 3: tile code
        call DrawTile
.next_tile:
        inc  si                         ; next tile in this map row
        add  bx, TILE_SIZE              ; next screen x (16 pixels right)
        dec  cx
        jnz  .col_loop
        add  si, LEVEL_COLS-VISIBLE_COLS ; go to the same column, next row
        test word [bp+4], 15            ; were 21 columns read?
        jz   .next_row
        dec  si                         ; yes: step back the extra column
.next_row:
        add  dx, TILE_SIZE              ; next screen y (16 pixels down)
        dec  di
        jnz  .row_loop

        pop  di
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        pop  bp
        ret  2


GetTile:
        push bp
        mov  bp, sp
        push bx
        push cx

        mov  ax, [bp+6]                 ; AX = px
        shr  ax, 1                      ; divide by 16 = shift right 4 times
        shr  ax, 1
        shr  ax, 1
        shr  ax, 1                      ; AX = column
        mov  bx, [bp+4]                 ; BX = py
        shr  bx, 1
        shr  bx, 1
        shr  bx, 1
        shr  bx, 1                      ; BX = row

        cmp  ax, LEVEL_COLS             ; column >= 60 ? (unsigned compare)
        jae  .outside
        cmp  bx, LEVEL_ROWS             ; row >= 12 ?
        jae  .outside

        mov  cx, ax                     ; CX = column
        mov  ax, bx                     ; AL = row (0 to 11)
        mov  bl, LEVEL_COLS             ; BL = 60
        mul  bl                         ; AX = row * 60
        add  ax, cx                     ; AX = row*60 + column
        mov  bx, ax                     ; BX = offset into the map
        mov  al, [working_map+bx]       ; AL = tile code
        mov  ah, 0
        jmp  .done

.outside:
        mov  ax, TILE_SKY               ; outside the map counts as sky
.done:
        pop  cx
        pop  bx
        pop  bp
        ret  4


ResetMap:
        push cx
        push si
        push di
        push es                         ; save the caller's ES

        push ds                         ; ES = DS (a segment register cannot
        pop  es                         ; be loaded directly from another)
        cld                             ; direction flag = 0: SI, DI go up
        mov  si, original_map           ; source
        mov  di, working_map            ; destination
        mov  cx, LEVEL_SIZE             ; number of bytes to copy (720)
        rep  movsb                      ; copy CX bytes from [SI] to [ES:DI]

        pop  es                         ; restore the caller's ES
        pop  di
        pop  si
        pop  cx
        ret