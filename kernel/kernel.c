
/* =========================================================
   SIQ OS - 64-bit Kernel
   Milestone: Common CPU Exception Framework
   Test: Breakpoint Exception (#BP)
   ========================================================= */

#include <stdint.h>
#include "interrupts.h"

#define VGA_WIDTH 80

extern void idt_init(void);

/* Write text directly to VGA memory */
void vga_print(
    const char *message,
    int row,
    uint8_t color
)
{
    volatile uint16_t *video =
        (volatile uint16_t *)0xB8000;

    int position = row * VGA_WIDTH;

    for (int i = 0; message[i] != '\0'; i++)
    {
        video[position + i] =
            ((uint16_t)color << 8) |
            (uint8_t)message[i];
    }
}

/* Display a 64-bit hexadecimal value */
void vga_print_hex(
    const char *label,
    uint64_t value,
    int row,
    uint8_t color
)
{
    volatile uint16_t *video =
        (volatile uint16_t *)0xB8000;

    int position = row * VGA_WIDTH;
    int i = 0;

    const char hex[] = "0123456789ABCDEF";

    /* Print label */
    while (label[i] != '\0')
    {
        video[position + i] =
            ((uint16_t)color << 8) | (uint8_t)label[i];
        i++;
    }

    /* Print hexadecimal prefix */
    video[position + i++] =
        ((uint16_t)color << 8) | '0';

    video[position + i++] =
        ((uint16_t)color << 8) | 'x';

    /* Print 16 hexadecimal digits */
    for (int shift = 60; shift >= 0; shift -= 4)
    {
        video[position + i++] =
            ((uint16_t)color << 8) |
            hex[(value >> shift) & 0xF];
    }
}

/* Get the CPU exception name */
static const char *exception_name(uint64_t vector)
{
    switch (vector)
    {
        case 0:
            return "DIVIDE ERROR";

        case 3:
            return "BREAKPOINT";

        case 6:
            return "INVALID OPCODE";

        case 13:
            return "GENERAL PROTECTION FAULT";

        case 14:
            return "PAGE FAULT";

        default:
            return "UNKNOWN CPU EXCEPTION";
    }
}

/* Read the CR2 register */
static uint64_t read_cr2(void)
{
    uint64_t address;

    __asm__ volatile (
        "mov %%cr2, %0"
        : "=r"(address)
    );

    return address;
}

/* =========================================================
   COMMON CPU EXCEPTION DISPATCHER
   ========================================================= */

__attribute__((noreturn))
void exception_dispatch(exception_frame_t *frame)
{
    vga_print(
        "SIQ OS - KERNEL PANIC",
        0,
        0x4F
    );

    vga_print(
        "CPU EXCEPTION DETECTED",
        2,
        0x0C
    );

    vga_print(
        "EXCEPTION:",
        4,
        0x0F
    );

    vga_print(
        exception_name(frame->vector),
        4,
        0x0E
    );

    vga_print_hex(
        "VECTOR: ",
        frame->vector,
        5,
        0x0F
    );

    vga_print_hex(
        "ERROR CODE: ",
        frame->error_code,
        6,
        0x0F
    );

    vga_print_hex(
        "RIP: ",
        frame->rip,
        7,
        0x0F
    );

    if (frame->vector == 14)
    {
        vga_print_hex(
            "CR2: ",
            read_cr2(),
            8,
            0x0E
        );
    }

    vga_print(
        "SYSTEM HALTED SAFELY",
        10,
        0x4F
    );

    for (;;)
    {
        __asm__ volatile ("cli; hlt");
    }
}

/* =========================================================
   KERNEL ENTRY
   ========================================================= */

__attribute__((section(".text.kernel_main")))
void kernel_main(void)
{
    vga_print(
        "SIQ OS: FIRST 64-BIT C KERNEL RUNNING!",
        0,
        0x0F
    );

    vga_print(
        "Initializing CPU exception framework...",
        1,
        0x07
    );

    idt_init();

    vga_print(
        "Testing Breakpoint exception...",
        2,
        0x0F
    );

    /* Trigger exception vector 3: Breakpoint */
    __asm__ volatile ("int3");

    /* Execution should never reach here */
    for (;;)
    {
        __asm__ volatile ("cli; hlt");
    }
}
