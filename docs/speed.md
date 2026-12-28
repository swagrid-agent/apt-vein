# Speed

Date: 2026-12-28
Processor: AMD Ryzen 5 4600H with Radeon Graphics (`grep -m1 'model name' /proc/cpuinfo`)
Command: `sh tests/speed.sh`

Output, unchanged:

```
20 runs each, median, 12 processors, 277844484 bytes of package lists

| command | original ms | apt-vein ms | original / apt-vein |
|---|---:|---:|---:|
| apt-cache search editor | 668.9 | 508.6 | 1.3 |
| apt-cache search text editor | 728.4 | 509.7 | 1.4 |
| apt-cache search zzqqxx | 556.9 | 480.9 | 1.2 |
| apt-cache search 'lib.*-dev$' | 870.6 | 561.6 | 1.6 |
| apt search editor | 944.1 | 509.2 | 1.9 |
```

The last column is original divided by apt-vein: above 1, apt-vein is faster.
