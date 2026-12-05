

ResetEnemies:
        push ax
        push cx
        push si
        push di

        mov  si, enemy_table            ; SI = first record
        mov  cx, MAX_ENEMIES
.clear:
        mov  byte [si+ENEMY_TYPE], ENEMY_NONE   ; empty slot
        add  si, ENEMY_RECORD_SIZE      ; next record
        dec  cx
        jnz  .clear

        mov  si, enemy_table            ; SI = record to fill
        mov  di, enemy_start_table      ; DI = entry (type word, x word)
        mov  cx, ENEMY_START_COUNT
.fill:
        mov  ax, [di]                   ; type
        mov  [si+ENEMY_TYPE], al
        mov  byte [si+ENEMY_STATE], ENEMY_STATE_WAITING
        mov  ax, [di+2]                 ; world x
        mov  [si+ENEMY_X], ax
        mov  byte [si+ENEMY_XFRAC], 0
        mov  byte [si+ENEMY_DIR], FACING_LEFT
        mov  word [si+ENEMY_Y], ENEMY_START_Y*256
        mov  word [si+ENEMY_TIMER], 0
        mov  word [si+ENEMY_SPEED], SPEED_GOOMBA
        cmp  byte [si+ENEMY_TYPE], ENEMY_GOOMBA
        je   .speed_done
        mov  word [si+ENEMY_SPEED], SPEED_KOOPA ; a Koopa is faster
.speed_done:
        add  si, ENEMY_RECORD_SIZE
        add  di, 4                      ; next start entry (2 words)
        dec  cx
        jnz  .fill

        pop  di
        pop  si
        pop  cx
        pop  ax
        ret


IsSolidPoint:
        push bp
        mov  bp, sp

        mov  ax, [bp+6]
        push ax                         ; px
        mov  ax, [bp+4]
        push ax                         ; py
        mov  ax, TILE_GROUND
        push ax                         ; low
        mov  ax, TILE_STAIR
        push ax                         ; high
        call TileInRange

        pop  bp
        ret  4


EnemyLeadingX:
        push bp
        mov  bp, sp
        push bx

        mov  bx, [bp+4]
        mov  ax, [bx+ENEMY_X]
        cmp  byte [bx+ENEMY_DIR], FACING_RIGHT
        jne  .done                      ; looking left: the front is x
        add  ax, TILE_SIZE-1            ; looking right: x + 15
.done:
        pop  bx
        pop  bp
        ret  2


EnemyGroundAtX:
        push bp
        mov  bp, sp
        push bx

        mov  bx, [bp+6]
        mov  ax, [bp+4]
        push ax                         ; px
        mov  ax, [bx+ENEMY_Y]           ; 8.8: whole pixels are in AH
        mov  al, ah
        mov  ah, 0                      ; AX = whole y
        add  ax, TILE_SIZE              ; first pixel row below the feet
        push ax                         ; py
        call IsSolidPoint

        pop  bx
        pop  bp
        ret  4


EnemyWallAhead:
        push bp
        mov  bp, sp
        push bx

        mov  bx, [bp+4]
        push bx
        call EnemyLeadingX              ; AX = x of the front pixel
        push ax                         ; px
        mov  ax, [bx+ENEMY_Y]
        mov  al, ah
        mov  ah, 0                      ; AX = whole y
        add  ax, TILE_SIZE/2            ; half way up the body
        push ax                         ; py
        call IsSolidPoint

        pop  bx
        pop  bp
        ret  2


EnemyGroundAhead:
        push bp
        mov  bp, sp
        push bx

        mov  bx, [bp+4]
        push bx
        call EnemyLeadingX              ; AX = x of the front pixel
        push bx                         ; record
        push ax                         ; px
        call EnemyGroundAtX

        pop  bx
        pop  bp
        ret  2


MoveEnemyX:
        push bp
        mov  bp, sp
        push ax
        push bx
        push dx

        mov  bx, [bp+6]                 ; BX = record
        mov  al, [bx+ENEMY_DIR]
        xor  al, [bp+4]                 ; back = 1 turns the direction round
        mov  dx, [bx+ENEMY_SPEED]       ; DL = fraction, DH = whole part
        cmp  al, FACING_RIGHT
        jne  .left
        add  [bx+ENEMY_XFRAC], dl       ; fraction + fraction (may carry)
        mov  dl, dh
        mov  dh, 0                      ; DX = whole part of the speed
        adc  [bx+ENEMY_X], dx           ; x + whole part + carry
        jmp  .done
.left:
        sub  [bx+ENEMY_XFRAC], dl       ; fraction - fraction (may borrow)
        mov  dl, dh
        mov  dh, 0
        sbb  [bx+ENEMY_X], dx           ; x - whole part - borrow
.done:
        pop  dx
        pop  bx
        pop  ax
        pop  bp
        ret  4


EnemyFalls:
        push bp
        mov  bp, sp
        push bx
        push cx

        mov  bx, [bp+4]
        mov  cx, [bx+ENEMY_X]
        add  cx, TILE_SIZE/2            ; CX = x of the middle of the enemy
        push bx
        push cx
        call EnemyGroundAtX             ; ground below?
        cmp  ax, 0
        jne  .land                      ; yes: stand
        add  word [bx+ENEMY_Y], ENEMY_FALL_SPEED*256 ; no: fall
        push bx
        push cx
        call EnemyGroundAtX             ; ground below after the fall?
        cmp  ax, 0
        je   .air                       ; still nothing: in the air
.land:
        mov  ax, [bx+ENEMY_Y]
        mov  al, ah
        mov  ah, 0                      ; AX = whole y
        add  ax, TILE_SIZE              ; the pixel row below the feet
        and  ax, 0FFF0h                 ; top edge of that tile
        sub  ax, TILE_SIZE              ; enemy top = tile top - 16
        mov  ah, al                     ; y = whole pixels in the high byte
        mov  al, 0
        mov  [bx+ENEMY_Y], ax
        mov  ax, 1
        jmp  .done
.air:
        mov  ax, 0
.done:
        pop  cx
        pop  bx
        pop  bp
        ret  2


EnemyHitsEnemy:
        push bp
        mov  bp, sp
        push bx
        push cx
        push si
        push di

        mov  si, [bp+4]                 ; SI = this enemy
        mov  di, enemy_table            ; DI = the other enemy
        mov  cx, MAX_ENEMIES
.next:
        cmp  di, si
        je   .skip                      ; not itself
        cmp  byte [di+ENEMY_TYPE], ENEMY_NONE
        je   .skip
        cmp  byte [di+ENEMY_STATE], ENEMY_STATE_WALKING
        je   .check
        cmp  byte [di+ENEMY_STATE], ENEMY_STATE_SHELL_STILL
        jne  .skip
.check:
        mov  ax, [si+ENEMY_X]           ; rectangle 1: this enemy
        push ax
        mov  bx, [si+ENEMY_Y]
        mov  bl, bh
        mov  bh, 0                      ; whole y
        push bx
        mov  ax, TILE_SIZE
        push ax                         ; width
        push ax                         ; height
        mov  ax, [di+ENEMY_X]           ; rectangle 2: the other enemy
        push ax
        mov  bx, [di+ENEMY_Y]
        mov  bl, bh
        mov  bh, 0
        push bx
        mov  ax, TILE_SIZE
        push ax
        push ax
        call RectOverlap
        cmp  ax, 0
        jne  .done                      ; AX = 1: overlap
.skip:
        add  di, ENEMY_RECORD_SIZE
        dec  cx
        jnz  .next
        mov  ax, 0                      ; no overlap with any
.done:
        pop  di
        pop  si
        pop  cx
        pop  bx
        pop  bp
        ret  2



StepEnemy:
        push bp
        mov  bp, sp
        push ax
        push bx

        mov  bx, [bp+8]                 ; BX = record
        push bx
        mov  ax, 0
        push ax                         ; back = 0: forward
        call MoveEnemyX

        push bx
        call EnemyWallAhead
        cmp  ax, 0
        jne  .turn                      ; wall in front

        cmp  word [bp+6], 0
        je   .no_edge_check
        push bx
        call EnemyGroundAhead
        cmp  ax, 0
        je   .turn                      ; no ground ahead: platform edge
.no_edge_check:

        cmp  word [bp+4], 0
        je   .done
        push bx
        call EnemyHitsEnemy
        cmp  ax, 0
        je   .done                      ; free way: keep the step
.turn:
        push bx
        mov  ax, 1
        push ax                         ; back = 1: undo the step
        call MoveEnemyX
        xor  byte [bx+ENEMY_DIR], 1     ; turn round (0 <-> 1)
.done:
        pop  bx
        pop  ax
        pop  bp
        ret  6


ShellKills:
        push bp
        mov  bp, sp
        push ax
        push bx
        push cx
        push si
        push di

        mov  si, [bp+4]                 ; SI = the shell
        mov  di, enemy_table            ; DI = the possible victim
        mov  cx, MAX_ENEMIES
.next:
        cmp  di, si
        je   .skip
        cmp  byte [di+ENEMY_TYPE], ENEMY_NONE
        je   .skip
        cmp  byte [di+ENEMY_STATE], ENEMY_STATE_WALKING
        jne  .skip
        mov  ax, [si+ENEMY_X]           ; rectangle 1: the shell
        push ax
        mov  bx, [si+ENEMY_Y]
        mov  bl, bh
        mov  bh, 0
        push bx
        mov  ax, TILE_SIZE
        push ax
        push ax
        mov  ax, [di+ENEMY_X]           ; rectangle 2: the victim
        push ax
        mov  bx, [di+ENEMY_Y]
        mov  bl, bh
        mov  bh, 0
        push bx
        mov  ax, TILE_SIZE
        push ax
        push ax
        call RectOverlap
        cmp  ax, 0
        je   .skip
        mov  byte [di+ENEMY_TYPE], ENEMY_NONE   ; the victim is gone
        mov  ax, 500
        push ax
        call AddScore                   ; +500 for every enemy
.skip:
        add  di, ENEMY_RECORD_SIZE
        dec  cx
        jnz  .next

        pop  di
        pop  si
        pop  cx
        pop  bx
        pop  ax
        pop  bp
        ret  2


UpdateOneEnemy:
        push bp
        mov  bp, sp
        push ax
        push bx
        push dx

        mov  bx, [bp+4]                 ; BX = record
        mov  ax, [bx+ENEMY_X]
        push ax
        call WorldToScreenX             ; AX = screen x (Module 6)
        cmp  ax, -2*TILE_SIZE           ; more than 32 pixels left of screen?
        jl   .remove
        cmp  byte [bx+ENEMY_Y+1], VISIBLE_HEIGHT ; fallen below the map?
        jae  .remove

        mov  dl, [bx+ENEMY_STATE]
        cmp  dl, ENEMY_STATE_WAITING
        jne  .not_waiting
        cmp  ax, SCREEN_WIDTH+TILE_SIZE ; still far to the right?
        jge  .done                      ; yes: keep waiting
        mov  byte [bx+ENEMY_STATE], ENEMY_STATE_WALKING
        jmp  .done

.not_waiting:
        cmp  dl, ENEMY_STATE_WALKING
        je   .walking
        cmp  dl, ENEMY_STATE_FLAT
        je   .flat
        cmp  dl, ENEMY_STATE_SHELL_STILL
        je   .shell_still

; ---- sliding shell -------------------------------------------------------
        cmp  word [bx+ENEMY_TIMER], 0
        je   .slide_move
        dec  word [bx+ENEMY_TIMER]      ; grace time counts down
.slide_move:
        push bx
        call EnemyFalls
        cmp  ax, 0
        je   .slide_kill                ; in the air: no sideways move
        push bx                         ; step: record,
        mov  ax, 0
        push ax                         ;       edge_check = 0,
        push ax                         ;       others_check = 0
        call StepEnemy                  ; (a wall makes it bounce)
.slide_kill:
        push bx
        call ShellKills
        jmp  .done

; ---- walking Goomba or Koopa --------------------------------------------
.walking:
        push bx
        call EnemyFalls
        cmp  ax, 0
        je   .done                      ; in the air: it falls, no walking
        mov  ax, 0                      ; edge_check: 0 for a Goomba
        cmp  byte [bx+ENEMY_TYPE], ENEMY_KOOPA
        jne  .goomba_step
        mov  ax, 1                      ; a Koopa checks for the platform edge
.goomba_step:
        push bx
        push ax                         ; edge_check
        mov  ax, 1
        push ax                         ; others_check = 1
        call StepEnemy
        jmp  .done

; ---- flat Goomba ---------------------------------------------------------
.flat:
        dec  word [bx+ENEMY_TIMER]
        jnz  .done                      ; time is not over
        jmp  .remove

; ---- stationary shell ----------------------------------------------------
.shell_still:
        push bx
        call EnemyFalls
        cmp  word [bx+ENEMY_TIMER], 0
        je   .done
        dec  word [bx+ENEMY_TIMER]      ; grace time counts down
        jmp  .done

.remove:
        mov  byte [bx+ENEMY_TYPE], ENEMY_NONE
.done:
        pop  dx
        pop  bx
        pop  ax
        pop  bp
        ret  2


UpdateEnemies:
        push cx
        push si

        mov  si, enemy_table
        mov  cx, MAX_ENEMIES
.next:
        cmp  byte [si+ENEMY_TYPE], ENEMY_NONE
        je   .skip
        push si
        call UpdateOneEnemy
.skip:
        add  si, ENEMY_RECORD_SIZE
        dec  cx
        jnz  .next

        pop  si
        pop  cx
        ret


StompScore:
        push ax
        push bx

        mov  bl, [stomp_chain]
        mov  bh, 0                      ; BX = number of the stomp (0 = first)
        cmp  bx, STOMP_CHAIN_MAX
        jae  .extra_life
        shl  bx, 1                      ; word table: index * 2
        mov  ax, [stomp_points+bx]
        push ax
        call AddScore
        jmp  .count
.extra_life:
        cmp  byte [lives], MAX_LIVES
        jae  .count
        inc  byte [lives]               ; 1-UP
.count:
        cmp  byte [stomp_chain], STOMP_CHAIN_MAX
        jae  .done
        inc  byte [stomp_chain]
.done:
        pop  bx
        pop  ax
        ret


BounceHero:
        mov  word [hero_vy], PHYS_STOMP_BOUNCE
        cmp  byte [key_table+KEY_SPACE], 0
        je   .done
        mov  word [hero_vy], PHYS_STOMP_BOUNCE_HELD
.done:
        mov  byte [on_ground], 0
        ret


HurtHero:
        cmp  word [invuln_timer], 0
        jne  .done                      ; invulnerable: no effect
        cmp  byte [hp], HP_SUPER
        jne  .dies
        mov  byte [form], FORM_SMALL    ; becomes Small
        mov  byte [hp], HP_SMALL
        add  word [hero_y], (SUPER_HEIGHT-SMALL_HEIGHT)*256 ; feet stay fixed
        mov  word [invuln_timer], INVULN_TICKS
        jmp  .done
.dies:
        mov  byte [hp], 0               ; dead
.done:
        ret


HeroTouchesEnemy:
        push bp
        mov  bp, sp
        push ax
        push bx
        push dx

        mov  bx, [bp+4]                 ; BX = record
        cmp  byte [bx+ENEMY_STATE], ENEMY_STATE_SHELL_STILL
        jne  .not_still

        mov  ax, 400                    ; ---- kick a stationary shell
        push ax
        call AddScore
        mov  ax, [hero_box_left]
        add  ax, [hero_box_right]
        shr  ax, 1                      ; AX = middle of Mario
        mov  dx, [bx+ENEMY_X]
        add  dx, TILE_SIZE/2            ; DX = middle of the shell
        mov  byte [bx+ENEMY_DIR], FACING_RIGHT  ; Mario left of it: go right
        cmp  ax, dx
        jb   .kick_dir_done
        mov  byte [bx+ENEMY_DIR], FACING_LEFT   ; Mario right of it: go left
.kick_dir_done:
        mov  byte [bx+ENEMY_STATE], ENEMY_STATE_SHELL_SLIDE
        mov  word [bx+ENEMY_SPEED], SPEED_SHELL
        mov  word [bx+ENEMY_TIMER], KICK_GRACE_FRAMES
        jmp  .done

.not_still:
        mov  ax, [bx+ENEMY_Y]           ; the enemy's top, whole pixels
        mov  al, ah
        mov  ah, 0
        push ax
        call StompOrHurt                ; Module 10: AX = 1 stomp, 0 hurt
        cmp  ax, 0
        je   .hurt

        cmp  byte [bx+ENEMY_STATE], ENEMY_STATE_SHELL_SLIDE
        je   .stop_shell
        cmp  byte [bx+ENEMY_TYPE], ENEMY_GOOMBA
        je   .flatten
        mov  byte [bx+ENEMY_STATE], ENEMY_STATE_SHELL_STILL ; Koopa -> shell
        mov  word [bx+ENEMY_TIMER], KICK_GRACE_FRAMES
        jmp  .scored
.flatten:
        mov  byte [bx+ENEMY_STATE], ENEMY_STATE_FLAT
        mov  word [bx+ENEMY_TIMER], FLAT_GOOMBA_TICKS
        jmp  .scored
.stop_shell:
        mov  byte [bx+ENEMY_STATE], ENEMY_STATE_SHELL_STILL
        mov  word [bx+ENEMY_TIMER], KICK_GRACE_FRAMES
.scored:
        call StompScore                 ; chain points (or 1-UP)
        call BounceHero
        jmp  .done

.hurt:
        call HurtHero

.done:
        pop  dx
        pop  bx
        pop  ax
        pop  bp
        ret  2


ResolveHeroEnemies:
        push ax
        push bx
        push cx
        push si

        mov  si, enemy_table
        mov  cx, MAX_ENEMIES
.next:
        cmp  byte [si+ENEMY_TYPE], ENEMY_NONE
        je   .skip
        cmp  byte [si+ENEMY_STATE], ENEMY_STATE_WAITING
        je   .skip
        cmp  byte [si+ENEMY_STATE], ENEMY_STATE_FLAT
        je   .skip
        cmp  word [si+ENEMY_TIMER], 0
        jne  .skip                      ; grace time: ignores Mario

        mov  ax, [hero_box_left]        ; rectangle 1: Mario's hitbox
        push ax
        mov  ax, [hero_box_top]
        push ax
        mov  ax, HITBOX_WIDTH
        push ax
        mov  ax, [hero_box_bottom]
        sub  ax, [hero_box_top]
        inc  ax                         ; height = bottom - top + 1
        push ax
        mov  ax, [si+ENEMY_X]           ; rectangle 2: the enemy
        push ax
        mov  bx, [si+ENEMY_Y]
        mov  bl, bh
        mov  bh, 0
        push bx
        mov  ax, TILE_SIZE
        push ax
        push ax
        call RectOverlap
        cmp  ax, 0
        je   .skip
        push si
        call HeroTouchesEnemy
.skip:
        add  si, ENEMY_RECORD_SIZE
        dec  cx
        jnz  .next

        pop  si
        pop  cx
        pop  bx
        pop  ax
        ret


UpdateInvulnerability:
        cmp  word [invuln_timer], 0
        je   .done
        dec  word [invuln_timer]
.done:
        ret


DrawEnemies:
        push ax
        push bx
        push cx
        push dx
        push si

        mov  si, enemy_table
        mov  cx, MAX_ENEMIES
.next:
        cmp  byte [si+ENEMY_TYPE], ENEMY_NONE
        je   .skip
        mov  ax, [si+ENEMY_X]
        push ax
        call WorldToScreenX             ; AX = screen x, DX = 1 if visible
        cmp  dx, 0
        je   .skip
        push ax                         ; DrawSprite parameter 1: x
        mov  bx, [si+ENEMY_Y]
        mov  bl, bh
        mov  bh, 0
        push bx                         ; parameter 2: y

        mov  bx, sprite_goomba_walk     ; choose the sprite
        cmp  byte [si+ENEMY_TYPE], ENEMY_KOOPA
        je   .koopa
        cmp  byte [si+ENEMY_STATE], ENEMY_STATE_FLAT
        jne  .have_sprite
        mov  bx, sprite_goomba_flat
        jmp  .have_sprite
.koopa:
        mov  bx, sprite_koopa
        cmp  byte [si+ENEMY_STATE], ENEMY_STATE_SHELL_STILL
        je   .shell
        cmp  byte [si+ENEMY_STATE], ENEMY_STATE_SHELL_SLIDE
        jne  .have_sprite
.shell:
        mov  bx, sprite_shell
.have_sprite:
        push bx                         ; parameter 3: sprite address
        mov  ax, 0                      ; flags: facing right
        cmp  byte [si+ENEMY_DIR], FACING_LEFT
        jne  .flags_ready
        mov  ax, SPRITE_MIRROR          ; facing left: mirrored
.flags_ready:
        push ax                         ; parameter 4: flags
        call DrawSprite
.skip:
        add  si, ENEMY_RECORD_SIZE
        dec  cx
        jnz  .next

        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        ret