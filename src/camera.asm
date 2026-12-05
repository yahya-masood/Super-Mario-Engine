
ResetCamera:
        mov  word [camera_x], 0         ; left edge of the screen = world x 0
        ret


UpdateCamera:
        push bp
        mov  bp, sp
        push ax
        push bx

        mov  bx, [bp+4]                 ; BX = Mario's world x
        mov  ax, bx
        sub  ax, [camera_x]             ; AX = screen_x (can be negative)
        cmp  ax, CAMERA_FOLLOW_X        ; screen_x > 160 ? (signed compare)
        jle  .done                      ; no: the camera stays

        mov  ax, bx
        sub  ax, CAMERA_FOLLOW_X        ; AX = new_camera = world_x - 160
        cmp  ax, CAMERA_MAX             ; new_camera > 640 ? (unsigned)
        jbe  .not_too_far
        mov  ax, CAMERA_MAX             ; yes: stop at the last camera position
.not_too_far:
        cmp  ax, [camera_x]             ; new_camera > camera_x ?
        jbe  .done                      ; no: never move the camera left
        mov  [camera_x], ax             ; yes: the camera follows Mario

.done:
        pop  bx
        pop  ax
        pop  bp
        ret  2


KeepInsideLeftEdge:
        push bp
        mov  bp, sp

        mov  ax, [bp+4]                 ; AX = Mario's world x
        cmp  ax, [camera_x]             ; Mario left of the screen edge?
        jae  .done                      ; no: keep his x
        mov  ax, [camera_x]             ; yes: put him at the edge

.done:
        pop  bp
        ret  2


WorldToScreenX:
        push bp
        mov  bp, sp

        mov  ax, [bp+4]                 ; AX = world x
        sub  ax, [camera_x]             ; AX = screen_x
        mov  dx, 0                      ; assume: not visible
        cmp  ax, -TILE_SIZE             ; screen_x <= -16 ? (signed compare)
        jle  .done                      ; yes: completely off the left side
        cmp  ax, SCREEN_WIDTH           ; screen_x >= 320 ?
        jge  .done                      ; yes: completely off the right side
        mov  dx, 1                      ; visible

.done:
        pop  bp
        ret  2