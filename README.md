<p align="center"><picture><source media="(prefers-color-scheme: light)" srcset="media/hub/compiler-light.webp"><source media="(prefers-color-scheme: dark)" srcset="media/hub/compiler.webp"><img src="media/hub/compiler.webp" width="100%" alt="Compiler. Omega, written in Omegese. Lines 41704 to 41712 of omc.om write the first 64 bytes of a program, one line at a time."></picture></p>

<p align="center"><picture><source media="(prefers-color-scheme: light)" srcset="media/hub/chain-light.webp"><source media="(prefers-color-scheme: dark)" srcset="media/hub/chain.webp"><img src="media/hub/chain.webp" width="100%" alt="Omega grows from a 408-byte seed through hex1, asm2 and om4 to omc, 13,811,944 bytes."></picture></p>

<p align="center"><a href="https://github.com/drakestapleton">All my projects</a></p>

# Omega compiler

[![Omega compiler: 408 squares show the AArch64 seed in file order. The ELF header takes 64 bytes, the program header 56 and the code 288.](.agents/skills/omega-handbook/figures/header.svg)](seed/rung0/seed0.hex)

**[Get the compiler](#quick-start)** · [Build from source](#cold-bootstrap-from-source) · [Targets](#supported-front-ends-and-targets) · [Built-in tools](#built-in-tools-and-applications) · [Documentation](#documentation)

Every square above is a byte of the [handwritten Linux AArch64 seed](seed/rung0/seed0.hex). The first four read `7f 45 4c 46`, the signature of an ELF file. The gold squares hold the 72 instructions that read the next stage of the build.

`omc` compiles Omegese source into native executables, WebAssembly, shader code and GPU instructions. You can build the compiler itself from the source in this repo, starting with that 408-byte seed or the [328-byte x86-64 seed](seed/substrate/m2_multi_isa/seed0_x86_64.hex).

| Inside Omega 2.1.2 | Explore |
| --- | --- |
| **[19 targets](#supported-front-ends-and-targets)** | Choose an output with `--target`. |
| **[11 language definitions](#source-modes)** | Inspect the built-in syntax table with `--print-langs`. |
| **[132 app names](#built-in-tools-and-applications)** | Browse the catalog with `--build-app list`. |

[How the figures were made](.agents/skills/omega-handbook/figures/README.md) · [Hardware results](#hardware-verification-scope) · [MIT license](#license)

## Coding with an AI assistant

Start by [refreshing the harness and compiler](#refresh-the-omega-harness-and-compiler). [Read the Omega coding skills](.agents/skills/README.md) or [download them together](https://omegese.com/downloads/#skills). Open this repo in Codex for automatic discovery. Other assistants can start with [the language guide](.agents/skills/omega-language/SKILL.md). The examples include expected output, compiler diagnostics and runtime traps.

---

## Quick Start

| Your machine | Download | Native target |
| --- | --- | --- |
| Linux ARM64 | `omc-linux-arm64` | `a64linux` |
| Linux x86-64 or WSL 2 | `omc-linux-x86_64` | `x86linux` |
| Apple silicon | `omc-macos-arm64` | `a64macos` |

### Refresh the Omega harness and compiler

For each new Omega task, check the [current release](https://omegese.com/CURRENT.tsv) and [published checksums](https://omegese.com/SHA256SUMS.txt) first. The [downloads page](https://omegese.com/downloads/) provides the native compiler, coding skills and setup instructions. This checkout and a GitHub release can predate the published binaries.

<details>
<summary><strong>Download and verify the compiler and guides</strong> · Linux, WSL 2 or macOS</summary>

These commands stage a verified toolchain in a fresh directory. They use `curl`, `unzip` and either `sha256sum` or `shasum`. They leave existing installations and project edits intact.

```sh
set -eu
case "$(uname -s)-$(uname -m)" in
  Linux-aarch64) file=omc-linux-arm64; field=omc_a64_sha256 ;;
  Linux-x86_64)  file=omc-linux-x86_64; field=omc_x86_sha256 ;;
  Darwin-arm64)  file=omc-macos-arm64; field=omc_macos_sha256 ;;
  *) echo "Check the downloads page for this host" >&2; exit 1 ;;
esac
root=https://omegese.com
kit=$(mktemp -d)
cd "$kit"
digest() {
  if command -v sha256sum >/dev/null; then sha256sum "$1"
  else shasum -a 256 "$1"; fi
}
fetch_checked() {
  expected=$(awk -v path="$1" '$2 == path {print $1}' SHA256SUMS.txt)
  curl -fsS "$root/$1" -o "$2"
  actual=$(digest "$2")
  test "${actual%% *}" = "$expected" || { echo "Checksum mismatch for $1" >&2; exit 1; }
}
curl -fsS "$root/SHA256SUMS.txt" -o SHA256SUMS.txt
fetch_checked CURRENT.tsv CURRENT.tsv
fetch_checked downloads/latest/omega-skills.zip omega-skills.zip
fetch_checked prompt.txt prompt.txt
fetch_checked spec.md spec.md
fetch_checked "downloads/latest/$file" omc
expected=$(awk -v key="$field" '$1 == key {print $2}' CURRENT.tsv)
actual=$(digest omc)
test "${actual%% *}" = "$expected" || { echo "Compiler and manifest differ" >&2; exit 1; }
curl -fsS "$root/SHA256SUMS.txt" -o after.txt
cmp SHA256SUMS.txt after.txt || { echo "Release changed. Restart the refresh." >&2; exit 1; }
unzip -q omega-skills.zip
chmod +x omc
export OMC="$PWD/omc"
awk '$1 == "release_version" {print "Omega", $2}' CURRENT.tsv
printf 'Compiler %s\nSkills %s\n' "$OMC" "$PWD/omega-skills"
```

Read `omega-skills/omega-language/SKILL.md`, the relevant refreshed guides and `prompt.txt`. Use `spec.md` for language details. This refresh applies to the current task. For persistent discovery, follow the [skill installation instructions](.agents/skills/README.md). If your project uses a managed harness, run its refresh and verify the resulting files instead of overwriting it.

</details>

### Cold bootstrap from source

From the repository root on Linux ARM64 or x86-64, run the [bootstrap script](seed/omega-from-seed.sh). It starts by decoding the handwritten seed and builds `seed/out/omc` on ARM64 or `seed/out/omc-x86_64` on x86-64.

```sh
sh seed/omega-from-seed.sh
```

To build and cross-compile all three host binaries (`seed/out/omc`, `seed/out/omc-x86_64`, and `seed/out/omc-macos`) from either Linux host:

```sh
sh seed/build-hosts.sh
```

### Compile and run a minimal program

From the directory containing the downloaded `omc`, choose your host below. The program returns `7`, so the shell should print `exit=7`. For a source build, substitute the path to your host binary for `./omc`.

```sh
# Linux AArch64
printf 'fn main to int\nret 7\nend\n' | ./omc --out seven && chmod +x seven && { status=0; ./seven || status=$?; echo "exit=$status"; }

# Linux x86-64 / WSL 2
printf 'target x86linux\nfn main to int\nret 7\nend\n' | ./omc --out seven && chmod +x seven && { status=0; ./seven || status=$?; echo "exit=$status"; }

# Apple Silicon macOS
printf 'target a64macos\nfn main to int\nret 7\nend\n' | ./omc --out seven && codesign -s - -f seven && chmod +x seven && { status=0; ./seven || status=$?; echo "exit=$status"; }
```

---

## Bootstrap chain

[![The AArch64 compiler build took a median of 5.458 seconds across five runs on DGX Spark. The final binary was 13,811,944 bytes.](.agents/skills/omega-handbook/figures/bootstrap.svg)](.agents/skills/omega-handbook/figures/README.md#bootstrap)

Each stage reads the source for the next one. By the time `omc` can build itself, the script can compare successive builds byte for byte. A match is the **fixpoint**.

| Stage | AArch64 bytes | x86-64 bytes | What it reads |
| --- | ---: | ---: | --- |
| `seed0` | [408](seed/rung0/seed0.hex) | [328](seed/substrate/m2_multi_isa/seed0_x86_64.hex) | Hex words |
| `hex1` | [776](seed/rung1/hex1.hex) | [888](seed/x86_64/hex1_x86_64.hex) | Hex with labels |
| `asm2` | [2,464](seed/rung2/asm2.hex1) | [2,134](seed/x86_64/asm2_x86_64.hex1) | Assembly |
| `om4` | [16,200](seed/rung4/om4.s) | [15,950](seed/x86_64/om4_x86_64.s) | [Compiler source](seed/omc/omc.om) |

**Verified on 2026-12-29 (UTC)** · [Five Linux AArch64 builds, sizes and checksums](.agents/skills/omega-handbook/figures/README.md#bootstrap). The [x86-64 reference sizes](seed/challenge/expected-x86_64-v2.0.0.txt) come from the earlier seed challenge. For the currently published downloads, check [CURRENT.tsv](https://omegese.com/CURRENT.tsv).

---

## Supported front ends and targets

[![Omega 2.1.2 routes Omega and selected language subsets through omc to seven native and firmware targets, six portable and ML targets and six GPU targets.](.agents/skills/omega-handbook/figures/targets.svg)](.agents/skills/omega-handbook/figures/README.md#compiler-catalogs)

Choose the input with `--mode` and the output with `--target`. The map shows the compiler's vocabulary. Valid input and output combinations depend on the operation. See [hardware verification](#hardware-verification-scope) for execution results.

| Output | `--target` values |
| --- | --- |
| Linux and macOS | `a64linux` `x86linux` `rv64` `a64macos` |
| UEFI and Arm NEON tiles | `a64efi` `x86efi` `tile-a64` |
| Web, shader and .NET | `wasm` `wgsl` `spirv` `cil` |
| Machine learning | `stablehlo` `nki` |
| NVIDIA | `sm121` `sm103` `sm90` |
| AMD and Intel | `gfx942` `gfx1201` `intel-xe` |

### Source modes

| Input | Names |
| --- | --- |
| Omega and modules | `auto` `om1` `om2` `omi` `om-mod` |
| IR and dialects | `oir` `oxir` `tile` `om3` `om4` `lang-strand` `mlir` |
| Syntax tables from `--print-langs` | `c` `python` `rust` `go` `zig` `js` `cuda` `lean` `fsharp` `csharp` `dew` |

Use `--lang-spec` with a table such as [Lua](examples/uncol/lua.lang.tsv) or [Swift](examples/uncol/swift.lang.tsv). `--print-chips` lists chip descriptions. Source modes cover bounded subsets and report unsupported constructs with a diagnostic.

### One function in three languages

[![C, Rust and Go each add two to an unsigned 64-bit argument. The three paths converge on the same semantic ID.](.agents/skills/omega-handbook/figures/meaning.svg)](.agents/skills/omega-handbook/figures/README.md#semantic-id)

All three functions below add two to an unsigned 64-bit input. `omc` lowers them to the same intermediate representation, then hashes it. Run these commands from the directory containing `omc`:

```sh
printf '#include <stdint.h>\nuint64_t add2(uint64_t a) { return a + 2; }\n' | ./omc --mode c --sem-id
printf 'fn add2(a: u64) -> u64 { return a + 2; }\n' | ./omc --mode rust --sem-id
printf 'func add2(a uint64) uint64 { return a + 2 }\n' | ./omc --mode go --sem-id
```

All three return `227c8f852b8b2ff085a942568fa64e2df296972564a87b9480e3f4e77fb0b4ec` in Omega 2.1.2. Change the Rust expression to `a + 3` and [the ID changes](.agents/skills/omega-handbook/figures/README.md#semantic-id).

---

## GPU codegen and NVIDIA DGX Spark driver

On NVIDIA DGX Spark (Blackwell GB10, `sm_121`), `omc` compiles host CPU code, 128-bit SM121 SASS, static hazard/latency checks, and GPU submission logic directly into a single static ELF binary.

| Task | Interface | Scope |
| --- | --- | --- |
| Inspect machine code | `--disasm`, `--inspect-cubin` | Offline |
| Inspect hardware | `--gpu-doctor` | Read-only probe |
| Submit through the Linux driver | `driver spark` | Mode A, NVRM/UVM |
| Use direct device access | [VFIO tools](gpu/spark/vfio/README.md) | Mode B, opt-in SMMUv3 and in-memory IORT patch |

### Offline SASS emission and disassembly (all 3 host platforms)

```sh
./omc --target sm121 --op rope_f32 --out rope.sass < /dev/null
./omc --target sm121 --op rope_f32 --cubin --out rope.cubin < /dev/null
./omc --disasm sm121 --pairs < rope.sass
./omc --inspect-cubin < rope.cubin
```

### Single-file Spark GPU program (`driver spark`)

```text
om2
driver spark

kernel k_moe target sm121 chip sm121
  op mxfp4_moe_gemm
  obs 1
  dom 1
end

fn main to int
  if not spark_open 65536
    ret 1
  end
  if not k_moe_upload
    z = spark_close
    ret 2
  end
  z = spark_close
  ret 0
end
```

Compile with `OMC_DIAGNOSTICS=1 ./omc --out mxfp4_spark < mxfp4_spark.om`. See [docs/SPARK-GPU-DRIVER.md](docs/SPARK-GPU-DRIVER.md) for the full driver architecture and [gpu/spark/LEGAL.md](gpu/spark/LEGAL.md) for clean-room provenance and firmware policy.

---

## Built-in tools and applications

[![Each dot is one of the 132 names listed by omc --build-app list, grouped by purpose. GPU and model tools form the largest group with 28.](.agents/skills/omega-handbook/figures/apps.svg)](.agents/skills/omega-handbook/figures/README.md#app-groups)

Use `./omc --build-app list` to browse the catalog and `./omc --build-app <name>` to build a tool. The dots count [catalog names, including aliases](.agents/skills/omega-handbook/figures/README.md#app-groups). Some apps require a specific host, device or model weights.

<details>
<summary><strong>Selected driver, media and developer tools</strong></summary>

| Category | Apps | Description |
| --- | --- | --- |
| **Direct VFIO/GSP (6)** | `spark-iort-audit`, `spark-iort-patch`, `spark-bar0-ident`, `spark-vfio-probe`, `spark-vfio-boot`, `spark-vfio-compute` | Opt-in Mode B direct VFIO + ARM SMMUv3 + GSP-RM tools for GB10 (uses in-memory initrd IORT patch; no UEFI NVRAM or SPI flash writes). |
| **Diffusion & Audio/Video (5)** | `diffusion-gb10`, `diffusion-av`, `diffusion-cpu`, `omav-tool`, `diffusion-parity` | SDXL/HyperLoRA, LTX-2.3 video, and BigVGAN v2 audio workers plus parity auditor (user provides model weights). Standalone sources also live in [apps/omega-diffusion/](apps/omega-diffusion/README.md). |
| **GB10 LLM Engine (1)** | `llm-gb10` | Native SM121 NVFP4/BF16 LLM inference engine for GB10 (user provides model weights). |
| **CUDA `.so` Emitters (4)** | `libcuda-emit`, `libcudart-emit`, `libcublas-emit`, `libcublaslt-emit` | AArch64 `ET_DYN` shared-library emitters for CUDA 13.0 Driver, Runtime, cuBLAS, and cuBLASLt entry points. |
| **C / FFI Bridges (3)** | `bridge-shlib`, `bridge-native`, `bridge-toc` | Bidirectional ELF64 `.so` linker, C/Python/Rust/Zig/Go FFI generator, and bounded `.om` -> C/Python emitter. |
| **GPU Dev Tools (4)** | `gpu-prof`, `gpu-omtrace`, `gpu-tilelab`, `gpu-dagsim` | Roofline stamp profiler, Chrome/OTLP trace tool, schedule replay, and DAG simulator. |
| **Multi-vendor and SPIR-V (8)** | `amd-rdna`, `amd-kfd-launch`, `amd-serve`, `intel-xe-launch`, `intel-xe3-launch`, `spirv-val`, `spirv-run`, `multi-vendor-qual` | AMD `/dev/kfd`, Intel `drm/xe` and SPIR-V validation and execution tools. |
| **IR, VM & Morph (4)** | `ommp-morph`, `oxir-check`, `rv64-sim`, `pjrt-x86-emit` | Multi-chip morpher (`--print-chips`), `OXIR01` verifier, RV64IM ELF simulator, and x86-64 PJRT emitter. |

</details>

---

## Runnable examples and verification (source checkout)

From an `omega-compiler` git clone or unpacked source archive (after bootstrapping `seed/out/omc*`, or setting `OMC=/path/to/omc`):

```sh
case "$(uname -s):$(uname -m)" in
  Linux:aarch64) OMC="${OMC:-./seed/out/omc}"; HOST_TARGET="a64linux" ;;
  Linux:x86_64)  OMC="${OMC:-./seed/out/omc-x86_64}"; HOST_TARGET="x86linux" ;;
  Darwin:arm64)  OMC="${OMC:-./seed/out/omc-macos}"; HOST_TARGET="a64macos" ;;
  *) echo "Unsupported host: $(uname -s):$(uname -m)" >&2; exit 1 ;;
esac

# Linux hosts: offline host-only verification of Spark GPU examples (use --run on GB10)
if [ "$HOST_TARGET" != "a64macos" ]; then
  "$OMC" --target "$HOST_TARGET" --out /tmp/ex01 < examples/spark/01_vecadd_spark.om && chmod +x /tmp/ex01 && /tmp/ex01 --host-only
  "$OMC" --target "$HOST_TARGET" --out /tmp/ex02 < examples/spark/02_tile_mxfp4_spark.om && chmod +x /tmp/ex02 && /tmp/ex02 --host-only
  "$OMC" --target "$HOST_TARGET" --out /tmp/ex03 < examples/spark/03_bf16_hmma_spark.om && chmod +x /tmp/ex03 && /tmp/ex03 --host-only
fi

# All 3 host platforms: SM121 disasm/cubin, multi-language SEMANTIC_ID, CUDA->cubin, Lean->Evidentia
sh examples/spark/04_disasm_and_cubin.sh "$OMC"
"$OMC" --mode python --sem-id < examples/uncol/mix.py
"$OMC" --lang-spec examples/uncol/swift.lang.tsv --sem-id < examples/uncol/mix.swift
"$OMC" --mode cuda --target sm121 --cubin --out /tmp/vecadd.cubin < examples/uncol/vecadd.cu
"$OMC" --mode lean --emit-evp --out /tmp/ident.evp < examples/uncol/ident.lean  # Translation only; no Lean proof is checked.
```

### Full release gate

```sh
# Offline host gate (front ends, targets, app catalog, negative controls)
bash seed/omc/gate-release-strict.sh \
  --repo-root . \
  --omc ./seed/out/omc \
  --x86 ./seed/out/omc-x86_64 \
  --macos ./seed/out/omc-macos \
  --skip-crucible

# Live DGX Spark GB10 hardware gate (requires GB10 GPU + monotonic dmesg XID_DELTA=0 check)
bash seed/omc/gate-release-strict.sh --repo-root . --omc ./seed/out/omc --gb10 --skip-crucible
```

---

## Hardware verification scope

These are historical results. Each applies to the workload and environment in its row. The [2.1.2 catalog counts](.agents/skills/omega-handbook/figures/README.md#compiler-catalogs) describe a separate host check.

| Workload | Target / Environment | Status | Details |
| --- | --- | --- | --- |
| Compiler bootstrap, multi-language subsets, 17 targets, 34 `--build-app` tools | Linux AArch64, Linux x86-64, Apple Silicon macOS (offline) | `HOST_VERIFIED` | Bit-exact seed fixpoint on AArch64 and x86-64; native macOS fixpoint; strict release gate and negative controls pass. |
| `examples/spark/01_vecadd_spark --run` | NVIDIA DGX Spark GB10 (Mode A) | `MICROKERNEL_SASS_PASS` | `workload_kind=vecadd_u32_4096`, `payload_bytes=512`, `n=4096`, `mismatch=0`, `XID_DELTA=0` (Verified on 2026-12-26 UTC). |
| `examples/spark/02_tile_mxfp4_spark --run` | NVIDIA DGX Spark GB10 (Mode A) | `FULL_WORKLOAD_GPU_PASS` | `workload_kind=gemm`, `payload_bytes=409600`, `gemm_shape=4096x2x16_mxfp4_moe`, 0-ULP CPU parity, `XID_DELTA=0` (Verified on 2026-12-26 UTC). |
| `examples/spark/03_bf16_hmma_spark --run` | NVIDIA DGX Spark GB10 (Mode A) | `FULL_WORKLOAD_GPU_PASS` | `workload_kind=gemm`, `payload_bytes=11264`, `gemm_shape=64x32x16`, `checked=2048`, `mismatch=0`, `XID_DELTA=0` (Verified on 2026-12-26 UTC). |
| Direct VFIO BAR0 doorbell & `OMMA.SF` kernel | NVIDIA DGX Spark GB10 (Mode B, initrd IORT) | `MICROKERNEL_SASS_PASS` | `workload_kind=vfio_bar0_doorbell_reflex_and_omma_sp1p`, `payload_bytes=256`, `p50_ns=9376`, `XID_DELTA=0` (Verified on 2026-12-06 UTC, historical receipt). |
| Stock unpatched ACPI IORT VFIO bind (`000f:01:00.0`) | NVIDIA DGX Spark GB10 (stock IORT) | `BLOCKED_HARDWARE` | Stock `remap_permitted=0` requires opt-in in-memory early-initrd `spark-iort-patch` for Mode B. |
| NVIDIA B300 (`sm_103`), AMD KFD (`gfx942`), Intel Xe (`Xe2`/`Xe3`) | Spark host (no attached B300/AMD/Intel silicon) | `BLOCKED_HARDWARE` | Offline codegen and host selftests pass (`HOST_VERIFIED`); physical hardware absent on Spark test host. |
| Historical cloud inference (`Qwen/Qwen3.8-27B-FP8`) | NVIDIA H200 SXM (`sm_90`) / AMD MI325X (`gfx942`) | `FULL_WORKLOAD_GPU_PASS` | `workload_kind=transformer`, `payload_bytes=27520000000`, `layers=64`, `tokens=256`, `XID_DELTA=0`, `AMD_RAS_DELTA=0` (Verified on 2026-12-13 and 2026-12-16 UTC in `omega-mv`). |

---

## Scope and limitations

- **Bounded source modes:** The [source modes](#source-modes) and `--lang-spec` cover selected constructs such as scalar integer and floating-point functions, elementwise `__global__` kernels and bounded equational specifications. Unsupported constructs produce a source diagnostic.
- **Standalone entry points:** External-mode standalone executables use a uniform integer-returning `main` signature.
- **Windows:** No native `.exe` compiler is shipped; Windows users run the Linux x86-64 binary inside WSL 2.
- **Linux-only runtime apps:** GPU driver utilities and ELF64 shared-library tools (`driver spark`, `bridge-shlib`, `amd-kfd-launch`, `intel-xe3-launch`) use Linux syscalls and are rejected on macOS.
- **Model weights:** Built-in LLM and diffusion apps do not bundle weights; users supply their own weight files.
- **No prebuilt binaries in git:** Cloning this repository provides source only; use a GitHub Release archive or run `sh seed/omega-from-seed.sh` on Linux.

---

## Documentation

| File / Link | Description |
| --- | --- |
| [docs/SPARK-GPU-DRIVER.md](docs/SPARK-GPU-DRIVER.md) | DGX Spark Blackwell GPU driver and compiler architecture |
| [gpu/spark/vfio/README.md](gpu/spark/vfio/README.md) | Direct VFIO / ARM SMMUv3 / GSP-RM driver suite |
| [gpu/spark/LEGAL.md](gpu/spark/LEGAL.md) | Clean-room provenance, firmware policy, and trademark notice |
| [docs/one_layer/OMEGESE.md](docs/one_layer/OMEGESE.md) | Omegese language specification |
| [docs/PROMPT-KIT.md](docs/PROMPT-KIT.md) | CLI and coding-agent usage examples |
| [apps/omega-diffusion/README.md](apps/omega-diffusion/README.md) | Standalone diffusion worker build and offline audit instructions |
| [drakestapleton/omega-mv](https://github.com/drakestapleton/omega-mv) | Monorepo with extended benchmarks, proofs, compatibility matrix, and receipts |

For the source snapshot, consult the release history. Historical pin tables under `seed/challenge/expected*.txt` retain the original monorepo digests for reference.

## License

MIT License. See [LICENSE](LICENSE). Seven embedded units under `core/physis/` retain their original `Apache-2.0 WITH LLVM-exception` SPDX headers. See [gpu/spark/LEGAL.md](gpu/spark/LEGAL.md) for clean-room provenance and vendor trademark non-affiliation notice.
