
; ============================================================
; SIQ OS - Stage 2 Bootloader
; BIOS -> Kernel Loader -> Protected Mode -> Long Mode
; Load address: 0x8000
; ============================================================

[BITS 16]
[ORG 0x8000]

CODE32 equ 0x08
DATA32 equ 0x10
CODE64 equ 0x18

KERNEL_LOAD equ 0x10000
KERNEL_LBA  equ 33

stage2_start:

    cli

    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    ; Preserve BIOS boot drive
    mov [boot_drive], dl

    sti
    cld

    ; --------------------------------------------------------
    ; STEP 1: Load kernel from disk
    ; --------------------------------------------------------

    mov si, kernel_dap
    mov dl, [boot_drive]
    mov ah, 0x42
    int 0x13
    jc kernel_load_error

    mov si, kernel_loaded_message
    call print_string

    ; --------------------------------------------------------
    ; STEP 2: Enable A20
    ; --------------------------------------------------------

    in al, 0x92
    or al, 00000010b
    and al, 11111110b
    out 0x92, al

    call test_a20

    cmp al, 1
    je a20_ok

    mov si, a20_error
    call print_string
    jmp halt_real

a20_ok:

    ; --------------------------------------------------------
    ; STEP 3: Load GDT
    ; --------------------------------------------------------

    cli
    lgdt [gdt_descriptor]

    ; --------------------------------------------------------
    ; STEP 4: Enter 32-bit Protected Mode
    ; --------------------------------------------------------

    mov eax, cr0
    or eax, 1
    mov cr0, eax

    jmp CODE32:protected_mode_entry


; ============================================================
; REAL MODE PRINT FUNCTION
; DS:SI = string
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
; A20 TEST
; Returns AL = 1 if enabled, otherwise 0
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

    ; Restore original memory
    mov [es:di], bh
    mov [si], bl

    pop es
    pop ds
    pop bx
    popf

    mov al, 1
    ret

.disabled:

    mov [es:di], bh
    mov [si], bl

    pop es
    pop ds
    pop bx
    popf

    xor al, al
    ret


; ============================================================
; REAL MODE ERROR HANDLER
; ============================================================

kernel_load_error:

    mov si, kernel_error
    call print_string
    jmp halt_real


halt_real:

    cli
    hlt
    jmp halt_real


; ============================================================
; Read 8 sectors from LBA 33 into 1000:0000
; Physical destination = 0x10000
; Maximum kernel binary size = 4096 bytes
; ============================================================

boot_drive:
    db 0

kernel_dap:
    db 0x10
    db 0
    dw 8
    dw 0x0000
    dw 0x1000
    dq KERNEL_LBA


; ============================================================
; GDT
; ============================================================

gdt_start:

    ; Null descriptor
    dq 0

    ; 32-bit code
    dw 0xFFFF
    dw 0x0000
    db 0x00
    db 10011010b
    db 11001111b
    db 0x00

    ; Data segment
    dw 0xFFFF
    dw 0x0000
    db 0x00
    db 10010010b
    db 11001111b
    db 0x00

    ; 64-bit code
    dw 0xFFFF
    dw 0x0000
    db 0x00
    db 10011010b
    db 10101111b
    db 0x00

gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start


; ============================================================
; 32-BIT PROTECTED MODE
; ============================================================

[BITS 32]

protected_mode_entry:

    mov ax, DATA32
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    mov esp, 0x90000

    ; --------------------------------------------------------
    ; STEP 5: Create page tables
    ; --------------------------------------------------------

    ; Clear memory from 0x1000 to 0x3FFF
    mov edi, 0x1000
    mov ecx, 3072
    xor eax, eax
    rep stosd

    ; PML4[0] -> PDPT at 0x2000
    mov dword [0x1000], 0x2003

    ; PDPT[0] -> Page Directory at 0x3000
    mov dword [0x2000], 0x3003

    ; PDE[0] -> Map first 2 MB
    ; Present + Writable + 2 MB page
    mov dword [0x3000], 0x83

    ; --------------------------------------------------------
    ; STEP 6: Enable PAE
    ; --------------------------------------------------------

    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    ; Load PML4 address
    mov eax, 0x1000
    mov cr3, eax

    ; --------------------------------------------------------
    ; STEP 7: Enable Long Mode
    ; --------------------------------------------------------

    mov ecx, 0xC0000080
    rdmsr

    or eax, 1 << 8
    wrmsr

    ; --------------------------------------------------------
    ; STEP 8: Enable paging
    ; --------------------------------------------------------

    mov eax, cr0
    or eax, 1 << 31
    mov cr0, eax

    ; Far jump into 64-bit code
    jmp CODE64:long_mode_entry


; ============================================================
; 64-BIT LONG MODE
; ============================================================

[BITS 64]

long_mode_entry:

    ; Initialize data segments
    mov ax, DATA32
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    ; Initialize stack
    mov rsp, 0x90000

    ; --------------------------------------------------------
    ; STEP 9: Clear VGA screen
    ; --------------------------------------------------------

    mov rdi, 0xB8000
    mov rcx, 2000
    mov ax, 0x0F20
    rep stosw

    ; --------------------------------------------------------
    ; STEP 10: Execute C kernel
    ; --------------------------------------------------------

    mov rax, KERNEL_LOAD
    call rax

    ; Kernel should never return
    cli

.halt64:
    hlt
    jmp .halt64


; ============================================================
; REAL MODE MESSAGES
; ============================================================

[BITS 16]

kernel_loaded_message:
    db 13, 10
    db 'SIQ OS: Kernel loaded into memory!', 13, 10, 0

kernel_error:
    db 13, 10
    db 'SIQ OS: Kernel disk loading FAILED!', 13, 10, 0

a20_error:
    db 13, 10
    db 'SIQ OS: A20 verification FAILED!', 13, 10, 0
