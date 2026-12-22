%include "io64.inc"

section .data
    value_a      dq 100
    value_b      dq 250
    value_c      dq 500
    byte_data    db 0x3A
    word_data    dw 0x1234
    numbers      dq 10, 20, 30, 40, 50
    bit_a        db 0x3C
    bit_b        db 0x0F

section .bss
    direct_val   resq 1         ; resq because the array values are 8 bytes
    indirect_val resq 1
    indexed_val  resq 1
    disp_val1    resq 1
    disp_val2    resq 1
    disp_val4    resq 1
    and_result   resb 1         ; resb because al is only 1 byte
    or_result    resb 1
    xor_result   resb 1
    not_result   resb 1

section .text
global main
main:
    mov rbp, rsp                ; for the debugger to work correctly

    ; --- Part 1A, Task 1: load values into registers ---
    mov rax, [value_a]
    mov rbx, [value_b]
    mov rcx, [value_c]
    mov al,  [byte_data]        ; al is part of rax so this changes the last byte of rax
    mov dx,  [word_data]        ; same logic, changes only the last 2 bytes of rdx

    ; --- Part 1A, Task 2: register relationships ---
    mov rax, 0x123456789ABCDEF0
    nop                         ; nop does nothing, its just a place for the breakpoint

    mov al, 0x55                ; only the last byte changes
    nop

    mov ax, 0x1122              ; only the last 2 bytes change, the rest stays
    nop

    mov eax, 0xAABBCCDD         ; the upper 32 bits get autofilled with zeros
    nop

    ; --- Part 2A: register and immediate addressing ---
    mov rax, rbx                ; copies the value from another register
    mov rcx, 100                ; just a number, not a register or memory
    mov rdx, 0x1234             ; same thing but in hex

    ; --- Part 2B: memory addressing ---
    mov rax, [numbers]          ; first element, using the name of the array
    mov [direct_val], rax       ; cant do memory to memory so it goes through rax

    lea rbx, [numbers]          ; lea takes the address, not the value
    mov rax, [rbx]              ; works like a pointer in c++
    mov [indirect_val], rax

    mov rcx, 2                  ; index
    mov rax, [rbx + rcx*8]      ; times 8 because every element is 8 bytes
    mov [indexed_val], rax

    mov rax, [rbx + 8]          ; second element, 1*8
    mov [disp_val1], rax

    mov rax, [rbx + 16]         ; third element, 2*8
    mov [disp_val2], rax

    mov rax, [rbx + 32]         ; fifth element, 4*8
    mov [disp_val4], rax

    ; --- Part 3A: Zero Flag ---
    mov rax, 25
    sub rax, 25                 ; the result is 0 so zf is 1
    nop                         ; check the flags here before something changes them

    ; --- Part 3B/3C: Carry Flag and Sign Flag ---
    mov ax, 3
    sub ax, 5                   ; unsigned cant go below 0 so cf is 1, the top bit is 1 so sf is 1
    nop

    ; --- Part 3D: Overflow Flag ---
    mov al, 127
    add al, 1                   ; 128 doesnt fit in a signed byte so of is 1
    nop

    ; --- Part 4: bitwise operations ---
    mov al, [bit_a]
    and al, [bit_b]             ; 1 only if both bits are 1
    mov [and_result], al

    mov al, [bit_a]             ; load it again because and changed al
    or al, [bit_b]              ; 1 if at least one bit is 1
    mov [or_result], al

    mov al, [bit_a]
    xor al, [bit_b]             ; 1 if the bits are different
    mov [xor_result], al

    mov al, [bit_a]
    nop
    not al                      ; flips all the bits, the flags stay the same
    nop
    mov [not_result], al

    xor rax, rax                ; exit code 0
    ret
