#!/usr/bin/env python3
"""Custom LibreLane Flow for Full-Scan DFT ASIC hardening:
  1. Yosys.ScanSynthesis: runs standard LibreLane AREA/DELAY synthesis, converts 100% of
     Sky130 DFFs (including edfxtp_1 -> sedfxtp_1) into single-Q Scan-DFFs, wires
     eff_scan_en = test_mode & scan_en and uo_out[7] = test_mode & scan_out_raw,
     cleans dummy RTL placeholders, and regenerates stat/check/JSON.
  2. Odb.StitchScanChain: runs right after OpenROAD.GlobalPlacement (before RepairDesignPostGPL
     and CTS) to re-order the 158 Scan-DFFs along a physical 2-opt TSP tour from ui_in[6]
     to uo_out[7].
"""

import json
import os
import sys
from decimal import Decimal
from pathlib import Path as PyPath
from typing import List, Literal, Tuple

from librelane.common import Path, get_script_dir
from librelane.config import Variable
from librelane.flows import Flow
from librelane.flows.classic import Classic
from librelane.state import DesignFormat, State
from librelane.steps import Odb, OpenROAD, Step, Yosys
from librelane.steps.odb import OdbpyStep
from librelane.steps.pyosys import _parse_yosys_check
from librelane.steps.step import MetricsUpdate, ViewsUpdate

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))


@Step.factory.register()
class ScanSynthesis(Yosys.Synthesis):
    """Yosys Synthesis extended with 100% Sky130 Scan-DFF insertion."""

    id = "Yosys.ScanSynthesis"
    name = "Scan-DFF Synthesis"

    config_vars = Yosys.Synthesis.config_vars + [
        Variable(
            "DFT_SCAN_MODE",
            Literal["chain", "tied"],
            "Scan-DFF connection mode: 'chain' wires TT pins ui_in[5..7]/uo_out[7], 'tied' sets SCD=0, SCE=0.",
            default="chain",
        ),
    ]

    def run(self, state_in: State, **kwargs) -> Tuple[ViewsUpdate, MetricsUpdate]:
        view_updates, metric_updates = super().run(state_in, **kwargs)

        out_file = os.path.join(
            self.step_dir,
            f"{self.config['DESIGN_NAME']}.{DesignFormat.NETLIST.extension}",
        )
        raw_file = os.path.join(self.step_dir, "pre_scan.nl.v")
        os.replace(out_file, raw_file)

        pre_scan_inserted = os.path.join(self.step_dir, "pre_clean_scan.nl.v")
        insert_script = os.path.join(SCRIPT_DIR, "scan_netlist_insert.py")
        mode = self.config["DFT_SCAN_MODE"]

        self.run_subprocess(
            [
                sys.executable,
                insert_script,
                "--input",
                raw_file,
                "--output",
                pre_scan_inserted,
                "--mode",
                mode,
            ]
        )

        # Re-clean dummy RTL scan_out gates, re-verify check, and regenerate stat.json & .nl.v.json
        post_script = os.path.join(SCRIPT_DIR, "post_scan_yosys.py")
        yosys_bin = self.get_yosys_path()
        cmd = [
            yosys_bin,
            "-y",
            post_script,
            "--",
            "--input-verilog",
            pre_scan_inserted,
            "--output-verilog",
            out_file,
            "--config-in",
            os.path.join(self.step_dir, "config.json"),
            "--extra-in",
            os.path.join(self.step_dir, "extra.json"),
        ]
        _, env = self.extract_env(kwargs)
        env["PYTHONPATH"] = ":".join(
            (env.get("PYTHONPATH", ""), os.path.join(get_script_dir(), "pyosys"))
        )
        self.run_subprocess(cmd, env=env)

        stats_file = os.path.join(self.step_dir, "reports", "stat.json")
        stats = json.loads(open(stats_file, encoding="utf-8").read(), parse_float=Decimal)
        metric_updates["design__instance__count"] = stats["design"]["num_cells"]
        if chip_area := stats["design"].get("area"):
            metric_updates["design__instance__area"] = chip_area

        cells = stats["design"]["num_cells_by_type"]
        safe = ["$assert"]
        unmapped_cells = [
            cells[y] for y in cells.keys() if y not in safe and y.startswith("$")
        ]
        metric_updates["design__instance_unmapped__count"] = sum(unmapped_cells)

        check_report_files = [
            os.path.join(self.step_dir, "reports", "pre_synth_chk.rpt"),
            os.path.join(self.step_dir, "reports", "chk.rpt"),
        ]
        metric_updates["synthesis__check_error__count"] = 0
        for check_error_count_file in check_report_files:
            if os.path.exists(check_error_count_file):
                metric_updates["synthesis__check_error__count"] += _parse_yosys_check(
                    open(check_error_count_file, encoding="utf-8"),
                    self.config["TRISTATE_CELLS"],
                    self.config["SYNTH_CHECKS_ALLOW_TRISTATE"],
                    self.config["SYNTH_ELABORATE_ONLY"],
                )

        view_updates[DesignFormat.NETLIST] = Path(out_file)
        return view_updates, metric_updates


@Step.factory.register()
class StitchScanChain(OdbpyStep):
    """Physical-aware 2-opt TSP scan chain stitcher in OpenDB after GlobalPlacement."""

    id = "Odb.StitchScanChain"
    name = "Physical TSP Scan-Chain Stitching"
    inputs = OdbpyStep.inputs
    outputs = OdbpyStep.outputs

    config_vars = OdbpyStep.config_vars + [
        Variable(
            "DFT_SCAN_MODE",
            Literal["chain", "tied"],
            "Only stitches physical scan chain when DFT_SCAN_MODE == 'chain'.",
            default="chain",
        ),
    ]

    def get_script_path(self) -> str:
        return os.path.join(SCRIPT_DIR, "stitch_scan_chain_odb.py")

    def run(self, state_in: State, **kwargs) -> Tuple[ViewsUpdate, MetricsUpdate]:
        if self.config["DFT_SCAN_MODE"] != "chain":
            return {}, {}
        cwd = os.getcwd()
        try:
            # Ensure scan_chain_order.csv lands inside step_dir
            os.makedirs(self.step_dir, exist_ok=True)
            os.chdir(self.step_dir)
            return super().run(state_in, **kwargs)
        finally:
            os.chdir(cwd)


def _build_scan_steps() -> List[type]:
    steps: List[type] = []
    for s in Classic.Steps:
        if s is Yosys.Synthesis:
            steps.append(ScanSynthesis)
        else:
            steps.append(s)
            if s is OpenROAD.GlobalPlacement:
                steps.append(StitchScanChain)
    return steps


@Flow.factory.register()
class ScanDffClassic(Classic):
    """Classic LibreLane RTL-to-GDSII flow with 100% Scan-DFF & physical TSP Scan-Chain."""

    Steps = _build_scan_steps()


if __name__ == "__main__":
    import librelane.__main__ as ll_main

    if "--flow" not in sys.argv:
        sys.argv = [sys.argv[0], "--flow", "ScanDffClassic", *sys.argv[1:]]
    ll_main.cli()
