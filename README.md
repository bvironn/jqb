<picture>
  <source media="(prefers-color-scheme: light)" srcset="assets/readme/hero-light.png">
  <img src="assets/readme/hero-dark.png" width="800" alt="Same answers. Less waiting. A test sieve holds back coarse grains and lets fine ones through to its pan. Below, one square for jq and 38 for jqb: the records each prints in the same time. For 200,000 NDJSON records, jq takes 1,950 ms and jqb 50 ms.">
</picture>

# jqb

**The jq you know, up to 38x faster on big NDJSON files.** A rewrite of [jq](https://jqlang.org) 1.8.2 for Windows, in [Blood](https://github.com/anomalyco/blood), that takes the same filters and options.

> Independent project. Not affiliated with or endorsed by the jq project. jqb does not link or call jq.

<img src="assets/demo/demo.gif" width="800" alt="Terminal demo: jqb prints the id, name and tags of the first record of nd.json. Then jq copies all 200,000 records of that file in 2,090 ms, and jqb does it in 46 ms. Get-FileHash prints the same SHA-256 for both outputs.">

The demo replays real output, times and hashes. Only the typing is simulated.

On Windows, jq spends most of its time allocating and freeing small values: in three data-heavy cases, 80% to 91% of the samples fell in the system library that holds the heap.

jqb keeps values in one block of memory, reads the input in place and splits large files of records across threads. Its output is compared with the official jq binary byte for byte.

## Features

- **Same language.** The filters, builtins, modules, messages and exit statuses of jq 1.8.2.
- **Same command line.** Every option except two meant for jq's own developers.
- **Checked against the original.** All 879 cases of jq's test suites match, and so do 264 command lines.
- **Faster in all 33 benchmarks.** From 1.39x at startup to 187x in `ascii_upcase`, on one thread.
- **Threads when they help.** Large files of independent records run in parallel, with results in order.
- **One file.** A 1.5 MB executable with nothing to install beside it.

## Requirements

- Windows on x86-64. Tested on **Windows 11**.
- A processor with AVX2.

## Install

> [!NOTE]
> The executable is not signed, so Windows may warn the first time you run it.

### One command

**Windows (PowerShell)**

```powershell
$to = "$env:LOCALAPPDATA\Programs\jqb"
Invoke-WebRequest https://github.com/bvironn/jqb/releases/download/v0.0.1/jqb-0.0.1-windows-x64.zip -OutFile "$env:TEMP\jqb.zip"
Expand-Archive "$env:TEMP\jqb.zip" $to -Force
& "$to\jqb.exe" --version
```

It prints `jq-1.8.2`, the version it stands in for. Add the folder to your `PATH` to call it from anywhere.

### From a clone

This needs Blood **0.0.28**.

```powershell
git clone https://github.com/bvironn/jqb.git
cd jqb
New-Item -ItemType Directory -Force build
blood build jqb.main -o build\jqb.exe
```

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

```powershell
Set-Alias jq jqb
```

- The [jq 1.8 manual](https://jqlang.org/manual/v1.8/) applies as it is.
- For scripts that call `jq.exe` by name, put a copy of `jqb.exe` named `jq.exe` on your `PATH`.
- `JQB_THREADS=1` keeps everything on one thread.

## Benchmarks

| Case | Speedup | jq memory | jqb memory |
| --- | --: | --: | --: |
| Startup | 1.39x | 6.0 MB | 4.9 MB |
| Print a large document | 9.69x | 364.2 MB | 212.1 MB |
| Read one field of a large document | 5.96x | 345.7 MB | 165.2 MB |
| Sum 2,000,000 integers | 24.14x | 189.4 MB | 81.5 MB |
| `ascii_upcase` | 187.54x | 26.3 MB | 68.7 MB |
| `sort_by` | 4.11x | 131.9 MB | 81.0 MB |
| `test` with a regular expression | 7.88x | 122.7 MB | 48.0 MB |
| `gsub` | 7.62x | 128.6 MB | 146.1 MB |
| `reduce` | 7.83x | 6.0 MB | 5.0 MB |
| `--stream` over NDJSON | 11.53x | 6.1 MB | 58.1 MB |
| Print NDJSON | 17.26x | 6.0 MB | 6.2 MB |
| Print NDJSON, with threads | 38.84x | 6.0 MB | 53.6 MB |
| Read one field of NDJSON, with threads | 37.31x | 6.0 MB | 39.8 MB |
| Select from NDJSON, with threads | 31.81x | 6.0 MB | 41.2 MB |

- **What:** jqb against the official `jq-windows-amd64.exe` 1.8.2, on generated files. The NDJSON file has 200,000 records and 20 MB. Rows without "with threads" ran on one thread.
- **How:** the two programs took turns, 11 runs each, with output to a file. Speedups compare median wall times; memory is the peak.
- **Where:** Intel Core i5-14400F, 32 GB of RAM, Windows 11.
- **When:** two sessions, on December 29 and 30, 2026. Each speedup is the lower of the two; memory is from the second. Other programs were running during the second one.

## How it works

- **Values** are 16-byte handles into one arena. A sliding collector replaces reference counts, and values that nothing else holds are updated in place.
- **Filters** compile to a backtracking machine that keeps jq's evaluation order. The parser runs on jq's own grammar tables.
- **Regular expressions** have their own engine, modelled on Oniguruma, the library jq uses.
- **Dates and math** call the same Windows C runtime as jq, so rounding and locale agree.

## Compatibility and caveats

Output, messages and exit statuses were compared with the Windows x64 build of jq 1.8.2, on one machine with a Spanish (Chile) locale. Of 240,000 runs with generated filters and regular expressions, 2 differed.

**Missing or different**

- `--run-tests` and `--debug-trace` are refused as unknown options.
- `--debug-dump-disasm` lists jqb's own instructions.
- Colors on a console follow jq's rules but have not been compared side by side.

**Input and output**

- `--stream` and `--seq` read the whole input before the first output.
- With threads, messages on stderr can appear earlier or later relative to stdout.
- When its output closes, jqb stops at the first failed write. jq keeps reading.

**Memory**

- Threads need 40 to 54 MB where jq needs 6 MB.
- On one thread, `--stream`, `gsub`, `until`, long strings and repeated updates of one object also use more than jq.

**Regular expressions**

- Absent functions with a bar, `(?~|...)`, are refused.
- With `i`, a look-behind can refer to a group defined after it. jq refuses that.
- With `l`, a lazy or conditional empty group next to `\K` can give another match.
- jqb finds some matches after `(?(1)...)` that jq misses.

**Where jq fails and jqb goes on**

- Modules, and files given to `-f`, `--slurpfile` and `--rawfile`, under a path with characters outside ASCII.
- Some libraries that `include` a library with its own `include`.
- An error on the right side of `|=` caught by an enclosing `?//`: jq reports `Paths must be specified as an array`.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Windows warns about an unknown publisher | The executable is not signed. Build it from a clone if you prefer not to run it. |
| `jqb` is not recognized as a command | Add its folder to your `PATH` and open a new terminal. |
| A script still runs the old jq | Aliases only work in your PowerShell session. Put a copy named `jq.exe` first on your `PATH`. |
| It uses too much memory on a large NDJSON file | Set `JQB_THREADS=1`. |

## Development

Build and test with Blood **0.0.28**, from the repository root:

```powershell
blood check
blood lint
blood test
blood build jqb.main -o build\jqb.exe
```

The programs in `tools/` run jq and jqb on the same input and compare stdout, stderr and exit status byte for byte. They need the official binary and its source, which holds the test suites:

```powershell
$from = 'https://github.com/jqlang/jq/releases/download/jq-1.8.2'
New-Item -ItemType Directory -Force build, vendor\jq
Invoke-WebRequest "$from/jq-windows-amd64.exe" -OutFile vendor\jq\jq-windows-amd64.exe
Invoke-WebRequest "$from/jq-1.8.2.tar.gz" -OutFile vendor\jq\jq-1.8.2.tar.gz
tar -xf vendor\jq\jq-1.8.2.tar.gz -C vendor\jq
$jq = "$PWD\vendor\jq\jq-windows-amd64.exe"
$our = "$PWD\build\jqb.exe"
```

**jq's test suites and whole command lines**

```powershell
blood build jqb.differ.main -o build\differ.exe
$suites = 'jq','man','manonig','onig','base64','uri','optional' | ForEach-Object { "vendor\jq\jq-1.8.2\tests\$_.test" }
build\differ.exe $jq $our build\cases @suites
blood build jqb.differ.cli.main -o build\cli.exe
build\cli.exe $jq $our "$PWD\build\cli-work" tests\cli.jsonl
```

**Generated JSON, filters and regular expressions**, each with a seed and a count

```powershell
blood build jqb.differ.json.main -o build\fuzz.exe
build\fuzz.exe $jq $our build\fuzz 5 3000
blood build jqb.differ.filters.main -o build\filters.exe
build\filters.exe $jq $our build\filters-work 41 9000
blood build jqb.differ.regex.main -o build\regex.exe
build\regex.exe $jq $our build\regex-work tests\regex.jsonl 9 60000
```

**Benchmarks**, 11 runs per case on one thread

```powershell
blood build jqb.bench.main -o build\bench.exe
$env:JQB_THREADS = '1'
build\bench.exe $jq $our build\bench 11 build\bench.csv
Remove-Item Env:JQB_THREADS
```

## License

MIT. See [LICENSE](LICENSE). Parts follow jq, Oniguruma and NetBSD code: [NOTICE](NOTICE.md) has their licenses.

## Acknowledgements

[jq](https://github.com/jqlang/jq), by Stephen Dolan and its contributors, defines the language, the messages and the tests that this project is measured against.
