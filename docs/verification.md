# Verification

## Pinned versions

* CMake 3.27
* riscv64-unknown-elf-gcc built from riscv-gnu-toolchain (submodule `riscv-gnu-toolchain`, commit: b1c9a1b1427ed68cca5752a9b23bea7c049a669e)
* Spike (submodule `riscv-isa-sim`, commit: d1295e88118bbe4a568f823c376ad56534ace7cb)
* riscv-tests (submodule `riscv-tests`, commit: 5cb0e0fb635eb5d5507850b5b7b9aaf807bc9040)
* GoogleTest (`FetchContent_Declare` in `CMakeLists.txt`, tag: v1.15.2)

`tools/bootstrap.sh` builds the toolchain and Spike from these submodule commits and installs them into `~/opt/riscv-eddy`.
