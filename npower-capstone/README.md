# NPower AWS quiz capstone

The quiz frontend calls separate Questions and Scoring APIs. Three ECS Fargate services sit behind an Application Load Balancer. CloudFront provides the public HTTPS entry point, and DynamoDB stores questions and answers. CodePipeline uses GitHub for source, CodeBuild for tests and container builds, and Amazon ECR for image storage. ECS shifts traffic between blue and green target groups after an approved release.

## Team setup

Use Git Bash from the `npower-capstone` directory of the study-notes checkout. Install Git, AWS CLI v2, Python 3.12, and Docker Desktop with Linux containers. Use your own AWS CLI profile and an approved account. The existing quiz bank is in `data/quiz-data.js` and the seeder checks its metadata against the application catalog. Keep AWS credentials, local environment files, evidence, and any personal data outside Git.

```bash
python -m venv .venv
.venv/Scripts/python.exe -m pip install -r scoring-api/requirements.txt
.venv/Scripts/python.exe infrastructure/cloudformation/tests/validate_structure.py
.venv/Scripts/python.exe infrastructure/cloudformation/tests/test_contracts.py
.venv/Scripts/python.exe infrastructure/cloudformation/scripts/seed-data.py --check-only
```

## Deploy from GitHub

1. Have the AWS account owner create an AWS CodeConnections connection to GitHub in the deployment region. Grant the connection access to this repository and wait for its status to become Available.
2. Copy `infrastructure/cloudformation/parameters/npower.env.example` to `npower.env` in the same directory. Set your AWS profile, account ID, region, and a unique stack prefix. Set `SOURCE_PROVIDER=Connection`, `CONNECTION_ARN` to the ARN for your AWS account, `FULL_REPOSITORY_ID=fgump2065/aws-saa-c03-study-notes`, and `BRANCH=capstone/github-cicd` until the capstone is merged. Set `USE_CLOUDFRONT=yes` for the rehearsal-style HTTPS setup. With `ALLOWED_CIDR=AUTO`, the viewer is restricted to the deployer's public IPv4 address.
3. Run the following after the GitHub branch is visible. One teammate should own the deployment and manual approval for each shared environment.

```bash
base=infrastructure/cloudformation
config="$base/parameters/npower.env"
mkdir -p evidence
bash "$base/scripts/setup.sh" "$config" &&
bash "$base/scripts/lifecycle.sh" "$config" snapshot evidence/before.json &&
bash "$base/scripts/deploy.sh" "$config" cicd yes
```

Watch Source and BuildAndTest in CodePipeline. Approve the release and wait for all three Deploy actions. Run the verifier from the same allowed network:

```bash
bash "$base/scripts/lifecycle.sh" "$config" verify evidence/before.json
```

Use [the deployment guide](infrastructure/cloudformation/README.md) for account prerequisites and cleanup. The [rehearsal runbook](REHEARSAL-RUNBOOK.md) records the fixes and the original CodeCommit rehearsal. The GitHub connection replaces the source step that seeds CodeCommit. For team changes, use a pull request and review the tests before merging into the pipeline's configured branch.
