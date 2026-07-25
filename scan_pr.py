"""
scan_pr.py
===========
Scans Terraform (.tf) files using the trained ML severity scanner
(severity_scanner.joblib) and reports risk scores.

Designed to be run from a GitHub Actions workflow on every pull request,
scanning only the .tf files that were changed in that PR.

USAGE:
  # Scan specific files (e.g. the files changed in a PR):
  python scan_pr.py path/to/file1.tf path/to/file2.tf

  # Scan every .tf file in a directory (recursive):
  python scan_pr.py --dir path/to/terraform/

EXIT CODES:
  0 = no HIGH-severity (or above) misconfigurations found
  1 = at least one HIGH-severity misconfiguration found (fails the CI job)

OUTPUT:
  - Human-readable report printed to stdout (shows up in the Actions log)
  - scan_report.md written to disk -- formatted for posting as a PR comment
  - scan_report.json written to disk -- machine-readable, for other tooling

REQUIRES:
  severity_scanner.joblib must be present in the same directory as this
  script (or set SCANNER_MODEL_PATH env var to point elsewhere). This file
  is produced by terraform_scanner_evaluation.ipynb.
"""

import os
import sys
import re
import json
import glob
import argparse
import warnings

warnings.filterwarnings("ignore")

import joblib
from scipy.sparse import hstack, csr_matrix

MODEL_PATH = os.environ.get("SCANNER_MODEL_PATH", "severity_scanner.joblib")

RESOURCE_TYPE_PATTERN = re.compile(r'resource\s+"(aws_[a-z0-9_]+)"')

# Known resource types the model was trained on -- used as a fallback guess
KNOWN_RESOURCE_TYPES = [
    "aws_s3_bucket", "aws_iam_policy", "aws_security_group",
    "aws_lambda_function", "aws_db_instance", "aws_instance",
]


def clean_text(text):
    """Same preprocessing used during training -- must match exactly."""
    text = re.sub(r"#.*", "", text)
    text = re.sub(r"//.*", "", text)
    text = text.lower()
    text = re.sub(r"\n\s*\n+", "\n", text)
    text = re.sub(r"[ \t]+", " ", text)
    return text.strip()


def guess_resource_type(file_text):
    """Best-effort guess of the primary AWS resource type in a .tf file."""
    match = RESOURCE_TYPE_PATTERN.search(file_text)
    if match and match.group(1) in KNOWN_RESOURCE_TYPES:
        return match.group(1)
    # fall back to first known type mentioned anywhere in the file
    for rt in KNOWN_RESOURCE_TYPES:
        if rt in file_text:
            return rt
    return "aws_instance"  # last-resort default


def load_scanner():
    if not os.path.exists(MODEL_PATH):
        print(f"ERROR: scanner model not found at '{MODEL_PATH}'.")
        print("Make sure severity_scanner.joblib is committed to the repo")
        print("(or set SCANNER_MODEL_PATH to its location).")
        sys.exit(2)
    return joblib.load(MODEL_PATH)


def scan_file(filepath, scanner):
    with open(filepath, "r", encoding="utf-8", errors="ignore") as f:
        raw_text = f.read()

    resource_type = guess_resource_type(raw_text)
    cleaned = clean_text(raw_text)

    text_features = scanner["vectorizer"].transform([cleaned])
    rt_features = scanner["encoder"].transform([[resource_type]])
    features = hstack([text_features, csr_matrix(rt_features)]).tocsr()

    pred_encoded = scanner["model"].predict(features)[0]
    pred_label = scanner["label_encoder"].inverse_transform([pred_encoded])[0]
    probs = scanner["model"].predict_proba(features)[0]
    confidence = float(max(probs))

    return {
        "file": filepath,
        "resource_type_detected": resource_type,
        "severity": str(pred_label),
        "confidence": round(confidence, 4),
    }


def collect_files(args):
    if args.dir:
        return sorted(glob.glob(os.path.join(args.dir, "**", "*.tf"), recursive=True))
    return args.files


def write_reports(results):
    with open("scan_report.json", "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2)

    severity_icon = {"HIGH": "🔴", "MEDIUM": "🟡", "NONE": "🟢"}
    lines = ["## Terraform Misconfiguration Scan Results\n"]
    lines.append("| File | Detected Resource Type | Severity | Confidence |")
    lines.append("|---|---|---|---|")
    for r in results:
        icon = severity_icon.get(r["severity"], "")
        lines.append(f"| `{r['file']}` | {r['resource_type_detected']} | {icon} {r['severity']} | {r['confidence']:.0%} |")

    high_count = sum(1 for r in results if r["severity"] == "HIGH")
    medium_count = sum(1 for r in results if r["severity"] == "MEDIUM")
    lines.append("")
    if high_count > 0:
        lines.append(f"**{high_count} HIGH-severity misconfiguration(s) found.** Please review before merging.")
    elif medium_count > 0:
        lines.append(f"{medium_count} MEDIUM-severity issue(s) found. Review recommended.")
    else:
        lines.append("No misconfigurations detected.")

    with open("scan_report.md", "w", encoding="utf-8") as f:
        f.write("\n".join(lines))


def main():
    parser = argparse.ArgumentParser(description="Scan Terraform files for misconfigurations using the trained ML model.")
    parser.add_argument("files", nargs="*", help="Specific .tf files to scan")
    parser.add_argument("--dir", help="Scan all .tf files in this directory (recursive)")
    args = parser.parse_args()

    files = collect_files(args)
    if not files:
        print("No .tf files to scan.")
        sys.exit(0)

    scanner = load_scanner()

    print(f"Scanning {len(files)} Terraform file(s)...\n")
    results = []
    for filepath in files:
        result = scan_file(filepath, scanner)
        results.append(result)
        icon = {"HIGH": "[HIGH]", "MEDIUM": "[MEDIUM]", "NONE": "[OK]"}[result["severity"]]
        print(f"  {icon} {result['file']} -- severity: {result['severity']} (confidence: {result['confidence']:.0%}, detected type: {result['resource_type_detected']})")

    write_reports(results)

    high_count = sum(1 for r in results if r["severity"] == "HIGH")
    print(f"\nScan complete. {high_count} HIGH-severity file(s) found.")
    print("Reports written to scan_report.md and scan_report.json")

    if high_count > 0:
        sys.exit(1)  # fail the CI job
    sys.exit(0)


if __name__ == "__main__":
    main()
