;@range 2138:0000-0007
; The initialisation of a unit whose `begin end.` is empty.
empty_start:
        push bp
        mov bp, sp
        mov sp, bp
        pop bp
        retf
