#!/usr/bin/env python3
"""gen_catalogue.py: Sideband_Message_Catalogue.csv -> catalogue_gen.svh

Usage (run from the repo root):
    python3 gen_catalogue.py Sideband_Message_Catalogue.csv uvm/catalogue_gen.svh

The CSV is the single source of truth. Rerun this after every CSV edit and
commit both files. Never edit the generated .svh by hand.

Rows with implemented = Y   -> CAT_* arrays (what the DUT decodes).
Rows with implemented = N   -> CAT_UNIMPL_KEY (spec-defined, not decoded).
Rows with implemented = ALIAS are skipped (same key as an implemented row).
"""
import csv, re, sys

def key(r):
    # {msgcode[7:0], subcode[7:0], opcode[4:0]} = 21 bits
    return (int(r['msgcode'], 16) << 13) | (int(r['subcode'], 16) << 5) | int(r['opcode'], 16)

def main(src, dst):
    rows = list(csv.DictReader(open(src, newline='')))
    Y = [r for r in rows if r['implemented'] == 'Y']
    N = [r for r in rows if r['implemented'] == 'N']
    nd = sum(int(r['opcode'], 16) == 0x1B for r in Y)

    # ---- sanity checks: fail loudly instead of generating a bad table ----
    keys = [key(r) for r in Y + N]
    assert len(keys) == len(set(keys)), "duplicate (msgcode, subcode, opcode) key in CSV"
    for r in Y:
        assert re.fullmatch(r'0x[0-9A-Fa-f]{4}', r['info_mask']), f"bad info_mask: {r['name']}"
        assert re.fullmatch(r'0x([0-9A-Fa-f]{4}_){3}[0-9A-Fa-f]{4}', r['data_mask']), f"bad data_mask: {r['name']}"
        assert r['msg_type'] in ('REQ', 'RESP'), f"bad msg_type: {r['name']}"
        assert 0 <= int(r['rtl_decoding_val'], 16) <= 0x1FF, f"bad rtl_decoding_val: {r['name']}"
        assert r['dest'] in ('TX', 'RX'), f"bad dest: {r['name']}"
        if int(r['opcode'], 16) == 0x12:
            assert int(r['data_mask'].replace('_', ''), 16) == 0, f"no-data message with data mask: {r['name']}"

    L = ["// GENERATED from Sideband_Message_Catalogue.csv by gen_catalogue.py. DO NOT EDIT BY HAND.",
         "// Edit the CSV, rerun the script, commit both. Included inside tb_pkg, before phylink_seq_item.svh.",
         f"localparam int unsigned CAT_N        = {len(Y)};",
         f"localparam int unsigned CAT_N_DATA   = {nd};",
         f"localparam int unsigned CAT_N_NODATA = {len(Y) - nd};",
         f"localparam int unsigned CAT_UNIMPL_N = {len(N)};",
         "",
         "// Key = {msgcode[7:0], subcode[7:0], opcode[4:0]}. Index i is the same in every CAT_* array below."]

    def arr(decl, vals, comments):
        L.append(decl + " = '{")
        for i, (v, c) in enumerate(zip(vals, comments)):
            L.append(f"  {v}{',' if i < len(vals) - 1 else ''} // {i:3d} {c}")
        L.append("};")
        L.append("")

    names = [r['name'] for r in Y]
    arr("localparam bit [20:0] CAT_KEY [CAT_N]", [f"21'h{key(r):06X}" for r in Y], names)
    L.append("// 9-bit RTL decoding value (o_tx_decoding / o_rx_decoding).")
    arr("localparam bit [8:0] CAT_DEC [CAT_N]", [f"9'h{int(r['rtl_decoding_val'], 16):03X}" for r in Y], names)
    L.append("// Message type: 1 = REQ, 0 = RESP.")
    arr("localparam bit CAT_IS_REQ [CAT_N]", [f"1'b{1 if r['msg_type'] == 'REQ' else 0}" for r in Y], names)
    L.append("// Destination: 1 = TX, 0 = RX.")
    arr("localparam bit CAT_DEST_TX [CAT_N]", [f"1'b{1 if r['dest'] == 'TX' else 0}" for r in Y], names)
    L.append("// MsgInfo / data bits the spec defines (1 = defined). Undefined bits must be sent as 0.")
    arr("localparam bit [15:0] CAT_INFO_MASK [CAT_N]", ["16'h" + r['info_mask'][2:] for r in Y], names)
    arr("localparam bit [63:0] CAT_DATA_MASK [CAT_N]", ["64'h" + r['data_mask'][2:] for r in Y], names)
    L.append("// Spec-defined messages the RTL does not decode (for ING_19 / ING_20).")
    arr("localparam bit [20:0] CAT_UNIMPL_KEY [CAT_UNIMPL_N]", [f"21'h{key(r):06X}" for r in N], [r['name'] for r in N])

    open(dst, 'w', newline='').write("\n".join(L))
    print(f"wrote {dst}: {len(Y)} implemented ({len(Y) - nd} no data, {nd} with data), {len(N)} unimplemented")

if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
