
; ============================================================
; SIQ OS - Stage 1 BIOS Bootloader
; Architecture: x86_64
; Boot method: Legacy BIOS
; Size: Exactly 512 bytes
; ============================================================

[BITS 16]
[ORG 0x7C00]

start:
    cli

    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    mov [boot_drive], dl

    sti
    cld

    ; Check BIOS Extended Disk Drive support
    mov ah, 0x41
    mov bx, 0x55AA
    mov dl, [boot_drive]
    int 0x13
    jc disk_error

    cmp bx, 0xAA55
    jne disk_error

    test cx, 1
    jz disk_error

    ; Load Stage 2: LBA 1, 32 sectors
    mov si, disk_packet
    mov dl, [boot_drive]
    mov ah, 0x42
    int 0x13
    jc disk_error

    ; Pass the original boot drive to Stage 2
    mov dl, [boot_drive]
    jmp 0x0000:0x8000

disk_error:
    mov si, error_message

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

boot_drive:
    db 0

disk_packet:
    db 0x10
    db 0
    dw 32
    dw 0x8000
    dw 0x0000
    dq 1

error_message:
    db 'SIQ OS: Disk read error!', 0

times 510 - ($ - $$) db 0
dw 0xAA55
