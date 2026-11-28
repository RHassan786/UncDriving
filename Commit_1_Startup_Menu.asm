; CUMULATIVE COMMIT 1 — Commit 1 — Startup and menu
cpu 8086
bits 16
org 100h

jmp start

%define PAIR(c) ((c)*257)    ; same colour in both bytes of a word

BLACK   equ 0
LGRAY   equ 7
DGRAY   equ 8
WHITE   equ 15
SKY1    equ 16
SKY2    equ 17
SKY3    equ 18
HAZE    equ 19
SIDEW   equ 20
ROAD    equ 21
ORANGE  equ 22
ORANGEH equ 23
ORANGED equ 24
PANEL   equ 25
PANEL2  equ 26
RED     equ 27
GREEN   equ 28
YELLOW  equ 29
NAVY    equ 30
TAIL    equ 31
CWHITE  equ 32
CRED    equ 33
CBLUE   equ 34
CTEAL   equ 35
CGREEN  equ 36
BAYCOL  equ 37
ASPH    equ 38
SHADOW  equ 39
B0      equ 40
B1      equ 41
B2      equ 42
B3      equ 43
B4      equ 44
B5      equ 45
WINDK   equ 46
WINLT   equ 47
SHOP    equ 48
EDGE    equ 49
TREE    equ 50
TREE2   equ 51
FENCE   equ 52
NEEDLE  equ 53
AGOFF   equ 54
AGON    equ 55
LANEBG  equ 56
LANEON  equ 57
LANEOFF equ 58
HAZOFF  equ 59
WHEELC  equ 60
HUBC    equ 61
DOTB    equ 62
DOTY    equ 63
DOTG    equ 64
DOTR    equ 65
OFFCOL  equ 66
B6      equ 67
B7      equ 68
B0D     equ 69
B1D     equ 70
B2D     equ 71
B3D     equ 72
B4D     equ 73
B5D     equ 74
B6D     equ 75
B7D     equ 76
SKY4    equ 77
SKY5    equ 78
SKY6    equ 79
SKY7    equ 80
SKY8    equ 81
SKY9    equ 82
ROADMARK equ 83
ROAD_EDGE equ 84
TIRE    equ 85
BARK    equ 86
LEAFHI  equ 87
GRASS   equ 88
MARK2   equ 89
DASHCY  equ 90
STEEL   equ 91
WALLC   equ 92
WALLT   equ 93
WALLS   equ 94
SIGNB   equ 95
WINFAR  equ 96
SIGR    equ 97
SIGY    equ 98
SIGG    equ 99
PAL_N   equ 84

PAT_LEN equ 11
NVEH    equ 8
GAPZ    equ 100
RING    equ NVEH*GAPZ
PKOFF   equ 60
SET_N   equ 12

; START-UP
start:
        mov byte [bike_mode],0
        mov ax,cs
        add ax,1000h
        mov [bufseg],ax

        mov ax,0013h
        int 10h

        mov ax,1130h
        mov bh,3
        int 10h
        mov [fontoff],bp
        mov [fontseg],es
        mov ax,cs
        mov es,ax

        call set_palette
        call init_tabs
        call hook_interrupts

; MAIN MENU
menu:
        mov word [speed],0
        mov word [fuel],100
        mov word [lane],1
        mov word [lane_f],8
        mov word [view_lane],8
        mov word [steer],0
        mov byte [throtphase],0
        mov byte [braking],0
        mov word [rpm],900
        mov word [ind_timer],0
        mov word [msg_timer],0
        mov word [plane],1
        mov byte [rev],0
        mov byte [lastkey],0
.loop:
        call wait_frame
        mov ax,[cam]
        add ax,2
        and ax,255
        mov [cam],ax
        inc word [fcnt]
        call draw_menu
        call blit
        mov al,[lastkey]
        or al,al
        jz .loop
        mov byte [lastkey],0
        cmp al,02h
        je .go_hw
        cmp al,03h
        je .go_pk
        cmp al,04h
        je .go_set
        cmp al,14h
        jne .bike_key
        mov byte [bike_mode],0
        jmp .loop
.bike_key:
        cmp al,30h
        jne .exit_key
        mov byte [bike_mode],1
        jmp .loop
.exit_key:
        cmp al,01h
        je .quit
        jmp .loop
.go_hw: jmp start_highway
.go_pk: jmp start_parking
.go_set: jmp settings
.quit:  jmp exit_game

settings:
        mov byte [lastkey],0
.loop:
        call wait_frame
        mov ax,[cam]
        add ax,2
        and ax,255
        mov [cam],ax
        call draw_settings
        call blit
        mov al,[lastkey]
        or al,al
        jz .loop
        mov byte [lastkey],0
        jmp menu

draw_settings:
        call draw_street
        call clear_ground
        mov ax,8
        mov bx,8
        mov cx,304
        mov dx,184
        mov si,ORANGE
        call rect
        mov ax,10
        mov bx,10
        mov cx,300
        mov dx,180
        mov si,BLACK
        call rect
        mov ax,96
        mov bx,16
        mov dl,YELLOW
        call setpos
        mov si,s_set_t
        call print2
        xor bp,bp
        mov word [ee],36
.l:     mov ax,24
        mov bx,[ee]
        mov dl,WHITE
        call setpos
        mov bx,bp
        mov si,[set_lines+bx]
        call print
        add word [ee],11
        add bp,2
        cmp bp,SET_N*2
        jb .l
        mov si,s_set_back
        mov bx,172
        mov dl,LGRAY
        call center_print
        ret
