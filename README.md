# apt-vein

apt-vein finds packages. `apt-vein WORD...` prints exactly what `apt-cache search WORD...` prints, in the same order, but faster.

It is a rewrite of the search part of apt 2.8.4 in the Blood language (package `apt_vein`). It reads the same files that apt reads (the package lists in `/var/lib/apt/lists`, the sources, the pins and `/var/lib/dpkg/status`) and does not start any other program or read `/var/cache/apt`.

## Build

```sh
blood build apt_vein.main -o ./apt-vein
```

This makes one executable file, `./apt-vein`.

## Run

```sh
./apt-vein vim
./apt-vein -- -dev python3
./apt-vein ''
```

Each output line is `NAME - SUMMARY`. A package is printed when every word matches its name or its description. Words are POSIX extended regular expressions, case is ignored. Errors go to standard error with exit status 100 (no word, bad option, invalid regular expression) or 1 (a file or folder cannot be read).

## Speed

The table is copied from `docs/speed.md` (5 runs each, median, 12 processors, 277844484 bytes of package lists, AMD Ryzen 5 4600H). Original divided by apt-vein: above 1, apt-vein is faster.

| command | original ms | apt-vein ms | original / apt-vein |
|---|---:|---:|---:|
| apt-cache search editor | 669.3 | 547.7 | 1.2 |
| apt-cache search text editor | 735.1 | 552.2 | 1.3 |
| apt-cache search zzqqxx | 555.1 | 520.9 | 1.1 |
| apt-cache search 'lib.*-dev$' | 866.1 | 605.1 | 1.4 |
| apt search editor | 937.7 | 546.6 | 1.7 |

The speed test is `sh tests/speed.sh 5`.

## Tests

```sh
sh tests/compare.sh
```

The acceptance test builds apt-vein, runs it and `/usr/bin/apt-cache search` on 61 cases (336226 lines in total) and fails on any difference in standard output, error output or exit status. It needs Debian, Ubuntu or Mint with uncompressed package lists in `/var/lib/apt/lists` (run `sudo apt update` first).

The unit tests are run with `blood test .`; the checks with `blood check .` and `blood lint .`.

## Limits

apt-vein does what it does on purpose, and nothing more:

- No options. The original options (`-n`, `-f`, `-o`, and more) are not supported; `-x` gives `apt-vein: option not supported: -x`. A lone `-` and the argument `--` are handled as in apt.
- English descriptions only (`Description-en`).
- No compressed package lists (`.lz4`, `.gz`, `.xz`); only uncompressed lists are read.
- No `Default-Release` and no other settings of `apt.conf`.
- No patterns in the `Package:` field of a pin.
- No list files that `apt update` did not fetch: the program reads what is in `/var/lib/apt/lists` and does not download anything.

## Licence

MIT. See `LICENSE`.
