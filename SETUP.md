# Terraform Misconfiguration Scanner — CI/CD Setup Guide

This sets up your trained ML scanner to run automatically on every GitHub
pull request that changes Terraform (.tf) files.

## What's in this package

```
ci_cd_pipeline/
├── scan_pr.py                          -- the scan script
└── .github/workflows/terraform-scan.yml -- the GitHub Actions workflow
```

## Setup steps

### 1. Create (or use) a GitHub repository with Terraform files

This needs to be a real GitHub repo (not just a local folder) for GitHub
Actions to run. If you don't already have one for your dissertation demo,
create a new repository on github.com and push your `terraform_files/`
folder to it (or a subset of it).

### 2. Add the trained model to the repo

Copy `severity_scanner.joblib` (the file produced by
`terraform_scanner_evaluation.ipynb`) into the root of your repository,
alongside `scan_pr.py`. It needs to be committed to the repo so the
GitHub Actions workflow can load it.

**Note on file size:** `severity_scanner.joblib` is under 1MB, well within
GitHub's normal file size limits, so a regular `git add` / `git commit` /
`git push` is fine — no special handling needed.

### 3. Copy these files into your repository

- `scan_pr.py` → repo root
- `.github/workflows/terraform-scan.yml` → keep this exact path; GitHub
  only detects workflow files inside `.github/workflows/`

### 4. Commit and push

```
git add scan_pr.py severity_scanner.joblib .github/workflows/terraform-scan.yml
git commit -m "Add ML-based Terraform misconfiguration scanner to CI/CD"
git push
```

### 5. Test it with a real pull request

1. Create a new branch: `git checkout -b test-scanner`
2. Edit or add a `.tf` file with an obvious misconfiguration, e.g.:
   ```hcl
   resource "aws_security_group" "test" {
     ingress {
       from_port   = 22
       to_port     = 22
       protocol    = "tcp"
       cidr_blocks = ["0.0.0.0/0"]
     }
   }
   ```
3. Commit and push the branch, then open a pull request on GitHub against
   your main branch
4. Go to the **Actions** tab (or the **Checks** section of the PR) —
   you should see the "Terraform Misconfiguration Scan" workflow run
5. If a HIGH-severity issue is found, the check will fail (red X) and a
   comment will appear on the PR with the scan results table

## What this demonstrates for your dissertation

- A trained ML model integrated into a real, working CI/CD pipeline
- Automatic detection of misconfigurations before code is merged
- A concrete artifact (the PR comment + failed check) you can screenshot
  directly for your implementation/results chapter

## Known limitation (worth including in your write-up)

Testing this locally surfaced a genuine limitation: the scanner performs
very well on files structurally similar to its training data (real,
scraped GitHub files, often several hundred to several thousand
characters long, containing common patterns like `"*"` wildcards or open
CIDR blocks). On a minimal, hand-written test file using a *less common*
phrasing of a known issue (e.g. `acl = "public-read-write"` on its own,
with no other content), it incorrectly predicted "secure." This is worth
a paragraph in your limitations section — the model's reliability tracks
how well a given pattern was represented in the training sample, not
every theoretically possible misconfiguration.
