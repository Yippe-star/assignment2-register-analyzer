# Assignment 2: Register and Memory Operations Analyzer

All SASM screenshots are in [docs/screenshots](docs/screenshots/).

## A. Project Overview
This program shows how registers, memory addressing, flags and bitwise operations work in x86-64 NASM. It changes different parts of `rax`, reads an array in different ways, does math that turns on the flags, and does AND, OR, XOR and NOT on two bytes. It doesn't print anything, so I checked the results in the SASM debugger.

## B. Register Organization
Registers are small storage inside the CPU, and they are much faster than RAM.

- **General-purpose:** `rax`, `rbx`, `rcx`, `rdx`, `rsi`, `rdi`, `r8`-`r15`. I use these for values, addresses and math.
- **Special:** `rip`, `rflags`, `rsp`, `rbp` and the segment registers `cs`, `ds`, `ss`, `es`. They have their own jobs, so I don't use them for normal data.

`eax`, `ax`, `ah` and `al` are not separate registers, they are parts of `rax`. `eax` is the lower 32 bits, `ax` is the lower 16, `al` is the last byte and `ah` is the byte before it. `rbx`, `rcx` and `rdx` work the same way.

| Instruction | `rax` after it |
|---|---|
| `mov rax, 0x123456789ABCDEF0` | `0x123456789ABCDEF0` |
| `mov al, 0x55` | `0x123456789ABCDE55` |
| `mov ax, 0x1122` | `0x123456789ABC1122` |
| `mov eax, 0xAABBCCDD` | `0x00000000AABBCCDD` |

Changing `al` or `ax` only changes those bytes and the rest stays. Changing `eax` also fills the upper 32 bits with zeros. x86-64 was made this way so the CPU doesn't have to wait for the old value of `rax` and combine it with the new one.

What the special registers do:
- `rip` has the address of the next instruction.
- `rflags` has the flags that describe the last result.
- `rsp` points to the top of the stack.
- `rbp` is usually the base of the current function's stack frame.
- `cs`, `ds`, `ss` and `es` are for the code, data, stack and extra segments. In 64-bit mode they are mostly not used for addresses anymore.

`rip` moves by the size of each instruction. In my program it went from `0x4015e6` to `0x4015e9` after `nop` (1 byte) and `not al` (2 bytes), so it moved 3 bytes. `rsp` stayed at `0x60fe38` because I didn't use the stack.

## C. Addressing Modes
In `mov`, the left side is the destination and the right side is the source.

| Instruction | Destination | Source | Mode |
|---|---|---|---|
| `mov rax, rbx` | `rax` | `rbx` | register |
| `mov rcx, 100` | `rcx` | 100 | immediate |
| `mov rdx, 0x1234` | `rdx` | `0x1234` | immediate |

With a register source, the value depends on what is in the register. An immediate is a constant written in the instruction, so it's always the same.

For the array `numbers dq 10, 20, 30, 40, 50`:

| Mode | Code | Element | Stored in | Value |
|---|---|---|---|---|
| Direct | `[numbers]` | `numbers[0]` | `direct_val` | 10 |
| Register indirect | `[rbx]` | `numbers[0]` | `indirect_val` | 10 |
| Based-indexed | `[rbx + rcx*8]` | `numbers[2]` | `indexed_val` | 30 |
| Displacement | `[rbx + 8]` | `numbers[1]` | `disp_val1` | 20 |
| Displacement | `[rbx + 16]` | `numbers[2]` | `disp_val2` | 30 |
| Displacement | `[rbx + 32]` | `numbers[4]` | `disp_val4` | 50 |

`lea rbx, [numbers]` puts the address of the array in `rbx`, not the value. Then `[rbx]` works like a pointer in C++.

The address is calculated like this: **base + index × scale + displacement**
- **base** is where the array starts
- **index** is the number of the element
- **scale** is the size of one element, 8 here because it's a quadword
- **displacement** is a fixed number of bytes added to the address

For example, `rbx` was `0x40302b` and `rcx` was 2. 2 × 8 = 16, which is `0x10` in hex, so the address is `0x40303b`. That is `numbers[2]`, which is 30.

In C++ I just write the index and the compiler multiplies it by the size. In assembly I have to do it myself.

## D. Processor Flags
- **ZF** is 1 when the result is zero.
- **CF** is 1 when an unsigned result doesn't fit, so there was a carry or a borrow.
- **SF** is a copy of the top bit of the result.
- **OF** is 1 when a signed result doesn't fit.

| Operation | Result | ZF | CF | SF | OF |
|---|---|---|---|---|---|
| 25 - 25 | 0 | 1 | 0 | 0 | 0 |
| 3 - 5 (16-bit) | `0xFFFE` | 0 | 1 | 1 | 0 |
| 127 + 1 (8-bit) | `0x80` | 0 | 0 | 1 | 1 |

- **25 - 25:** the result is 0, so ZF is 1.
- **3 - 5:** an unsigned number can't go below 0, so the CPU borrows and CF is 1. The top bit of `0xFFFE` is 1, so SF is 1. As a signed number it's -2, which fits, so OF is 0.
- **127 + 1:** a signed byte only goes up to 127, so 128 doesn't fit and OF is 1. The result `0x80` means -128. An unsigned byte goes up to 255, so 128 fits and CF is 0.

So CF is for unsigned numbers and OF is for signed numbers. The CPU doesn't know which one I mean, so it sets both.

## E. Bitwise Operations

| Operation | A (`0x3C`) | B (`0x0F`) | Result | Hex |
|---|---|---|---|---|
| AND | 0011 1100 | 0000 1111 | 0000 1100 | `0x0C` |
| OR | 0011 1100 | 0000 1111 | 0011 1111 | `0x3F` |
| XOR | 0011 1100 | 0000 1111 | 0011 0011 | `0x33` |
| NOT | 0011 1100 | - | 1100 0011 | `0xC3` |

Counting bits from the right, starting at 0:
- **AND** gives 1 only if both bits are 1. Bits 2 and 3 stay set.
- **OR** gives 1 if at least one bit is 1. Bits 0 to 5 are set.
- **XOR** gives 1 if the bits are different. They differ in bits 0, 1, 4 and 5.
- **NOT** flips every bit and uses only one operand.

NOT doesn't change the flags, because x86 defines it that way. I checked it: `eflags` was `0x206` before and after `not al`. AND, OR and XOR do change flags: they set ZF and SF from the result and make CF and OF 0.

## F. Instructions to Compile and Run
1. Open SASM and choose NASM and x64 in Settings → Build.
2. Open `src/register_analyzer.asm`.
3. Build it and check that there are no errors in the log.
4. Put breakpoints on the `nop` lines and on the last `xor rax, rax`.
5. Start debugging with F5 and use F10 to go line by line.
6. Open the registers and memory windows from the Debug menu. For the bitwise results, set the memory view to Hex and size `b`.

## G. Reflection
I learned that `eax`, `ax` and `al` are parts of the same register, and that changing `eax` clears the upper half but changing `al` or `ax` doesn't. The addressing modes were the biggest new part. At first I put the index in `rbx`, where the array address was, so I lost the address. I also kept writing `mov` with two memory operands, which isn't allowed, so I had to go through a register each time.

The flags were confusing too, mostly the difference between CF and OF. It helped to check the result twice, once with the unsigned range and once with the signed range. Flags are important because the CPU uses them to compare numbers and make decisions. Bitwise operations are useful for keeping, setting or flipping specific bits, for example AND can clear bits and XOR can set a register to 0.
