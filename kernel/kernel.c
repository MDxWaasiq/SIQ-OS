
/* =========================================================
   SIQ OS - First 64-bit C Kernel
   Architecture: x86_64
   Type: Freestanding Kernel
   ========================================================= */

typedef unsigned char uint8_t;
typedef unsigned short uint16_t;

void kernel_main(void)
{
    /* VGA text-mode memory */
    volatile uint16_t *video_memory =
        (volatile uint16_t *)0xB8000;

    /* Message to display */
    const char *message =
        "SIQ OS: FIRST 64-BIT C KERNEL RUNNING!";

    /* White text on black background */
    uint8_t color = 0x0F;

    /* Display the message */
    for (int i = 0; message[i] != '\0'; i++)
    {
        video_memory[i] =
            ((uint16_t)color << 8) | (uint8_t)message[i];
    }

    /* Keep the CPU occupied safely */
    while (1)
    {
        __asm__ volatile ("hlt");
    }
}
