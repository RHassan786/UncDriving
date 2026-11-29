; CUMULATIVE COMMIT 5 — Commit 5 — Graphics and vehicle drawing
; This file includes all code from the previous commit(s).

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

draw_park_hint:
        cmp byte [gear_state],'P'
        jne .r
        mov ax,56
        mov bx,100
        mov cx,208
        mov dx,12
        mov si,BLACK
        call rect
        mov si,s_hint
        mov bx,102
        mov dl,YELLOW
        call center_print
.r:     ret

set_rrows:
        mov ax,80
        cmp byte [bike_mode],0
        je .r
        mov ax,113
.r:     mov [rrows],ax
        ret

draw_street:
        call set_rrows
        xor bp,bp
.sky:
        mov ax,bp
        mov bx,12
        mul bx
        mov bx,ax
        mov al,[skyband+bp]
        xor ah,ah
        mov si,ax
        mov ax,0
        mov cx,320
        mov dx,12
        call rect
        inc bp
        cmp bp,6
        jb .sky
        mov ax,0
        mov bx,72
        mov cx,320
        mov dx,15
        mov si,SKY6
        call rect
        mov ax,146
        mov bx,72
        mov cx,28
        mov dx,15
        mov si,HAZE
        call rect
        call draw_skyline
        mov ax,0
        mov bx,87
        mov cx,320
        mov dx,[rrows]
        mov si,SIDEW
        call rect
        call draw_road
        call draw_buildings
        call draw_streetlights
        call draw_signs
        call draw_signals
        ret

draw_skyline:
        xor di,di
.s:     mov ax,[sk_h+di]
        mov bx,87
        sub bx,ax
        mov ax,[sk_x+di]
        mov cx,[sk_w+di]
        mov dx,[sk_h+di]
        mov si,[sk_c+di]
        call rect
        add di,2
        cmp di,14
        jb .s
        ret

draw_streetlights:
        xor bp,bp
.lamp:
        mov ax,[cam]
        and ax,63
        mov bx,bp
        mov cl,6
        shl bx,cl
        add bx,104
        sub bx,ax
        mov ax,3200
        xor dx,dx
        div bx
        sub ax,5
        cmp ax,4
        jae .lowok
        jmp .next
.lowok:
        cmp ax,70
        jbe .visible
        jmp .next
.visible:
        mov [lamp_row],ax
        call lanew
        mov [lw],ax
        xor ax,ax
        call latx
        mov bx,[lw]
        shr bx,1
        sub ax,bx
        mov [tmp],ax
        mov ax,[lamp_row]
        mov cl,2
        shr ax,cl
        add ax,2
        mov [lamp_off],ax
        mov ax,[lamp_row]
        shr ax,cl
        add ax,5
        mov [lamp_h],ax
        mov bx,[lamp_row]
        add bx,87
        sub bx,ax
        mov [lamp_top],bx
        mov bx,[lamp_row]
        add bx,87
        mov [rowy],bx

        mov ax,[tmp]
        sub ax,[lamp_off]
        dec ax
        mov [lamp_x],ax
        mov bx,[lamp_top]
        mov cx,1
        mov dx,[lamp_h]
        mov si,ROAD_EDGE
        call rect
        mov ax,[lamp_x]
        sub ax,1
        mov bx,[lamp_top]
        mov cx,3
        mov dx,1
        mov si,WINLT
        call rect

        mov ax,[tmp]
        mov bx,[lw]
        mov cl,1
        shl bx,cl
        add bx,[lw]
        add ax,bx
        add ax,[lamp_off]
        inc ax
        mov [lamp_x],ax
        mov bx,[lamp_top]
        mov cx,1
        mov dx,[lamp_h]
        mov si,ROAD_EDGE
        call rect
        mov ax,[lamp_x]
        dec ax
        mov bx,[lamp_top]
        mov cx,3
        mov dx,1
        mov si,WINLT
        call rect
.next:  inc bp
        cmp bp,5
        jae .ldone
        jmp .lamp
.ldone: ret

; road_edges: AX = screen row  ->  [lw] lane width, [rleft] left road edge
road_edges:
        call lanew
        mov [lw],ax
        xor ax,ax
        call latx
        mov bx,[lw]
        shr bx,1
        sub ax,bx
        mov [rleft],ax
        ret

draw_signals:
        mov bp,1
.l:     call signal_one
        inc bp
        cmp bp,4
        jb .l
        ret

signal_one:
        mov ax,bp
        mov cl,8
        shl ax,cl
        sub ax,[cam]
        cmp ax,46
        jge .c1
        ret
.c1:    mov bx,ax
        mov ax,3200
        xor dx,dx
        div bx
        sub ax,5
        cmp ax,4
        jge .c2
        ret
.c2:    mov [sg_row],ax
        call road_edges
        mov ax,[sg_row]
        add ax,87
        mov [sg_foot],ax
        mov ax,[sg_row]
        mov cl,1
        shr ax,cl
        add ax,12
        mov [sg_hp],ax
        xor dx,dx
        mov bx,9
        div bx
        or ax,ax
        jnz .ls
        inc ax
.ls:    mov [sg_ls],ax
        mov ax,[fcnt]
        mov cl,5
        shr ax,cl
        add ax,bp
        add ax,bp
        and ax,7
        mov bx,2
        cmp ax,6
        jb .st
        mov bx,1
        je .st
        mov bx,0
.st:    mov [sg_state],bx
        mov ax,[sg_row]
        mov cl,2
        shr ax,cl
        add ax,6
        mov [sg_off],ax
        mov ax,[lw]
        mov bx,ax
        shl ax,1
        add ax,bx
        add ax,[rleft]
        add ax,[sg_off]
        mov [sg_px],ax
        call sigpole
        mov ax,[rleft]
        sub ax,[sg_off]
        dec ax
        mov [sg_px],ax
        call sigpole
        ret

sigpole:
        mov ax,[sg_row]
        mov cl,5
        shr ax,cl
        inc ax
        mov [sg_pw],ax
        mov bx,[sg_foot]
        sub bx,[sg_hp]
        mov [sg_y],bx
        mov ax,[sg_px]
        mov cx,[sg_pw]
        mov dx,[sg_hp]
        mov si,STEEL
        call rect
        mov ax,[sg_ls]
        add ax,2
        mov [sg_hw],ax
        mov ax,[sg_pw]
        shr ax,1
        add ax,[sg_px]
        mov bx,[sg_hw]
        shr bx,1
        sub ax,bx
        mov [sg_x],ax
        mov ax,[sg_ls]
        mov bx,ax
        shl ax,1
        add ax,bx
        add ax,2
        mov [sg_hh],ax
        mov ax,[sg_x]
        mov bx,[sg_y]
        mov cx,[sg_hw]
        mov dx,[sg_hh]
        mov si,BLACK
        call rect
        xor di,di
.l:     mov ax,[sg_ls]
        mul di
        add ax,[sg_y]
        inc ax
        mov bx,ax
        mov al,[dimcol+di]
        cmp di,[sg_state]
        jne .c
        mov al,[litcol+di]
.c:     xor ah,ah
        mov si,ax
        mov ax,[sg_x]
        inc ax
        mov cx,[sg_ls]
        mov dx,cx
        call rect
        inc di
        cmp di,3
        jb .l
        ret

draw_signs:
        xor bp,bp
.sn:    mov ax,[cam]
        and ax,127
        mov bx,bp
        mov cl,7
        shl bx,cl
        add bx,148
        sub bx,ax
        mov [sg_z],bx
        mov ax,[cam]
        mov cl,7
        shr ax,cl
        add ax,bp
        and ax,1
        mov [sg_k],ax
        mov bx,ax
        shl ax,1
        add ax,bx
        mov [sg_type],ax
        mov word [sg_side],1
        mov bx,[sg_z]
        call sign_at
        mov ax,[sg_k]
        inc ax
        mov [sg_type],ax
        mov word [sg_side],0
        mov bx,[sg_z]
        add bx,64
        call sign_at
        inc bp
        cmp bp,5
        jae .sd
        jmp .sn
.sd:    ret

sign_at:
        cmp bx,46
        jge .c1
        ret
.c1:    mov ax,3200
        xor dx,dx
        div bx
        sub ax,5
        cmp ax,4
        jge .c2
        ret
.c2:    cmp ax,70
        jle .c3
        ret
.c3:    mov [sg_row],ax
        call road_edges
        mov ax,[sg_row]
        add ax,87
        mov [sg_foot],ax
        mov ax,[sg_row]
        mov cl,2
        shr ax,cl
        mov [sg_off],ax
        add ax,4
        mov [sg_s],ax
        add ax,[sg_off]
        add ax,3
        mov [sg_hp],ax
        mov ax,[sg_off]
        add ax,6
        mov [sg_off],ax
        cmp word [sg_side],0
        je .left
        mov ax,[lw]
        mov bx,ax
        shl ax,1
        add ax,bx
        add ax,[rleft]
        add ax,[sg_off]
        jmp .set
.left:  mov ax,[rleft]
        sub ax,[sg_off]
        dec ax
.set:   mov [sg_px],ax
        call signpost
        ret

signpost:
        mov ax,[sg_row]
        mov cl,5
        shr ax,cl
        inc ax
        mov [sg_pw],ax
        mov bx,[sg_foot]
        sub bx,[sg_hp]
        mov [sg_y],bx
        mov ax,[sg_px]
        mov cx,[sg_pw]
        mov dx,[sg_hp]
        mov si,STEEL
        call rect
        mov ax,[sg_pw]
        shr ax,1
        add ax,[sg_px]
        mov bx,[sg_s]
        shr bx,1
        sub ax,bx
        mov [sg_x],ax
        mov bx,[sg_type]
        or bx,bx
        jnz .a
        call sg_noent
        ret
.a:     cmp bx,3
        jne .b
        call sg_ped
        ret
.b:     call sg_glyph
        ret

sg_box:
        mov ax,[sg_x]
        mov bx,[sg_y]
        mov cx,[sg_s]
        mov dx,cx
        call rect
        ret

sg_dot:
        mov ax,[sg_s]
        xor dx,dx
        mov bx,3
        div bx
        or ax,ax
        jnz .t
        inc ax
.t:     mov cx,ax
        mov dx,ax
        mov bx,[sg_y]
        add bx,ax
        add ax,[sg_x]
        call rect
        ret

sg_noent:
        mov si,RED
        call sg_box
        mov ax,[sg_s]
        xor dx,dx
        mov bx,5
        div bx
        or ax,ax
        jnz .s1
        inc ax
.s1:    mov dx,ax
        mov bx,[sg_s]
        sub bx,ax
        shr bx,1
        add bx,[sg_y]
        mov ax,[sg_s]
        mov cl,3
        shr ax,cl
        inc ax
        mov cx,[sg_s]
        sub cx,ax
        sub cx,ax
        add ax,[sg_x]
        mov si,WHITE
        call rect
        ret

sg_ped:
        mov si,SIGNB
        call sg_box
        mov ax,[sg_s]
        mov cl,3
        shr ax,cl
        or ax,ax
        jnz .p1
        inc ax
.p1:    mov [sg_b],ax
        mov bx,ax
        shl ax,1
        shl ax,1
        add ax,bx
        mov bx,[sg_s]
        sub bx,ax
        shr bx,1
        add bx,[sg_y]
        mov [sg_y2],bx
        mov word [sg_i],0
.p2:    mov ax,[sg_i]
        shl ax,1
        mul word [sg_b]
        add ax,[sg_y2]
        mov bx,ax
        mov ax,[sg_s]
        mov cl,3
        shr ax,cl
        mov cx,[sg_s]
        mov dx,ax
        shl dx,1
        sub cx,dx
        add ax,[sg_x]
        mov dx,[sg_b]
        mov si,WHITE
        call rect
        inc word [sg_i]
        cmp word [sg_i],3
        jb .p2
        ret

sg_glyph:
        mov si,SIGNB
        call sg_box
        mov byte [sg_ch],'P'
        cmp word [sg_type],1
        je .g
        mov byte [sg_ch],'^'
.g:     cmp word [sg_s],10
        jb .dot
        mov ax,[sg_s]
        sub ax,8
        shr ax,1
        add ax,[sg_x]
        mov bx,[sg_s]
        sub bx,8
        shr bx,1
        add bx,[sg_y]
        mov dl,WHITE
        call setpos
        mov al,[sg_ch]
        call put_char
        ret
.dot:   mov si,WHITE
        call sg_dot
        ret

draw_road:
        xor bp,bp
.row:
        mov ax,bp
        call lanew
        mov [lw],ax
        xor ax,ax
        call latx
        mov bx,[lw]
        shr bx,1
        sub ax,bx
        mov [rleft],ax
        mov ax,bp
        add ax,87
        mov [rowy],ax

        mov ax,[rleft]
        mov bx,[rowy]
        mov cx,[lw]
        mov dx,cx
        shl cx,1
        add cx,dx
        mov [rwid],cx
        mov dx,1
        mov si,ROAD
        call rect

        mov ax,[rleft]
        mov bx,[rowy]
        mov cx,2
        mov dx,1
        mov si,ROADMARK
        call rect
        mov ax,[rleft]
        add ax,[rwid]
        sub ax,2
        mov bx,[rowy]
        mov cx,2
        mov dx,1
        mov si,ROADMARK
        call rect

        mov ax,[rleft]
        sub ax,4
        mov bx,[rowy]
        mov cx,2
        mov dx,1
        mov si,ROAD_EDGE
        call rect
        mov ax,[rleft]
        sub ax,2
        mov bx,[rowy]
        mov cx,2
        mov dx,1
        mov si,CWHITE
        call rect
        mov ax,[rleft]
        add ax,[rwid]
        mov bx,[rowy]
        mov cx,2
        mov dx,1
        mov si,CWHITE
        call rect
        mov ax,[rleft]
        add ax,[rwid]
        add ax,2
        mov bx,[rowy]
        mov cx,2
        mov dx,1
        mov si,ROAD_EDGE
        call rect

        mov ax,3200
        xor dx,dx
        mov bx,bp
        add bx,5
        div bx
        add ax,[cam]
        mov [rdep],ax
        and ax,255
        cmp ax,12
        jae .nozeb
        call draw_zebra
        jmp .nodash
.nozeb: cmp ax,248
        jb .dashes
        cmp ax,251
        jae .dashes
        mov ax,[rleft]
        mov bx,[rowy]
        mov cx,[rwid]
        mov dx,1
        mov si,WHITE
        call rect
.dashes:
        mov ax,[rdep]
        test ax,8
        jnz .nodash
        mov ax,[lw]
        mov cl,5
        shr ax,cl
        inc ax
        mov [lnw],ax
        mov ax,[rleft]
        add ax,[lw]
        mov bx,[rowy]
        mov cx,[lnw]
        mov dx,1
        mov si,ROADMARK
        call rect
        mov ax,[rleft]
        add ax,[lw]
        add ax,[lw]
        mov bx,[rowy]
        mov cx,[lnw]
        mov dx,1
        mov si,ROADMARK
        call rect
.nodash:
        inc bp
        cmp bp,[rrows]
        jae .out
        jmp .row
.out:   ret

; zebra stripes across the whole road on the current row
draw_zebra:
        mov ax,[lw]
        mov cl,3
        shr ax,cl
        inc ax
        mov [zw],ax
        mov ax,[lw]
        mov cl,2
        shr ax,cl
        cmp ax,2
        jae .zs
        mov ax,2
.zs:    mov [zs],ax
        mov word [ee],0
.z:     mov ax,[ee]
        mul word [zs]
        add ax,[rleft]
        mov bx,[rowy]
        mov cx,[zw]
        mov dx,1
        mov si,WHITE
        call rect
        inc word [ee]
        cmp word [ee],12
        jb .z
        ret

draw_buildings:
        mov ax,8
        sub ax,[view_lane]
        mov bx,18
        sub bx,ax
        mov [st_dl],bx
        add ax,18
        mov [st_dr],ax
        mov word [st_k],0
.l:     mov ax,[st_k]
        mov [st_x],ax
        mov ax,152
        sub ax,[st_k]
        mov bx,18
        mul bx
        div word [st_dl]
        mov word [st_ph],0
        call wall_col
        mov ax,312
        sub ax,[st_k]
        mov [st_x],ax
        sub ax,160
        mov bx,18
        mul bx
        div word [st_dr]
        mov word [st_ph],120
        call wall_col
        add word [st_k],8
        cmp word [st_k],144
        jbe .l
        ret

wall_col:
        cmp ax,20
        jb .r
        mov [st_s],ax
        mov bx,ax
        mov ax,8000
        xor dx,dx
        div bx
        mov [st_dep],ax
        mov ax,[st_s]
        sub ax,12
        shl ax,1
        xor dx,dx
        mov bx,5
        div bx
        add ax,87
        mov [st_yb],ax
        call strip
.r:     ret
strip:
        mov ax,[st_dep]
        add ax,[cam]
        add ax,[st_ph]
        xor dx,dx
        mov bx,240
        div bx
        and ax,7
        mov [st_b],ax
        mov [st_u],dx
        mov bx,ax
        cmp word [st_ph],0
        je .sunlit
        mov al,[bshade+bx]
        jmp .wallcol
.sunlit:
        mov al,[bcol+bx]
.wallcol:
        mov ah,al
        mov [st_col],ax
        shl bx,1
        mov ax,[bhf+bx]
        mul word [st_s]
        mov cl,4
        shr ax,cl
        mov [st_hp],ax
        mov ax,[st_yb]
        sub ax,[st_hp]
        jge .t1
        xor ax,ax
.t1:    mov [st_ytop],ax
        cmp word [st_u],4
        jae .body
        mov ax,PAIR(EDGE)
        mov [st_col],ax
.body:  mov ax,[st_ytop]
        mov bx,320
        mul bx
        add ax,[st_x]
        mov di,ax
        mov cx,[st_yb]
        sub cx,[st_ytop]
        inc cx
        mov ax,[st_col]
        call vfill
        cmp word [st_u],4
        jae .roof
        jmp .ret
.roof:  mov ax,[st_ytop]
        mov bx,320
        mul bx
        add ax,[st_x]
        mov di,ax
        mov cx,2
        mov ax,PAIR(MARK2)
        call vfill
.shop:  mov ax,[st_s]
        mov cl,3
        shr ax,cl
        inc ax
        mov [st_wh],ax
        mov bx,[st_yb]
        sub bx,ax
        inc bx
        mov [st_ysh],bx
        mov ax,bx
        mov bx,320
        mul bx
        add ax,[st_x]
        mov di,ax
        mov cx,[st_wh]
        mov ax,PAIR(SHOP)
        call vfill
        mov ax,[st_wh]
        shr ax,1
        inc ax
        mov [st_aw],ax
        mov bx,[st_ysh]
        sub bx,ax
        mov ax,bx
        mov bx,320
        mul bx
        add ax,[st_x]
        mov di,ax
        mov cx,[st_aw]
        mov bx,[st_b]
        mov al,[awntab+bx]
        mov ah,al
        call vfill
        mov word [st_far],0
        cmp word [st_s],68
        jae .near
        mov word [st_far],1
        test word [st_x],8
        jnz .w2
        jmp .ret
.near:  mov ax,[st_u]
        and ax,15
        cmp ax,4
        jae .w1
        jmp .ret
.w1:    cmp ax,11
        jbe .w2
        jmp .ret
.w2:    mov ax,[st_s]
        mov cl,2
        shr ax,cl
        mov [st_fp],ax
        mov ax,[st_s]
        mov cl,3
        shr ax,cl
        or ax,ax
        jnz .w3
        mov ax,1
.w3:    mov [st_wh],ax
        mov word [st_f],1
.fl:    mov ax,[st_f]
        mul word [st_fp]
        mov bx,[st_yb]
        sub bx,ax
        mov ax,bx
        sub ax,[st_wh]
        jg .f1
        jmp .ret
.f1:    cmp ax,[st_ytop]
        jg .f2
        jmp .ret
.f2:    mov [st_wt],ax
        mov ax,[st_f]
        mov bx,ax
        shl ax,1
        add ax,bx
        mov bx,[st_b]
        add ax,bx
        add ax,bx
        mov bx,[st_u]
        mov cl,4
        shr bx,cl
        cmp word [st_far],0
        je .addu
        mov bx,[st_x]
        shr bx,cl
.addu:  add ax,bx
        and ax,3
        mov bx,PAIR(WINDK)
        jnz .wc
        mov bx,PAIR(WINLT)
.wc:    mov [st_wc],bx
        call win_near
        inc word [st_f]
        jmp .fl
.ret:   ret

win_near:
        mov ax,[st_x]
        inc ax
        mov bx,[st_wt]
        mov cx,6
        mov dx,[st_wh]
        mov si,[st_wc]
        and si,00FFh
        call rect
        mov ax,[st_x]
        inc ax
        mov bx,[st_wt]
        add bx,[st_wh]
        mov cx,6
        mov dx,1
        mov si,EDGE
        call rect
        ret

win_far:
        mov ax,[st_x]
        mov bx,[st_wt]
        mov cx,8
        mov dx,[st_wh]
        mov si,[st_wc]
        and si,00FFh
        cmp si,WINLT
        jne .d
        mov si,WINFAR
.d:     call rect
        ret

; vfill: write CX rows of an 8-pixel wide facade panel at DI, colour in AX
vfill:
        cmp cx,0
        jle .e
        push es
        mov es,[bufseg]
.l:     mov [es:di],ax
        mov [es:di+2],ax
        mov [es:di+4],ax
        mov [es:di+6],ax
        add di,320
        loop .l
        pop es
.e:     ret

draw_traffic:
        mov word [vlim],0FFFFh
.pick:
        xor di,di
        xor bx,bx
        mov si,0FFFFh
.scan:  mov ax,[car_z+di]
        cmp ax,[vlim]
        jae .nx
        cmp ax,bx
        jbe .nx
        mov bx,ax
        mov si,di
.nx:    add di,2
        cmp di,NVEH*2
        jb .scan
        cmp si,0FFFFh
        je .done
        mov [vlim],bx
        mov [vcur],si
        cmp bx,400
        ja .pick
        cmp bx,40
        jb .pick
        mov ax,3200
        xor dx,dx
        div bx
        sub ax,5
        cmp ax,3
        jl .pick
        cmp ax,76
        jbe .r
        mov ax,76
.r:     mov di,[vcur]
        mov bx,[car_lane+di]
        mov si,[car_col+di]
        mov [ccol],si
        mov si,[car_type+di]
        call draw_veh
        jmp .pick
.done:  ret

draw_veh:
        or si,si
        jnz .o
        call draw_car
        ret
.o:     call veh_setup
        shl si,1
        mov di,[vtabs+si-2]
        call draw_tab
        ret

veh_setup:
        mov [car_row],ax
        mov [car_slot],bx
        call lanew
        mov [lw],ax
        mov ax,[car_slot]
        call latx
        mov [car_cx],ax
        mov ax,[car_row]
        add ax,87
        mov [car_yb],ax
        ret

sc0:
        push cx
        push dx
        mov ax,[lw]
        mul bx
        mov cl,5
        shr ax,cl
        pop dx
        pop cx
        ret
sc:
        call sc0
        or ax,ax
        jnz .o
        inc ax
.o:     ret

draw_tab:
.e:     cmp byte [di+1],0
        je .done
        mov al,[di]
        cbw
        imul word [lw]
        mov cl,5
        sar ax,cl
        add ax,[car_cx]
        mov [vx],ax
        xor bh,bh
        mov bl,[di+1]
        call sc
        mov [vw],ax
        xor bh,bh
        mov bl,[di+2]
        call sc0
        mov [vyb],ax
        xor bh,bh
        mov bl,[di+3]
        call sc
        mov dx,ax
        mov bx,[car_yb]
        sub bx,[vyb]
        sub bx,dx
        mov al,[di+4]
        xor ah,ah
        cmp al,0FFh
        jne .c
        mov ax,[ccol]
.c:     mov si,ax
        mov ax,[vx]
        mov cx,[vw]
        call rect
        add di,5
        jmp .e
.done:  ret

draw_player_view:
        cmp byte [bike_mode],0
        jne .bike
        call draw_cockpit
        ret
.bike:  call draw_player_bike
        ret

draw_player_bike:
        mov ax,76
        call lanew
        mov [lw],ax
        mov ax,[lane_f]
        sub ax,[view_lane]
        imul word [lw]
        mov cl,3
        sar ax,cl
        add ax,160
        mov [car_cx],ax
        mov ax,[car_cx]
        sub ax,4
        mov bx,155
        mov cx,8
        mov dx,10
        mov si,BLACK
        call rect
        mov ax,[car_cx]
        sub ax,2
        mov bx,156
        mov cx,4
        mov dx,8
        mov si,DGRAY
        call rect
        mov ax,[car_cx]
        sub ax,5
        mov bx,147
        mov cx,10
        mov dx,9
        mov si,CTEAL
        call rect
        mov ax,[car_cx]
        sub ax,7
        mov bx,137
        mov cx,14
        mov dx,12
        mov si,CBLUE
        call rect
        mov ax,[car_cx]
        mov [dcx],ax
        mov word [dcy],136
        mov word [dr],5
        mov word [dtp],sq9
        mov word [dcol],BLACK
        call disk
        mov ax,[car_cx]
        sub ax,10
        mov bx,146
        mov cx,20
        mov dx,2
        mov si,BLACK
        call rect
        mov ax,[car_cx]
        sub ax,2
        mov bx,155
        mov cx,4
        mov dx,2
        mov si,TAIL
        call rect
        cmp byte [braking],0
        je .nb
        mov ax,[car_cx]
        sub ax,3
        mov bx,154
        mov cx,6
        mov dx,3
        mov si,SIGR
        call rect
.nb:    ret

; PARKING LEVEL
start_parking:
        mov word [speed],0
        mov word [lane],2
        mov word [lane_f],16
        mov word [view_lane],16
        mov word [steer],0
        mov byte [throtphase],0
        mov byte [braking],0
        mov word [ind_timer],0
        mov word [maxlane],4
        mov word [maxspeed],32
        mov word [accel],1
        mov word [brake],2
        mov word [pz],0
        mov word [pzi],0
        mov word [zf],0
        mov word [score],1000
        mov word [fuel],100
        mov word [time_left],90
        mov word [time_max],90
        mov word [sensor_d],99
        mov word [msg_timer],0
        mov byte [mode_done],0
        mov byte [rev],0
        mov byte [gear_state],'P'
        mov byte [sec_flag],0
        mov word [ticks],0

pk_loop:
        call wait_frame
        mov [steps],ax
.s:     call drive_input
        call pk_update
        cmp byte [mode_done],0
        jne .d
        dec word [steps]
        jnz .s
.d:     call pk_draw
        call blit
        cmp byte [mode_done],0
        je pk_loop
        call show_result
        jmp menu

pk_update:
        inc word [fcnt]
        call slide_update
        call update_steering
        mov ax,[pz]
        add ax,[speed]
        cmp byte [rev],0
        je .store
        sub ax,10
        jns .store
        xor ax,ax
.store: mov [pz],ax
        mov cl,7
        shr ax,cl
        mov [pzi],ax
        mov ax,[pz]
        mov cl,4
        shr ax,cl
        mov [zf],ax

        cmp byte [sec_flag],0
        je .nosec
        mov byte [sec_flag],0
        call do_second
.nosec:
        mov word [sensor_d],99
        mov si,obstacles
        mov cx,5
.ob:
        mov ax,[si+4]
        sub ax,[pzi]
        or ax,ax
        jns .a
        neg ax
.a:     mov dx,[si+2]
        sub dx,[lane]
        jns .b
        neg dx
.b:     or dx,dx
        jne .nohit
        cmp ax,2
        ja .nohit
        mov byte [mode_done],5
.nohit:
        mov bx,dx
        shl dx,1
        add dx,bx
        add ax,dx
        cmp ax,[sensor_d]
        jae .nx
        mov [sensor_d],ax
.nx:    add si,8
        loop .ob

        mov ax,36+PKOFF
        sub ax,[pzi]
        jns .wd
        xor ax,ax
.wd:    cmp ax,[sensor_d]
        jae .wdone
        mov [sensor_d],ax
.wdone:
        cmp word [pzi],35+PKOFF
        jbe .wallok
        cmp byte [mode_done],0
        jne .wallok
        mov byte [mode_done],6
.wallok:
        cmp byte [mode_done],0
        jne .ret
        cmp word [speed],0
        jne .ret
        cmp word [lane],2
        jne .ret
        cmp word [pzi],27+PKOFF
        jb .ret
        cmp word [pzi],33+PKOFF
        ja .ret
        add word [score],500
        mov byte [mode_done],4
.ret:   ret

pk_draw:
        call draw_lotbg
        call draw_pkground
        call draw_bay
        call draw_pkwall

        mov si,obstacles
        mov bp,5
.o:
        mov ax,[si+4]
        mov cl,3
        shl ax,cl
        sub ax,[zf]
        cmp ax,-16
        jl .skip
        mov bx,[si+4]
        call pk_proj
        cmp ax,76
        jbe .ok
        mov ax,76
.ok:
        mov di,[si+6]
        mov [ccol],di
        mov bx,[si+2]
        cmp word [si],0
        jne .cone
        call draw_car
        jmp .skip
.cone:  call draw_cone
.skip:  add si,8
        dec bp
        jnz .o

        call draw_player_view
        mov ax,[lane]
        mov [plane],ax
        call draw_sensor
        call draw_timebar
        call draw_lanepanel
        call draw_parking_hud
        call draw_dash
        call draw_park_hint

        ret

pk_proj:
        push cx
        push dx
        mov ax,bx
        add ax,19
        mov cl,3
        shl ax,cl
        sub ax,[zf]
        jg .ok
        mov ax,79
        jmp .out
.ok:    mov bx,ax
        mov ax,9424
        xor dx,dx
        div bx
        cmp ax,79
        jbe .out
        mov ax,79
.out:   pop dx
        pop cx
        ret

draw_lotbg:
        call set_rrows
        xor bp,bp
.sky:   mov ax,bp
        mov bx,12
        mul bx
        mov [lot_y],ax
        mov al,[skyband+bp]
        xor ah,ah
        mov si,ax
        xor ax,ax
        mov bx,[lot_y]
        mov cx,320
        mov dx,12
        call rect
        inc bp
        cmp bp,6
        jb .sky
        xor di,di
.buildings:
        mov ax,[lot_h+di]
        mov bx,78
        sub bx,ax
        mov [lot_y],bx
        mov ax,[lot_x+di]
        mov bx,[lot_y]
        mov cx,[lot_w+di]
        mov dx,[lot_h+di]
        mov si,[lot_col+di]
        call rect
        mov ax,[lot_x+di]
        add ax,[lot_w+di]
        sub ax,3
        mov bx,[lot_y]
        mov cx,3
        mov dx,[lot_h+di]
        mov si,B3D
        call rect
        mov ax,[lot_x+di]
        mov bx,[lot_y]
        mov cx,[lot_w+di]
        mov dx,1
        mov si,MARK2
        call rect
        mov ax,[lot_x+di]
        add ax,5
        mov bx,[lot_y]
        add bx,5
        mov cx,4
        mov dx,3
        mov si,WINDK
        call rect
        mov ax,[lot_x+di]
        add ax,[lot_w+di]
        sub ax,9
        mov bx,[lot_y]
        add bx,5
        mov cx,4
        mov dx,3
        mov si,WINLT
        call rect
        add di,2
        cmp di,22
        jb .buildings
        mov ax,0
        mov bx,72
        mov cx,320
        mov dx,15
        mov si,GRASS
        call rect
        xor di,di
.trees: mov ax,[tree_x+di]
        mov [tree_cx],ax
        mov ax,[tree_top+di]
        mov [tree_y],ax
        mov ax,[tree_cx]
        dec ax
        mov bx,[tree_y]
        add bx,10
        mov [lot_y],bx
        mov cx,3
        mov dx,78
        sub dx,bx
        mov si,BARK
        call rect
        mov ax,[tree_cx]
        mov [dcx],ax
        mov ax,[tree_y]
        add ax,9
        mov [dcy],ax
        mov word [dr],10
        mov word [dtp],sq20
        mov word [dcol],TREE
        call disk
        mov ax,[tree_cx]
        sub ax,4
        mov [dcx],ax
        mov ax,[tree_y]
        add ax,6
        mov [dcy],ax
        mov word [dr],6
        mov word [dtp],sq9
        mov word [dcol],LEAFHI
        call disk
        mov ax,[tree_cx]
        sub ax,5
        mov bx,77
        mov cx,10
        mov dx,1
        mov si,TREE2
        call rect
        add di,2
        cmp di,18
        jb .trees
        mov ax,0
        mov bx,79
        mov cx,320
        mov dx,2
        mov si,FENCE
        call rect
        mov ax,0
        mov bx,83
        mov cx,320
        mov dx,1
        mov si,FENCE
        call rect
        xor bp,bp
.posts: mov ax,bp
        shl ax,1
        shl ax,1
        add ax,bp
        shl ax,1
        mov bx,78
        mov cx,2
        mov dx,7
        mov si,STEEL
        call rect
        inc bp
        cmp bp,32
        jb .posts
        mov ax,0
        mov bx,87
        mov cx,320
        mov dx,[rrows]
        mov si,ASPH
        call rect
        mov ax,0
        mov bx,87
        mov cx,320
        mov dx,1
        mov si,MARK2
        call rect
        ret

draw_pkground:
        mov bp,1
.row:   mov ax,9424
        xor dx,dx
        div bp
        add ax,[zf]
        sub ax,152
        mov [wz8],ax
        cmp ax,8*(41+PKOFF)
        jg .next
        mov si,WHITE
        cmp ax,8*(18+PKOFF)
        jge .draw
        test ax,128
        jnz .next
        mov si,MARK2
.draw:  mov [lcol],si
        mov ax,bp
        call lanew
        mov [lw],ax
        mov cl,5
        shr ax,cl
        inc ax
        mov [lnw],ax
        mov word [ee],0
.e:     mov ax,[ee]
        mov cl,3
        shl ax,cl
        sub ax,4
        call latx8
        mov bx,bp
        add bx,87
        mov cx,[lnw]
        mov dx,1
        mov si,[lcol]
        call rect
        inc word [ee]
        cmp word [ee],5
        jbe .e
.next:  inc bp
        cmp bp,[rrows]
        jae .done
        jmp .row
.done:  ret

draw_bay:
        mov bx,40+PKOFF
        call pk_proj
        mov [bt0],ax
        mov bx,20+PKOFF
        call pk_proj
        mov [bt1],ax
        mov bp,[bt0]
.r:     cmp bp,[bt1]
        ja .done
        mov ax,bp
        call lanew
        mov [lw],ax
        mov ax,2
        call latx
        mov [car_cx],ax
        mov bx,[lw]
        mov dx,bx
        mov cl,4
        shr dx,cl
        sub bx,dx
        mov [car_w],bx
        shr bx,1
        sub ax,bx
        mov [car_x0],ax
        mov bx,bp
        add bx,87
        mov [rowy],bx
        mov ax,[car_x0]
        mov bx,[rowy]
        mov cx,[car_w]
        mov dx,1
        mov si,AGON
        call rect
        mov ax,[car_x0]
        mov bx,[rowy]
        mov cx,1
        mov dx,1
        mov si,AGON
        call rect
        mov ax,[car_x0]
        add ax,[car_w]
        dec ax
        mov bx,[rowy]
        mov cx,1
        mov dx,1
        mov si,AGON
        call rect
        inc bp
        jmp .r
.done:
        mov bp,[bt0]
        mov word [rowy],0
.edge:
        mov ax,bp
        call lanew
        mov [lw],ax
        mov ax,2
        call latx
        mov bx,[lw]
        mov dx,bx
        mov cl,4
        shr dx,cl
        sub bx,dx
        mov [car_w],bx
        shr bx,1
        sub ax,bx
        mov [car_x0],ax
        mov ax,bp
        add ax,87
        mov bx,ax
        mov ax,[car_x0]
        mov cx,[car_w]
        mov dx,2
        mov si,WHITE
        cmp word [rowy],0
        je .edge_colour
        mov si,YELLOW
.edge_colour:
        call rect
        cmp word [rowy],0
        jne .label
        mov bp,[bt1]
        inc word [rowy]
        jmp .edge
.label:
        mov ax,[bt0]
        add ax,[bt1]
        shr ax,1
        mov [car_row],ax
        call lanew
        mov [lw],ax
        mov ax,[bt1]
        sub ax,[bt0]
        xor dx,dx
        mov bx,3
        div bx
        cmp ax,4
        jae .hok
        ret
.hok:   mov [lt_h],ax
        mov ax,[lw]
        mov cl,2
        shr ax,cl
        cmp ax,4
        jae .wok
        ret
.wok:   mov [lt_w],ax
        mov cl,2
        shr ax,cl
        or ax,ax
        jnz .t1
        inc ax
.t1:    mov [lt_off],ax
        mov ax,[lt_h]
        xor dx,dx
        mov bx,6
        div bx
        or ax,ax
        jnz .t2
        inc ax
.t2:    mov [lt_y],ax
        mov ax,2
        call latx
        mov bx,[lt_w]
        shr bx,1
        sub ax,bx
        mov [lx],ax
        mov ax,[lt_h]
        shr ax,1
        mov bx,[car_row]
        add bx,87
        sub bx,ax
        mov [rowy],bx
        mov si,YELLOW
        mov ax,[lx]
        mov bx,[rowy]
        mov cx,[lt_off]
        mov dx,[lt_h]
        call rect
        mov ax,[lx]
        mov bx,[rowy]
        mov cx,[lt_w]
        mov dx,[lt_y]
        call rect
        mov bx,[lt_h]
        sub bx,[lt_y]
        shr bx,1
        add bx,[rowy]
        mov ax,[lx]
        mov cx,[lt_w]
        mov dx,[lt_y]
        call rect
        mov ax,[lx]
        add ax,[lt_w]
        sub ax,[lt_off]
        mov bx,[rowy]
        mov cx,[lt_off]
        mov dx,[lt_h]
        sub dx,[lt_y]
        shr dx,1
        add dx,[lt_y]
        call rect
        ret

draw_pkwall:
        mov bx,41+PKOFF
        call pk_proj
        mov [bt0],ax
        call lanew
        mov [lw],ax
        shr ax,1
        or ax,ax
        jnz .h
        mov ax,1
.h:     mov [car_h],ax
        mov ax,[bt0]
        add ax,87
        mov [car_yb],ax
        sub ax,[car_h]
        mov [car_y0],ax
        xor ax,ax
        mov bx,[car_y0]
        mov cx,320
        mov dx,[car_h]
        mov si,WALLC
        call rect
        mov dx,[car_h]
        mov cl,3
        shr dx,cl
        inc dx
        xor ax,ax
        mov bx,[car_y0]
        mov cx,320
        mov si,WALLT
        call rect
        mov bx,[car_h]
        shr bx,1
        add bx,[car_y0]
        xor ax,ax
        mov cx,320
        mov dx,1
        mov si,WALLS
        call rect
        mov dx,[car_h]
        mov cl,2
        shr dx,cl
        inc dx
        mov [lt_h],dx
        mov bx,[car_yb]
        sub bx,dx
        xor ax,ax
        mov cx,320
        mov si,YELLOW
        call rect
        mov ax,[lw]
        shr ax,1
        or ax,ax
        jnz .sw
        mov ax,1
.sw:    mov [lt_w],ax
        mov word [ee],-4
.k:     mov ax,[ee]
        mov cl,3
        shl ax,cl
        sub ax,4
        call latx8
        mov [lx],ax
        mov bx,[car_y0]
        mov cx,1
        mov dx,[car_h]
        mov si,WALLS
        call rect
        mov ax,[lx]
        mov bx,[car_yb]
        sub bx,[lt_h]
        mov cx,[lt_w]
        mov dx,[lt_h]
        mov si,BLACK
        call rect
        inc word [ee]
        cmp word [ee],8
        jle .k
        ret

draw_sensor:
        mov ax,112
        mov bx,122
        mov dl,LGRAY
        call setpos
        mov si,s_sensor
        call print
        mov ax,[sensor_d]
        cmp ax,99
        jbe .n
        mov ax,99
.n:     call numstr
        mov si,nbuf
        call print
        mov si,s_m
        call print

        mov ax,16
        sub ax,[sensor_d]
        jg .pos
        xor ax,ax
        jmp .have
.pos:   shr ax,1
        cmp ax,8
        jbe .have
        mov ax,8
.have:  mov [lit],ax
        xor bp,bp
.seg:
        mov si,OFFCOL
        cmp bp,[lit]
        jae .col
        mov si,GREEN
        cmp bp,3
        jb .col
        mov si,YELLOW
        cmp bp,5
        jb .col
        mov si,RED
.col:
        mov ax,bp
        mov bx,10
        mul bx
        add ax,120
        mov bx,134
        mov cx,8
        mov dx,5
        call rect
        inc bp
        cmp bp,8
        jb .seg
        ret

drive_input:
        mov al,[lastkey]
        mov byte [lastkey],0
        cmp al,01h
        jne .k1
        mov byte [mode_done],9
        ret
.k1:    push ax
        call update_rpm
        pop ax
        cmp byte [gear_state],'P'
        jne .normal
        mov byte [throtphase],0
        mov byte [rev],0
        mov byte [braking],0
        cmp al,19h
        je .park_drive
        jmp .ret
.park_drive:
        mov byte [gear_state],'D'
        ret
.normal:
       call steer_keys
.gear_n: cmp al,31h
        jne .gear_p
        cmp word [speed],0
        jne .gear_p
        mov byte [gear_state],'N'
        mov byte [rev],0
        jmp .drive_keys
.gear_p: cmp al,19h
        jne .drive_keys
        cmp word [speed],0
        jne .drive_keys
        mov byte [gear_state],'P'
        mov byte [rev],0
        ret
.drive_keys:
        cmp byte [keys+39h],0
        jne .space
        cmp al,39h
        je .space
        cmp byte [keys+50h],0
        je .check_down_key
        jmp .down_input
.check_down_key:
        cmp al,50h
        jne .check_up_key
        jmp .down_input
.check_up_key:
        cmp byte [keys+48h],0
        je .noup
        mov byte [gear_state],'D'
        inc byte [throtphase]
        cmp byte [throtphase],3
        jb .throttle_done
        mov byte [throtphase],0
        mov ax,[speed]
        add ax,[accel]
        cmp ax,[maxspeed]
        jbe .su
        mov ax,[maxspeed]
.su:    mov [speed],ax
        jmp .drive_mode
.throttle_done:
        jmp .drive_mode
.noup:
        mov byte [throtphase],0
        mov ax,[speed]
        or ax,ax
        jz .drive_mode
        inc byte [coast_ph]
        test byte [coast_ph],7
        jnz .drive_mode
        dec ax
        mov [speed],ax
.drive_mode:
        mov byte [rev],0
        mov byte [braking],0
        jmp .ret
.space:
        mov byte [throtphase],0
        mov byte [rev],0
        mov byte [braking],0
        mov ax,[speed]
        or ax,ax
        jz .ret
        mov byte [braking],1
        dec ax
        mov [speed],ax
        jnz .ret
        mov byte [braking],0
        jmp .ret
.down_input:
        mov byte [throtphase],0
        mov byte [rev],0
        mov byte [braking],0
        cmp word [speed],0
        je .reverse
        mov byte [braking],1
        mov ax,[speed]
        sub ax,[brake]
        jns .sb
        xor ax,ax
.sb:    mov [speed],ax
        or ax,ax
        jnz .ret
        mov byte [braking],0
        jmp .ret
.reverse:
        mov byte [gear_state],'R'
        mov byte [rev],1
.ret:   ret

steer_keys:
        push ax
        push bx
        mov bx,[lane_f]
        cmp byte [keys+4Bh],0
        je .r
        sub bx,2
        mov word [ind_dir],0
        mov word [steer],-4
        jmp .mark
.r:     cmp byte [keys+4Dh],0
        je .done
        add bx,2
        mov word [ind_dir],1
        mov word [steer],4
.mark:  mov word [ind_timer],30
        mov byte [steer_timer],8
.done:  cmp bx,0
        jge .lo
        xor bx,bx
.lo:    mov ax,[maxlane]
        shl ax,1
        shl ax,1
        shl ax,1
        cmp bx,ax
        jle .hi
        mov bx,ax
.hi:    mov [lane_f],bx
        add bx,4
        shr bx,1
        shr bx,1
        shr bx,1
        mov [lane],bx
        pop bx
        pop ax
        ret

update_rpm:
        mov ax,[speed]
        mov bx,28
        mul bx
        add ax,900
        mov bx,ax
        cmp byte [rev],0
        je .nr
        mov bx,1500
.nr:    cmp byte [keys+48h],0
        je .eas
        add bx,1200
        cmp byte [gear_state],'P'
        je .race
        cmp byte [gear_state],'N'
        jne .cap
.race:  mov bx,7000
.cap:   cmp bx,7800
        jbe .eas
        mov bx,7800
.eas:   mov ax,[rpm]
        cmp ax,bx
        jb .up
        sub ax,60
        cmp ax,bx
        jae .st
        mov ax,bx
        jmp .st
.up:    add ax,90
        cmp ax,bx
        jbe .st
        mov ax,bx
.st:    mov [rpm],ax
        ret

draw_menu:
        call draw_street
        call clear_ground
        mov ax,34
        mov bx,16
        mov dl,BLACK
        call setpos
        mov si,s_title
        call print2
        mov ax,32
        mov bx,14
        mov dl,YELLOW
        call setpos
        mov si,s_title
        call print2
        mov ax,70
        mov bx,52
        mov cx,180
        mov dx,84
        mov si,ORANGE
        call rect
        mov ax,72
        mov bx,54
        mov cx,176
        mov dx,80
        mov si,BLACK
        call rect
        mov ax,90
        mov bx,62
        mov dl,WHITE
        call setpos
        mov si,s_m1
        call print
        mov ax,90
        mov bx,76
        mov dl,WHITE
        call setpos
        mov si,s_m2
        call print
        mov ax,90
        mov bx,90
        mov dl,WHITE
        call setpos
        mov si,s_m3
        call print
        mov ax,90
        mov bx,104
        mov dl,LGRAY
        call setpos
        mov si,s_m4
        call print
        mov ax,90
        mov bx,120
        mov dl,YELLOW
        call setpos
        cmp byte [bike_mode],0
        jne .bike_selected
        mov si,s_car_sel
        jmp .vehicle_print
.bike_selected:
        mov si,s_bike_sel
.vehicle_print:
        call print
        ret

clear_ground:
        mov ax,0
        mov bx,167
        mov cx,320
        mov dx,33
        mov si,ROAD
        call rect
        ret

draw_cockpit:
        mov ax,0
        mov bx,140
        mov cx,320
        mov dx,3
        mov si,PANEL2
        call rect
        mov ax,0
        mov bx,143
        mov cx,320
        mov dx,2
        mov si,STEEL
        call rect
        ret

draw_dash:
        cmp byte [bike_mode],0
        je .truck
        call draw_bike_hud
        ret
.truck: mov ax,0
        mov bx,145
        mov cx,320
        mov dx,55
        mov si,PANEL
        call rect
        mov ax,0
        mov bx,143
        mov cx,320
        mov dx,2
        mov si,STEEL
        call rect
        mov ax,0
        mov bx,146
        mov cx,320
        mov dx,3
        mov si,PANEL2
        call rect
        call draw_fuelgauge
        call draw_pedals
        call draw_tach
        call draw_speedo
        call draw_indicators
        call draw_auto_gear
        call draw_wheel
        ret

draw_bike_hud:
        mov ax,4
        mov bx,187
        mov cx,168
        mov dx,11
        mov si,BLACK
        call rect
        mov ax,8
        mov bx,190
        mov dl,YELLOW
        call setpos
        mov al,[gear_state]
        call put_char
        mov al,' '
        call put_char
        mov ax,[speed]
        call num3str
        mov si,nbuf
        call print
        mov si,s_kmh
        call print
        mov si,s_fuel2
        call print
        mov ax,[fuel]
        call numstr
        mov si,nbuf
        call print
        ret

draw_pedals:
        mov word [pc1],STEEL
        mov word [pc2],DGRAY
        mov word [pc3],PANEL2
        cmp byte [braking],0
        je .bp
        mov word [pc1],PANEL2
        mov word [pc2],PANEL
        mov word [pc3],BLACK
.bp:
        mov ax,8
        mov bx,170
        mov cx,31
        mov dx,28
        mov si,BLACK
        call rect
        mov ax,10
        mov bx,171
        mov cx,27
        mov dx,26
        mov si,[pc1]
        call rect
        mov ax,12
        mov bx,173
        mov cx,23
        mov dx,22
        mov si,[pc2]
        call rect
        xor bp,bp
.brake: mov ax,14
        mov bx,bp
        shl bx,1
        shl bx,1
        add bx,176
        mov cx,19
        mov dx,2
        mov si,[pc3]
        call rect
        inc bp
        cmp bp,5
        jb .brake
        mov ax,47
        mov bx,157
        mov cx,24
        mov dx,42
        mov si,BLACK
        call rect
        mov ax,49
        mov bx,158
        mov cx,20
        mov dx,40
        mov si,STEEL
        call rect
        mov ax,51
        mov bx,160
        mov cx,16
        mov dx,36
        mov si,DGRAY
        call rect
        xor bp,bp
.accel: mov ax,53
        mov bx,bp
        shl bx,1
        shl bx,1
        add bx,163
        mov cx,12
        mov dx,2
        mov si,PANEL2
        call rect
        inc bp
        cmp bp,8
        jb .accel
        ret

draw_auto_gear:
        mov ax,134
        mov bx,168
        mov cx,52
        mov dx,18
        mov si,BLACK
        call rect
        mov ax,136
        mov bx,170
        mov cx,48
        mov dx,14
        mov si,NAVY
        call rect
        mov ax,140
        mov bx,173
        mov dl,LGRAY
        cmp byte [gear_state],'P'
        jne .p_dim
        mov dl,GREEN
.p_dim: call setpos
        mov al,'P'
        call put_char
        mov ax,151
        mov bx,173
        mov dl,LGRAY
        cmp byte [gear_state],'R'
        jne .r_dim
        mov dl,RED
.r_dim: call setpos
        mov al,'R'
        call put_char
        mov ax,162
        mov bx,173
        mov dl,LGRAY
        cmp byte [gear_state],'N'
        jne .n_dim
        mov dl,YELLOW
.n_dim: call setpos
        mov al,'N'
        call put_char
        mov ax,173
        mov bx,173
        mov dl,LGRAY
        cmp byte [gear_state],'D'
        jne .d_dim
        mov dl,GREEN
.d_dim: call setpos
        mov al,'D'
        call put_char
        ret

draw_speedo:
        mov word [dcx],216
        mov word [dcy],172
        mov word [dr],24
        mov word [dtp],sq24
        mov word [dcol],STEEL
        call disk
        mov word [dr],22
        mov word [dtp],sq22
        mov word [dcol],BLACK
        call disk
        mov word [tk],0
.t:     mov ax,[tk]
        mov bx,60
        mul bx
        mov bx,1050
        sub bx,ax
        jge .p
        add bx,1800
.p:     mov ax,bx
        xor dx,dx
        mov bx,25
        div bx
        mov [nai],ax
        mov word [ncx],216
        mov word [ncy],172
        mov word [nlen],21
        mov word [nsq],0
        mov word [nth],0
        mov word [nr0],18
        test word [tk],1
        jnz .c
        mov word [nr0],16
.c:     mov word [ncol],WHITE
        cmp word [tk],16
        jb .g
        mov word [ncol],NEEDLE
.g:     call needle
        inc word [tk]
        cmp word [tk],20
        jbe .t
        mov ax,[speed]
        call num3str
        mov ax,204
        mov bx,181
        mov dl,YELLOW
        call setpos
        mov si,nbuf
        call print
        mov ax,155
        mov bx,188
        mov dl,LGRAY
        call setpos
        mov si,s_kmh
        call print
        mov ax,[speed]
        mov bx,6
        mul bx
        mov bx,1050
        sub bx,ax
        jge .q
        add bx,1800
.q:     mov ax,bx
        xor dx,dx
        mov bx,25
        div bx
        mov [nai],ax
        mov word [ncx],216
        mov word [ncy],172
        mov word [nr0],1
        mov word [nlen],18
        mov word [nsq],0
        mov word [nth],0
        mov word [ncol],NEEDLE
        call needle
        mov word [dcx],216
        mov word [dcy],172
        mov word [dr],4
        mov word [dtp],sq5
        mov word [dcol],DGRAY
        call disk
        ret

draw_fuelgauge:
        mov ax,10
        mov bx,147
        mov dl,LGRAY
        call setpos
        mov si,s_fuel
        call print
        mov ax,43
        mov bx,148
        mov cx,36
        mov dx,7
        mov si,BLACK
        call rect
        mov ax,[fuel]
        mov bx,8
        mul bx
        mov bx,100
        div bx
        cmp ax,8
        jbe .count
        mov ax,8
.count: mov [dash_n],ax
        xor bp,bp
.seg:   mov ax,bp
        mov cl,2
        shl ax,cl
        add ax,45
        mov bx,149
        mov cx,4
        mov dx,5
        mov si,DGRAY
        cmp bp,[dash_n]
        jae .paint
        mov si,GREEN
        cmp word [fuel],25
        ja .paint
        mov si,YELLOW
        cmp word [fuel],10
        ja .paint
        mov si,RED
.paint: call rect
        inc bp
        cmp bp,8
        jb .seg
        ret

draw_tach:
        mov word [dcx],104
        mov word [dcy],172
        mov word [dr],24
        mov word [dtp],sq24
        mov word [dcol],STEEL
        call disk
        mov word [dr],22
        mov word [dtp],sq22
        mov word [dcol],BLACK
        call disk
        mov word [tk],0
.t:     mov ax,[tk]
        mov bx,60
        mul bx
        mov bx,1050
        sub bx,ax
        jge .p
        add bx,1800
.p:     mov ax,bx
        xor dx,dx
        mov bx,25
        div bx
        mov [nai],ax
        mov word [ncx],104
        mov word [ncy],172
        mov word [nr0],18
        mov word [nlen],21
        mov word [nsq],0
        mov word [nth],0
        mov word [ncol],WHITE
        cmp word [tk],16
        jb .g
        mov word [ncol],NEEDLE
.g:     call needle
        inc word [tk]
        cmp word [tk],20
        jbe .t
        mov ax,92
        mov bx,181
        mov dl,LGRAY
        call setpos
        mov si,s_rpm
        call print
        mov ax,[rpm]
        xor dx,dx
        mov bx,40
        div bx
        mov bx,6
        mul bx
        mov bx,1050
        sub bx,ax
        jge .q
        add bx,1800
.q:     mov ax,bx
        xor dx,dx
        mov bx,25
        div bx
        mov [nai],ax
        mov word [ncx],104
        mov word [ncy],172
        mov word [nr0],1
        mov word [nlen],18
        mov word [nsq],0
        mov word [nth],0
        mov word [ncol],NEEDLE
        call needle
        mov word [dcx],104
        mov word [dcy],172
        mov word [dr],4
        mov word [dtp],sq5
        mov word [dcol],DGRAY
        call disk
        ret

draw_indicators:
        mov word [acol],AGOFF
        cmp word [ind_timer],0
        je .l1
        cmp word [ind_dir],0
        jne .l1
        test word [fcnt],4
        jnz .l1
        mov word [acol],AGON
.l1:    mov ax,134
        xor di,di
        call draw_arrow
        mov word [acol],AGOFF
        cmp word [ind_timer],0
        je .r1
        cmp word [ind_dir],1
        jne .r1
        test word [fcnt],4
        jnz .r1
        mov word [acol],AGON
.r1:    mov ax,173
        mov di,1
        call draw_arrow
        mov si,HAZOFF
        cmp word [msg_timer],0
        je .h1
        test word [fcnt],4
        jnz .h1
        mov si,RED
.h1:    xor bp,bp
.h:     mov al,[hwtab+bp]
        xor ah,ah
        mov bx,160
        sub bx,ax
        mov ax,bx
        mov bx,bp
        add bx,149
        mov cx,1
        mov dx,1
        call rect
        mov al,[hwtab+bp]
        xor ah,ah
        add ax,160
        mov bx,bp
        add bx,149
        mov cx,1
        mov dx,1
        call rect
        inc bp
        cmp bp,11
        jb .h
        mov ax,154
        mov bx,160
        mov cx,13
        mov dx,1
        mov si,HAZOFF
        call rect
        ret

draw_arrow:
        mov [ax0],ax
        mov si,[acol]
        cmp di,0
        jne .right
        xor bp,bp
.h:     mov ax,[ax0]
        add ax,bp
        mov bx,154
        sub bx,bp
        mov cx,1
        mov dx,bp
        shl dx,1
        add dx,2
        call rect
        inc bp
        cmp bp,5
        jb .h
        mov ax,[ax0]
        add ax,5
        mov bx,153
        mov cx,8
        mov dx,4
        call rect
        ret
.right: mov ax,[ax0]
        mov bx,153
        mov cx,8
        mov dx,4
        call rect
        xor bp,bp
.h2:    mov ax,[ax0]
        add ax,8
        add ax,bp
        mov bx,150
        add bx,bp
        mov cx,1
        mov dx,10
        mov di,bp
        shl di,1
        sub dx,di
        call rect
        inc bp
        cmp bp,5
        jb .h2
        ret

draw_wheel:
        mov bp,146
.w:     mov ax,bp
        sub ax,172
        jge .p
        neg ax
.p:     mov bx,ax
        cmp bx,26
        jbe .ok
        jmp .nw
.ok:    mov al,[wheel_out+bx]
        xor ah,ah
        mov [wo],ax
        mov word [wi],0
        cmp bx,19
        jae .have
        mov al,[wheel_in+bx]
        xor ah,ah
        mov [wi],ax
.have:  mov ax,282
        sub ax,[wo]
        mov bx,bp
        mov dx,1
        mov si,WHEELC
        cmp word [wi],0
        jne .ring
        mov cx,[wo]
        shl cx,1
        call rect
        jmp .nw
.ring:  mov cx,[wo]
        sub cx,[wi]
        call rect
        mov ax,282
        add ax,[wi]
        mov cx,[wo]
        sub cx,[wi]
        mov bx,bp
        mov dx,1
        mov si,WHEELC
        call rect
.nw:    inc bp
        cmp bp,199
        jae .sp
        jmp .w
.sp:    mov word [ncx],282
        mov word [ncy],172
        mov word [nr0],8
        mov word [nlen],24
        mov word [nsq],1
        mov word [nth],1
        mov word [ncol],WHEELC
        mov word [tk],0
.s:     mov bx,[tk]
        mov ax,[spoke_base+bx]
        sub ax,[steer]
        add ax,72
        cmp ax,72
        jb .a
        sub ax,72
.a:     mov [nai],ax
        call needle
        add word [tk],2
        cmp word [tk],6
        jb .s
        mov word [dcx],282
        mov word [dcy],172
        mov word [dr],9
        mov word [dtp],sq9
        mov word [dcol],DGRAY
        call disk
        mov word [dr],5
        mov word [dtp],sq5
        mov word [dcol],HUBC
        call disk
        ret

draw_timebar:
        mov ax,8
        mov bx,40
        mov cx,6
        mov dx,100
        mov si,BLACK
        call rect
        mov ax,[time_left]
        mov bx,100
        mul bx
        div word [time_max]
        mov dx,ax
        mov bx,140
        sub bx,ax
        mov ax,8
        mov cx,6
        mov si,RED
        call rect
        ret

draw_drive_hud:
        mov ax,18
        mov bx,1
        mov cx,142
        mov dx,35
        mov si,PANEL2
        call rect
        mov ax,20
        mov bx,3
        mov cx,138
        mov dx,31
        mov si,BLACK
        call rect
        mov ax,25
        mov bx,4
        mov dl,YELLOW
        call setpos
        mov si,s_score
        call print
        mov ax,[score]
        call numstr
        mov si,nbuf
        call print
        mov ax,25
        mov bx,14
        mov dl,WHITE
        call setpos
        mov si,s_time
        call print
        mov ax,[time_left]
        call numstr
        mov si,nbuf
        call print
        mov ax,25
        mov bx,24
        mov dl,WHITE
        call setpos
        mov si,s_dist
        call print
        mov ax,[dist]
        call numstr
        mov si,nbuf
        call print
        mov si,s_of
        call print
        ret

draw_parking_hud:
        mov ax,18
        mov bx,1
        mov cx,182
        mov dx,35
        mov si,PANEL2
        call rect
        mov ax,20
        mov bx,3
        mov cx,178
        mov dx,31
        mov si,BLACK
        call rect
        mov ax,25
        mov bx,4
        mov dl,YELLOW
        call setpos
        mov si,s_pk1
        call print
        mov ax,25
        mov bx,14
        mov dl,WHITE
        call setpos
        mov si,s_pk2
        call print
        mov ax,25
        mov bx,24
        mov dl,WHITE
        call setpos
        mov si,s_time
        call print
        mov ax,[time_left]
        call numstr
        mov si,nbuf
        call print
        mov si,s_space
        call print
        mov si,s_score
        call print
        mov ax,[score]
        call numstr
        mov si,nbuf
        call print
        ret

draw_lanepanel:
        mov ax,[maxlane]
        inc ax
        mov [lane_count],ax
        mov cl,3
        shl ax,cl
        mov cx,ax
        add cx,4
        mov ax,205
        mov bx,2
        mov dx,26
        mov si,LANEON
        call rect
        mov ax,[lane_count]
        mov cl,3
        shl ax,cl
        mov cx,ax
        add cx,2
        mov ax,206
        mov bx,3
        mov dx,24
        mov si,LANEBG
        call rect
        xor bp,bp
.l:     mov ax,bp
        mov cl,3
        shl ax,cl
        add ax,206
        mov [ax0],ax
        mov word [acol],LANEOFF
        cmp bp,[plane]
        jne .a
        mov ax,[ax0]
        mov bx,4
        mov cx,8
        mov dx,22
        mov si,ORANGED
        call rect
        mov word [acol],LANEON
.a:     mov si,[acol]
        mov ax,[ax0]
        add ax,4
        mov bx,7
        mov cx,1
        mov dx,1
        call rect
        mov ax,[ax0]
        add ax,3
        mov bx,8
        mov cx,3
        call rect
        mov ax,[ax0]
        add ax,2
        mov bx,9
        mov cx,5
        call rect
        mov ax,[ax0]
        add ax,1
        mov bx,10
        mov cx,7
        call rect
        mov ax,[ax0]
        add ax,3
        mov bx,11
        mov cx,3
        mov dx,13
        call rect
        inc bp
        cmp bp,[lane_count]
        jb .l
        ret

show_result:
        mov al,[mode_done]
        cmp al,9
        jne .show
        ret
.show:
        mov si,s_done1
        cmp al,1
        je .go
        mov si,s_done2
        cmp al,2
        je .go
        mov si,s_done3
        cmp al,3
        je .go
        mov si,s_done4
        cmp al,4
        je .go
        mov si,s_done5
        cmp al,5
        je .go
        mov si,s_done6
.go:
        mov [msgptr],si
        mov ax,60
        mov bx,66
        mov cx,200
        mov dx,58
        mov si,WHITE
        call rect
        mov ax,62
        mov bx,68
        mov cx,196
        mov dx,54
        mov si,BLACK
        call rect
        mov si,[msgptr]
        mov bx,76
        mov dl,YELLOW
        call center_print
        mov ax,100
        mov bx,92
        mov dl,WHITE
        call setpos
        mov si,s_score
        call print
        mov ax,[score]
        call numstr
        mov si,nbuf
        call print
        mov si,s_any
        mov bx,108
        mov dl,LGRAY
        call center_print
        call blit
        mov byte [lastkey],0
.k:     cmp byte [lastkey],0
        je .k
        mov byte [lastkey],0
        ret

lanew:
        push bx
        push dx
        mov bx,5
        mul bx
        mov bx,3
        div bx
        add ax,8
        shl ax,1
        xor dx,dx
        mov bx,3
        div bx
        pop dx
        pop bx
        ret

latx:
        mov cl,3
        shl ax,cl
latx8:
        sub ax,[view_lane]
        imul word [lw]
        mov cl,3
        sar ax,cl
        add ax,160
        ret

rect:
        push ax
        push bx
        push cx
        push dx
        push di
        push es
        cmp cx,0
        jle .out
        cmp dx,0
        jle .out
        cmp bx,0
        jl .out
        cmp bx,200
        jge .out
        mov di,bx
        add di,dx
        cmp di,200
        jle .yok
        mov dx,200
        sub dx,bx
.yok:   cmp ax,0
        jge .xok
        add cx,ax
        xor ax,ax
.xok:   mov di,ax
        add di,cx
        cmp di,320
        jle .rok
        mov cx,320
        sub cx,ax
.rok:   cmp cx,0
        jle .out
        mov es,[bufseg]
        cld
        push dx
        push ax
        mov ax,320
        mul bx
        pop di
        add di,ax
        pop dx
        mov ax,si
        mov ah,al
        mov bx,320
        sub bx,cx
.row:   push cx
        shr cx,1
        rep stosw
        jnc .even
        stosb
.even:  pop cx
        add di,bx
        dec dx
        jnz .row
.out:   pop es
        pop di
        pop dx
        pop cx
        pop bx
        pop ax
        ret

plot:
        push ax
        push bx
        push di
        push es
        cmp ax,320
        jae .o
        cmp bx,200
        jae .o
        mov es,[bufseg]
        push dx
        mov di,ax
        mov ax,320
        mul bx
        add di,ax
        pop dx
        mov [es:di],dl
.o:     pop es
        pop di
        pop bx
        pop ax
        ret

plot2:
        call plot
        inc ax
        call plot
        inc bx
        call plot
        dec ax
        call plot
        dec bx
        ret





needle:
        mov ax,[nr0]
        mov [nr],ax
.r:     mov bx,[nai]
        add bx,18
        cmp bx,72
        jb .c1
        sub bx,72
.c1:    mov al,[sin72+bx]
        cbw
        imul word [nr]
        mov cl,7
        sar ax,cl
        add ax,[ncx]
        mov [npx],ax
        mov bx,[nai]
        mov al,[sin72+bx]
        cbw
        imul word [nr]
        mov cl,7
        sar ax,cl
        cmp word [nsq],0
        je .ns
        mov bx,ax
        sar bx,1
        sar bx,1
        sub ax,bx
.ns:    mov bx,[ncy]
        sub bx,ax
        mov ax,[npx]
        mov dl,[ncol]
        cmp word [nth],0
        jne .th
        call plot
        inc ax
        call plot
        jmp .nx
.th:    call plot2
.nx:    inc word [nr]
        mov ax,[nr]
        cmp ax,[nlen]
        ja .e
        jmp .r
.e:     ret

disk:
        mov bp,[dr]
        neg bp
.l:     mov ax,[dcy]
        add ax,bp
        cmp ax,200
        jae .n
        mov [dyy],ax
        mov ax,bp
        or ax,ax
        jns .p
        neg ax
.p:     mov bx,ax
        mov si,[dtp]
        mov al,[si+bx]
        xor ah,ah
        mov cx,ax
        shl cx,1
        inc cx
        mov bx,[dcx]
        sub bx,ax
        mov ax,bx
        mov bx,[dyy]
        mov dx,1
        mov si,[dcol]
        call rect
.n:     inc bp
        cmp bp,[dr]
        jg .e
        jmp .l
.e:     ret

blit:
        push ax
        push cx
        push dx
        push si
        push di
        push ds
        push es
        mov dx,3DAh
.w1:    in al,dx
        test al,8
        jnz .w1
.w2:    in al,dx
        test al,8
        jz .w2
        mov ax,0A000h
        mov es,ax
        mov ds,[bufseg]
        xor si,si
        xor di,di
        mov cx,32000
        cld
        rep movsw
        pop es
        pop ds
        pop di
        pop si
        pop dx
        pop cx
        pop ax
        ret

setpos:
        mov [tx],ax
        mov [ty],bx
        mov [tcol],dl
        ret

put_char:
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        push ds
        push es
        xor ah,ah
        mov cl,3
        shl ax,cl
        mov si,ax
        add si,[fontoff]
        mov bl,[tcol]
        mov ax,[ty]
        mov dx,320
        mul dx
        add ax,[tx]
        mov di,ax
        mov es,[bufseg]
        mov ds,[fontseg]
        mov cx,8
.row:   lodsb
        mov dh,al
        mov dl,8
.col:   shl dh,1
        jnc .skip
        mov [es:di],bl
.skip:  inc di
        dec dl
        jnz .col
        add di,312
        loop .row
        pop es
        pop ds
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        add word [tx],8
        ret

put_char2:
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        push ds
        push es
        xor ah,ah
        mov cl,3
        shl ax,cl
        mov si,ax
        add si,[fontoff]
        mov bl,[tcol]
        mov ax,[ty]
        mov dx,320
        mul dx
        add ax,[tx]
        mov di,ax
        mov es,[bufseg]
        mov ds,[fontseg]
        mov cx,8
.row:   lodsb
        mov dh,al
        mov dl,8
.col:   shl dh,1
        jnc .skip
        mov [es:di],bl
        mov [es:di+1],bl
        mov [es:di+320],bl
        mov [es:di+321],bl
.skip:  add di,2
        dec dl
        jnz .col
        add di,624
        loop .row
        pop es
        pop ds
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        add word [tx],16
        ret

print:
        push ax
        push si
.l:     lodsb
        or al,al
        jz .d
        call put_char
        jmp .l
.d:     pop si
        pop ax
        ret

print2:
        push ax
        push si
.l:     lodsb
        or al,al
        jz .d
        call put_char2
        jmp .l
.d:     pop si
        pop ax
        ret

center_print:
        push ax
        push cx
        push si
        xor cx,cx
.len:   lodsb
        or al,al
        jz .e
        inc cx
        jmp .len
.e:     pop si
        push si
        shl cx,1
        shl cx,1
        mov ax,160
        sub ax,cx
        call setpos
        call print
        pop si
        pop cx
        pop ax
        ret

numstr:
        push ax
        push bx
        push cx
        push dx
        push di
        mov di,nbuf
        xor cx,cx
        mov bx,10
.a:     xor dx,dx
        div bx
        push dx
        inc cx
        or ax,ax
        jnz .a
.b:     pop ax
        add al,'0'
        mov [di],al
        inc di
        loop .b
        mov byte [di],0
        pop di
        pop dx
        pop cx
        pop bx
        pop ax
        ret

num3str:
        push ax
        push bx
        push dx
        push di
        mov di,nbuf
        xor dx,dx
        mov bx,100
        div bx
        add al,'0'
        mov [di],al
        mov ax,dx
        xor dx,dx
        mov bx,10
        div bx
        add al,'0'
        mov [di+1],al
        add dl,'0'
        mov [di+2],dl
        mov byte [di+3],0
        pop di
        pop dx
        pop bx
        pop ax
        ret

draw_car:
        push ax
        push bx
        push cx
        push dx
        push si
        mov [car_row],ax
        mov [car_slot],bx
        call lanew
        mov [lw],ax
        mov ax,[car_slot]
        call latx
        cmp byte [player_view],0
        je .center_ok
        mov ax,[lane_f]
        call latx8
.center_ok:
        mov [car_cx],ax
        mov ax,[lw]
        mov bx,3
        mul bx
        mov bx,5
        div bx
        mov [car_w],ax
        mov bx,5
        mul bx
        mov cl,3
        shr ax,cl
        cmp ax,3
        jae .h
        mov ax,3
.h:     mov [car_h],ax
        mov ax,[car_w]
        shr ax,1
        mov bx,[car_cx]
        sub bx,ax
        mov [car_x0],bx
        mov ax,[car_row]
        add ax,87
        mov [car_yb],ax
        sub ax,[car_h]
        mov [car_y0],ax

        mov ax,[car_w]
        mov cl,3
        shr ax,cl
        add ax,[car_w]
        mov [lt_w],ax
        mov ax,[car_w]
        mov cl,4
        shr ax,cl
        mov bx,[car_x0]
        sub bx,ax
        mov ax,bx
        mov bx,[car_h]
        mov cl,3
        shr bx,cl
        neg bx
        add bx,[car_yb]
        mov dx,[car_h]
        shr dx,1
        shr dx,1
        inc dx
        mov cx,[lt_w]
        mov si,SHADOW
        call rect

        mov ax,[car_h]
        mov bx,3
        mul bx
        mov cl,3
        shr ax,cl
        mov [car_hc],ax
        mov ax,[car_h]
        sub ax,[car_hc]
        mov bx,[car_h]
        mov cl,3
        shr bx,cl
        sub ax,bx
        mov [car_hb],ax

        mov ax,[car_x0]
        mov bx,[car_y0]
        add bx,[car_hc]
        mov cx,[car_w]
        mov dx,[car_hb]
        mov si,[ccol]
        call rect

        mov ax,[car_w]
        mov cl,3
        shr ax,cl
        add ax,[car_x0]
        mov bx,[car_y0]
        mov cx,[car_w]
        mov dx,cx
        shr dx,1
        shr dx,1
        sub cx,dx
        mov dx,[car_hc]
        mov si,[ccol]
        call rect

        mov ax,[car_w]
        mov cl,3
        shr ax,cl
        add ax,[car_x0]
        inc ax
        mov bx,[car_y0]
        inc bx
        mov cx,[car_w]
        mov dx,cx
        shr dx,1
        shr dx,1
        sub cx,dx
        sub cx,2
        mov dx,[car_hc]
        dec dx
        mov si,NAVY
        call rect

        mov ax,[car_x0]
        add ax,2
        mov bx,[car_y0]
        add bx,[car_hc]
        inc bx
        mov cx,[car_w]
        sub cx,4
        mov dx,1
        mov si,WINLT
        call rect

        mov ax,[car_x0]
        mov bx,[car_y0]
        add bx,[car_hc]
        add bx,[car_hb]
        mov dx,[car_h]
        mov cl,3
        shr dx,cl
        inc dx
        mov cx,[car_w]
        mov si,SHADOW
        call rect

        mov ax,[car_w]
        mov cl,3
        shr ax,cl
        inc ax
        mov [lt_w],ax
        mov ax,[car_hb]
        mov cl,2
        shr ax,cl
        inc ax
        mov [lt_h],ax
        mov ax,[car_w]
        mov cl,5
        shr ax,cl
        inc ax
        mov [lt_off],ax
        mov bx,[car_y0]
        add bx,[car_hc]
        inc bx
        mov [lt_y],bx
        mov ax,[car_x0]
        add ax,[lt_off]
        mov bx,[lt_y]
        mov cx,[lt_w]
        mov dx,[lt_h]
        mov si,TAIL
        call rect
        mov ax,[car_x0]
        add ax,[car_w]
        sub ax,[lt_off]
        sub ax,[lt_w]
        mov bx,[lt_y]
        mov cx,[lt_w]
        mov dx,[lt_h]
        mov si,TAIL
        call rect

        mov ax,[car_w]
        mov cl,3
        shr ax,cl
        inc ax
        mov [lt_w],ax
        mov ax,[car_hb]
        mov cl,3
        shr ax,cl
        inc ax
        mov [lt_h],ax
        mov ax,[car_w]
        mov cl,4
        shr ax,cl
        mov bx,[car_cx]
        sub bx,ax
        mov ax,bx
        mov bx,[car_hb]
        shr bx,1
        add bx,[car_y0]
        add bx,[car_hc]
        mov cx,[lt_w]
        mov dx,[lt_h]
        mov si,WHITE
        call rect
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        ret

draw_cone:
        push ax
        push bx
        push cx
        push dx
        push si
        mov [car_row],ax
        mov [car_slot],bx
        call lanew
        mov [lw],ax
        mov ax,[car_slot]
        call latx
        mov [car_cx],ax
        mov ax,[lw]
        xor dx,dx
        mov bx,3
        div bx
        add ax,3
        mov [car_h],ax
        xor dx,dx
        mov bx,3
        div bx
        or ax,ax
        jnz .s
        mov ax,1
.s:     mov [lt_h],ax
        mov ax,[car_h]
        mov cl,3
        shr ax,cl
        or ax,ax
        jnz .u
        mov ax,1
.u:     mov [lt_w],ax
        mov ax,[car_row]
        add ax,87
        mov [car_y0],ax

        mov ax,[lt_w]
        mov bx,ax
        shl ax,1
        add ax,bx
        mov cx,ax
        shl cx,1
        mov bx,[car_cx]
        sub bx,ax
        mov ax,bx
        mov bx,[car_y0]
        sub bx,[lt_h]
        mov dx,[lt_h]
        mov si,ORANGE
        call rect

        mov ax,[lt_w]
        shl ax,1
        mov cx,ax
        shl cx,1
        mov bx,[car_cx]
        sub bx,ax
        mov ax,bx
        mov bx,[car_y0]
        sub bx,[lt_h]
        sub bx,[lt_h]
        mov dx,[lt_h]
        mov si,WHITE
        call rect

        mov ax,[lt_w]
        mov cx,ax
        shl cx,1
        mov bx,[car_cx]
        sub bx,ax
        mov ax,bx
        mov bx,[car_y0]
        sub bx,[lt_h]
        sub bx,[lt_h]
        sub bx,[lt_h]
        mov dx,[lt_h]
        mov si,ORANGE
        call rect
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        ret

