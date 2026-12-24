;@range 0000:0000-00D5
; The main program.
;
; begin
;   { unit initialisation, in link order: System, Crt, 214B, 2139, 2138, 0791 }
;   if not ask_load_saved_game then begin
;     draw_title_screen; init_new_game; set_managed_countries;
;     for i := 1 to managers do welcome_new_manager(team_table[128 + i].country);
;     run_stage;
;     for i := 1 to managers do announce_stage(team_table[128 + i].country);
;   end;
;   main_menu_loop;
; end.   { Halt(0) }
;
; i is a global (DS:7B68). The loop limit is read once, before the loop, as Pascal requires.
r_0000_0000:
        callf 23E4, system_init
        callf 2382, crt_init
        callf 214B, unit_214b_init
        callf 2139, allocate_arrays
        callf 2138, unit_2138_init
        callf 0791, unit_0791_init
        push bp
        mov bp, sp
        sub sp, strict byte 2
        callf 1771, ask_load_saved_game
        or al, al
        je short L_0000_0030
        jmp near L_0000_00C6
L_0000_0030:
        callf 214B, draw_title_screen
        callf 1771, init_new_game
        callf 1771, set_managed_countries
        les di, [game_state]
        mov al, byte [es:di]
        xor ah, ah
        mov word [bp-2], ax
        mov ax, 1
        cmp ax, word [bp-2]
        ja short L_0000_0080
        mov word [manager_loop], ax
        jmp short L_0000_005C
L_0000_0058:
        inc word [manager_loop]
L_0000_005C:
        mov ax, word [manager_loop]
        add ax, strict word 0x80
        mov dx, 3
        mul dx
        les di, [team_table]
        add_ld di, ax
        mov al, byte [es:di]
        xor ah, ah
        push ax
        callf 000E, welcome_new_manager
        mov ax, word [manager_loop]
        cmp ax, word [bp-2]
        jne short L_0000_0058
L_0000_0080:
        callf 1771, run_stage
        les di, [game_state]
        mov al, byte [es:di]
        xor ah, ah
        mov word [bp-2], ax
        mov ax, 1
        cmp ax, word [bp-2]
        ja short L_0000_00C6
        mov word [manager_loop], ax
        jmp short L_0000_00A2
L_0000_009E:
        inc word [manager_loop]
L_0000_00A2:
        mov ax, word [manager_loop]
        add ax, strict word 0x80
        mov dx, 3
        mul dx
        les di, [team_table]
        add_ld di, ax
        mov al, byte [es:di]
        xor ah, ah
        push ax
        callf 000E, announce_stage
        mov ax, word [manager_loop]
        cmp ax, word [bp-2]
        jne short L_0000_009E
L_0000_00C6:
        callf 000E, main_menu_loop
        mov sp, bp
        pop bp
        xor ax, ax
        callf 23E4, system_halt
