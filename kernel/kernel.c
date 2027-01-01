
/* =========================================================
   SIQ OS - 64-bit C Kernel
   Milestone: First IDT and Exception Handler
   ========================================================= */

typedef unsigned char uint8_t;
typedef unsigned short uint16_t;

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

/* Breakpoint exception handler */
void breakpoint_handler(void)
{
    vga_print(
        "SIQ OS: BREAKPOINT EXCEPTION HANDLED!",
        3,
        0x0A
    );

    vga_print(
        "CPU exception successfully caught.",
        4,
        0x07
    );

    vga_print(
        "System halted intentionally.",
        5,
        0x08
    );

    for (;;)
    {
        __asm__ volatile ("cli; hlt");
    }
}

void divide_error_handler(void)
{
    vga_print("SIQ OS - KERNEL EXCEPTION", 3, 0x4F);
    vga_print("EXCEPTION 0: DIVISION BY ZERO", 4, 0x4F);
    vga_print("CPU EXCEPTION SUCCESSFULLY CAUGHT", 5, 0x2F);
    vga_print("SYSTEM HALTED SAFELY", 6, 0x0F);

    for (;;)
    {
        __asm__ volatile ("cli; hlt");
    }
}

/* Main kernel entry */
__attribute__((section(".text.kernel_main")))
void kernel_main(void)
{
    vga_print(
        "SIQ OS: FIRST 64-BIT C KERNEL RUNNING!",
        0,
        0x0F
    );

    vga_print(
        "Initializing Interrupt Descriptor Table...",
        1,
        0x07
    );

    /* Initialize our first IDT */
    idt_init();

    /* Trigger CPU exception number 0: Divide Error */
    vga_print(
        "Testing divide-by-zero exception...",
        2,
        0x0F
    );

    __asm__ volatile(
        "xor %%rdx, %%rdx\n\t"
        "mov $100, %%rax\n\t"
        "xor %%rcx, %%rcx\n\t"
        "div %%rcx"
        :
        :
        : "rax", "rcx", "rdx"
    );

    /* This should not execute in today's test */
    vga_print(
        "ERROR: Exception handler returned unexpectedly!",
        7,
        0x0C
    );

    for (;;)
    {
        __asm__ volatile ("cli; hlt");
    }
}
