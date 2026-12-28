# Speed

Date: 2026-12-28
Processor: AMD Ryzen 5 4600H with Radeon Graphics (`grep -m1 'model name' /proc/cpuinfo`)
Command: `sh tests/speed.sh 5`

Output, unchanged:

```
5 runs each, median, 12 processors, 277844484 bytes of package lists

| command | original ms | apt-vein ms | original / apt-vein |
|---|---:|---:|---:|
| apt-cache search editor | 669.3 | 547.7 | 1.2 |
| apt-cache search text editor | 735.1 | 552.2 | 1.3 |
| apt-cache search zzqqxx | 555.1 | 520.9 | 1.1 |
| apt-cache search 'lib.*-dev$' | 866.1 | 605.1 | 1.4 |
| apt search editor | 937.7 | 546.6 | 1.7 |
```

The last column is original divided by apt-vein: above 1, apt-vein is faster.
