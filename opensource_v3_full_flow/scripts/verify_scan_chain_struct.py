#!/usr/bin/env python3
"""Independent structural verification of a synthesized or post-P&R Sky130 Scan-DFF (+ optional ICG) netlist."""

import argparse
import re
import sys
from pathlib import Path

INST_RE = re.compile(
    r"^[ \t]*(sky130_fd_sc_hd__\w+)\s+(\S+)\s*\((.*?)\)\s*;",
    re.MULTILINE | re.DOTALL,
)
PIN_CALL_RE = re.compile(r"\.(\w+)\(\s*(.*?)\s*\)")

SCAN_PREFIXES = (
    "sky130_fd_sc_hd__sdfrtp_",
    "sky130_fd_sc_hd__sdfstp_",
    "sky130_fd_sc_hd__sdfxtp_",
    "sky130_fd_sc_hd__sedfxtp_",
)
ICG_PREFIXES = (
    "sky130_fd_sc_hd__sdlclkp_",
)
NON_SCAN_FF_PREFIXES = (
    "sky130_fd_sc_hd__dfrtp_",
    "sky130_fd_sc_hd__dfstp_",
    "sky130_fd_sc_hd__dfxtp_",
    "sky130_fd_sc_hd__edfxtp_",
    "sky130_fd_sc_hd__dfrbp_",
    "sky130_fd_sc_hd__dfsbp_",
    "sky130_fd_sc_hd__dfxbp_",
    "sky130_fd_sc_hd__edfxbp_",
    "sky130_fd_sc_hd__dfbb",
    "sky130_fd_sc_hd__dfrtn_",
    "sky130_fd_sc_hd__sdfrbp_",
    "sky130_fd_sc_hd__sdfsbp_",
    "sky130_fd_sc_hd__sdfxbp_",
    "sky130_fd_sc_hd__sedfxbp_",
    "sky130_fd_sc_hd__sdfbb",
    "sky130_fd_sc_hd__sdfrtn_",
    "sky130_fd_sc_hd__dlclkp_",
)
BUF_CELL_PREFIXES = (
    "sky130_fd_sc_hd__buf_",
    "sky130_fd_sc_hd__clkbuf_",
    "sky130_fd_sc_hd__dly",
)


def parse_netlist(path: Path):
    txt = path.read_text(encoding="utf-8")
    insts = []
    for m in INST_RE.finditer(txt):
        cell, name, body = m.group(1), m.group(2), m.group(3)
        pins = {}
        for pm in PIN_CALL_RE.finditer(body):
            pins[pm.group(1)] = pm.group(2).strip()
        insts.append((cell, name, pins))
    return insts


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--netlist", required=True)
    ap.add_argument("--expected-ffs", type=int, default=158)
    ap.add_argument("--mode", choices=["chain", "tied"], default="chain")
    args = ap.parse_args()

    insts = parse_netlist(Path(args.netlist))
    scan_ffs = []
    icg_cells = []
    non_scan_ffs = []
    drivers = {}

    for cell, name, pins in insts:
        if cell.startswith(SCAN_PREFIXES):
            scan_ffs.append((cell, name, pins))
        elif cell.startswith(ICG_PREFIXES):
            icg_cells.append((cell, name, pins))
        elif cell.startswith(NON_SCAN_FF_PREFIXES):
            non_scan_ffs.append((cell, name))
        for out_pin in ("X", "Y", "Q", "Q_N", "HI", "LO", "GCLK"):
            if out_pin in pins:
                drivers[pins[out_pin]] = (cell, name, pins)

    print(f"Scan-DFF count: {len(scan_ffs)} (expected {args.expected_ffs})")
    print(f"ICG sdlclkp count: {len(icg_cells)}")
    print(f"Disallowed/Non-Scan FF or Non-Scan ICG count: {len(non_scan_ffs)}")
    if non_scan_ffs:
        print("ERROR: Found non-scan or bloated BP/BB FFs / non-scan ICGs:", non_scan_ffs[:10], file=sys.stderr)
        sys.exit(1)
    if len(scan_ffs) != args.expected_ffs:
        print(f"ERROR: FF count mismatch: {len(scan_ffs)} != {args.expected_ffs}", file=sys.stderr)
        sys.exit(1)

    def trace_root(net: str):
        seen = set()
        cur = net
        while cur in drivers and cur not in seen:
            seen.add(cur)
            cell, name, pins = drivers[cur]
            if cell.startswith(BUF_CELL_PREFIXES) and "A" in pins:
                cur = pins["A"]
            else:
                return (cur, cell, name, pins)
        return (cur, None, None, None)

    # Check rts_n_q is not behind an ICG cell (keeps clk -> rts_n_q < 1.0 ns)
    for cell, name, pins in scan_ffs:
        q_net = pins.get("Q", "")
        if "rts_n_q" in q_net:
            clk_net = pins.get("CLK", "")
            _, clk_cell, clk_inst, _ = trace_root(clk_net)
            if clk_cell and clk_cell.startswith(ICG_PREFIXES):
                raise SystemExit(f"ERROR: rts_n_q ({name}) is clock-gated by {clk_inst} ({clk_cell})!")
            print(f"PASS: rts_n_q ({name}) clock pin {clk_net} is direct/un-gated ({clk_cell or 'primary clk'}).")

    if args.mode == "tied":
        for cell, name, pins in scan_ffs:
            scd_root, scd_cell, _, _ = trace_root(pins.get("SCD", ""))
            sce_root, sce_cell, _, _ = trace_root(pins.get("SCE", ""))
            if scd_root not in ("1'b0",) and not (scd_cell and scd_cell.startswith("sky130_fd_sc_hd__conb_")):
                raise SystemExit(f"ERROR: {name} SCD={pins.get('SCD')} not tied low")
            if sce_root not in ("1'b0",) and not (sce_cell and sce_cell.startswith("sky130_fd_sc_hd__conb_")):
                raise SystemExit(f"ERROR: {name} SCE={pins.get('SCE')} not tied low")
        for cell, name, pins in icg_cells:
            sce_root, sce_cell, _, _ = trace_root(pins.get("SCE", ""))
            if sce_root not in ("1'b0",) and not (sce_cell and sce_cell.startswith("sky130_fd_sc_hd__conb_")):
                raise SystemExit(f"ERROR: ICG {name} SCE={pins.get('SCE')} not tied low")
        print("PASS: All Scan-DFFs (and any ICGs) cleanly tied in functional mode.")
        return

    sce_roots = set()
    for cell, name, pins in scan_ffs + icg_cells:
        sce_net = pins.get("SCE")
        if not sce_net:
            raise SystemExit(f"ERROR: {name} missing SCE connection")
        root_net, rcell, rname, rpins = trace_root(sce_net)
        if not rcell or not rcell.startswith("sky130_fd_sc_hd__and2_"):
            raise SystemExit(f"ERROR: {name}.SCE traces to {root_net} ({rcell}), expected and2")
        in_a = trace_root(rpins["A"])[0]
        in_b = trace_root(rpins["B"])[0]
        if {in_a, in_b} != {"ui_in[5]", "ui_in[7]"}:
            raise SystemExit(f"ERROR: {rname} inputs {in_a}, {in_b} != {{ui_in[5], ui_in[7]}}")
        sce_roots.add(rname)
    print(f"PASS: All {len(scan_ffs)} Scan-DFF + {len(icg_cells)} ICG .SCE pins trace to ui_in[7] & ui_in[5] ({sce_roots}).")

    so_net, so_cell, so_name, so_pins = trace_root("uo_out[7]")
    if not so_cell or not so_cell.startswith("sky130_fd_sc_hd__and2_"):
        raise SystemExit(f"ERROR: uo_out[7] traces to {so_net} ({so_cell}), expected test_mode AND gate")
    so_a = trace_root(so_pins["A"])[0]
    so_b = trace_root(so_pins["B"])[0]
    if so_a == "ui_in[7]":
        chain_tail_net = so_b
    elif so_b == "ui_in[7]":
        chain_tail_net = so_a
    else:
        raise SystemExit(f"ERROR: {so_name} inputs {so_a}, {so_b} do not include ui_in[7]")

    ff_by_q = {pins["Q"]: (cell, name, pins) for cell, name, pins in scan_ffs}
    visited = []
    seen_insts = set()
    cur_net = chain_tail_net
    while len(visited) < len(scan_ffs) + 5:
        root_net, rcell, rname, rpins = trace_root(cur_net)
        if cur_net in ff_by_q:
            cell, name, pins = ff_by_q[cur_net]
        elif root_net in ff_by_q:
            cell, name, pins = ff_by_q[root_net]
        else:
            break
        if name in seen_insts:
            raise SystemExit(f"ERROR: Cycle detected at {name}")
        seen_insts.add(name)
        visited.append(name)
        cur_net = pins["SCD"]

    head_net = trace_root(cur_net)[0]
    if len(visited) != args.expected_ffs or head_net != "ui_in[6]":
        raise SystemExit(
            f"ERROR: Scan chain trace failed: visited={len(visited)}/{args.expected_ffs}, head={head_net}"
        )
    print(f"PASS: Unbroken {args.expected_ffs}-bit Scan Chain verified: ui_in[6] -> {visited[-1]} -> ... -> {visited[0]} -> {so_name} -> uo_out[7].")


if __name__ == "__main__":
    main()
