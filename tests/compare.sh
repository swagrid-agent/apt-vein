#!/bin/sh
# Acceptance test of apt-vein: same output as "apt-cache search" in every case.
# Run it from the project folder:   sh tests/compare.sh
# Exit status 0: every case is identical (standard output, error output, exit status).
# Exit status 1: a difference, a failed build, or a machine without package lists.
# APT_VEIN=/path/to/program tests that program and skips the build.
set -u
cd "$(dirname "$0")/.." || exit 1
LC_ALL=C.UTF-8
export LC_ALL

fail() {
    echo "compare.sh: $*"
    exit 1
}

[ -x /usr/bin/apt-cache ] || fail "/usr/bin/apt-cache is missing: this test needs Debian, Ubuntu or Mint"
ls /var/lib/apt/lists/*_Packages >/dev/null 2>&1 ||
    fail "no uncompressed package lists in /var/lib/apt/lists: run 'sudo apt update' first"

# The program must do the work itself. It must not start another program.
if grep -rnE 'std\.sys\.([Cc]ommand|spawn|Spawn)|Process\.|std\.os\.(Libc|exec|spawn|fork)|"(system|popen|exec[a-z]*|posix_spawn[a-z]*|v?fork|dlopen|dlsym|syscall)"|symbols:.*\*|pkgcache|var/cache/apt|usr/bin/apt' --include='*.blood' . 2>/dev/null; then
    fail "the lines above are not allowed (also not in a comment): the program must not start other programs and must not read the cache of apt"
fi

work=$(mktemp -d) || fail "cannot make a temporary folder"
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM

if [ -n "${APT_VEIN:-}" ]; then
    program=$APT_VEIN
else
    program=$work/apt-vein
    blood build apt_vein.main -o "$program" >"$work/build" 2>&1 || {
        cat "$work/build"
        fail "the build failed"
    }
fi
[ -x "$program" ] || fail "$program is not a program"

cases=0
lines=0

# A program that hangs or never stops printing is ended after 60 seconds or 100 MB (exit status 124 or 153).
run_program() {
    (ulimit -f 204800; exec timeout 60 "$program" "$@") >"$work/got.out" 2>"$work/got.err" </dev/null
    got=$?
}

run_both() {
    /usr/bin/apt-cache search "$@" >"$work/want.out" 2>"$work/want.err" </dev/null
    want=$?
    run_program "$@"
}

same() {
    [ "$want" -eq "$got" ] && cmp -s "$work/want.out" "$work/got.out" && cmp -s "$work/want.err" "$work/got.err"
}

show() {
    diff "$work/want.$1" "$work/got.$1" >"$work/diff" && return
    echo "first differences in $2 ('<' is apt-cache, '>' is apt-vein):"
    head -n 6 "$work/diff" | cut -c 1-200
}

# different WORD... : true when the outputs differ. A difference is tried once more only when apt-cache
# itself now prints something else, because "apt update" changed the lists between the two runs.
different() {
    run_both "$@"
    same && return 1
    cp "$work/want.out" "$work/first.out"
    run_both "$@"
    cmp -s "$work/want.out" "$work/first.out" && return 0
    ! same
}

# check WORD... : one case
check() {
    cases=$((cases + 1))
    if different "$@"; then
        echo "DIFFERENT in case $cases: apt-vein$([ $# -eq 0 ] || printf " '%s'" "$@")"
        echo "exit status: apt-cache $want, apt-vein $got"
        echo "lines: apt-cache $(wc -l <"$work/want.out"), apt-vein $(wc -l <"$work/got.out")"
        show out "standard output"
        show err "error output"
        exit 1
    fi
    lines=$((lines + $(wc -l <"$work/want.out")))
}

# 1. Errors
check
check --
check '['
check 'a('
check vim '*['

# 2. One plain word: rare, common, none, capital letters
check zzqqxx
check tailscale
check sudoku
check chess
check nano
check cinnamon
check postgresql
check editor
check Editor
check VIM
check python
check kernel
check font

# 3. Two and three words
check text editor
check editor text
check web PYTHON
check mail server
check json parser
check linux headers
check docker zzqqxx
check python3 django rest

# 4. Characters of regular expressions
check '^vim'
check 'vim$'
check '^nano$'
check 'g++'
check 'c\+\+'
check 'lib.*-dev$'
check 'perl|ruby' web
check '(vim|emacs) mode'
check '[0-9]{4}'
check '\bvim\b'
check 'fonts-'
check 'a|'
check '*vim'
check 'É'
check '^python3.*parser$'

# 5. Names that only exist through "Provides"
check mail-transport-agent
check www-browser
check awk
check httpd
check default-mta
check info-browser
check :any
check i386
check amd64

# 6. Pinned packages, words with a space, an empty word, words after "--"
check snapd
check nodejs
check 'the  a'
check 'installs the'
check vim ''
check -- -dev python3
check vim -- nano
check - nano

# 7. The language settings of the user change nothing
cases=$((cases + 1))
/usr/bin/apt-cache search 'É' >"$work/want.out" 2>"$work/want.err" </dev/null
want=$?
LC_ALL=C
run_program 'É'
LC_ALL=C.UTF-8
same || fail "case $cases: with LC_ALL=C the program prints something else for 'É' than with LC_ALL=C.UTF-8"

# 8. Our own message for an option (the only intended difference)
cases=$((cases + 1))
run_program vim -x
printf 'apt-vein: option not supported: -x\n' >"$work/want.err"
: >"$work/want.out"
want=100
same || { show out "standard output"; show err "error output"; fail "case $cases: wrong answer to the bad option -x (exit status $got, wanted 100)"; }

# 9. Every package of this computer, in the right order
check ''

[ "$lines" -gt 10000 ] || fail "apt-cache printed only $lines lines in $cases cases: the package lists look empty"
echo "compare.sh: $cases cases, $lines lines, no difference"
