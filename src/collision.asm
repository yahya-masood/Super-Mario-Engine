
GetHeroHeight:
        mov  ax, SMALL_HEIGHT
        cmp  byte [form], FORM_SMALL
        je   .done
        mov  ax, SUPER_HEIGHT
.done:
        ret


UpdateHeroBox:
        push ax
        push bx

        mov  ax, [hero_x]               ; world x of the sprite's left edge
        add  ax, HITBOX_OFFSET_X        ; hitbox starts 2 pixels further right
        mov  [hero_box_left], ax
        add  ax, HITBOX_WIDTH-1         ; last pixel column of the hitbox
        mov  [hero_box_right], ax

        mov  ax, [hero_y]               ; 8.8 value: whole pixels are in AH
        mov  al, ah
        mov  ah, 0                      ; AX = whole pixels of y
        mov  [hero_box_top], ax
        mov  bx, ax                     ; BX = top
        call GetHeroHeight              ; AX = height
        add  ax, bx                     ; top + height
        dec  ax                         ; last pixel row = top + height - 1
        mov  [hero_box_bottom], ax

        pop  bx
        pop  ax
        ret


SaveHeroFeet:
        push ax
        push bx

        call GetHeroHeight              ; AX = height
        mov  bx, ax
        mov  ah, bl                     ; AX = height * 256 (8.8 value)
        mov  al, 0
        add  ax, [hero_y]               ; + top = feet position, 8.8
        mov  [hero_prev_feet_y], ax

        pop  bx
        pop  ax
        ret


TileInRange:
        push bp
        mov  bp, sp
        push bx

        mov  ax, [bp+10]
        push ax                         ; GetTile parameter 1: px
        mov  ax, [bp+8]
        push ax                         ; GetTile parameter 2: py
        call GetTile                    ; AX = tile code
        mov  bx, 0                      ; BX = result, assume "no"
        cmp  ax, [bp+6]                 ; tile code < low ?
        jb   .done
        cmp  ax, [bp+4]                 ; tile code > high ?
        ja   .done
        mov  bx, 1                      ; inside the range
.done:
        mov  ax, bx

        pop  bx
        pop  bp
        ret  8


ColumnHasTile:
        push bp
        mov  bp, sp

        mov  ax, [bp+8]                 ; ---- point 1: top row
        push ax
        mov  ax, [hero_box_top]
        push ax
        mov  ax, [bp+6]
        push ax
        mov  ax, [bp+4]
        push ax
        call TileInRange
        cmp  ax, 0
        jne  .done

        mov  ax, [bp+8]                 ; ---- point 2: middle row
        push ax
        mov  ax, [hero_box_top]
        add  ax, [hero_box_bottom]
        shr  ax, 1                      ; (top + bottom) / 2
        push ax
        mov  ax, [bp+6]
        push ax
        mov  ax, [bp+4]
        push ax
        call TileInRange
        cmp  ax, 0
        jne  .done

        mov  ax, [bp+8]                 ; ---- point 3: bottom row
        push ax
        mov  ax, [hero_box_bottom]
        push ax
        mov  ax, [bp+6]
        push ax
        mov  ax, [bp+4]
        push ax
        call TileInRange
.done:
        pop  bp
        ret  6


RowHasTile:
        push bp
        mov  bp, sp

        mov  ax, [hero_box_left]        ; ---- point 1: left edge
        push ax
        mov  ax, [bp+8]
        push ax
        mov  ax, [bp+6]
        push ax
        mov  ax, [bp+4]
        push ax
        call TileInRange
        cmp  ax, 0
        jne  .done

        mov  ax, [hero_box_right]       ; ---- point 2: right edge
        push ax
        mov  ax, [bp+8]
        push ax
        mov  ax, [bp+6]
        push ax
        mov  ax, [bp+4]
        push ax
        call TileInRange
.done:
        pop  bp
        ret  6


ResolveHeroX:
        push ax

        call UpdateHeroBox
        cmp  word [hero_vx], 0
        je   .done                      ; not moving sideways: nothing to do
        jl   .moving_left

        mov  ax, [hero_box_right]       ; ---- moving right
        push ax
        mov  ax, TILE_GROUND
        push ax
        mov  ax, TILE_STAIR
        push ax
        call ColumnHasTile
        cmp  ax, 0
        je   .done                      ; free: no wall
        mov  ax, [hero_box_right]
        and  ax, 0FFF0h                 ; left edge of the wall tile
        sub  ax, HITBOX_OFFSET_X+HITBOX_WIDTH ; sprite x so that box right =
        mov  [hero_x], ax               ; wall - 1
        jmp  .stop

.moving_left:
        mov  ax, [hero_box_left]        ; ---- moving left
        push ax
        mov  ax, TILE_GROUND
        push ax
        mov  ax, TILE_STAIR
        push ax
        call ColumnHasTile
        cmp  ax, 0
        je   .done
        mov  ax, [hero_box_left]
        and  ax, 0FFF0h                 ; left edge of the wall tile
        add  ax, TILE_SIZE              ; its right edge
        sub  ax, HITBOX_OFFSET_X        ; sprite x so that box left = that edge
        mov  [hero_x], ax

.stop:
        mov  byte [hero_x_frac], 0
        mov  word [hero_vx], 0
.done:
        pop  ax
        ret


ResolveHeroY:
        push ax
        push bx

        call UpdateHeroBox
        mov  byte [on_ground], 0
        mov  byte [head_hit], 0
        cmp  word [hero_vy], 0
        jl   .rising

        mov  bx, [hero_box_bottom]      ; ---- falling or standing
        inc  bx                         ; BX = first pixel row below his feet
        push bx
        mov  ax, TILE_GROUND
        push ax
        mov  ax, TILE_STAIR
        push ax
        call RowHasTile
        cmp  ax, 0
        je   .done                      ; nothing solid below: in the air
        and  bx, 0FFF0h                 ; BX = top edge of the tile below
        call GetHeroHeight              ; AX = height
        sub  bx, ax                     ; BX = new top of Mario
        mov  ah, bl                     ; hero_y = whole pixels in the high byte
        mov  al, 0
        mov  [hero_y], ax
        mov  word [hero_vy], 0
        mov  byte [on_ground], 1
        mov  byte [stomp_chain], 0      ; landing ends the stomp chain
        jmp  .done

.rising:
        mov  ax, [hero_box_top]         ; ---- moving up
        push ax
        mov  ax, TILE_GROUND
        push ax
        mov  ax, TILE_STAIR
        push ax
        call RowHasTile
        cmp  ax, 0
        je   .done                      ; nothing solid at his head
        mov  byte [head_hit], 1         ; report the head hit
        mov  ax, [hero_box_left]
        add  ax, [hero_box_right]
        shr  ax, 1                      ; horizontal centre of the head
        mov  [head_hit_x], ax
        mov  ax, [hero_box_top]
        mov  [head_hit_y], ax           ; a pixel row inside the tile he hit
        and  ax, 0FFF0h                 ; top edge of that tile
        add  ax, TILE_SIZE              ; its bottom edge
        mov  ah, al                     ; hero_y = whole pixels in the high byte
        mov  al, 0
        mov  [hero_y], ax
        mov  word [hero_vy], 0          ; he starts falling

.done:
        call UpdateHeroBox              ; hitbox of the final position
        pop  bx
        pop  ax
        ret


CheckHeroPit:
        mov  ax, 0
        cmp  byte [hero_y+1], PIT_Y     ; whole pixels of y >= 192 ?
        jb   .done
        mov  ax, 1
.done:
        ret


CheckHeroFlag:
        call UpdateHeroBox

        mov  ax, [hero_box_left]        ; left edge of the hitbox
        push ax
        mov  ax, TILE_FLAG
        push ax                         ; low  = TILE_FLAG (pole)
        mov  ax, TILE_FLAG_TOP
        push ax                         ; high = TILE_FLAG_TOP (pole with flag)
        call ColumnHasTile
        cmp  ax, 0
        jne  .touching

        mov  ax, [hero_box_right]       ; right edge of the hitbox
        push ax
        mov  ax, TILE_FLAG
        push ax
        mov  ax, TILE_FLAG_TOP
        push ax
        call ColumnHasTile
        cmp  ax, 0
        je   .done                      ; AX = 0: not touching
.touching:
        mov  ax, [hero_box_bottom]
        shr  ax, 1                      ; divide by 16 (4 shifts): map row
        shr  ax, 1
        shr  ax, 1
        shr  ax, 1
.done:
        ret


RectOverlap:
        push bp
        mov  bp, sp
        push bx

        mov  ax, [bp+18]                ; x1
        mov  bx, [bp+10]
        add  bx, [bp+6]                 ; x2 + w2
        cmp  ax, bx
        jge  .no                        ; x1 >= x2+w2: 1 is right of 2

        mov  ax, [bp+10]                ; x2
        mov  bx, [bp+18]
        add  bx, [bp+14]                ; x1 + w1
        cmp  ax, bx
        jge  .no                        ; x2 >= x1+w1: 2 is right of 1

        mov  ax, [bp+16]                ; y1
        mov  bx, [bp+8]
        add  bx, [bp+4]                 ; y2 + h2
        cmp  ax, bx
        jge  .no                        ; 1 is below 2

        mov  ax, [bp+8]                 ; y2
        mov  bx, [bp+16]
        add  bx, [bp+12]                ; y1 + h1
        cmp  ax, bx
        jge  .no                        ; 2 is below 1

        mov  ax, 1                      ; all four tests passed: overlap
        jmp  .done
.no:
        mov  ax, 0
.done:
        pop  bx
        pop  bp
        ret  16


StompOrHurt:
        push bp
        mov  bp, sp
        push bx

        mov  ax, 0                      ; assume: hurt
        cmp  word [hero_vy], 0
        jle  .done                      ; not moving down: hurt

        mov  bx, [hero_prev_feet_y]     ; 8.8: whole pixels are in BH
        mov  bl, bh
        mov  bh, 0                      ; BX = previous feet, whole pixels
        mov  ax, [bp+4]                 ; enemy top
        add  ax, TILE_SIZE/2            ; boundary of the enemy's upper half
        cmp  bx, ax
        jg   .hurt_now                  ; feet were lower than that: hurt
        mov  ax, 1                      ; stomp
        jmp  .done
.hurt_now:
        mov  ax, 0
.done:
        pop  bx
        pop  bp
        ret  2