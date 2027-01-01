; ============================================================
; SIQ OS - Interrupt Service Routines
; Architecture: x86_64
; ============================================================

[BITS 64]

global isr_breakpoint
global isr_divide_error

extern breakpoint_handler
extern divide_error_handler

section .text

; CPU exception 3: Breakpoint
isr_breakpoint:
    cli
    and rsp, -16
    call breakpoint_handler

.breakpoint_halt:
    hlt
    jmp .breakpoint_halt


; CPU exception 0: Divide Error
isr_divide_error:
    cli
    and rsp, -16
    call divide_error_handler

.divide_halt:
    hlt
    jmp .divide_halt
