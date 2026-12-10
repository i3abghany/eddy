.section .text.init, "ax", @progbits
.globl _start
_start:
    .option push
    .option norelax
    la gp, __global_pointer$
    .option pop
    la sp, _stack_top

    la t0, _bss_start
    la t1, _bss_end

1:
    bgeu t0, t1, 2f
    sd x0, 0(t0)
    addi t0, t0, 8
    j 1b
2:
    call c_start
3:
    j 3b