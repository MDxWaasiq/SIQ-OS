
; ============================================================
; SIQ OS - Stage 2 Bootloader
; Day 3: GDT and 32-bit Protected Mode
; Architecture: x86
; Load Address: 0x8000
; ============================================================

[BITS 16]
[ORG 0x8000]

CODE_SEG equ 0x08
DATA_SEG equ 0x10

stage2_start:

    ; Initialize real-mode environment
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    sti
    cld

    ; --------------------------------------------------------
    ; STEP 1: Enable A20
    ; --------------------------------------------------------

    in al, 0x92
    or al, 00000010b
    and al, 11111110b
    out 0x92, al

    ; Verify A20
    call test_a20
    cmp al, 1
    je a20_ok

    mov si, a20_error
    call print_string
    jmp halt_real

a20_ok:

    ; --------------------------------------------------------
    ; STEP 2: Display real-mode message
    ; --------------------------------------------------------

    mov si, real_mode_message
    call print_string

    ; --------------------------------------------------------
    ; STEP 3: Load Global Descriptor Table
    ; --------------------------------------------------------

    cli
    lgdt [gdt_descriptor]

    ; --------------------------------------------------------
    ; STEP 4: Enable Protected Mode
    ; --------------------------------------------------------

    mov eax, cr0
    or eax, 1
    mov cr0, eax

    ; Far jump: reload CS and enter 32-bit code
    jmp CODE_SEG:protected_mode_entry


; ============================================================
; A20 VERIFICATION
; Returns AL = 1 if enabled, AL = 0 if disabled
; ============================================================

test_a20:

    pushf
    cli

    push bx
    push ds
    push es

    xor ax, ax
    mov ds, ax

    mov ax, 0xFFFF
    mov es, ax

    mov si, 0x0500
    mov di, 0x0510

    mov bl, [si]
    mov bh, [es:di]

    mov byte [si], 0x00
    mov byte [es:di], 0xFF

    cmp byte [si], 0x00
    jne .disabled

    ; Restore memory
    mov [es:di], bh
    mov [si], bl

    pop es
    pop ds
    pop bx
    popf

    mov al, 1
    ret

.disabled:

    ; Restore memory
    mov [es:di], bh
    mov [si], bl

    pop es
    pop ds
    pop bx
    popf

    xor al, al
    ret


; ============================================================
; REAL-MODE PRINT FUNCTION
; DS:SI = string address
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
; REAL-MODE HALT
; ============================================================

halt_real:

    cli
    hlt
    jmp halt_real


; ============================================================
; GLOBAL DESCRIPTOR TABLE
; ============================================================

gdt_start:

    ; Null descriptor
    dq 0x0000000000000000

    ; 32-bit Code Segment
    dw 0xFFFF
    dw 0x0000
    db 0x00
    db 10011010b
    db 11001111b
    db 0x00

    ; 32-bit Data Segment
    dw 0xFFFF
    dw 0x0000
    db 0x00
    db 10010010b
    db 11001111b
    db 0x00

gdt_end:


; ============================================================
; GDT DESCRIPTOR
; ============================================================

gdt_descriptor:

    dw gdt_end - gdt_start - 1
    dd gdt_start


; ============================================================
; 32-BIT PROTECTED MODE ENTRY
; ============================================================

[BITS 32]

protected_mode_entry:

    ; Load data segment selectors
    mov ax, DATA_SEG
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    ; Initialize protected-mode stack
    mov esp, 0x90000

    ; Clear VGA text screen
    mov edi, 0xB8000
    mov ecx, 80 * 25
    mov ax, 0x0F20
    rep stosw

    ; Display protected-mode message
    mov esi, protected_mode_message
    mov edi, 0xB8000
    mov ah, 0x0F

.print:

    lodsb
    test al, al
    jz .halt

    mov [edi], al
    mov [edi + 1], ah
    add edi, 2

    jmp .print

.halt:

    cli
    hlt
    jmp .halt


; ============================================================
; MESSAGES
; ============================================================

[BITS 16]

real_mode_message:
    db 13, 10
    db 'SIQ OS: A20 enabled. Entering Protected Mode...', 13, 10, 0

a20_error:
    db 13, 10
    db 'SIQ OS: A20 verification FAILED!', 13, 10, 0

[BITS 32]

protected_mode_message:
    db 'SIQ OS: 32-bit PROTECTED MODE ACTIVE!', 0
