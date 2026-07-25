"""
Terraform Dataset Collection Script
=====================================
Searches GitHub for real Terraform (.tf) files covering 6 AWS resource types,
downloads them, and saves them locally for labelling with Checkov.

USAGE:
  1. Set your GitHub token below (GITHUB_TOKEN)
  2. Run: python collect_terraform.py
  3. Files saved to: ./terraform_files/
  4. Then run labelling: python label_terraform.py
"""

import os
import time
import requests
import json

# ─────────────────────────────────────────
# SET YOUR GITHUB TOKEN HERE
GITHUB_TOKEN = "YOUR_GITHUB_TOKEN_HERE"
# ─────────────────────────────────────────

HEADERS = {
    "Authorization": f"token {GITHUB_TOKEN}",
    "Accept": "application/vnd.github.v3+json"
}

# 6 AWS resource types to search for
RESOURCE_TYPES = [
    "aws_s3_bucket",
    "aws_iam_policy",
    "aws_security_group",
    "aws_lambda_function",
    "aws_db_instance",
    "aws_instance"   # EC2
]

OUTPUT_DIR = "terraform_files"
TARGET_PER_RESOURCE = 80   # ~80 files x 6 types = ~480 total
DELAY = 2                   # seconds between requests (avoid rate limiting)


def search_github(resource_type, page=1):
    """Search GitHub for .tf files containing a specific AWS resource type."""
    query = f"{resource_type} language:HCL extension:tf"
    url = "https://api.github.com/search/code"
    params = {
        "q": query,
        "per_page": 30,
        "page": page
    }
    response = requests.get(url, headers=HEADERS, params=params)

    if response.status_code == 403:
        print("Rate limit hit — waiting 60 seconds...")
        time.sleep(60)
        return search_github(resource_type, page)

    if response.status_code != 200:
        print(f"Error {response.status_code}: {response.text}")
        return []

    return response.json().get("items", [])


def download_file(raw_url, save_path):
    """Download a raw file from GitHub."""
    try:
        response = requests.get(raw_url, headers=HEADERS, timeout=10)
        if response.status_code == 200:
            with open(save_path, "w", encoding="utf-8", errors="ignore") as f:
                f.write(response.text)
            return True
    except Exception as e:
        print(f"  Download error: {e}")
    return False


def collect():
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    summary = {}

    for resource in RESOURCE_TYPES:
        resource_dir = os.path.join(OUTPUT_DIR, resource)
        os.makedirs(resource_dir, exist_ok=True)

        print(f"\n{'='*50}")
        print(f"Collecting: {resource}")
        print(f"{'='*50}")

        collected = 0
        page = 1

        while collected < TARGET_PER_RESOURCE:
            print(f"  Searching page {page}...")
            items = search_github(resource, page)

            if not items:
                print("  No more results found.")
                break

            for item in items:
                if collected >= TARGET_PER_RESOURCE:
                    break

                raw_url = item.get("html_url", "").replace(
                    "github.com", "raw.githubusercontent.com"
                ).replace("/blob/", "/")

                filename = f"{resource}_{collected+1:03d}.tf"
                save_path = os.path.join(resource_dir, filename)

                # Skip if already downloaded
                if os.path.exists(save_path):
                    collected += 1
                    continue

                success = download_file(raw_url, save_path)
                if success:
                    collected += 1
                    print(f"  [{collected}/{TARGET_PER_RESOURCE}] Saved {filename}")

                time.sleep(DELAY)

            page += 1
            time.sleep(DELAY)

        summary[resource] = collected
        print(f"  Done: {collected} files collected for {resource}")

    # Save summary
    with open(os.path.join(OUTPUT_DIR, "collection_summary.json"), "w") as f:
        json.dump(summary, f, indent=2)

    print(f"\n{'='*50}")
    print("COLLECTION COMPLETE")
    print(f"{'='*50}")
    total = sum(summary.values())
    for resource, count in summary.items():
        print(f"  {resource}: {count} files")
    print(f"\n  TOTAL: {total} files")
    print(f"  Saved to: ./{OUTPUT_DIR}/")
    print(f"\nNext step: run  python label_terraform.py")


if __name__ == "__main__":
    if GITHUB_TOKEN == "YOUR_GITHUB_TOKEN_HERE":
        print("ERROR: Please set your GitHub token in the script first.")
        print("  Go to: github.com → Settings → Developer Settings → Personal Access Tokens")
    else:
        collect()
