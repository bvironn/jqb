# Changelog

## 0.0.2

jqb now runs on Linux x64 and ARM64, macOS on Apple silicon and Windows ARM64, besides Windows x64.

- Each platform is checked against the official jq 1.8.2 binary for that platform, so line ends, dates, mathematics, error texts and signals follow the jq of your system.
- All 879 cases of jq's test suites, 264 command lines, 169 runs on large files and more than 200 platform cases match on every platform.
- The Linux executables carry their C library and run on any distribution.
- AVX2 is no longer needed. On Windows x64 some text functions take longer than in 0.0.1: `ascii_upcase` 19% and `split` with `join` 10%.

Fixed on Windows:

- On a console, output now appears as it is produced. Before, it waited for the end of the input or for a large amount of output, and an error could show before earlier values.
- `strptime` with `%Z` now knows the names of the time zone in `TZ`.
- An empty file name now gives jq's message.

Known limits:

- On Linux and macOS, jqb does not notice that standard input or output was closed with `<&-` or `>&-`.
- The executables are not signed by a known publisher, and the macOS one is not notarized.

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
