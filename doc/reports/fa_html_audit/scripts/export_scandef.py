#!/usr/bin/env python3
"""Export standard IEEE/DEF SCANCHAINS (.scandef) from LibreLane 2-opt TSP scan_chain_order.csv
and cross-verify 158/158 Scan-DFF connectivity against the post-P&R Verilog netlist."""

import csv
import re
import sys
from pathlib import Path

ROOT = Path("/home/vietanh/Downloads/code/UART/UART")
SC_RUN = ROOT / "scan_dff_full_flow/tinytapeout_scan/runs/wokwi"
CSV_PATH = SC_RUN / "29-odb-stitchscanchain/scan_chain_order.csv"
NL_PATH = SC_RUN / "final/nl/tt_um_hust_apb_uart.nl.v"
OUT_SCANDEF = ROOT / "doc/reports/fa_html_audit/scandef/tt_um_hust_apb_uart.scandef"
OUT_LOG = ROOT / "doc/reports/fa_html_audit/scandef/scandef_verify.log"


def parse_netlist(nl_text: str):
    """Parse cell instances, types, and pin connections from post-P&R flat Verilog netlist."""
    inst_pat = re.compile(
        r"^\s*(sky130_fd_sc_hd__\w+)\s+(\S+)\s*\((.*?)\)\s*;",
        re.M | re.S,
    )
    pin_pat = re.compile(r"\.(\w+)\(\s*(.*?)\s*\)")
    instances = {}
    drivers = {}  # net -> (inst, cell, pin)
    for cell_type, inst_name, body in inst_pat.findall(nl_text):
        pins = {}
        for pname, net in pin_pat.findall(body):
            pins[pname] = net.strip()
        instances[inst_name] = {"cell": cell_type, "pins": pins}
        for out_pin in ("Q", "X", "Y"):
            if out_pin in pins:
                drivers[pins[out_pin]] = (inst_name, cell_type, out_pin)
    return instances, drivers


def trace_back_buf(net: str, drivers: dict, instances: dict) -> str:
    """Trace backward through single-input buffer chains to find original source net/port."""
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
    rows = []
    with CSV_PATH.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            rows.append({k.strip(): v.strip() for k, v in row.items()})

    assert len(rows) == 158, f"Expected 158 Scan-DFF rows, got {len(rows)}"
    for i, r in enumerate(rows):
        assert int(r["chain_idx"]) == i, f"Index mismatch at {i}: {r['chain_idx']}"

    nl_text = NL_PATH.read_text(encoding="utf-8")
    instances, drivers = parse_netlist(nl_text)

    log_lines = [
        f"Source CSV : {CSV_PATH}",
        f"Netlist    : {NL_PATH}",
        f"Scan-DFFs  : {len(rows)}",
        "",
    ]

    # Check every Scan-DFF instance and continuity
    sce_nets = set()
    for i, r in enumerate(rows):
        inst = r["inst_name"]
        csv_cell = r["cell_master"]
        assert inst in instances, f"Instance {inst} missing in post-P&R netlist"
        nl_info = instances[inst]
        nl_cell = nl_info["cell"]
        assert nl_cell == csv_cell, f"Cell mismatch on {inst}: CSV={csv_cell} NL={nl_cell}"
        assert nl_cell.startswith("sky130_fd_sc_hd__s"), f"Non-scan cell {nl_cell} on {inst}"
        assert not any(bad in nl_cell for bad in ("bp", "bb")), f"Forbidden cell {nl_cell}"

        pins = nl_info["pins"]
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

    last_inst = rows[-1]["inst_name"]
    last_q = instances[last_inst]["pins"]["Q"]
    assert "uo_out[7]" in drivers, "uo_out[7] driver missing"
    so_inst, so_cell, _ = drivers["uo_out[7]"]
    so_pins = instances[so_inst]["pins"]
    assert so_inst == "_dft_so_gate_", f"Expected _dft_so_gate_, got {so_inst}"
    assert so_pins["B"] == last_q or trace_back_buf(so_pins["B"], drivers, instances) == last_q, (
        f"_dft_so_gate_.B={so_pins['B']} does not match {last_inst}.Q={last_q}"
    )
    assert trace_back_buf(so_pins["A"], drivers, instances) == "ui_in[7]", (
        f"_dft_so_gate_.A does not trace to ui_in[7]"
    )
    assert sce_nets == {"_dft_eff_scan_en_"}, f"Unexpected SCE roots: {sce_nets}"

    log_lines.append(
        f"[END]   {last_inst}.Q ({last_q}) -> _dft_so_gate_.B -> uo_out[7] (gated by ui_in[7])"
    )
    log_lines.append(f"[SCE]   158/158 .SCE pins trace to _dft_eff_scan_en_ = (ui_in[7] & ui_in[5])")
    log_lines.append("[PASS]  158/158 Scan-DFFs matched, continuous, and exported to .scandef")

    # Write standard DEF SCANCHAINS format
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
    OUT_SCANDEF.write_text("\n".join(lines), encoding="utf-8")
    OUT_LOG.write_text("\n".join(log_lines) + "\n", encoding="utf-8")
    print("\n".join(log_lines))
    return 0


if __name__ == "__main__":
    sys.exit(main())
