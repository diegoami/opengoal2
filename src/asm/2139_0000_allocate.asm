;@range 2139:0000-0115
; A unit's initialisation: allocates the sixteen heap arrays with get_mem_zeroed(var p; size), then
; knockout_kinds := world_knockout + continental_cup. The first five sizes are the first five blocks of GOAL.DAT.
memory_start:
        push bp
        mov bp, sp
        sub sp, strict byte 0x20
        mov di, country_names
        push ds
        push di
        mov ax, 0x810
        push ax
        callf 214B, get_mem_zeroed
        mov di, player_names
        push ds
        push di
        mov ax, 0x8387
        push ax
        callf 214B, get_mem_zeroed
        mov di, initials
        push ds
        push di
        mov ax, 0xbf5
        push ax
        callf 214B, get_mem_zeroed
        mov di, manager_names
        push ds
        push di
        mov ax, 0x6db
        push ax
        callf 214B, get_mem_zeroed
        mov di, manager_initials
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
        mov di, pool
        push ds
        push di
        mov ax, 0x3c2
        push ax
        callf 214B, get_mem_zeroed
        mov di, fixtures
        push ds
        push di
        mov ax, 0x4b48
        push ax
        callf 214B, get_mem_zeroed
        mov di, country_fixtures
        push ds
        push di
        mov ax, 0x2448
        push ax
        callf 214B, get_mem_zeroed
        mov di, group_tables
        push ds
        push di
        mov ax, 0x1c00
        push ax
        callf 214B, get_mem_zeroed
        mov di, honours
        push ds
        push di
        mov ax, 0x348
        push ax
        callf 214B, get_mem_zeroed
        mov di, records
        push ds
        push di
        mov ax, 0x348
        push ax
        callf 214B, get_mem_zeroed
        mov di, scorers
        push ds
        push di
        mov ax, 0x1e0
        push ax
        callf 214B, get_mem_zeroed
        lea di, [bp-0x20]
        push ss
        push di
        mov di, world_knockout
        push ds
        push di
        mov ax, 0x20
        push ax
        callf 23E4, set_load
        mov di, continental_cup
        push ds
        push di
        callf 23E4, set_union
        mov di, knockout_kinds
        push ds
        push di
        mov ax, 0x20
        push ax
        callf 23E4, set_store
        mov sp, bp
        pop bp
        retf
