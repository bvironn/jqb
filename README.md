<picture>
  <source media="(prefers-color-scheme: light)" srcset="assets/readme/hero-light.png">
  <img src="assets/readme/hero-dark.png" width="800" alt="A sieve with coarse grains on its mesh leans on a pan of fine ones. Same answers, less waiting: in the time jq 1.8.2 prints one record on Windows, jqb prints 39. For 200,000 NDJSON records, with threads, jq takes 1,569 ms and jqb 40 ms.">
</picture>

# jqb

**The jq you know, up to 39x faster on big NDJSON files on Windows x64, and 14x on Linux x64.** A rewrite of [jq](https://jqlang.org) 1.8.2 for Windows, Linux and macOS, in [Blood](https://github.com/anomalyco/blood), that takes the same filters and options.

> Independent project. Not affiliated with or endorsed by the jq project. jqb does not link or call jq.

<img src="assets/demo/demo.gif" width="800" alt="Terminal demo on Windows: jqb prints the id, name and tags of the first record of nd.json. Then jq copies all 200,000 records of that file in 2,090 ms, and jqb does it in 46 ms. Get-FileHash prints the same SHA-256 for both outputs.">

The demo replays real output, times and hashes of version 0.0.1 on Windows. Only the typing is simulated.

jq creates and frees a small object for almost every value it touches. On Windows, where that is slowest, 80% to 91% of the samples in three data-heavy cases fell in the system library that holds the heap.

jqb keeps values in one block of memory, reads the input in place and splits large files of records across threads. On each system, its output is compared byte for byte with the official jq binary for that system.

## Features

- **Same language.** The filters, builtins, modules, messages and exit statuses of jq 1.8.2.
- **Same command line.** Every option except two meant for jq's own developers.
- **Five platforms, each with its own reference.** Dates, mathematics, line ends and error texts follow the jq of your system.
- **Checked against the original.** On every platform, all 879 cases of jq's test suites and 264 command lines match.
- **Faster in all 33 benchmarks** on every platform, on one thread.
- **Threads when they help.** Large files of independent records run in parallel, with results in order.
- **One file.** An executable of 1.4 to 3 MB with nothing to install beside it.

## Requirements

| Platform | Needs | Tested on |
| --- | --- | --- |
| Windows x64 | Windows 10 or later | Windows 11 |
| Windows ARM64 | Windows 11 | Windows 11 |
| Linux x64 | Any distribution, with or without glibc | Ubuntu 24.04 |
| Linux ARM64 | Any distribution, with or without glibc | Ubuntu 24.04 |
| macOS on Apple silicon | macOS 15 or later | macOS 15 |

Any 64-bit processor of those kinds will do: version 0.0.1 needed AVX2, and this one does not. Macs with an Intel processor and 32-bit systems are not supported.

## Install

> [!NOTE]
> The executables are not signed by a known publisher, and the macOS one is not notarized. See [Troubleshooting](#troubleshooting) if your system objects.

### One command

Each command downloads the archive, compares its SHA-256 with the published one and unpacks it only if they match.

**Windows (PowerShell)**

```powershell
$system = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'
$name = if ($system.PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'jqb-0.0.2-windows-arm64.zip' } else { 'jqb-0.0.2-windows-x64.zip' }
$from = 'https://github.com/bvironn/jqb/releases/download/v0.0.2'
$to = "$env:LOCALAPPDATA\Programs\jqb"
Invoke-WebRequest "$from/$name" -OutFile "$env:TEMP\$name" -UseBasicParsing
$sums = (Invoke-WebRequest "$from/SHA256SUMS.txt" -UseBasicParsing).Content
if ($sums -is [byte[]]) { $sums = [Text.Encoding]::ASCII.GetString($sums) }
if ($sums -match ((Get-FileHash "$env:TEMP\$name").Hash + '  ' + [regex]::Escape($name))) {
    Expand-Archive "$env:TEMP\$name" $to -Force
    & "$to\jqb.exe" --version
} else { Write-Error 'The checksum does not match.' }
```

**Linux**

```bash
name=jqb-0.0.2-linux-$(uname -m | sed 's/x86_64/x64/; s/aarch64/arm64/').tar.gz
from=https://github.com/bvironn/jqb/releases/download/v0.0.2
mkdir -p ~/.local/bin && cd "$(mktemp -d)" &&
curl -fsSLO "$from/$name" -O "$from/SHA256SUMS.txt" &&
grep "  $name\$" SHA256SUMS.txt | sha256sum -c - &&
tar -xzf "$name" && install -m 755 jqb ~/.local/bin/ && ~/.local/bin/jqb --version
```

**macOS**

```bash
name=jqb-0.0.2-macos-arm64.tar.gz
from=https://github.com/bvironn/jqb/releases/download/v0.0.2
mkdir -p ~/.local/bin && cd "$(mktemp -d)" &&
curl -fsSLO "$from/$name" -O "$from/SHA256SUMS.txt" &&
grep "  $name\$" SHA256SUMS.txt | shasum -a 256 -c - &&
tar -xzf "$name" && install -m 755 jqb ~/.local/bin/ && ~/.local/bin/jqb --version
```

They print `jq-1.8.2`, the version it stands in for. Add the folder to your `PATH` to call it from anywhere.

### From a clone

This needs Blood **0.0.28** and Clang 16 or later. On Windows and macOS:

```bash
git clone https://github.com/bvironn/jqb.git
cd jqb
mkdir build
blood build jqb.main -o build/jqb
```

On Windows, name the output `build/jqb.exe`. On Linux, link the C library into the executable, as the released ones do. See [Rebuild the released binaries](#rebuild-the-released-binaries).

## Usage

The examples use this `people.json`:

```json
[{"name":"Ada","langs":["en","fr"],"age":36},{"name":"Bo","langs":["es"],"age":19}]
```

### Pick and reshape

```text
> jqb -c '.[] | select(.age > 20) | {name, first: .langs[0]}' people.json
{"name":"Ada","first":"en"}
```

### Turn JSON into CSV

```text
> jqb -r '.[] | [.name, .age] | @csv' people.json
"Ada",36
"Bo",19
```

### Get the same errors

The message and the exit status, 5, are jq's own:

```text
> jqb '.[] | .name.x' people.json
jq: error (at people.json:0): Cannot index string with string ("x")
```

### Use it in place of jq

**Windows (PowerShell)**

```powershell
Set-Alias jq jqb
```

**macOS / Linux**

```bash
alias jq=jqb
```

- The [jq 1.8 manual](https://jqlang.org/manual/v1.8/) applies as it is.
- For scripts that call `jq` by name, put a copy named `jq`, or `jq.exe` on Windows, first on your `PATH`.
- `JQB_THREADS=1` keeps everything on one thread.

## Benchmarks

How many times faster than the official jq 1.8.2 of the same platform:

| Case | Windows x64 | Windows ARM64 | Linux x64 | Linux ARM64 | macOS |
| --- | --: | --: | --: | --: | --: |
| NDJSON, print, threads | 39.0x | 24.7x | 11.8x | 3.3x | 26.1x |
| NDJSON, one field, threads | 32.9x | 21.5x | 12.4x | 7.9x | 13.4x |
| NDJSON, select and build, threads | 31.1x | 18.3x | 14.4x | 6.6x | 14.7x |
| NDJSON, print | 16.0x | 16.7x | 5.5x | 2.5x | 8.4x |
| Large document, print | 9.3x | 6.4x | 4.1x | 2.1x | 7.1x |
| Sum 2,000,000 integers | 22.1x | 22.2x | 10.2x | 9.4x | 8.3x |
| `ascii_upcase` on long strings | 219x | 135x | 164x | 174x | 129x |
| `sort_by`, 100,000 records | 4.4x | 2.6x | 3.1x | 3.0x | 4.0x |
| `gsub`, 100,000 strings | 7.2x | 4.0x | 5.6x | 4.0x | 6.1x |
| `reduce`, 3,000,000 steps | 8.2x | 2.9x | 8.0x | 3.3x | 6.7x |
| Startup | 1.3x | 1.3x | 2.5x | 2.0x | 3.9x |

Peak memory, on Windows x64 and Linux x64:

| MB | jq, Windows | jqb, Windows | jq, Linux | jqb, Linux |
| --- | --: | --: | --: | --: |
| NDJSON, print, threads | 6 | 53 | 2 | 35 |
| NDJSON, print | 6 | 6 | 2 | 3 |
| Large document, print | 364 | 213 | 359 | 198 |
| Sum 2,000,000 integers | 189 | 81 | 185 | 77 |
| Long strings, print | 25 | 86 | 21 | 70 |
| `sort_by`, 100,000 records | 132 | 81 | 127 | 58 |

- **What:** 33 cases on one thread, plus NDJSON with the default threads, on generated files. The NDJSON file has 200,000 records and 20 MB. Both programs gave the same output in every case.
- **How:** the two programs took turns, with output to a file: 11 runs of each case and session on x64, and 7 on ARM64. Speedups compare median wall times, and each one is the lower of two separate sessions.
- **Where:** an Intel Core i5-14400F with Windows 11, and Ubuntu 24.04 in a virtual machine on it, for x64. For ARM64, virtual machines hosted by GitHub: Apple M2 Pro for macOS, Azure Cobalt 100 and 200 for Windows, and Neoverse N2 and V3 for Linux, one in each session.
- **Limits:** speedups are comparable within a column, not between columns: jq itself runs at a different pace on each system. The hosted machines are shared, so read their figures as approximate. On Linux ARM64, cases that write a lot varied by up to 35% within a session.

## How it works

- **Values** are 16-byte handles into one arena. A sliding collector replaces reference counts, and values that nothing else holds are updated in place.
- **Filters** compile to a backtracking machine that keeps jq's evaluation order. The parser runs on jq's own grammar tables.
- **Regular expressions** have their own engine, modelled on Oniguruma, the library jq uses.
- **Dates and math** call the C library that jq uses on each system, so rounding agrees: the Universal C Runtime on Windows, glibc 2.39 inside the Linux executables, and the system library on macOS.
- **Platforms** differ only behind `src/platform/`. The parser, the machine, and the JSON and regex engines are the same code everywhere.

## Compatibility and caveats

Output, messages and exit statuses were compared on each platform with its official jq 1.8.2 binary. Of about 300,000 runs with generated filters and regular expressions per platform, 5 differed, the same ones everywhere.

**Missing or different**

- `--run-tests` and `--debug-trace` are refused as unknown options.
- `--debug-dump-disasm` lists jqb's own instructions.
- Colors on a Windows console follow jq's rules but have not been compared side by side. On Linux and macOS they match.
- On Linux and macOS, jqb does not notice that standard input or output was closed with `<&-` or `>&-`.
- jq on macOS prints a random sign for `lgamma_r` when the result is infinite or not a number. jqb prints 0.
- jq on Windows ARM64 gives a meaningless date for week 0 of some years in `strptime`, as with `%Y %U`, because it reads outside a table. jqb gives another one.

**Input and output**

- `--stream` and `--seq` read the whole input before the first output.
- With threads, messages on stderr can appear earlier or later relative to stdout.
- When its output closes, jqb stops at the first failed write. jq keeps reading.

**Memory**

- On x64, threads need 24 to 53 MB where jq needs 2 to 6 MB.
- On one thread, `--stream`, `until`, long strings and repeated updates of one object also use more than jq. So do `gsub`, `capture` and updates of many records on macOS.

**Regular expressions**

- Absent functions with a bar, `(?~|...)`, are refused.
- With `i`, a look-behind can refer to a group defined after it. jq refuses that.
- With `l` or `n`, a repeated group that can be empty and is lazy or conditional, as in `(B??){2}`, can give another match or capture.
- jqb finds some matches after `(?(1)...)` that jq misses.

**Where jq fails and jqb goes on**

- On Windows, modules, and files given to `-f`, `--slurpfile` and `--rawfile`, under a path with characters outside ASCII.
- Some libraries that `include` a library with its own `include`.
- An error on the right side of `|=` caught by an enclosing `?//`: jq reports `Paths must be specified as an array`.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Windows warns about an unknown publisher | The executable is not signed. Build it from a clone if you prefer not to run it. |
| macOS says it cannot verify the developer | A browser marks its downloads. After comparing the checksum, run `xattr -d com.apple.quarantine jqb`. Downloads made with `curl` are not marked. |
| `jqb` is not recognized as a command | Add its folder to your `PATH` and open a new terminal. |
| A script still runs the old jq | Aliases only work in your own session. Put a copy named `jq` or `jq.exe` first on your `PATH`. |
| It uses too much memory on a large NDJSON file | Set `JQB_THREADS=1`. |

## Development

Build and test with Blood **0.0.28**, from the repository root:

```bash
blood check
blood lint
blood test
```

### Rebuild the released binaries

The released executables use no processor feature beyond the basic ones, so set `BLOOD_CPU`. The macOS one uses the default. The same source, Blood and system tools give the same bytes again. On Windows the name of the output file counts too, so keep `jqb.exe`.

**Windows (PowerShell)**

```powershell
$env:BLOOD_CPU = 'generic'
blood build jqb.main -o build\jqb.exe
mkdir build\arm64
blood build jqb.main --target windows-arm64 -o build\arm64\jqb.exe
```

The second one needs the ARM64 build tools of Visual Studio 2022.

**Linux**, on Ubuntu 24.04 of the same processor, with its `clang`, `lld` and `libc6-dev` packages:

```bash
BLOOD_CPU=generic BLOOD_CC="$PWD/tools/clang-static" blood build jqb.main -o build/jqb
```

`tools/clang-static` puts the C library inside the executable, because Blood does not take `-static` from `package.blood`. The result does not depend on the glibc of the machine that runs it.

### Compare with jq

The programs in `tools/` run jq and jqb on the same input and compare stdout, stderr and exit status byte for byte. They need the official binary of your platform and jq's source, which holds the test suites. On Linux x64, for example:

```bash
from=https://github.com/jqlang/jq/releases/download/jq-1.8.2
mkdir -p build vendor/jq
curl -fsSL "$from/jq-linux-amd64" -o vendor/jq/jq && chmod +x vendor/jq/jq
curl -fsSL "$from/jq-1.8.2.tar.gz" | tar -xz -C vendor/jq
jq=$PWD/vendor/jq/jq our=$PWD/build/jqb
```

**jq's test suites, whole command lines, and what changes between platforms**

```bash
blood build jqb.differ.main -o build/differ
build/differ $jq $our build/cases vendor/jq/jq-1.8.2/tests/{jq,man,manonig,onig,base64,uri,optional}.test
blood build jqb.differ.cli.main -o build/cli
build/cli $jq $our "$PWD/build/cli-work" tests/cli.jsonl
bash tests/platform.sh $jq $our build/platform
```

**Large files, and generated JSON, filters and regular expressions**, each with a seed and a count

```bash
blood build jqb.differ.large.main -o build/large
build/large $jq $our build/large-work
blood build jqb.differ.json.main -o build/fuzz
build/fuzz $jq $our build/fuzz-work 5 3000
blood build jqb.differ.filters.main -o build/filters
build/filters $jq $our build/filters-work 41 9000
blood build jqb.differ.regex.main -o build/regex
build/regex $jq $our build/regex-work tests/regex.jsonl 9 60000
```

**Benchmarks**, 11 runs per case on one thread. The first call only writes the inputs.

```bash
blood build jqb.bench.main -o build/bench
export JQB_THREADS=1
build/bench $jq $our build/bench-data 11 build/bench.csv
build/bench $jq $our build/bench-data 11 build/bench.csv
```

## License

MIT. See [LICENSE](LICENSE). Parts follow jq, Oniguruma and NetBSD code, and the Linux executables contain glibc, under the LGPL: [NOTICE](NOTICE.md) has the details.

## Acknowledgements

[jq](https://github.com/jqlang/jq), by Stephen Dolan and its contributors, defines the language, the messages and the tests that this project is measured against.
