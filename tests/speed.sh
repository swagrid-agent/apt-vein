#!/bin/sh
# Speed of apt-vein and of the original, on the same words, on this computer.
# Run it from the project folder:   sh tests/speed.sh [RUNS]      (default: 20 runs)
# APT_VEIN=/path/to/program measures that program and skips the build.
# The two programs run in turn, so a busy moment of the computer hits both.
set -u
cd "$(dirname "$0")/.." || exit 1
LC_ALL=C.UTF-8
export LC_ALL

fail() {
    echo "speed.sh: $*"
    exit 1
}

runs=${1:-20}
case $runs in
    '' | *[!0-9]* | 0*) fail "RUNS must be a whole number above 0" ;;
esac
[ -x /usr/bin/apt-cache ] || fail "/usr/bin/apt-cache is missing"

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

# A fast program with wrong answers has no speed worth measuring.
right_answer() {
    /usr/bin/apt-cache search "$@" >"$work/want" 2>/dev/null </dev/null
    timeout 60 "$program" "$@" >"$work/got" 2>/dev/null </dev/null || fail "apt-vein $* failed"
    cmp -s "$work/want" "$work/got" || fail "apt-vein $* prints something else than apt-cache search $*"
}

# time_one FILE COMMAND... : appends the microseconds of one run to FILE
time_one() {
    file=$1
    shift
    from=$(date +%s%N)
    "$@" >/dev/null 2>&1 </dev/null
    to=$(date +%s%N)
    echo $(((to - from) / 1000)) >>"$file"
}

median() {
    sort -n "$1" | awk '{ v[NR] = $1 } END { m = int((NR + 1) / 2); printf "%.1f", (v[m] + v[NR + 1 - m]) / 2000 }'
}

row() {
    awk -v name="$1" -v a="$2" -v b="$3" 'BEGIN { printf "| %s | %.1f | %.1f | %.1f |\n", name, a, b, a / b }'
}

# measure NAME ORIGINAL WORD... : one line of the table
measure() {
    label=$1
    shift
    original=$1
    shift
    right_answer "$@"
    : >"$work/a"
    : >"$work/b"
    time_one "$work/warm" "$original" search "$@"
    time_one "$work/warm" "$program" "$@"
    i=0
    while [ "$i" -lt "$runs" ]; do
        time_one "$work/a" "$original" search "$@"
        time_one "$work/b" "$program" "$@"
        i=$((i + 1))
    done
    row "$label" "$(median "$work/a")" "$(median "$work/b")"
}

if [ ! -f /var/cache/apt/pkgcache.bin ] || [ -n "$(find /var/lib/apt/lists /var/lib/dpkg/status -type f \( -name '*_Packages' -o -name '*_Translation-en' -o -name status \) -newer /var/cache/apt/pkgcache.bin 2>/dev/null)" ]; then
    echo "NOTE: the cache of apt is missing or old, so apt-cache builds it again in every run and looks slower than it is. Run 'sudo apt-get check' first."
fi
echo "$runs runs each, median, $(nproc) processors, $(cat /var/lib/apt/lists/*_Packages /var/lib/apt/lists/*_Translation-en 2>/dev/null | wc -c) bytes of package lists"
echo
echo "| command | original ms | apt-vein ms | original / apt-vein |"
echo "|---|---:|---:|---:|"
measure "apt-cache search editor" /usr/bin/apt-cache editor
measure "apt-cache search text editor" /usr/bin/apt-cache text editor
measure "apt-cache search zzqqxx" /usr/bin/apt-cache zzqqxx
measure "apt-cache search 'lib.*-dev\$'" /usr/bin/apt-cache 'lib.*-dev$'
if [ -x /usr/bin/apt ]; then
    measure "apt search editor" /usr/bin/apt editor
fi
