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

; HIGHWAY LEVEL
start_highway:
        mov word [speed],0
        mov word [lane],1
        mov word [lane_f],8
        mov word [view_lane],8
        mov word [steer],0
        mov byte [throtphase],0
        mov word [ind_timer],0
        mov word [maxlane],2
        mov word [maxspeed],200
        mov word [accel],2
        mov word [brake],2
        mov word [dist],0
        mov word [dist_acc],0
        mov word [score],0
        mov word [fuel],100
        mov word [time_left],60
        mov word [time_max],60
        mov word [cam_acc],0
        mov word [msg_timer],0
        xor si,si
        mov ax,300
.ini:   mov [car_z+si],ax
        mov dx,[pat+si]
        mov [car_lane+si],dx
        mov dx,[ptype+si]
        mov [car_type+si],dx
        mov dx,[pcol+si]
        mov [car_col+si],dx
        add ax,GAPZ
        add si,2
        cmp si,NVEH*2
        jb .ini
        mov word [pat_idx],NVEH
        mov word [zfar],0
        mov byte [mode_done],0
        mov byte [rev],0
        mov byte [gear_state],'P'
        mov byte [sec_flag],0
        mov word [ticks],0

hw_loop:
        call wait_frame
        mov [steps],ax
.s:     call drive_input
        call hw_update
        cmp byte [mode_done],0
        jne .d
        dec word [steps]
        jnz .s
.d:     call hw_draw
        call blit
        cmp byte [mode_done],0
        je hw_loop
        call show_result
        jmp menu

hw_update:
        inc word [fcnt]
        call slide_update
        call update_steering

        mov ax,[cam_acc]
        add ax,[speed]
        mov dx,ax
        mov cl,6
        shr ax,cl
        mov [cam_inc],ax
        add ax,[cam]
        and ax,255
        mov [cam],ax
        and dx,63
        mov [cam_acc],dx

        cmp byte [rev],0
        je .fwd
        mov ax,[cam]
        sub ax,2
        and ax,255
        mov [cam],ax
.fwd:
        mov ax,[cam_inc]
        dec ax
        cmp byte [rev],0
        je .dv
        mov ax,-2
.dv:    cmp ax,0
        jge .dvok
        cmp word [zfar],1000
        jb .dvok
        xor ax,ax
.dvok:  mov [dtv],ax
        mov word [zfar],0
        xor si,si
.car:
        mov ax,[car_z+si]
        sub ax,[dtv]
        mov [car_z+si],ax
        cmp ax,[zfar]
        jbe .zf
        mov [zfar],ax
.zf:    cmp ax,54
        ja .next
        cmp ax,44
        jbe .respawn
        mov bx,[car_lane+si]
        cmp bx,[lane]
        jne .next
        call collide
.respawn:
        add word [car_z+si],RING
        mov bx,[pat_idx]
        shl bx,1
        mov ax,[pat+bx]
        mov [car_lane+si],ax
        mov ax,[ptype+bx]
        mov [car_type+si],ax
        mov ax,[pcol+bx]
        mov [car_col+si],ax
        mov ax,[pat_idx]
        inc ax
        cmp ax,PAT_LEN
        jb .p1
        xor ax,ax
.p1:    mov [pat_idx],ax
.next:  add si,2
        cmp si,NVEH*2
        jb .car

        mov ax,[dist_acc]
        add ax,[speed]
.dl:    cmp ax,130
        jb .dd
        sub ax,130
        inc word [dist]
        add word [score],10
        jmp .dl
.dd:    mov [dist_acc],ax

        cmp byte [rev],0
        je .norev
        test word [fcnt],7
        jnz .norev
        cmp word [dist],0
        je .norev
        dec word [dist]
.norev:
        cmp byte [sec_flag],0
        je .nosec
        mov byte [sec_flag],0
        call do_second
.nosec:
        cmp word [msg_timer],0
        je .nomsg
        dec word [msg_timer]
.nomsg:
        cmp word [dist],1000
        jb .ret
        mov word [dist],1000
        mov byte [mode_done],1
.ret:   ret

collide:
        mov word [speed],0
        mov ax,[score]
        cmp ax,50
        jae .sub
        xor ax,ax
        jmp .st
.sub:   sub ax,50
.st:    mov [score],ax
        mov word [msg_timer],36
        ret

; called once per second (flag set by the timer ISR)
do_second:
        cmp word [time_left],0
        je .t0
        dec word [time_left]
.t0:
        mov ax,[speed]
        or ax,ax
        jz .nofuel
        xor dx,dx
        mov bx,100
        div bx    ; ax = speed/100
        inc ax    ; fuel used = 1 + speed/100
        mov bx,[fuel]
        sub bx,ax
        jge .f
        xor bx,bx
.f:     mov [fuel],bx
.nofuel:
        cmp word [time_left],0
        jne .c2
        mov byte [mode_done],2
.c2:    cmp word [fuel],0
        jne .c3
        mov byte [mode_done],3
.c3:    ret

; Smooth the lane-relative view between selected lane centres.
slide_update:
        mov ax,[lane_f]
        mov [view_lane],ax
        cmp word [ind_timer],0
        je .ret
        dec word [ind_timer]
.ret:   ret

update_steering:
        cmp byte [steer_timer],0
        je .center
        dec byte [steer_timer]
        ret
.center:
        cmp word [steer],0
        je .ret
        jl .left
        dec word [steer]
        ret
.left:  inc word [steer]
.ret:   ret

hw_draw:
        call draw_street
        call draw_traffic
        call draw_player_view
        mov ax,[lane]
        mov [plane],ax
        call draw_timebar
        call draw_lanepanel

        call draw_drive_hud
        call draw_dash
        call draw_park_hint

        cmp word [msg_timer],0
        je .ret
        mov ax,72
        mov bx,52
        mov cx,176
        mov dx,14
        mov si,BLACK
        call rect
        mov ax,80
        mov bx,55
        mov dl,RED
        call setpos
        mov si,s_crash
        call print
.ret:   ret

