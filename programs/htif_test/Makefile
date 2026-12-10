CC = riscv64-unknown-elf-gcc
ISA = rv64im_zicsr_zifencei
CFLAGS = -march=$(ISA) -mabi=lp64 -mcmodel=medany -static -O2 -ffreestanding -fno-builtin -fno-tree-loop-distribute-patterns -nostdlib -nostartfiles
LDFLAGS = -T link.ld

sim: hello.elf
	spike --isa=$(ISA) --priv=mu $^

hello.elf: hello.c crt.S
	riscv64-unknown-elf-gcc $(CFLAGS) $(LDFLAGS) $^ -o $@

clean:
	rm -f hello.elf

.PHONY: sim clean