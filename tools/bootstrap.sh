#!/usr/bin/env bash
# Bring a fresh clone up to the environment required env.
#
# Each install leaves a stamp in <prefix>/share/eddy recording the commit and
# configure flags it was built from. A tool is fetched and rebuilt only when
# its stamp is missing or differs from the pin.
#
# Usage: tools/bootstrap.sh [--check] [--prefix DIR] [-j N]
#   --check       report only: fetch and build nothing; exit 1 unless all is in place
#   --prefix DIR  install prefix (default: $EDDY_TOOLS_PREFIX, else ~/opt/riscv-eddy)
#   -j N          parallel build jobs (default: nproc)
set -euo pipefail

usage() { sed -n '/^# Usage:/,/^[^#]/s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

repo=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)
prefix=${EDDY_TOOLS_PREFIX:-$HOME/opt/riscv-eddy}
jobs=$(nproc)
check_only=0

while (($#)); do
  case $1 in
    --check) check_only=1 ;;
    --prefix) prefix=${2:?--prefix needs a directory}; shift ;;
    --prefix=*) prefix=${1#*=} ;;
    -j) jobs=${2:?-j needs a number}; shift ;;
    -j[0-9]*) jobs=${1#-j} ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
  shift
done
prefix=$(realpath -ms "$prefix")
stamps=$prefix/share/eddy

isa=rv64im_zicsr_zifencei
abi=lp64
toolchain_flags=(--with-arch=$isa --with-abi=$abi --with-cmodel=medany)

failed=0
trap 'if (($?)); then echo FAIL; else echo PASS; fi' EXIT

die() { printf 'bootstrap: %s\n' "$*" >&2; exit 1; }
problem() { printf 'bootstrap: %s\n' "$*" >&2; failed=1; }

# The commit the superproject pins for submodule $1.
pinned() {
  local mode hash
  read -r mode hash _ < <(git -C "$repo" ls-files --stage -- "$1")
  [[ $mode == 160000 ]] || die "$1 is not a submodule of $repo"
  echo "$hash"
}

# True if `git submodule status ARGS...` shows everything at its pinned commit.
at_pin() {
  local status
  status=$(git -C "$repo" submodule status "$@") || return 1
  [[ $status != [-+U]* && $status != *$'\n'[-+U]* ]]
}

# Check out submodule PATH at its pinned commit (pass --recursive to include
# its own submodules). Refuses to touch a tree with local edits.
checkout() {
  local path=$1; shift
  if [[ -e $repo/$path/.git && -n $(git -C "$repo/$path" status --porcelain --untracked-files=no) ]]; then
    die "$path has local changes; commit, stash or discard them first"
  fi
  at_pin "$@" -- "$path" && return
  git -C "$repo" submodule update --init "$@" -- "$path"
  at_pin "$@" -- "$path" || die "$path is not at its pinned commit after update"
}

# Commands the toolchain and Spike builds run. Missing libraries (gmp, mpfr,
# mpc, zlib, expat) are left to configure to report.
require_build_tools() {
  local t missing=()
  for t in make gcc g++ bison flex makeinfo gawk patch bc flock; do
    command -v "$t" >/dev/null || missing+=("$t")
  done
  ((${#missing[@]} == 0)) || die "missing build tools: ${missing[*]}
On Debian/Ubuntu: sudo apt-get install -y autoconf automake autotools-dev curl \\
  python3 python3-pip libmpc-dev libmpfr-dev libgmp-dev gawk build-essential bison \\
  flex texinfo gperf libtool patchutils bc zlib1g-dev libexpat-dev ninja-build git \\
  cmake libglib2.0-dev device-tree-compiler"
}

toolchain_works() {
  local gcc=$prefix/bin/riscv64-unknown-elf-gcc
  [[ -x $gcc ]] && echo 'int main(void) { return 0; }' |
    "$gcc" -march=$isa -mabi=$abi -x c - -o /dev/null 2>/dev/null
}

spike_works() {
  [[ -x $prefix/bin/spike && $("$prefix/bin/spike" --help 2>&1) == *--log-commits* ]]
}

build_toolchain() {
  local src=$repo/riscv-gnu-toolchain build=$repo/build/tools/riscv-gnu-toolchain
  checkout riscv-gnu-toolchain
  git -C "$src" submodule update --init --depth 1 -- gcc
  rm -rf "$build" && mkdir -p "$build"
  # The newlib target installs into the prefix as it builds.
  (cd "$build" && "$src/configure" --prefix="$prefix" "$@" && make -j"$jobs")
}

build_spike() {
  local src=$repo/riscv-isa-sim build=$repo/build/tools/riscv-isa-sim
  checkout riscv-isa-sim
  rm -rf "$build" && mkdir -p "$build"
  (cd "$build" && "$src/configure" --prefix="$prefix" "$@" && make -j"$jobs" && make install)
}

# ensure_tool SUBMODULE SMOKE_TEST BUILD [CONFIGURE_FLAGS...]
# Builds and installs SUBMODULE unless its stamp matches the pinned commit
ensure_tool() {
  local name=$1 works=$2 build=$3; shift 3
  local want have=
  want="$(pinned "$name")${*:+ $*}"
  [[ -f $stamps/$name ]] && have=$(<"$stamps/$name")
  if [[ $have == "$want" ]] && $works; then
    echo "$name: ok (${want:0:12})"
    return
  fi
  if ((check_only)); then
    problem "$name: not installed in $prefix at ${want:0:12}"
    return
  fi
  echo "$name: building ${want:0:12} into $prefix"
  require_build_tools
  mkdir -p "$prefix" && [[ -w $prefix ]] || die "cannot write to $prefix; pass --prefix"
  rm -f "$stamps/$name"
  "$build" "$@"
  "$works" || die "$name was installed but fails its smoke test"
  mkdir -p "$stamps" && printf '%s\n' "$want" >"$stamps/$name"
}

for t in cmake ninja gcc-15 g++-15 python3 dtc; do
  command -v "$t" >/dev/null || problem "$t not found on PATH"
done
if command -v cmake >/dev/null; then
  v=$(cmake --version | sed -n '1s/^cmake version //p')
  printf '%s\n' 3.20 "$v" | sort -V -C || problem "cmake $v is older than 3.20"
fi
if command -v python3 >/dev/null &&
  ! python3 -c 'import sys, matplotlib; assert sys.version_info >= (3, 10)' 2>/dev/null; then
  problem "python3 must be 3.10 or later with matplotlib (found $(python3 --version 2>&1))"
fi

ensure_tool riscv-gnu-toolchain toolchain_works build_toolchain "${toolchain_flags[@]}"
ensure_tool riscv-isa-sim spike_works build_spike

((check_only)) || checkout riscv-tests --recursive
if at_pin --recursive -- riscv-tests; then
  want=$(pinned riscv-tests)
  echo "riscv-tests: ok (${want:0:12})"
else
  problem "riscv-tests: not checked out at its pinned commit"
fi
exit "$failed"
