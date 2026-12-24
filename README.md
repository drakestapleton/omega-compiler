# omega-compiler

**The 408-byte seed and standalone Pure Omega compiler (`omc`), MIT licensed.**

You should not have to clone a 305 MB monorepo just to get a 2 MB compiler or inspect a 408-byte seed. This repository holds only the cold-start seed ladder (`seed0 -> hex1 -> asm2 -> om4 -> omc`), the compiler source units, and language docs, with prebuilt static binaries published on GitHub Releases.

No C compiler, no LLVM, no Python, and no runtime dependencies required.

## Quick Install (`v1.6.0`)

Pick your platform, verify the SHA-256 checksum, and put `omc` on your `PATH`.

### Linux x86-64 (also Windows WSL 2)

```sh
curl -fsSLO https://github.com/drakestapleton/omega-compiler/releases/download/v1.6.0/omega-compiler-1.6.0-linux-x86_64.tar.gz
curl -fsSLO https://github.com/drakestapleton/omega-compiler/releases/download/v1.6.0/SHA256SUMS.txt
sha256sum --ignore-missing -c SHA256SUMS.txt
tar -xzf omega-compiler-1.6.0-linux-x86_64.tar.gz
```

### Linux AArch64 (DGX Spark, Raspberry Pi 5, ARM64 servers)

```sh
curl -fsSLO https://github.com/drakestapleton/omega-compiler/releases/download/v1.6.0/omega-compiler-1.6.0-linux-aarch64.tar.gz
curl -fsSLO https://github.com/drakestapleton/omega-compiler/releases/download/v1.6.0/SHA256SUMS.txt
sha256sum --ignore-missing -c SHA256SUMS.txt
tar -xzf omega-compiler-1.6.0-linux-aarch64.tar.gz
```

### Apple Silicon macOS (arm64)

```sh
curl -fsSLO https://github.com/drakestapleton/omega-compiler/releases/download/v1.6.0/omega-compiler-1.6.0-macos-arm64.tar.gz
curl -fsSLO https://github.com/drakestapleton/omega-compiler/releases/download/v1.6.0/SHA256SUMS.txt
shasum -a 256 --ignore-missing -c SHA256SUMS.txt
tar -xzf omega-compiler-1.6.0-macos-arm64.tar.gz
```

### Cold-bootstrap source tarball only

If you want to inspect and build from the 408-byte `seed0.hex` without cloning git:

```sh
curl -fsSLO https://github.com/drakestapleton/omega-compiler/releases/download/v1.6.0/omega-seed-1.6.0.tar.gz
tar -xzf omega-seed-1.6.0.tar.gz
cd omega-compiler-1.6.0
sh seed/omega-from-seed.sh
```

## Quick Usage

Write `hello.om`:

```text
om2
text msg "hello from omega\n"
fn main to int
  w = write 1 msg 0 len msg
  ret 0
end
```

Compile and run:

```sh
./omc < hello.om > hello && chmod +x hello && ./hello
```

Cross-compile for another OS/CPU from any host by setting the first line of your `.om` file (or passing `--target <name>`):

| Target | Output |
|---|---|
| `a64linux` | Static AArch64 Linux ELF64 |
| `x86linux` | Static x86-64 Linux ELF64 |
| `a64macos` | Apple Silicon arm64 Mach-O (ad-hoc signed) |

## Cold Bootstrap From the 408-Byte Seed

On Linux AArch64, `sh seed/omega-from-seed.sh` walks the entire chain starting from `seed/rung0/seed0.hex` using only POSIX `sh` and `printf` (`seed/rung0/load0.sh`):

1. `seed0.hex` -> `seed0.bin` (408 bytes)
2. `hex1.hex` -> `hex1.bin` (776 bytes)
3. `asm2.hex1` -> `asm2.bin` (2,464 bytes)
4. `table.s2` + `table3.s2` + `table4.s2` + `om4.s` -> `om4.bin` (16,200 bytes)
5. `omc.om` -> `stage1`, then self-rebuilds into a bit-exact fixpoint
6. Composes the unified compiler (`seed/omc/uni/omc-uni.units`) into `seed/out/omc`

To also cross-compile `seed/out/omc-x86_64` and `seed/out/omc-macos` from that cold build:

```sh
sh seed/build-hosts.sh
```

## Docs & Related Links

| Resource | Purpose |
|---|---|
| [docs/one_layer/OMEGESE.md](docs/one_layer/OMEGESE.md) | Language specification |
| [docs/PROMPT-KIT.md](docs/PROMPT-KIT.md) | Concise coding guide and idioms |
| [drakestapleton/omega-mv](https://github.com/drakestapleton/omega-mv) | Full Sovereign Intelligence monorepo, GPU stack, proofs, and immutable evidence |

Seeded from `drakestapleton/omega-mv` tag `v1.6.0` (commit `b6b7135c785a21ba6e7479c829b516081b4aef74`). Historical pin tables under `seed/challenge/expected*.txt` retain the original monorepo digests for reference; because this standalone distribution uses MIT SPDX headers across its source units, `seed/omc/omc.om` and the emitted compiler binaries carry the digests listed in each release's `SHA256SUMS.txt`.

## License

MIT License. See [LICENSE](LICENSE). Seven embedded units under `core/physis/` retain their original `Apache-2.0 WITH LLVM-exception` SPDX headers.
