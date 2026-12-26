"""
Mini asembler za 16-bitni CPU (cpu16.vhd / procpak.vhd), FE predloga.
Format ukaza: [opcode 4b][operand 12b], 16-bitna beseda.
- lda/sta/add/sbt/jmp/jze/jcs/call : operand = NASLOV v skupnem RAM-u (koda+podatki)
- inp/outp                         : operand = st. IO vrat (literal, brez posrednega naslavljanja)
- ret                              : operand se ne uporablja (0)
Podpira: oznake (label:), komentarje (;), psevdo-ukaz "dw <vrednost>" (data word),
in "lda #N" / "add #N" / "sbt #N" - avtomatski "literal pool" (konstanta se samodejno
shrani v RAM in naslovi).
"""
import re, sys

OPCODES = {
    'nota':0x0,'lda':0x1,'sta':0x2,'inp':0x3,'jmp':0x4,'jze':0x5,'jcs':0x6,'outp':0x7,
    'add':0x8,'sbt':0x9,'call':0xA,'ret':0xB,'anda':0xC,'ora':0xD,'shl':0xE,'shr':0xF,
}
MEMOPS = {'lda','sta','add','sbt','jmp','jze','jcs','call'}  # operand = naslov
PORTOPS = {'inp','outp'}                                      # operand = st. vrat (literal)

def assemble(src_lines):
    # 1. prehod: pobrisi komentarje/prazne vrstice, zberi label->line, in seznam ukazov
    instrs = []   # (label_or_None, mnemonic, operand_str_or_None)
    for raw in src_lines:
        line = raw.split(';',1)[0].strip()
        if not line:
            continue
        label = None
        m = re.match(r'^(\w+):\s*(.*)$', line)
        if m:
            label, line = m.group(1), m.group(2).strip()
        if not line:
            instrs.append((label, None, None))
            continue
        parts = line.split(None,1)
        mnem = parts[0].lower()
        operand = parts[1].strip() if len(parts)>1 else None
        instrs.append((label, mnem, operand))

    # 2. dodeli naslove kodnim ukazom (dw se stevejo kot 1 beseda, prazne label-only vrstice ne zavzamejo prostora)
    addr = 0
    label_addr = {}
    layout = []  # (addr, label, mnem, operand) za realne besede
    for (label, mnem, operand) in instrs:
        if label is not None:
            label_addr[label] = addr
        if mnem is None:
            continue
        layout.append((addr, label, mnem, operand))
        addr += 1
    code_end = addr

    # 3. literal pool - avtomatske konstante za "#N"
    literal_pool = {}   # value(int) -> addr
    next_free = [code_end]  # bo popravljeno po pass, ker ne vemo se stevila unikatnih literalov vnaprej
    # najprej nastejmo vse unikatne literale, ki jih rabimo
    literal_values = []
    for (a, label, mnem, operand) in layout:
        if mnem in MEMOPS and operand is not None and operand.startswith('#'):
            v = int(operand[1:], 0)
            if v not in literal_values:
                literal_values.append(v)
    for v in literal_values:
        literal_pool[v] = next_free[0]
        next_free[0] += 1
    data_start = code_end
    data_end = next_free[0]

    # 4. dodatni podatkovni segment (spremenljivke, "dw" pod labelami PO kodi)
    #    -> te obravnavamo posebej: locimo "koda" del od "podatki" dela z markerjem DATA:
    return layout, label_addr, literal_pool, data_start

def assemble_full(text):
    lines = text.splitlines()
    # Locimo "CODE" in "DATA" sekcijo s posebnim markerjem ".data"
    code_lines = []
    data_lines = []
    section = code_lines
    for l in lines:
        if l.strip().lower() == '.data':
            section = data_lines
            continue
        section.append(l)

    # --- Faza A: sprocesiraj CODE sekcijo (samo ukazi, brez dw) ---
    instrs = []
    for raw in code_lines:
        line = raw.split(';',1)[0].strip()
        if not line:
            continue
        label = None
        m = re.match(r'^(\w+):\s*(.*)$', line)
        if m:
            label, line = m.group(1), m.group(2).strip()
        if not line:
            instrs.append((label, None, None)); continue
        parts = line.split(None,1)
        mnem = parts[0].lower()
        operand = parts[1].strip() if len(parts)>1 else None
        instrs.append((label, mnem, operand))

    addr = 0
    label_addr = {}
    layout = []
    for (label, mnem, operand) in instrs:
        if label is not None:
            label_addr[label] = addr
        if mnem is None:
            continue
        layout.append((addr, label, mnem, operand))
        addr += 1
    code_end = addr

    # --- Faza B: DATA sekcija - imenovane spremenljivke/konstante (label: dw vrednost) ---
    data_words = []  # (addr, label, value)
    daddr = code_end
    for raw in data_lines:
        line = raw.split(';',1)[0].strip()
        if not line: continue
        m = re.match(r'^(\w+):\s*dw\s+(\S+)$', line, re.IGNORECASE)
        if not m:
            raise ValueError(f"Neveljavna DATA vrstica: {raw}")
        lbl, valtok = m.group(1), m.group(2)
        val = int(valtok, 0)
        label_addr[lbl] = daddr
        data_words.append((daddr, lbl, val & 0xFFFF))
        daddr += 1
    data_end = daddr

    # --- Faza C: literal pool za "#N" v ukazih (dodamo za obstojecimi podatki) ---
    literal_pool = {}
    next_free = data_end
    for (a, label, mnem, operand) in layout:
        if mnem in MEMOPS and operand is not None and operand.startswith('#'):
            v = int(operand[1:], 0) & 0xFFFF
            if v not in literal_pool:
                literal_pool[v] = next_free
                next_free += 1

    total_end = next_free

    # --- Faza D: generiraj strojno kodo ---
    mem = [0]*4096
    for (a, lbl, val) in data_words:
        mem[a] = val
    for (v, a) in literal_pool.items():
        mem[a] = v

    for (a, label, mnem, operand) in layout:
        op = OPCODES[mnem]
        if mnem == 'ret' or mnem == 'nota':
            operand_val = 0
        elif mnem in PORTOPS:
            operand_val = int(operand, 0)
        elif mnem in MEMOPS:
            if operand.startswith('#'):
                v = int(operand[1:], 0) & 0xFFFF
                operand_val = literal_pool[v]
            elif operand in label_addr:
                operand_val = label_addr[operand]
            else:
                operand_val = int(operand, 0)
        else:
            raise ValueError(f"Neznan mnemonik: {mnem}")
        word = ((op & 0xF) << 12) | (operand_val & 0xFFF)
        mem[a] = word

    return mem, total_end, label_addr, layout

if __name__ == '__main__':
    with open(sys.argv[1]) as f:
        text = f.read()
    mem, used, label_addr, layout = assemble_full(text)
    print(f"Uporabljenih besed: {used} / 4096")
    # izpis mif
    with open(sys.argv[2], 'w') as f:
        f.write("WIDTH=16;\nDEPTH=4096;\nADDRESS_RADIX=HEX;\nDATA_RADIX=HEX;\nCONTENT BEGIN\n")
        for a in range(used):
            f.write(f"{a:03x} : {mem[a]:04x};\n")
        f.write("END;\n")
    print("OK, zapisano:", sys.argv[2])
