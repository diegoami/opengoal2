;@range 2139:0000-0115
; A unit's initialisation: allocates the sixteen heap arrays with get_mem_zeroed(var p; size), then
; set_union_A943 := set_const_695A + set_const_697A. The first five sizes are the first five blocks of GOAL.DAT.
allocate_arrays:
        push bp
        mov bp, sp
        sub sp, strict byte 0x20
        mov di, dat_block_1
        push ds
        push di
        mov ax, 0x810
        push ax
        callf 214B, get_mem_zeroed
        mov di, dat_block_2
        push ds
        push di
        mov ax, 0x8387
        push ax
        callf 214B, get_mem_zeroed
        mov di, dat_block_3
        push ds
        push di
        mov ax, 0xbf5
        push ax
        callf 214B, get_mem_zeroed
        mov di, dat_block_4
        push ds
        push di
        mov ax, 0x6db
        push ax
        callf 214B, get_mem_zeroed
        mov di, dat_block_5
        push ds
        push di
        mov ax, 0x87
        push ax
        callf 214B, get_mem_zeroed
        mov di, countries
        push ds
        push di
        mov ax, 0x603f
        push ax
        callf 214B, get_mem_zeroed
        mov di, players
        push ds
        push di
        mov ax, 0xef24
        push ax
        callf 214B, get_mem_zeroed
        mov di, team_table
        push ds
        push di
        mov ax, 0x195
        push ax
        callf 214B, get_mem_zeroed
        mov di, game_state
        push ds
        push di
        mov ax, 0x10e
        push ax
        callf 214B, get_mem_zeroed
        mov di, game_block_A927
        push ds
        push di
        mov ax, 0x3c2
        push ax
        callf 214B, get_mem_zeroed
        mov di, game_block_A92B
        push ds
        push di
        mov ax, 0x4b48
        push ax
        callf 214B, get_mem_zeroed
        mov di, game_block_A92F
        push ds
        push di
        mov ax, 0x2448
        push ax
        callf 214B, get_mem_zeroed
        mov di, game_block_A933
        push ds
        push di
        mov ax, 0x1c00
        push ax
        callf 214B, get_mem_zeroed
        mov di, game_block_A937
        push ds
        push di
        mov ax, 0x348
        push ax
        callf 214B, get_mem_zeroed
        mov di, game_block_A93B
        push ds
        push di
        mov ax, 0x348
        push ax
        callf 214B, get_mem_zeroed
        mov di, game_block_A93F
        push ds
        push di
        mov ax, 0x1e0
        push ax
        callf 214B, get_mem_zeroed
        lea di, [bp-0x20]
        push ss
        push di
        mov di, set_const_695A
        push ds
        push di
        mov ax, 0x20
        push ax
        callf 23E4, set_load
        mov di, set_const_697A
        push ds
        push di
        callf 23E4, set_union
        mov di, set_union_A943
        push ds
        push di
        mov ax, 0x20
        push ax
        callf 23E4, set_store
        mov sp, bp
        pop bp
        retf
