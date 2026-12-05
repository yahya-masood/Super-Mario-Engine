

; ---- Constants used only in this file ------------------------------------
DOS_RESIZE_BLOCK        equ 4Ah         ; INT 21h: change size of a block
DOS_ALLOCATE_BLOCK      equ 48h         ; INT 21h: get a new block of memory
PROGRAM_PARAGRAPHS      equ 1000h       ; 1000h paragraphs of 16 bytes = 64 KB
FRAMEBUFFER_PARAGRAPHS  equ FRAMEBUFFER_SIZE/16     ; 64000 / 16 = 4000
FRAMEBUFFER_WORDS       equ FRAMEBUFFER_SIZE/2      ; 64000 / 2 = 32000


InitFrameBuffer:
        push ax
        push bx
        push es

        push cs                         ; ES = our own segment, the block
        pop  es                         ; that DOS must shrink
        mov  bx, PROGRAM_PARAGRAPHS     ; new size of our block: 64 KB
        mov  ah, DOS_RESIZE_BLOCK
        int  21h
        jc   .failed                    ; carry flag set = DOS reported error

        mov  bx, FRAMEBUFFER_PARAGRAPHS ; ask for 4000 paragraphs
        mov  ah, DOS_ALLOCATE_BLOCK
        int  21h
        jc   .failed                    ; carry flag set = not enough memory
        mov  [framebuffer_segment], ax  ; DOS returns the new segment in AX

        pop  es
        pop  bx
        pop  ax
        ret

.failed:
        mov  ax, msg_no_memory          ; text ending in '$'
        push ax
        call PrintString
        call ExitToDos                  ; never returns


ClearFrameBuffer:
        push ax
        push cx
        push di
        push es

        mov  ax, [framebuffer_segment]  ; ES = segment of the frame buffer
        mov  es, ax
        cld                             ; direction flag = 0: DI goes up
        mov  di, 0                      ; start at the first byte
        mov  cx, FRAMEBUFFER_WORDS      ; number of words to store (32000)
        mov  ax, 0                      ; the word to store: two black pixels
        rep  stosw                      ; store AX at [ES:DI], CX times

        pop  es
        pop  di
        pop  cx
        pop  ax
        ret


CopyFrameToScreen:
        push ax
        push cx
        push si
        push di
        push ds
        push es

        mov  ax, [framebuffer_segment]  ; read the variable while DS is ours
        mov  ds, ax                     ; DS:SI = source = frame buffer
        mov  ax, VIDEO_SEGMENT
        mov  es, ax                     ; ES:DI = destination = video memory
        cld                             ; direction flag = 0: SI, DI go up
        mov  si, 0
        mov  di, 0
        mov  cx, VISIBLE_WORDS          ; 192 rows = 30720 words (the bottom 8
        rep  movsw                      ; rows of the screen stay black)                      ; copy CX words from [DS:SI] to [ES:DI]

        pop  es
        pop  ds
        pop  di
        pop  si
        pop  cx
        pop  ax
        ret