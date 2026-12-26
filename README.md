# Flappy Bird on an FPGA

Flappy Bird on an Intel Cyclone IV, split between dedicated VHDL hardware and a program running on a 16-bit teaching CPU.

![Game over screen on the monitor, with pipes, hearts and score](docs/images/game-over.jpg)

## Hardware and software split

| Runs in VHDL, at 50 MHz | Runs on the CPU, in assembly |
|---|---|
| Drawing every pixel | Gravity and jumping |
| Moving the pipes and randomising the gaps | Three lives |
| Collision detection | Game over and restart |
| Scoring and difficulty | Bird position |

The picture stays smooth however slowly the CPU runs, because the CPU never draws anything.

![Block diagram: processor, I/O, graphics and VGA interface](docs/images/block-diagram.png)

## Design details

- **Random gaps:** a 16-bit LFSR runs on every clock, and its value is sampled when a pipe wraps around.
- **Collisions:** the bird's box is compared with the pipe boxes directly, independently of the VGA scan. The I/O block holds the result until the CPU reads it, so a short pulse isn't missed.
- **Physics without carry:** the carry jump (`jcs`) proved unreliable in this setup. The bird therefore moves one pixel at a time and only tests for exact zero.
- **Difficulty:** at 8, 15, 25 and 40 points the pipes speed up and the gap narrows from 180 to 110 pixels.

## Assembler

`tools/asm.py` turns the assembly source into a Quartus memory file. It supports labels, comments, a `.data` section and `#` constants, which it places in memory automatically.

```
python tools/asm.py software/igra.asm software/koda.mif
```

The game uses 136 of 4,096 words.

## Synthesis results

| Resource | Used | Share |
|---|---|---|
| Logic elements | 2,570 / 22,320 | 12% |
| Memory bits | 66,560 / 608,256 | 11% |
| Registers | 627 | |

## What's in this repository

| Path | Contents |
|---|---|
| `rtl/grafika.vhd` | Graphics, pipes, collisions and scoring |
| `software/igra.asm` | Game program |
| `software/koda.mif` | Assembled program |
| `tools/asm.py` | Assembler |

The CPU, VGA interface and system template came from a course at the Faculty of Electrical Engineering, University of Ljubljana (prof. dr. Andrej Trost). They aren't included, so this repository doesn't build on its own. Code comments are in Slovenian.
