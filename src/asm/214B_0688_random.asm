;@range 214B:0688-0723
; The random generator: next = word * 0x7ABD + 0x1B0F (mod 65536); a draw is (next * n) div 65536 + 1.
; n = 0 still steps the word and gives 1. DX of the first product is discarded.
;
; random_step(var w: word; n: word): word      an assembler body (it loads DS itself), Pascal frame
; random_1_to_n(n), random_is_one(n), random_coin_flip      compiled wrappers on rng_word_ptr^
random_step:
        push bp
        mov bp, sp
        sub sp, strict byte 2
        push ds
        lds si, [bp+8]
        push ds
        push si
        lodsw
        mov bx, 0x7abd
        mul bx
        add ax, strict word 0x1b0f
        pop di
        pop es
        stosw
        mul word [bp+6]
        pop ds
        inc dx
        mov word [bp-2], dx
        mov ax, word [bp-2]
        mov sp, bp
        pop bp
        retf 6
random_1_to_n:
        push bp
        mov bp, sp
        sub sp, strict byte 2
        les di, [rng_word_ptr]
        push es
        push di
        push word [bp+6]
        push cs
        call near random_step
        mov word [bp-2], ax
        mov ax, word [bp-2]
        mov sp, bp
        pop bp
        retf 2
random_is_one:
        push bp
        mov bp, sp
        sub sp, strict byte 2
        les di, [rng_word_ptr]
        push es
        push di
        push word [bp+6]
        push cs
        call near random_step
        cmp ax, strict word 1
        je short L_214B_06EC
        mov al, 0
        jmp short L_214B_06EE
L_214B_06EC:
        mov al, 1
L_214B_06EE:
        mov byte [bp-1], al
        mov al, byte [bp-1]
        mov sp, bp
        pop bp
        retf 2
random_coin_flip:
        push bp
        mov bp, sp
        sub sp, strict byte 2
        les di, [rng_word_ptr]
        push es
        push di
        mov ax, 2
        push ax
        push cs
        call near random_step
        cmp ax, strict word 1
        je short L_214B_0717
        mov al, 0
        jmp short L_214B_0719
L_214B_0717:
        mov al, 1
L_214B_0719:
        mov byte [bp-1], al
        mov al, byte [bp-1]
        mov sp, bp
        pop bp
        retf
