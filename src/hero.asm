UpdateHero:
        call SaveHeroFeet
        call UpdateHeroSpeedX
        call UpdateHeroSpeedY
        call MoveHeroX
        call ResolveHeroX
        call MoveHeroY
        call ResolveHeroY
        call UpdateHeroPose
        ret

UpdateHeroSpeedX:
        push ax
        push bx

        mov  ax, [hero_vx]
        mov  bx, PHYS_MAX_WALK
        cmp  byte [key_table+KEY_LSHIFT], 0
        je   .limit_ready
        mov  bx, PHYS_MAX_RUN
.limit_ready:

        cmp  byte [key_table+KEY_RIGHT], 0
        je   .right_not_held
        cmp  byte [key_table+KEY_LEFT], 0
        je   .go_right
        jmp  .friction
.right_not_held:
        cmp  byte [key_table+KEY_LEFT], 0
        jne  .go_left

.friction:
        cmp  ax, 0
        jg   .friction_right
        jl   .friction_left
        jmp  .store
.friction_right:
        cmp  ax, PHYS_FRICTION
        jbe  .stop
        sub  ax, PHYS_FRICTION
        jmp  .store
.friction_left:
        neg  ax
        cmp  ax, PHYS_FRICTION
        jbe  .stop
        sub  ax, PHYS_FRICTION
        neg  ax
        jmp  .store
.stop:
        mov  ax, 0
        jmp  .store

.go_right:
        mov  byte [hero_facing], FACING_RIGHT
        cmp  ax, 0
        jl   .brake_right
        add  ax, PHYS_WALK_ACCEL
        jmp  .cap_right
.brake_right:
        add  ax, PHYS_BRAKE
.cap_right:
        cmp  ax, bx
        jle  .store
        mov  ax, bx
        jmp  .store

.go_left:
        mov  byte [hero_facing], FACING_LEFT
        cmp  ax, 0
        jg   .brake_left
        sub  ax, PHYS_WALK_ACCEL
        jmp  .cap_left
.brake_left:
        sub  ax, PHYS_BRAKE
.cap_left:
        neg  bx
        cmp  ax, bx
        jge  .store
        mov  ax, bx

.store:
        mov  [hero_vx], ax

        pop  bx
        pop  ax
        ret

UpdateHeroSpeedY:
        add  word [hero_vy], PHYS_GRAVITY
        cmp  word [hero_vy], PHYS_MAX_FALL
        jle  .gravity_done
        mov  word [hero_vy], PHYS_MAX_FALL
.gravity_done:

        cmp  byte [key_table+KEY_SPACE], 0
        jne  .space_down
        mov  byte [space_was_down], 0
        jmp  .jump_done
.space_down:
        cmp  byte [space_was_down], 0
        jne  .jump_done
        mov  byte [space_was_down], 1
        cmp  byte [on_ground], 0
        je   .jump_done
        mov  word [hero_vy], PHYS_JUMP_START
        mov  byte [on_ground], 0
.jump_done:

        cmp  byte [key_table+KEY_SPACE], 0
        jne  .done
        cmp  word [hero_vy], PHYS_JUMP_CUTOFF
        jge  .done
        mov  word [hero_vy], PHYS_JUMP_CUTOFF
.done:
        ret

MoveHeroX:
        push ax

        mov  ax, [hero_vx]
        add  [hero_x_frac], al
        mov  al, ah
        cbw
        adc  [hero_x], ax

        test word [hero_x], 8000h
        jz   .check_right
        mov  word [hero_x], 0
        mov  byte [hero_x_frac], 0
        mov  word [hero_vx], 0
        jmp  .done
.check_right:
        cmp  word [hero_x], LEVEL_WIDTH_PX-TILE_SIZE
        jb   .done
        mov  word [hero_x], LEVEL_WIDTH_PX-TILE_SIZE
        mov  byte [hero_x_frac], 0
        mov  word [hero_vx], 0
.done:
        pop  ax
        ret

MoveHeroY:
        push ax

        mov  ax, [hero_vy]
        add  [hero_y], ax

        pop  ax
        ret

UpdateHeroPose:
        cmp  byte [on_ground], 0
        je   .in_air
        cmp  word [hero_vx], 0
        jne  .running
        mov  byte [hero_pose], POSE_STAND
        ret
.running:
        mov  byte [hero_pose], POSE_RUN
        ret
.in_air:
        mov  byte [hero_pose], POSE_JUMP
        ret