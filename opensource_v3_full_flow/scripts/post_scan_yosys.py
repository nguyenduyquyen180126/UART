#!/usr/bin/env python3
"""Yosys post-scan cleanup, check, stat, and JSON/Verilog regeneration script."""

import json
import os
import click
from ys_common import ys  # type: ignore


@click.command()
@click.option("--input-verilog", required=True)
@click.option("--output-verilog", required=True)
@click.option("--config-in", required=True)
@click.option("--extra-in", required=True)
def main(input_verilog, output_verilog, config_in, extra_in):
    config = json.load(open(config_in, encoding="utf-8"))
    extra = json.load(open(extra_in, encoding="utf-8"))

    step_dir = os.path.dirname(output_verilog)
    report_dir = os.path.join(step_dir, "reports")
    os.makedirs(report_dir, exist_ok=True)

    includes = config.get("VERILOG_INCLUDE_DIRS") or []
    defines = (
        (config.get("VERILOG_DEFINES") or [])
        + [
            f"PDK_{config['PDK'].replace('-', '_')}",
            f"SCL_{config['STD_CELL_LIBRARY']}",
            "__librelane__",
            "__pnr__",
        ]
    )

    d = ys.Design()
    d.add_blackbox_models(extra["blackbox_models"], includes=includes, defines=defines)
    d.run_pass("read_verilog", "-sv", input_verilog)
    d.run_pass("hierarchy", "-check", "-top", config["DESIGN_NAME"], "-nokeep_prints", "-nokeep_asserts")
    d.run_pass("opt_clean", "-purge")

    lib_arguments = []
    for lib in extra["libs_synth"]:
        lib_arguments.extend(["-liberty", lib])

    d.tee("check", o=os.path.join(report_dir, "chk.rpt"))
    d.tee("stat", "-json", *lib_arguments, o=os.path.join(report_dir, "stat.json"))
    d.tee("stat", *lib_arguments, o=os.path.join(report_dir, "stat.rpt"))

    noattr_flag = ["-noattr"] if config.get("SYNTH_WRITE_NOATTR", True) else []
    d.run_pass(
        "write_verilog",
        *noattr_flag,
        "-noexpr",
        "-nohex",
        "-nodec",
        "-defparam",
        output_verilog,
    )
    d.run_pass("write_json", f"{output_verilog}.json")


if __name__ == "__main__":
    main()
