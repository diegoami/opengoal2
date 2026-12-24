;@range 1771:10E7-114B
; function country_rating(country: word): integer;
; with countries^[country] do
;   country_rating := ((5 - group) * (33 - group_rank) + (129 - world_rank)) div 2;
;
; 16-bit two's-complement arithmetic throughout: the product keeps its low word only, and the division
; is signed and truncates toward zero.
country_rating:
        push bp
        mov bp, sp
        sub sp, strict byte 6
        mov ax, word [bp+6]
        mov dx, COUNTRY_SIZE
        mul dx
        les di, [countries]
        add_ld di, ax
        mov word [bp-6], di
        mov word [bp-4], es
        les di, [bp-6]
        mov al, byte [es:di+COUNTRY_GROUP]
        xor ah, ah
        mov_ld dx, ax
        mov ax, 5
        sub_ld ax, dx
        mov_ld cx, ax
        les di, [bp-6]
        mov al, byte [es:di+COUNTRY_GROUP_RANK]
        xor ah, ah
        mov_ld dx, ax
        mov ax, 0x21
        sub_ld ax, dx
        imul cx
        mov_ld cx, ax
        les di, [bp-6]
        mov al, byte [es:di+COUNTRY_WORLD_RANK]
        xor ah, ah
        mov_ld dx, ax
        mov ax, 0x81
        sub_ld ax, dx
        add_ld ax, cx
        cwd
        mov cx, 2
        idiv cx
        mov word [bp-2], ax
        mov ax, word [bp-2]
        mov sp, bp
        pop bp
        retf 2
