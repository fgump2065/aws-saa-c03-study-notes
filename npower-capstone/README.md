# NPower AWS quiz capstone

The demo runs in the presenter's personal AWS account. The quiz frontend, Questions API, and Scoring API run on ECS Fargate behind an Application Load Balancer. CloudFront provides the HTTPS entry point, and DynamoDB stores questions and answers. CodePipeline pulls source from GitHub through AWS CodeConnections. CodeBuild tests the project and pushes container images to ECR. After manual approval, ECS shifts traffic between blue and green target groups.

## Prepare the personal account

Open Git Bash in the project's `npower-capstone` folder. Install AWS CLI v2, Python 3.12, and Docker Desktop with Linux containers. Start Docker Desktop before deployment.

```bash
py -3.12 -m venv .venv
```

```bash
.venv/Scripts/python.exe -m pip install -r scoring-api/requirements.txt
```

For a new deployment, copy the example once. If you already have a deployment, use its existing config with the same AWS profile, account ID, region, and stack prefix.

```bash
cp -n infrastructure/cloudformation/parameters/personal.env.example infrastructure/cloudformation/parameters/personal.env
```

Edit `infrastructure/cloudformation/parameters/personal.env`. Set `AWS_PROFILE` and `EXPECTED_ACCOUNT_ID` for your personal account. Use the deployment region and stack prefix for this environment. In that region, authorize an AWS CodeConnections connection for the GitHub repository and set `CONNECTION_ARN` to its ARN once its status is **Available**. Confirm `FULL_REPOSITORY_ID` and `BRANCH` match the published GitHub source. Keep the local config and evidence out of Git.

## Deploy and verify

Provision the supporting infrastructure and application.

```bash
bash capstone.sh setup
```

Capture the running baseline.

```bash
bash capstone.sh snapshot
```

Create the pipeline after the source branch is available in GitHub.

```bash
bash capstone.sh pipeline
```

After **Source** and **BuildAndTest** succeed, approve **ApproveRelease**. Wait for **Deploy** to finish for all three services, then verify from the allowed network.

```bash
bash capstone.sh verify
```

## Pause or resume the demo

Finish or stop active pipeline runs before changing capacity. Each command asks you to confirm the configured AWS account ID.

```bash
bash capstone.sh pause
```

```bash
bash capstone.sh resume
```

Pause saves the original desired counts and scales the three services to zero. Resume restores those counts and checks the quiz through the existing CloudFront URL. Keep the pause state until resume succeeds. The stacks and supporting resources remain provisioned and can still incur charges.

If you paused from an older checkout, [use its existing config and state](infrastructure/cloudformation/README.md#resume-a-previously-paused-deployment). See the [deployment guide](infrastructure/cloudformation/README.md) for configuration and teardown, and the [rehearsal runbook](REHEARSAL-RUNBOOK.md) for demo checkpoints.
