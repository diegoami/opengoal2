"""Run the packed file's own LZEXE stub in Unicorn: a loader that shares no code with unpack.py.

Two load segments are used. A word that differs between them by exactly the segment difference was
relocated, so the relocation list is recovered from the behaviour, without reading the packed table.
"""
from __future__ import annotations

import struct

from .exe import FormatError, header

LOADS = (0x1000, 0x2345)  # differ in both bytes, so every relocated word differs in its low byte


def run_stub(data: bytes, load: int, entry_cs: int, entry_ip: int, size: int):
    import unicorn as uc
    from unicorn import x86_const as x86
    head = header(data)
    psp = load - 0x10
    mu = uc.Uc(uc.UC_ARCH_X86, uc.UC_MODE_16)
    mu.mem_map(0, 0x110000)
    mu.mem_write(load * 16, data[head["header_paragraphs"] * 16:])
    mu.mem_write(psp * 16, b"\xcd\x20" + struct.pack("<H", 0x9FFF))
    reg = lambda name: getattr(x86, "UC_X86_REG_" + name)
    for name, value in (("DS", psp), ("ES", psp), ("SS", load + head["ss"]), ("SP", head["sp"]),
                        ("CS", load + head["cs"])):
        mu.reg_write(reg(name), value)
    reached = []

    def at_entry(m, address, length, user):
        if (m.reg_read(reg("CS")), m.reg_read(reg("IP"))) == (load + entry_cs, entry_ip):
            reached.append(True)
            m.emu_stop()
    target = (load + entry_cs) * 16 + entry_ip
    mu.hook_add(uc.UC_HOOK_CODE, at_entry, None, target, target)
    mu.hook_add(uc.UC_HOOK_INTR, lambda m, number, user: m.emu_stop())
    mu.emu_start((load + head["cs"]) * 16 + head["ip"], 0xFFFFFFFF, 0, 20_000_000)
    if not reached:
        raise FormatError("the stub did not reach the original entry point")
    registers = {n: mu.reg_read(reg(n)) for n in "AX BX CX DX SI DI BP SP CS DS ES SS IP EFLAGS".split()}
    return bytes(mu.mem_read(load * 16, size)), registers


def recover(data: bytes, entry_cs: int, entry_ip: int, size: int):
    """(unrelocated image, relocations, registers at the entry relative to the load segment)."""
    runs = [run_stub(data, load, entry_cs, entry_ip, size) for load in LOADS]
    (a, regs), (b, regs_b) = runs
    image, relocations, at = bytearray(a), [], 0
    while at < size:
        if a[at] == b[at]:
            at += 1
            continue
        wa, wb = (int.from_bytes(x[at:at + 2], "little") for x in (a, b))
        if (wb - wa) & 0xFFFF != LOADS[1] - LOADS[0]:
            raise FormatError(f"unexplained difference between loads at {at:#x}")
        image[at:at + 2] = ((wa - LOADS[0]) & 0xFFFF).to_bytes(2, "little")
        relocations.append(at)
        at += 2
    state = {}
    for name in regs:
        moved = (regs_b[name] - regs[name]) & 0xFFFF
        if moved == LOADS[1] - LOADS[0]:
            state[name] = f"load{(regs[name] - LOADS[0]):+#x}"
        elif moved == 0:
            state[name] = f"{regs[name]:#x}"
        else:
            state[name] = "varies"
    return bytes(image), relocations, state
