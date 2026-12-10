#include <stdint.h>

volatile uint64_t tohost __attribute__((section(".tohost"), aligned(64)));
volatile uint64_t fromhost __attribute__((section(".tohost"), aligned(64)));
static volatile uint64_t magic_mem[8] __attribute__((aligned(64)));

#define SYS_write 64

static uint64_t htif_syscall(uint64_t sysnum, uint64_t arg0, uint64_t arg1, uint64_t arg2)
{
    magic_mem[0] = sysnum;
    magic_mem[1] = arg0;
    magic_mem[2] = arg1;
    magic_mem[3] = arg2;
    __sync_synchronize();
    tohost = (uint64_t)(uintptr_t)magic_mem;
    while (fromhost == 0);
    fromhost = 0;
    __sync_synchronize();
    return magic_mem[0]; /* the host writes the return value here */
}

static void __attribute__((noreturn)) htif_exit(int code)
{
    tohost = ((uint64_t)code << 1) | 1;
    while (1);
}

static uint64_t len(const char *s)
{
    const char *p = s;
    while (*p) p++;
    return p - s;
}

int main(void)
{
    static const char msg[] = "hello from bare-metal RV64IM\n";
    uint64_t ret = htif_syscall(SYS_write, 1, (uint64_t)(uintptr_t)msg, len(msg));
    return ret == len(msg) ? 0 : 1;
}

void c_start(void)
{
    htif_exit(main());
}