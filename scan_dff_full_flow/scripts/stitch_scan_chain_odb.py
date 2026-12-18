#!/usr/bin/env python3
"""OpenDB physical-aware TSP Scan Chain stitcher for Sky130A Scan-DFFs.
Runs inside `openroad -python` after GlobalPlacement (before RepairDesignPostGPL & CTS).
"""

import csv
import math
import os
import re
from typing import List, Tuple

import click
import odb  # type: ignore
from reader import click_odb  # type: ignore

SCAN_FF_RE = re.compile(r"^sky130_fd_sc_hd__(sdfrtp|sdfstp|sdfxtp|sedfxtp)_\d+$")


def bterm_center(bterm) -> Tuple[float, float]:
    bpins = bterm.getBPins()
    if bpins:
        box = bpins[0].getBBox()
        return ((box.xMin() + box.xMax()) / 2.0, (box.yMin() + box.yMax()) / 2.0)
    return (0.0, 0.0)


def inst_center(inst) -> Tuple[float, float]:
    box = inst.getBBox()
    return ((box.xMin() + box.xMax()) / 2.0, (box.yMin() + box.yMax()) / 2.0)


def manhattan(p1: Tuple[float, float], p2: Tuple[float, float]) -> float:
    return abs(p1[0] - p2[0]) + abs(p1[1] - p2[1])


def path_cost(
    order: List[int],
    pts: List[Tuple[float, float]],
    start_pt: Tuple[float, float],
    end_pt: Tuple[float, float],
) -> float:
    if not order:
        return 0.0
    total = manhattan(start_pt, pts[order[0]])
    for i in range(len(order) - 1):
        total += manhattan(pts[order[i]], pts[order[i + 1]])
    total += manhattan(pts[order[-1]], end_pt)
    return total


def tsp_2opt_open(
    pts: List[Tuple[float, float]],
    start_pt: Tuple[float, float],
    end_pt: Tuple[float, float],
) -> List[int]:
    n = len(pts)
    remaining = set(range(n))
    order: List[int] = []
    cur = start_pt
    while remaining:
        nxt = min(remaining, key=lambda idx: manhattan(cur, pts[idx]))
        order.append(nxt)
        remaining.remove(nxt)
        cur = pts[nxt]

    # 2-opt segment reversal refinement with fixed start_pt and end_pt
    improved = True
    while improved:
        improved = False
        for i in range(n - 1):
            prev_pt = start_pt if i == 0 else pts[order[i - 1]]
            a_pt = pts[order[i]]
            for j in range(i + 1, n):
                b_pt = pts[order[j]]
                next_pt = end_pt if j == n - 1 else pts[order[j + 1]]
                before = manhattan(prev_pt, a_pt) + manhattan(b_pt, next_pt)
                after = manhattan(prev_pt, b_pt) + manhattan(a_pt, next_pt)
                if after + 1e-6 < before:
                    order[i : j + 1] = reversed(order[i : j + 1])
                    improved = True
                    a_pt = pts[order[i]]
    return order


@click.command()
@click_odb
def stitch_scan_chain(reader):
    block = reader.block
    dbu = float(block.getDbUnitsPerMicron())

    scan_insts = [
        inst
        for inst in block.getInsts()
        if SCAN_FF_RE.match(inst.getMaster().getName())
    ]
    if not scan_insts:
        raise RuntimeError("No Sky130 Scan-DFF instances found in OpenDB.")

    # Deterministic initial sort before TSP
    scan_insts.sort(key=lambda inst: inst.getName())

    bterm_si = block.findBTerm("ui_in[6]")
    bterm_so = block.findBTerm("uo_out[7]")
    bterm_tm = block.findBTerm("ui_in[7]")
    if bterm_si is None or bterm_so is None or bterm_tm is None:
        raise RuntimeError("Missing Tiny Tapeout DFT pins ui_in[6], ui_in[7], or uo_out[7].")

    net_si = bterm_si.getNet()
    net_so = bterm_so.getNet()
    net_tm = bterm_tm.getNet()
    if net_si is None or net_so is None or net_tm is None:
        raise RuntimeError("Unconnected DFT BTerm net(s).")

    # Locate _dft_so_gate_ driving uo_out[7] and identify its scan_out_raw input pin
    so_gate = block.findInst("_dft_so_gate_")
    if so_gate is None:
        for it in net_so.getITerms():
            if it.isOutputSignal():
                so_gate = it.getInst()
                break
    if so_gate is None:
        raise RuntimeError("Could not locate _dft_so_gate_ driving uo_out[7].")

    so_data_iterm = None
    for it in so_gate.getITerms():
        if not it.isInputSignal():
            continue
        net = it.getNet()
        if net is not None and any(
            driver.isOutputSignal() and SCAN_FF_RE.match(driver.getInst().getMaster().getName())
            for driver in net.getITerms()
        ):
            so_data_iterm = it
            break
    if so_data_iterm is None:
        for it in so_gate.getITerms():
            if it.isInputSignal() and it.getNet() != net_tm:
                so_data_iterm = it
                break
    if so_data_iterm is None:
        raise RuntimeError(f"Could not find scan_out data input pin on {so_gate.getName()}.")

    pts = [inst_center(inst) for inst in scan_insts]
    start_pt = bterm_center(bterm_si)
    end_pt = bterm_center(bterm_so)

    # Measure initial (pre-TSP) scan chain wirelength from existing SCD chain if possible
    init_order = list(range(len(scan_insts)))
    init_len_um = path_cost(init_order, pts, start_pt, end_pt) / dbu

    opt_order = tsp_2opt_open(pts, start_pt, end_pt)
    opt_len_um = path_cost(opt_order, pts, start_pt, end_pt) / dbu

    # Disconnect all SCD pins and _dft_so_gate_ data input
    for inst in scan_insts:
        scd_it = inst.findITerm("SCD")
        if scd_it is None:
            raise RuntimeError(f"Scan-DFF {inst.getName()} missing SCD pin.")
        scd_it.disconnect()
    so_data_iterm.disconnect()

    # Rewire in TSP physical order: ui_in[6] -> FF[0] -> ... -> FF[N-1] -> _dft_so_gate_ -> uo_out[7]
    ordered_insts = [scan_insts[idx] for idx in opt_order]
    ordered_insts[0].findITerm("SCD").connect(net_si)

    for k in range(1, len(ordered_insts)):
        prev_q_net = ordered_insts[k - 1].findITerm("Q").getNet()
        if prev_q_net is None:
            raise RuntimeError(f"Scan-DFF {ordered_insts[k - 1].getName()} has unconnected Q pin.")
        ordered_insts[k].findITerm("SCD").connect(prev_q_net)

    last_q_net = ordered_insts[-1].findITerm("Q").getNet()
    if last_q_net is None:
        raise RuntimeError(f"Scan-DFF {ordered_insts[-1].getName()} has unconnected Q pin.")
    so_data_iterm.connect(last_q_net)

    # Verify every FF has valid SCD, SCE, Q nets
    for inst in ordered_insts:
        for pin_name in ("SCD", "SCE", "Q"):
            it = inst.findITerm(pin_name)
            if it is None or it.getNet() is None:
                raise RuntimeError(f"Verification failed: {inst.getName()}/{pin_name} unconnected.")

    # Save physical chain order report in step directory
    report_csv = os.path.join(os.getcwd(), "scan_chain_order.csv")
    with open(report_csv, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["chain_idx", "inst_name", "cell_master", "x_um", "y_um", "q_net"])
        for idx, inst in enumerate(ordered_insts):
            cx, cy = inst_center(inst)
            w.writerow(
                [
                    idx,
                    inst.getName(),
                    inst.getMaster().getName(),
                    f"{cx / dbu:.3f}",
                    f"{cy / dbu:.3f}",
                    inst.findITerm("Q").getNet().getName(),
                ]
            )

    print(
        f"[Odb.StitchScanChain] Stitched {len(ordered_insts)} Scan-DFFs in physical TSP order: "
        f"Manhattan HPWL {init_len_um:.2f} um -> {opt_len_um:.2f} um "
        f"({100.0 * (init_len_um - opt_len_um) / max(init_len_um, 1.0):.1f}% reduction)"
    )


if __name__ == "__main__":
    stitch_scan_chain()
