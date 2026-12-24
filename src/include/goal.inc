; Shared macros of the recovered sources (NASM 2.16).
;
; Labels carry the original address, SEGMENT:OFFSET with the segment as in the unrelocated image:
;   r_SSSS_OOOO  a routine      L_SSSS_OOOO  a jump target      k_SSSS_OOOO  a constant in a code segment
;   S_SSSS       the first byte of a segment
; Nothing here holds an address: segments and offsets are computed from the labels, so the addresses in
; the names stay true only while the build is byte-identical.

        cpu 386                 ; only so that `strict` sizes and far forms are accepted; the code is 8086
        bits 16

%define PARA(s)  ((S_ %+ s - image_start) >> 4)
%define OFS(s,l) (l - S_ %+ s)

; Every relocated word is recorded where it is emitted; header.inc turns the list into the MZ table.
%assign RELOCATIONS 0
%macro reloc_here 0             ; the word just emitted is a segment value
  %assign RELOCATIONS RELOCATIONS+1
  reloc_%[RELOCATIONS] equ $ - 2 - image_start
%endmacro
%macro callf 2                  ; callf SSSS, label
        call PARA(%1):OFS(%1, %2)
        reloc_here
%endmacro
%macro movseg 2                 ; movseg reg, SSSS
        mov %1, strict word PARA(%2)
        reloc_here
%endmacro
%macro dwseg 1                  ; a relocated word outside understood code
        dw PARA(%1)
        reloc_here
%endmacro

; reg,reg instructions have two encodings. NASM always picks "store" (op r/m,reg). The compiler and the
; run-time library also use "load" (op reg,r/m); NAME_ld selects it. The operands stay symbolic, only the
; opcode and ModRM byte are computed here.
%assign RN_al 0
%assign RN_cl 1
%assign RN_dl 2
%assign RN_bl 3
%assign RN_ah 4
%assign RN_ch 5
%assign RN_dh 6
%assign RN_bh 7
%assign RN_ax 0
%assign RN_cx 1
%assign RN_dx 2
%assign RN_bx 3
%assign RN_sp 4
%assign RN_bp 5
%assign RN_si 6
%assign RN_di 7
%macro load_form 3              ; opcode of the byte form, reg, reg
  %ifidn %2,al
    %assign %%w 0
  %elifidn %2,bl
    %assign %%w 0
  %elifidn %2,cl
    %assign %%w 0
  %elifidn %2,dl
    %assign %%w 0
  %elifidn %2,ah
    %assign %%w 0
  %elifidn %2,bh
    %assign %%w 0
  %elifidn %2,ch
    %assign %%w 0
  %elifidn %2,dh
    %assign %%w 0
  %else
    %assign %%w 1
  %endif
        db %1 + %%w, 0xC0 | (RN_%2 << 3) | RN_%3
%endmacro
%macro add_ld 2
        load_form 0x02, %1, %2
%endmacro
%macro or_ld 2
        load_form 0x0A, %1, %2
%endmacro
%macro adc_ld 2
        load_form 0x12, %1, %2
%endmacro
%macro sbb_ld 2
        load_form 0x1A, %1, %2
%endmacro
%macro and_ld 2
        load_form 0x22, %1, %2
%endmacro
%macro sub_ld 2
        load_form 0x2A, %1, %2
%endmacro
%macro xor_ld 2
        load_form 0x32, %1, %2
%endmacro
%macro cmp_ld 2
        load_form 0x3A, %1, %2
%endmacro
%macro mov_ld 2
        load_form 0x8A, %1, %2
%endmacro

%include "names.inc"
