
; ============================================================
; SIQ OS - Stage 2 Bootloader
; Architecture: x86
; Execution mode: 16-bit Real Mode
; Load address: 0x8000
; ============================================================

[BITS 16]
[ORG 0x8000]

stage2_start:
    ; Initialize segment registers
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    ; Re-enable interrupts
    sti
    cld

    ; Print Stage 2 message
    mov si, stage2_message

.print:
    lodsb
    test al, al
    jz .halt

    mov ah, 0x0E
    mov bx, 0x0007
    int 0x10
    jmp .print

.halt:
    cli
    hlt
    jmp .halt

stage2_message:
    db 13, 10
    db 'SIQ OS: Stage 2 loaded successfully!', 13, 10
    db 'BIOS disk loading and handoff work!', 13, 10, 0
