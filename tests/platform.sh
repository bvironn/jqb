#!/usr/bin/env bash
# Compares two jq binaries where platforms differ: streams, files, paths, signals, locale, time zones,
# the environment and terminals. Usage: platform.sh REFERENCE CANDIDATE WORK_DIR
set -u
work=$3
rm -rf "$work"
mkdir -p "$work/bin"
work=$(cd "$work" && pwd)
jq=$work/bin/jq
unix=1
case "$(uname)" in MINGW* | MSYS*) unix= jq=$jq.exe ;; esac

show() { od -An -c | sed 's/  */ /g'; }

run() {
    printf -- '--- '
    printf '%s ' "${@//$jq/jq}"
    echo
    "$@" >"$work/out" 2>"$work/err" </dev/null
    echo "status $?"
    show <"$work/out"
    [ -s "$work/err" ] && { echo 'stderr'; show <"$work/err"; }
}

shell() {
    echo "--- $1"
    JQ=$jq bash -c "$1" >"$work/out" 2>"$work/err"
    echo "status $?"
    show <"$work/out"
    # The shell's own messages carry its line numbers.
    [ -s "$work/err" ] && { echo 'stderr'; grep -v '^bash: ' "$work/err" | show; }
}

inputs() {
    rm -rf "$work/in"
    mkdir -p "$work/in" && cd "$work/in" || exit 1
    printf '{"a":1}\r\n"x\032y"\n' >crlf.json
    printf '1 2\n' >two.json
    printf '3' >three.json
    mkdir -p dir sub home1 home2/.jq "ñandú" lib/jq data.jq
    echo 'def f: "home file";' >home1/.jq
    echo 'def g: "home module";' >home2/.jq/m.jq
    echo '1 2' >"ñandú/日本-Ж.json"
    echo 'def h: "é";' >"ñandú/m.jq"
    echo '. + 1' >"ñandú/程序.jq"
    echo '1' >locked.json
    [ -n "$unix" ] && chmod 000 locked.json
    for i in $(seq 1 60000); do echo "{\"id\":$i,\"name\":\"record number $i of the large file, padded a little\"}"; done >large.json
}

cases() {
    echo '== build'
    run "$jq" --version
    run "$jq" --help
    run "$jq" -h
    run "$jq"
    run "$jq" --build-configuration
    run "$jq" -n '$JQ_BUILD_CONFIGURATION'
    run "$jq" --arg JQ_BUILD_CONFIGURATION mine -n '$JQ_BUILD_CONFIGURATION'
    run "$jq" -n '$__prog_args'

    echo '== line ends'
    for o in '' -b -R -Rb -s -Rs '--seq' '--stream' '--raw-output0' '-j' '-a' '--tab'; do run "$jq" -c $o . crlf.json; done
    run "$jq" -r '"a\nb"' two.json
    run "$jq" -rb '"a\nb"' two.json
    run "$jq" -n '"a\nb" | debug, stderr, halt_error'
    run "$jq" --rawfile a crlf.json --slurpfile b two.json -n -c '$a, $b'
    shell 'printf "1\r\n2\r\n" | "$JQ" -c "., input_line_number"'
    shell 'printf "a\r\nb\r" | "$JQ" -R .'
    shell 'printf "a\r\nb\r" | "$JQ" -Rb .'
    shell 'printf "[1,\r\n2,x]" | "$JQ" -c .'

    echo '== streams'
    shell '(echo 1; sleep 0.3; echo "[2"; sleep 0.3; echo "]") | "$JQ" -c --unbuffered .'
    shell '"$JQ" -c . - two.json <three.json'
    shell '"$JQ" -c . three.json two.json'
    shell '"$JQ" -n "input, input_filename" - <three.json'
    if [ -n "$unix" ]; then
        shell '"$JQ" -n "range(1000000)" | head -1; echo "${PIPESTATUS[*]}"'
        shell '"$JQ" -c .id large.json | head -1; echo "${PIPESTATUS[*]}"'
        shell 'trap "" PIPE; "$JQ" -n "range(1000000)" | head -1; echo "${PIPESTATUS[*]}"'
        shell 'trap "" PIPE; "$JQ" -n "range(1000000)" 2>/dev/null | head -1; echo "${PIPESTATUS[*]}"'
        shell '"$JQ" -n "error(\"x\")" 2>&-; echo $?'
        [ -e /dev/full ] && shell '"$JQ" -n 1 >/dev/full; echo $?'
        [ -e /dev/full ] && shell '"$JQ" -e -n null >/dev/full; echo $?'
        shell '"$JQ" -c .id <(cat large.json) | tail -1; echo "${PIPESTATUS[*]}"'
        shell 'rm -f fifo; mkfifo fifo; cat large.json >fifo & "$JQ" -c .id fifo | tail -1; wait; echo "${PIPESTATUS[*]}"'
        shell '"$JQ" -c . /dev/stdin <two.json'
        shell '"$JQ" . dir <&0; "$JQ" . <dir'
        shell '"$JQ" -n "\"before\", (\"x\" * 100000 | length)" | cat'
    fi

    echo '== files'
    run "$jq" . missing.json
    run "$jq" . dir
    run "$jq" -c . two.json dir three.json
    run "$jq" -c . dir two.json
    run "$jq" -c . missing.json two.json dir
    run "$jq" -n '[inputs]' two.json missing.json three.json
    run "$jq" -n 'input, input, input' two.json dir
    run "$jq" -s . two.json dir
    run "$jq" -R . dir
    run "$jq" -e . dir
    run "$jq" . ''
    run "$jq" . two.json/x
    run "$jq" -f missing.jq
    run "$jq" -f dir
    run "$jq" -f ''
    run "$jq" -n --slurpfile a missing.json '$a'
    run "$jq" -n --rawfile a dir '$a'
    if [ -n "$unix" ] && [ "$(id -u)" != 0 ]; then
        run "$jq" . locked.json
        run "$jq" -n --slurpfile a locked.json '$a'
        run "$jq" -f locked.json
    fi
    run "$jq" . "ñandú/日本-Ж.json"
    run "$jq" -n 'input | input_filename' "ñandú/日本-Ж.json"
    run "$jq" -n -c --args '$ARGS' "ñandú 日本" '' '~' '-'
    run "$jq" -n --arg "ñ" "é" '$ñ'
    if [ -n "$unix" ]; then
        run "$jq" -n --slurpfile a "ñandú/日本-Ж.json" '$a'
        run "$jq" -f "ñandú/程序.jq" two.json
        run "$jq" -L "ñandú" -n 'import "m" as m; m::h, get_search_list'
        for bad in 'a\377b' '\342\202' 'x\303' '\355\240\200' '\370\210\200\200\200' '\300\257'; do run "$jq" -n -c --args '$ARGS.positional[] | ., explode' "$(printf "$bad")"; done
        shell 'n=$(printf "bad\377name.json"); echo 5 >"$n" 2>/dev/null && "$JQ" "., input_filename" "$n"; rm -f "$n"'
    fi

    echo '== modules'
    for home in "$work/in/home1" "$work/in/home2" '' relative "$work/in/missing"; do
        HOME=$home run "$jq" -n 'f'
        HOME=$home run "$jq" -n 'import "m" as m; m::g'
    done
    if [ -n "$unix" ]; then
        run env -u HOME "$jq" -n 'import "m" as m; m::g'
        run env -u HOME "$jq" -n '1'
    fi
    run "$jq" -n -c 'get_search_list, get_prog_origin, get_jq_origin'
    run "$jq" -L missing -L sub/../dir -L . -L '~/x' -n -c 'get_search_list'
    run "$jq" -L home2/.jq -n 'import "a\\b" as m; 1'
    run "$jq" -L home2/.jq -n 'import "/m" as m; m::g'
    run "$jq" -L home2/.jq -n -c '"m", "data" | try modulemeta catch .'
    run "$jq" -L dir -n 'import "nope" as m; 1'
    run "$jq" -L . -n 'import "data" as m; 1'
    run "$jq" -L home2 -n 'import ".jq/m" as m; m::g'
    if [ -n "$unix" ]; then
        run "$jq" -L /abs -L 'a\b' -L 'c:/x' -L '\x' -n -c 'get_search_list'
        run "$jq" -L "$work/in/home2/.jq/" -n 'import "m" as m; m::g, get_search_list'
        shell 'cd sub && "$JQ" -L ../home2/.jq -n "import \"m\" as m; m::g"'
        shell 'ln -sf home2/.jq link; "$JQ" -L link -n -c "import \"m\" as m; m::g, get_search_list"'
        shell 'PATH="${JQ%/*}:$PATH"; jq -n get_jq_origin'
        shell 'cd "${JQ%/*}" && ./jq -n "get_jq_origin"'
    fi

    echo '== environment'
    if [ -n "$unix" ]; then
        run env -i A=1 B= C==x "$jq" -n -c 'env, $ENV'
        run env -i "BAD=$(printf 'a\377')" 'É=é' "$jq" -n -c 'env'
    fi
    for c in '0;31' '0;31:0;32:0;33:0;34:0;35:0;36:0;37:0;38' 'x' '1:2:' ''; do JQ_COLORS=$c run "$jq" -n -c -C '[null,false,1,"a",{"a":[]}]'; done

    echo '== mathematics'
    # The sign of an infinite or missing `lgamma_r` is an uninitialized integer in jq for macOS.
    for f in exp10 gamma significand 'lgamma_r | if .[0] | isnormal or . == 0 then . else .[0] end' lgamma tgamma frexp logb trunc 'drem(.; 3)' 'scalb(.; 2)' 'scalbln(.; 2)' 'ldexp(.; 1e10)' 'scalbln(.; 1e30)' 'jn(.; 1.5)' 'yn(.; 1.5)' 'scalb(.; 2.5)'; do
        run "$jq" -n -c "(2.5, -2.5, 0, -0, 1e300, 5e-324, 3e9, -3e9, nan) | $f"
        run "$jq" -n -c "[\"a\", null] | map(try $f catch .)"
    done
    run "$jq" -n -c 'try drem(1; "a") catch ., try scalb("a"; 1) catch .'
    run "$jq" -n -c '[builtins] | sort'

    echo '== order of nan'
    run "$jq" -n -c 'range(2; 130) as $n | (2, 3, 5) as $m | [range($n) | if . % $m == 0 then nan else (. * 7919) % 101 end] | to_entries | sort_by(.value) | map(.key)'
    run "$jq" -n -c '[range(400) | if . % 2 == 0 then nan else 1000 - . end] | to_entries | sort_by(.value), group_by(.value), unique_by(.value) | tojson'
    run "$jq" -n -c '[nan, 1, nan] | sort, unique, min, max, (. as [$a] | index($a))'

    echo '== dates'
    for zone in UTC America/Santiago America/New_York Asia/Kolkata Europe/Dublin Australia/Lord_Howe Pacific/Apia EST5EDT '<-03>3' Nowhere/Land :Asia/Tokyo ''; do
        for p in 'range(1700000000; 1735000000; 1300000) | localtime, strflocaltime("%c %Z %z")' \
            '(1712458799, 1712458800, 1725767999, 1725768000, 1710054000, 1710054001) | [localtime, strflocaltime("%H:%M %Z %z"), (localtime | mktime)]' \
            '1425599621, -1, -5000000000, 1e11 | strftime("%A %B %d %Y %Z %z %s %G %V %u %e %k %l %P|"), strflocaltime("%A %c %x %X %Z %z %s|")' \
            '[2024, 3, 6, 23, 30, 0, 0, 0], [2024, 8, 8, 0, 30], [2024, 2, 10, 2, 30], [2024, 10, 3, 1, 30] | mktime, strftime("%c %Z"), strflocaltime("%c %Z %s")' \
            '"1425599621" | strptime("%s"), (strptime("%s") | mktime)' \
            '"10:15 2024-02-03 +0300 x", "10:15 2024-07-03 +0300" | strptime("%H:%M %Y-%m-%d %z")' \
            '"2024-07-03 CLT", "2024-07-03 EST", "2024-07-03 GMT", "2024-07-03 UTC" | try strptime("%Y-%m-%d %Z") catch .'; do
            TZ=$zone run "$jq" -n -c "$p"
        done
    done
    run "$jq" -n '"2015-03-05T23:51:47Z" | strptime("%Y-%m-%dT%H:%M:%SZ"), fromdate, dateadd("seconds"; 1), date'
    run "$jq" -n 'now | . > 1.7e9 and . < 4e9 and . != floor'

    echo '== locale'
    for l in C C.UTF-8 en_US.UTF-8 es_CL.UTF-8 es_ES.UTF-8 ja_JP.UTF-8 fr_FR.ISO8859-1; do
        export LC_ALL=$l
        run "$jq" -n -c '0, 1425599621 | strftime("%a %A %b %B %c %x %X %p %r"), strflocaltime("%a %A %b %B %c %x %X %p %r")'
        run "$jq" -n -c '"jeudi mars", "jueves marzo", "Thursday March" | try strptime("%A %B") catch .'
        run "$jq" -n -c '1.5, "1.5" | tonumber, tostring'
        run "$jq" . missing.json
        unset LC_ALL
    done
    LANG=es_ES.UTF-8 run "$jq" -n '0 | strftime("%A")'
    LC_TIME=es_ES.UTF-8 run "$jq" -n '0 | strftime("%A")'

    echo '== terminal'
    if [ -n "$unix" ] && command -v python3 >/dev/null; then
        python3 - "$jq" <<'EOF'
import os, pty, sys
sample = '{"a":[1,"x",null,true,false,{}],"b":[],"c":"é"}'
def show(title, args, env={}, both=True):
    pid, fd = pty.fork()
    if pid == 0:
        for name in ("NO_COLOR", "JQ_COLORS"): os.environ.pop(name, None)
        os.environ.update(env)
        if not both: os.dup2(os.open("/dev/null", os.O_RDONLY), 0)
        os.execv(sys.argv[1], ["jq"] + args)
    out = b""
    while True:
        try: d = os.read(fd, 65536)
        except OSError: break
        if not d: break
        out += d
    print(title, os.waitpid(pid, 0)[1], out)
show("plain", ["-n", sample])
show("compact", ["-n", "-c", sample])
show("sorted, tabs", ["-n", "-S", "--tab", sample])
show("monochrome", ["-n", "-M", sample])
show("raw", ["-n", "-r", '"a", 1'])
show("NO_COLOR", ["-n", "-c", sample], {"NO_COLOR": "1"})
show("NO_COLOR empty", ["-n", "-c", sample], {"NO_COLOR": ""})
show("NO_COLOR with -C", ["-n", "-c", "-C", sample], {"NO_COLOR": "1"})
show("TERM dumb", ["-n", "-c", sample], {"TERM": "dumb"})
show("JQ_COLORS", ["-n", "-c", sample], {"JQ_COLORS": "0;31:0;32"})
show("error", ["-n", '1, error("x")'])
show("no program", [])
show("no program, input elsewhere", [], both=False)
show("file", ["-c", ".", "two.json"])
EOF
    fi
}

# The Blood runtime opens the null device in place of a closed standard descriptor before the program
# starts, so jqb cannot see that it was closed.
known() {
    shell '"$JQ" -n 1 >&-; echo $?'
    shell '"$JQ" -n "1, error(\"x\")" >&-; echo $?'
    shell '"$JQ" . <&-; echo $?'
}

for which in reference candidate; do
    [ $which = reference ] && binary=$1 || binary=$2
    cp -f "$binary" "$jq"
    (inputs && cases) >"$work/$which.txt" 2>&1
    [ -n "$unix" ] && (cd "$work/in" && known) >"$work/known-$which.txt" 2>&1
done
[ -n "$unix" ] && echo "known differences: $(diff "$work/known-reference.txt" "$work/known-candidate.txt" | grep -c "^[0-9]") places"
count=$(grep -c '^--- ' "$work/reference.txt")
if diff -a -U3 "$work/reference.txt" "$work/candidate.txt" >"$work/diff.txt"; then
    echo "$count platform cases match, 0 mismatch"
else
    grep -a '^[-+]' "$work/diff.txt" | head -60
    echo "$count platform cases, $(grep -ac '^@@' "$work/diff.txt") places differ"
    exit 1
fi
