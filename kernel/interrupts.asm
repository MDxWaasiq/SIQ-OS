
; ============================================================
; SIQ OS - Interrupt Service Routines
; Architecture: x86_64
; ============================================================

[BITS 64]

global isr_breakpoint

extern breakpoint_handler

section .text

; CPU exception 3: Breakpoint
; This initial handler intentionally does not return.

isr_breakpoint:

    cli

    ; Ensure System V ABI stack alignment
    ; before calling the C function.
    and rsp, -16

    call breakpoint_handler

.halt:
    hlt
    jmp .halt
