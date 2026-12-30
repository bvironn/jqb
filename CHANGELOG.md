# Changelog

## 0.0.1

First release: jq 1.8.2 for Windows x86-64, rewritten in Blood.

- The jq language, its builtins, modules, regular expressions, dates and command line, with the same output, messages and exit statuses.
- All 879 cases of jq's own test suites and 264 command lines match the official binary byte for byte.
- Faster than jq in all 33 benchmarks, from 1.39x at startup to 187x on one thread. Printing NDJSON with threads is 38x faster.

Known limits:

- `--run-tests` and `--debug-trace` are missing, and `--debug-dump-disasm` prints different instructions.
- `--stream` and `--seq` read the whole input before the first output.
- Some cases use more memory than jq, and threads need 40 to 54 MB.
- It needs a processor with AVX2. The executable is not signed.

The full list is in the [README](README.md#compatibility-and-caveats).
