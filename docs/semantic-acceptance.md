# Conditions for resuming compilation

The unified CLI and standalone core must fail before publishing unproved code. The build scripts must also refuse stale compilers. No backend currently meets this requirement. Release builds and self-hosting are suspended. Historical seed binaries and previously installed tools are outside the enforcement boundary.

## Evidence required for each successful translation

1. Fix the meaning of the original input, including the language version, imports, target, ABI, options, runtime and environmental assumptions. Reject unsupported semantics. A proof starting at lowered IR cannot establish correctness of the frontend.
2. Generate candidates in private storage. Check a refinement theorem covering all defined source behaviors under the declared assumptions, including observable effects, termination obligations, exceptions and memory. Include linking, loading and startup. For accelerators include launch configuration, memory ordering and synchronization.
3. Have a trusted checker reconstruct the required proposition from the actual input and exact final bytes and validate the proof against it. Require approved definitions and assumptions. A proof of an unrelated true statement, an unchecked proof candidate, test parity, matching IR IDs, reproducible builds or a target safety check cannot authorize emission.
4. Publish only the checked immutable bytes. Apply the same requirement to cached results, packaged kernels, bundled apps, JIT execution and every compiler bootstrap step. Reject unavailable checkers, errors, timeouts, resource exhaustion or missing evidence before writing stdout, replacing an output or executing a candidate.

## Required tests before enabling a path

Replay a positive witness independently. Change the original source, target, ABI, flags, dependency, final instruction, entry point and proof separately. Every mismatch must fail and preserve prior output. Include previously observed wrong-code cases. Retain negative tests for every unsupported path.

The refusal tests establish containment only. Run tests/semantic-gate.sh with OMC pointing to the unified binary, tests/standalone-semantics.sh with OMC_CORE pointing to the separate core, and tests/semantic-build-hold.sh with BIRTH pointing to the coordinator. Invoke each with sh.
