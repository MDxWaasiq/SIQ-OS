
; ============================================================
; SIQ OS - Stage 2 Bootloader
; Day 2: A20 Gate Activation and Verification
; Architecture: x86
; Execution Mode: 16-bit Real Mode
; Load Address: 0x8000
; ============================================================

[BITS 16]
[ORG 0x8000]

stage2_start:

    ; Initialize CPU environment
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    sti
    cld

    ; --------------------------------------------------------
    ; STEP 1: Enable A20 using Fast A20 Gate (Port 0x92)
    ; --------------------------------------------------------

    in al, 0x92
    or al, 00000010b
    and al, 11111110b
    out 0x92, al

    ; --------------------------------------------------------
    ; STEP 2: Verify A20 is enabled
    ; --------------------------------------------------------

    call test_a20

    cmp al, 1
    je a20_success

    ; A20 verification failed
    mov si, a20_error
    call print_string
    jmp halt_system

a20_success:

    ; --------------------------------------------------------
    ; STEP 3: Display success messages
    ; --------------------------------------------------------

    mov si, stage2_message
    call print_string

    mov si, a20_success_message
    call print_string

    mov si, ready_message
    call print_string

    jmp halt_system


; ============================================================
; FUNCTION: test_a20
; Returns AL = 1 if enabled, AL = 0 if disabled
; ============================================================

test_a20:

    pushf
    cli

    push bx
    push ds
    push es

    ; Low memory address: 0x000500
    xor ax, ax
    mov ds, ax

    ; High memory address: 0x100500
    mov ax, 0xFFFF
    mov es, ax

    mov si, 0x0500
    mov di, 0x0510

    ; Save original memory values
    mov bl, [si]
    mov bh, [es:di]

    ; Write different values to both locations
    mov byte [si], 0x00
    mov byte [es:di], 0xFF

    ; If A20 is disabled, both addresses overlap
    cmp byte [si], 0x00
    jne .a20_disabled

    ; Restore original memory values
    mov [es:di], bh
    mov [si], bl

    pop es
    pop ds
    pop bx
    popf

    mov al, 1
    ret

.a20_disabled:

    ; Restore original memory values
    mov [es:di], bh
    mov [si], bl

    pop es
    pop ds
    pop bx
    popf

    xor al, al
    ret


; ============================================================
; FUNCTION: print_string
; Input: DS:SI points to a null-terminated string
; ============================================================

print_string:

    lodsb
    test al, al
    jz .done

    mov ah, 0x0E
    mov bx, 0x0007
    int 0x10

    jmp print_string

.done:
    ret


; ============================================================
; HALT SYSTEM
; ============================================================

halt_system:

    cli
    hlt
    jmp halt_system


; ============================================================
; MESSAGES
; ============================================================

stage2_message:
    db 13, 10
    db 'SIQ OS: Stage 2 loaded successfully!', 13, 10, 0

a20_success_message:
    db 'SIQ OS: A20 Gate ENABLED!', 13, 10, 0

ready_message:
    db 'SIQ OS: Ready for protected mode.', 13, 10, 0

a20_error:
    db 13, 10
    db 'SIQ OS: A20 verification FAILED!', 13, 10, 0
