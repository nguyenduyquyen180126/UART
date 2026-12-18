#!/usr/bin/env python3
"""Replace all Sky130 DFF cells in a flattened Yosys netlist with single-Q Scan-DFFs,
optionally rewire integrated clock gating (sdlclkp_*) .SCE pins, and provisionally
stitch the chip-level DFT scan chain onto Tiny Tapeout pins:
  ui_in[5] = scan_en, ui_in[6] = scan_in, ui_in[7] = test_mode, uo_out[7] = scan_out.
"""

import argparse
import re
from pathlib import Path

DFF_TO_SCAN = {
    "sky130_fd_sc_hd__dfrtp_1": "sky130_fd_sc_hd__sdfrtp_1",
    "sky130_fd_sc_hd__dfrtp_2": "sky130_fd_sc_hd__sdfrtp_2",
    "sky130_fd_sc_hd__dfrtp_4": "sky130_fd_sc_hd__sdfrtp_4",
    "sky130_fd_sc_hd__dfstp_1": "sky130_fd_sc_hd__sdfstp_1",
    "sky130_fd_sc_hd__dfstp_2": "sky130_fd_sc_hd__sdfstp_2",
    "sky130_fd_sc_hd__dfstp_4": "sky130_fd_sc_hd__sdfstp_4",
    "sky130_fd_sc_hd__dfxtp_1": "sky130_fd_sc_hd__sdfxtp_1",
    "sky130_fd_sc_hd__dfxtp_2": "sky130_fd_sc_hd__sdfxtp_2",
    "sky130_fd_sc_hd__dfxtp_4": "sky130_fd_sc_hd__sdfxtp_4",
    "sky130_fd_sc_hd__edfxtp_1": "sky130_fd_sc_hd__sedfxtp_1",
    "sky130_fd_sc_hd__edfxtp_2": "sky130_fd_sc_hd__sedfxtp_2",
    "sky130_fd_sc_hd__edfxtp_4": "sky130_fd_sc_hd__sedfxtp_4",
}

EXISTING_SCAN_CELLS = set(DFF_TO_SCAN.values())
ICG_CELLS = {
    "sky130_fd_sc_hd__sdlclkp_1",
    "sky130_fd_sc_hd__sdlclkp_2",
    "sky130_fd_sc_hd__sdlclkp_4",
}

INST_RE = re.compile(
    r"^(?P<indent>[ \t]*)(?P<cell>sky130_fd_sc_hd__\w+)\s+(?P<inst>\S+)\s*\(\s*\n(?P<body>.*?)\n(?P=indent)\);",
    re.MULTILINE | re.DOTALL,
)
PIN_RE = re.compile(r"^\s*\.(\w+)\(\s*(.*?)\s*\)\s*,?\s*$")
OUT_PINS = {"X", "Y", "Q", "Q_N", "HI", "LO", "GCLK"}


def parse_pins(body: str):
    pins = []
    for line in body.splitlines():
        m = PIN_RE.match(line)
        if m:
            pins.append((m.group(1), m.group(2)))
    return pins


def format_net(net: str) -> str:
    net = net.strip()
    if net.startswith("\\"):
        return net + " "
    return net


def format_inst(indent: str, cell: str, inst: str, pins) -> str:
    inner = indent + "  "
    lines = [f"{indent}{cell} {inst} ("]
    for idx, (p, net) in enumerate(pins):
        comma = "," if idx < len(pins) - 1 else ""
        lines.append(f"{inner}.{p}({format_net(net)}){comma}")
    lines.append(f"{indent});")
    return "\n".join(lines)


def transform_netlist(src_text: str, mode: str) -> str:
    """mode='chain' connects ui_in[5..7] -> chain -> uo_out[7] and wires sdlclkp .SCE;
    mode='tied' replaces all DFFs with Scan-DFFs and ties SCD=0, SCE=0.
    """
    extra_wires = []
    matches = list(INST_RE.finditer(src_text))
    if not matches:
        raise RuntimeError("No sky130_fd_sc_hd instances found in netlist.")

    ff_indices = []
    icg_indices = []
    drop_indices = set()
    for i, m in enumerate(matches):
        cell = m.group("cell")
        pins = parse_pins(m.group("body"))
        if mode == "chain":
            for p, net in pins:
                if p in OUT_PINS and net == "uo_out[7]":
                    drop_indices.add(i)
        if cell in DFF_TO_SCAN or cell in EXISTING_SCAN_CELLS:
            ff_indices.append(i)
        elif cell in ICG_CELLS:
            icg_indices.append(i)

    if not ff_indices:
        raise RuntimeError("Zero DFF cells found in netlist.")
    if mode == "chain" and not drop_indices:
        raise RuntimeError("Could not find existing driver for uo_out[7] to replace with scan_out.")

    ff_q_nets = {}
    for k, idx in enumerate(ff_indices):
        pins = parse_pins(matches[idx].group("body"))
        q_net = next((net for p, net in pins if p == "Q"), None)
        if not q_net:
            q_net = f"_dft_unused_q_{k}_"
            extra_wires.append(q_net)
        ff_q_nets[idx] = q_net

    if mode == "chain":
        extra_wires.append("_dft_eff_scan_en_")

    out_parts = []
    cursor = 0
    ff_pos = {idx: k for k, idx in enumerate(ff_indices)}
    icg_set = set(icg_indices)
    for i, m in enumerate(matches):
        out_parts.append(src_text[cursor:m.start()])
        cursor = m.end()

        if i in drop_indices:
            continue

        indent = m.group("indent")
        cell = m.group("cell")
        inst = m.group("inst")
        pins = parse_pins(m.group("body"))

        if i in ff_pos:
            k = ff_pos[i]
            new_cell = DFF_TO_SCAN.get(cell, cell)
            pin_dict = {p: n for p, n in pins if p not in ("SCD", "SCE")}
            pin_dict["Q"] = ff_q_nets[i]
            if mode == "tied":
                pin_dict["SCD"] = "1'b0"
                pin_dict["SCE"] = "1'b0"
            else:
                pin_dict["SCE"] = "_dft_eff_scan_en_"
                pin_dict["SCD"] = "ui_in[6]" if k == 0 else ff_q_nets[ff_indices[k - 1]]
            ordered_pins = [(p, pin_dict[p]) for p in sorted(pin_dict.keys())]
            out_parts.append(format_inst(indent, new_cell, inst, ordered_pins))
        elif i in icg_set:
            pin_dict = {p: n for p, n in pins}
            pin_dict["SCE"] = "_dft_eff_scan_en_" if mode == "chain" else "1'b0"
            ordered_pins = [(p, pin_dict[p]) for p in sorted(pin_dict.keys())]
            out_parts.append(format_inst(indent, cell, inst, ordered_pins))
        else:
            out_parts.append(m.group(0))

    tail = src_text[cursor:]
    if mode == "chain":
        end_idx = tail.rfind("endmodule")
        if end_idx == -1:
            raise RuntimeError("Missing endmodule in netlist.")
        last_q = ff_q_nets[ff_indices[-1]]
        dft_gates = (
            "  sky130_fd_sc_hd__and2_2 _dft_sce_gate_ (\n"
            "    .A(ui_in[7]),\n"
            "    .B(ui_in[5]),\n"
            "    .X(_dft_eff_scan_en_)\n"
            "  );\n"
            "  sky130_fd_sc_hd__and2_2 _dft_so_gate_ (\n"
            "    .A(ui_in[7]),\n"
            f"    .B({format_net(last_q)}),\n"
            "    .X(uo_out[7])\n"
            "  );\n"
        )
        tail = tail[:end_idx] + dft_gates + tail[end_idx:]

    out_parts.append(tail)
    result = "".join(out_parts)

    if extra_wires:
        wire_decls = "".join(f"  wire {w};\n" for w in extra_wires)
        m_hdr = re.search(r"^(?:  (?:input|output|inout|wire)\b[^\n]*\n)+", result, re.MULTILINE)
        if not m_hdr:
            raise RuntimeError("Could not find port/wire declaration block in netlist.")
        result = result[:m_hdr.end()] + wire_decls + result[m_hdr.end():]

    print(
        f"[scan_netlist_insert] mode={mode}: converted {len(ff_indices)} FFs to single-Q Scan-DFFs; "
        f"wired {len(icg_indices)} ICG sdlclkp cells."
    )
    return result


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", required=True)
    ap.add_argument("--output", required=True)
    ap.add_argument("--mode", choices=["chain", "tied"], default="chain")
    args = ap.parse_args()

    src = Path(args.input).read_text(encoding="utf-8")
    dst = transform_netlist(src, args.mode)
    Path(args.output).write_text(dst, encoding="utf-8")


if __name__ == "__main__":
    main()
