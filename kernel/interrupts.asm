
; ============================================================
; SIQ OS - Common CPU Exception Framework
; Architecture: x86_64
; ============================================================

[BITS 64]

section .text

extern exception_dispatch

; Export exception entry points
global isr_divide_error
global isr_breakpoint
global isr_invalid_opcode
global isr_general_protection
global isr_page_fault

; ------------------------------------------------------------
; Exceptions WITHOUT CPU-generated error codes
; ------------------------------------------------------------

%macro ISR_NO_ERROR 2
%1:
    push qword 0
    push qword %2
    jmp isr_common
%endmacro

; ------------------------------------------------------------
; Exceptions WITH CPU-generated error codes
; ------------------------------------------------------------

%macro ISR_WITH_ERROR 2
%1:
    push qword %2
    jmp isr_common
%endmacro

; ------------------------------------------------------------
; Exception entry points
; ------------------------------------------------------------

ISR_NO_ERROR isr_divide_error, 0
ISR_NO_ERROR isr_breakpoint, 3
ISR_NO_ERROR isr_invalid_opcode, 6

ISR_WITH_ERROR isr_general_protection, 13
ISR_WITH_ERROR isr_page_fault, 14

; ------------------------------------------------------------
; Common exception handler
; ------------------------------------------------------------

isr_common:

    ; Save all general-purpose registers
    push rax
    push rbx
    push rcx
    push rdx
    push rbp
    push rdi
    push rsi

    push r8
    push r9
    push r10
    push r11
    push r12
    push r13
    push r14
    push r15

    ; RSP now points to exception_frame_t
    mov rdi, rsp

    ; Preserve original frame address
    mov r12, rsp

    ; Align stack for the System V AMD64 C ABI
    and rsp, -16

    ; Ensure direction flag is clear for C
    cld

    ; Call the common C dispatcher
    call exception_dispatch

    ; Restore original exception stack
    mov rsp, r12

    ; Restore registers in reverse order
    pop r15
    pop r14
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8

    pop rsi
    pop rdi
    pop rbp
    pop rdx
    pop rcx
    pop rbx
    pop rax

    ; Discard normalized vector and error code
    add rsp, 16

    ; Restore CPU execution state
    iretq
