
/* =========================================================
   SIQ OS - Interrupt Descriptor Table
   Architecture: x86_64
   ========================================================= */

typedef unsigned char uint8_t;
typedef unsigned short uint16_t;
typedef unsigned int uint32_t;
typedef unsigned long long uint64_t;

#define IDT_ENTRIES 256
#define CODE64_SELECTOR 0x18

/* 64-bit IDT entry: exactly 16 bytes */
struct idt_entry
{
    uint16_t offset_low;
    uint16_t selector;
    uint8_t ist;
    uint8_t attributes;
    uint16_t offset_middle;
    uint32_t offset_high;
    uint32_t reserved;
} __attribute__((packed));

/* IDTR: size and address of the IDT */
struct idt_pointer
{
    uint16_t limit;
    uint64_t base;
} __attribute__((packed));

static struct idt_entry idt[IDT_ENTRIES];
static struct idt_pointer idtr;

/* Exception handlers implemented in interrupts.asm */
extern void isr_divide_error(void);
extern void isr_breakpoint(void);
extern void isr_invalid_opcode(void);
extern void isr_general_protection(void);
extern void isr_page_fault(void);

/* Configure an IDT interrupt gate */
static void idt_set_gate(
    uint8_t vector,
    uint64_t handler
)
{
    idt[vector].offset_low =
        handler & 0xFFFF;

    idt[vector].selector = CODE64_SELECTOR;
    idt[vector].ist = 0;

    /* Present, ring 0, 64-bit interrupt gate */
    idt[vector].attributes = 0x8E;

    idt[vector].offset_middle =
        (handler >> 16) & 0xFFFF;

    idt[vector].offset_high =
        (handler >> 32) & 0xFFFFFFFF;

    idt[vector].reserved = 0;
}

/* Initialize and load the IDT */
void idt_init(void)
{
    /* Clear all 256 entries */
    for (int i = 0; i < IDT_ENTRIES; i++)
    {
        idt[i] = (struct idt_entry){0};
    }

    /* Register CPU exceptions */
    idt_set_gate(0, (uint64_t)isr_divide_error);
    idt_set_gate(3, (uint64_t)isr_breakpoint);
    idt_set_gate(6, (uint64_t)isr_invalid_opcode);
    idt_set_gate(13, (uint64_t)isr_general_protection);
    idt_set_gate(14, (uint64_t)isr_page_fault);

    /* Configure IDTR */
    idtr.limit = sizeof(idt) - 1;
    idtr.base = (uint64_t)idt;

    /* Load the Interrupt Descriptor Table */
    __asm__ volatile ("lidt %0" : : "m"(idtr));
}
