#!/usr/bin/env python3
"""Export standard DEF 5.8 SCANCHAINS (.scandef) from 2-opt TSP scan_chain_order.csv
and cross-verify Scan-DFF (and optional ICG) connectivity against a post-P&R netlist."""

import argparse
import csv
import re
import sys
from pathlib import Path


def parse_netlist(nl_text: str):
    inst_pat = re.compile(
        r"^\s*(sky130_fd_sc_hd__\w+)\s+(\S+)\s*\((.*?)\)\s*;",
        re.M | re.S,
    )
    pin_pat = re.compile(r"\.(\w+)\(\s*(.*?)\s*\)")
    instances = {}
    drivers = {}
    for cell_type, inst_name, body in inst_pat.findall(nl_text):
        pins = {}
        for pname, net in pin_pat.findall(body):
            pins[pname] = net.strip()
        instances[inst_name] = {"cell": cell_type, "pins": pins}
        for out_pin in ("Q", "X", "Y", "GCLK"):
            if out_pin in pins:
                drivers[pins[out_pin]] = (inst_name, cell_type, out_pin)
    return instances, drivers


def trace_back_buf(net: str, drivers: dict, instances: dict) -> str:
    visited = set()
    cur = net
    while cur in drivers and cur not in visited:
        visited.add(cur)
        inst, cell, _ = drivers[cur]
        if any(b in cell for b in ("__buf_", "__clkbuf_", "__dlygate4sd")):
            cur = instances[inst]["pins"]["A"]
        else:
            break
    return cur


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--csv", required=True)
    ap.add_argument("--netlist", required=True)
    ap.add_argument("--out-scandef", required=True)
    ap.add_argument("--out-log", required=True)
    ap.add_argument("--expected-ffs", type=int, default=158)
    args = ap.parse_args()

    rows = []
    with open(args.csv, "r", encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            rows.append({k.strip(): v.strip() for k, v in row.items()})

    assert len(rows) == args.expected_ffs, f"Expected {args.expected_ffs} rows, got {len(rows)}"
    for i, r in enumerate(rows):
        assert int(r["chain_idx"]) == i, f"Index mismatch at {i}: {r['chain_idx']}"

    nl_text = Path(args.netlist).read_text(encoding="utf-8")
    instances, drivers = parse_netlist(nl_text)

    log_lines = [
        f"Source CSV : {args.csv}",
        f"Netlist    : {args.netlist}",
        f"Scan-DFFs  : {len(rows)}",
        "",
    ]

    sce_nets = set()
    resized_ffs = []
    for i, r in enumerate(rows):
        inst = r["inst_name"]
        csv_cell = r["cell_master"]
        assert inst in instances, f"Instance {inst} missing in post-P&R netlist"
        nl_cell = instances[inst]["cell"]
        assert nl_cell.rsplit("_", 1)[0] == csv_cell.rsplit("_", 1)[0], (
            f"Cell family mismatch on {inst}: CSV={csv_cell} NL={nl_cell}"
        )
        if nl_cell != csv_cell:
            resized_ffs.append(f"{inst}: {csv_cell} -> {nl_cell}")
        assert nl_cell.startswith("sky130_fd_sc_hd__s"), f"Non-scan cell {nl_cell} on {inst}"
        assert not any(bad in nl_cell for bad in ("bp", "bb")), f"Forbidden cell {nl_cell}"

        pins = instances[inst]["pins"]
        for req in ("SCD", "SCE", "Q"):
            assert req in pins, f"Missing {req} pin on {inst}"
        sce_nets.add(trace_back_buf(pins["SCE"], drivers, instances))

        if i == 0:
            si_src = trace_back_buf(pins["SCD"], drivers, instances)
            assert si_src == "ui_in[6]", f"S0 SCD traces to {si_src}, expected ui_in[6]"
            log_lines.append(f"[START] ui_in[6] -> (bufs) -> {inst}.SCD (net={pins['SCD']})")
        else:
            prev_inst = rows[i - 1]["inst_name"]
            prev_q = instances[prev_inst]["pins"]["Q"]
            scd_src = trace_back_buf(pins["SCD"], drivers, instances)
            assert scd_src == prev_q, (
                f"Chain break at {i}: {prev_inst}.Q={prev_q} vs {inst}.SCD_src={scd_src}"
            )

    icg_insts = [k for k, v in instances.items() if v["cell"].startswith("sky130_fd_sc_hd__sdlclkp_")]
    for icg in icg_insts:
        sce_nets.add(trace_back_buf(instances[icg]["pins"]["SCE"], drivers, instances))

    last_inst = rows[-1]["inst_name"]
    last_q = instances[last_inst]["pins"]["Q"]
    so_inst, _, _ = drivers["uo_out[7]"]
    so_pins = instances[so_inst]["pins"]
    assert so_inst == "_dft_so_gate_", f"Expected _dft_so_gate_, got {so_inst}"
    assert so_pins["B"] == last_q or trace_back_buf(so_pins["B"], drivers, instances) == last_q
    assert trace_back_buf(so_pins["A"], drivers, instances) == "ui_in[7]"
    assert sce_nets == {"_dft_eff_scan_en_"}, f"Unexpected SCE roots: {sce_nets}"

    log_lines.append(
        f"[END]   {last_inst}.Q ({last_q}) -> _dft_so_gate_.B -> uo_out[7] (gated by ui_in[7])"
    )
    log_lines.append(
        f"[SCE]   {len(rows)} Scan-DFF + {len(icg_insts)} ICG .SCE pins trace to _dft_eff_scan_en_"
    )
    log_lines.append(f"[RSZ]   {len(resized_ffs)} Scan-DFFs upsized/resized post-stitch: {resized_ffs}")
    log_lines.append(f"[PASS]  {len(rows)}/{len(rows)} Scan-DFFs matched, continuous, and exported to .scandef")

    lines = [
        "VERSION 5.8 ;",
        'DIVIDERCHAR "/" ;',
        'BUSBITCHARS "[]" ;',
        "DESIGN tt_um_hust_apb_uart ;",
        "",
        "SCANCHAINS 1 ;",
        "  - top_chain",
        "    + PARTITION clk_pos",
        "    + START PIN ui_in[6]",
        "    + ORDERED",
    ]
    for r in rows:
        lines.append(f"      {r['inst_name']} ( IN SCD ) ( OUT Q )")
    lines.extend([
        "    + STOP PIN uo_out[7] ;",
        "END SCANCHAINS",
        "",
        "END DESIGN",
        "",
    ])
    Path(args.out_scandef).parent.mkdir(parents=True, exist_ok=True)
    Path(args.out_log).parent.mkdir(parents=True, exist_ok=True)
    Path(args.out_scandef).write_text("\n".join(lines), encoding="utf-8")
    Path(args.out_log).write_text("\n".join(log_lines) + "\n", encoding="utf-8")
    print("\n".join(log_lines))
    return 0


if __name__ == "__main__":
    sys.exit(main())
