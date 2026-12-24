; The MZ header of an uncompressed GOAL.EXE. Included after the image, so every value is computed.
; STACK_SEGMENT, STACK_POINTER, MIN_ALLOC and MAX_ALLOC come from the including file.
HEADER_SIZE equ (0x1C + 4 * RELOCATIONS + 511) & ~511
section .header
header_start:
        dw 0x5A4D
        dw FILE_SIZE % 512
        dw (FILE_SIZE + 511) / 512
        dw RELOCATIONS
        dw HEADER_SIZE / 16
        dw MIN_ALLOC, MAX_ALLOC
        dw STACK_SEGMENT, STACK_POINTER
        dw 0                    ; checksum: unused by DOS
        dw 0, 0                 ; entry IP, CS: the main program is first in the image
        dw 0x1C, 0
%assign i 1
%rep RELOCATIONS
        dw reloc_%[i] & 15, reloc_%[i] >> 4
  %assign i i+1
%endrep
        times HEADER_SIZE - ($ - header_start) db 0
IMAGE_SIZE equ image_end - image_start
FILE_SIZE equ HEADER_SIZE + IMAGE_SIZE
