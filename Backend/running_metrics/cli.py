"""Command-line interface for the running_metrics MVP."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from running_metrics.pipeline import analyze_running_metrics


def main() -> None:
    """Run the CLI."""
    parser = argparse.ArgumentParser(prog="running_metrics")
    subparsers = parser.add_subparsers(dest="command")
    analyze = subparsers.add_parser("analyze")
    analyze.add_argument("--input", "--video", dest="input_path", required=True)
    analyze.add_argument("--view", required=True, choices=["side", "rear", "invalid"])
    analyze.add_argument("--near-side", "--side-leg", dest="side_leg", choices=["left", "right"])
    analyze.add_argument("--direction", dest="running_direction", choices=["left", "right", "left_to_right", "right_to_left"])
    analyze.add_argument("--input-type", default="auto", choices=["auto", "video", "landmark_json"])
    analyze.add_argument("--out")
    args = parser.parse_args()

    if args.command != "analyze":
        parser.print_help()
        return

    report = analyze_running_metrics(
        args.input_path,
        view=args.view,
        side_leg=args.side_leg,
        running_direction=args.running_direction,
        input_type=args.input_type,
    )
    text = json.dumps(report, indent=2, ensure_ascii=False)
    if args.out:
        Path(args.out).write_text(text + "\n", encoding="utf-8")
    else:
        print(text)
