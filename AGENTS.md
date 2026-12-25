# Agent instructions

This repository owns board wiring, component selection, firmware inputs and
partition policy for the Xiaomi Book 12.4 (a51). Shared SC8180X topology lives
in UniXNU-sc8180x-common. Preserve runtime source filenames, classes, symbols,
bundle IDs, and protocol IDs.

Read these UniXNU pages before editing:

1. [Porting](https://unixnu.com/porting/)
2. [Device repositories](https://unixnu.com/porting/device-repository)
3. [Components](https://unixnu.com/reference/components)
4. [Device trees](https://unixnu.com/porting/device-tree)
5. [macOS profile](https://unixnu.com/porting/macos)

Hardware values must come from the device, from the Linux port of this board
(kanco107/googlebookos-xiaomi-book-s-12.4, CerteKim/linux-a51) or from mainline
Linux. Mark anything unmeasured with TODO(T6) and say what measurement is needed.

Run builds from the UniXNU checkout:

~~~sh
./unixnu defconfig a51_macos_defconfig --device ../UniXNU-a51
./unixnu tree --device ../UniXNU-a51
./unixnu build kernel --device ../UniXNU-a51
~~~

Report commands, results, required local inputs, and hardware checkpoints.
Write concise English describing current behavior.
