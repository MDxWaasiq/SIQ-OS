#ifndef SIQ_INTERRUPTS_H
#define SIQ_INTERRUPTS_H

#include <stdint.h>

/*
 * SIQ OS - CPU Exception Frame
 *
 * Register order must match the PUSH order
 * in kernel/interrupts.asm.
 */

typedef struct
{
    /* General-purpose registers */
    uint64_t r15;
    uint64_t r14;
    uint64_t r13;
    uint64_t r12;
    uint64_t r11;
    uint64_t r10;
    uint64_t r9;
    uint64_t r8;

    uint64_t rsi;
    uint64_t rdi;
    uint64_t rbp;
    uint64_t rdx;
    uint64_t rcx;
    uint64_t rbx;
    uint64_t rax;

    /* Normalized exception information */
    uint64_t vector;
    uint64_t error_code;

    /* CPU-saved state */
    uint64_t rip;
    uint64_t cs;
    uint64_t rflags;

} exception_frame_t;

/* Common exception dispatcher */
__attribute__((noreturn))
void exception_dispatch(exception_frame_t *frame);

#endif