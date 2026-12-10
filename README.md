# eddy

## Setup

```sh
tools/bootstrap.sh --check    # report only
tools/bootstrap.sh            # build and install whatever is missing or not at its pinned commit
export PATH="$HOME/opt/riscv-eddy/bin:$PATH"
```

The toolchain and Spike are built from the submodule commits listed in [docs/verification.md](docs/verification.md#pinned-versions) and installed into `~/opt/riscv-eddy` (override with `--prefix` or `EDDY_TOOLS_PREFIX`).
