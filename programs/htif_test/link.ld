OUTPUT_ARCH(riscv)
ENTRY(_start)

SECTIONS
{
    . = 0x80000000;
    .text.init : { *(.text.init) }

    . = ALIGN(0x1000);
    .tohost : { *(.tohost) }

    . = ALIGN(0x1000);
    .text : { *(.text .text.*) }
    .rodata : { *(.rodata .rodata.*) *(.srodata .srodata.*) }

    . = ALIGN(0x1000);
    .data : { *(.data .data.*) }
    .sdata : {
        PROVIDE(__global_pointer$ = . + 0x800);
        *(.sdata .sdata.*)
    }

    . = ALIGN(8);
    _bss_start = .;
    .bss : { *(.bss .bss.*) *(.sbss .sbss.*) *(COMMON) }
    . = ALIGN(8);
    _bss_end = .;
    _end = .;

    . = ALIGN(16);
    . = . + 0x1000;
    _stack_top = .;
}