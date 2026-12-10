# Personal AWS deployment guide

Run commands from the capstone project folder in Git Bash. Follow the [project README](../../README.md) to configure your personal AWS profile and GitHub connection. CloudFormation creates the network, ECR repositories, DynamoDB tables, Fargate services, ALB, CloudFront distribution, and CI/CD resources.

## Configuration

| Setting | Value |
| --- | --- |
| `AWS_PROFILE`, `EXPECTED_ACCOUNT_ID`, `AWS_REGION` | Personal AWS CLI profile, its 12-digit account ID, and deployment region |
| `STACK_PREFIX` | Unique for a new deployment. Keep the deployed prefix when operating an existing environment |
| `SOURCE_PROVIDER` | `Connection` for the GitHub demo |
| `CONNECTION_ARN` | An available GitHub CodeConnections connection in your account and region |
| `FULL_REPOSITORY_ID`, `BRANCH` | GitHub repository and pipeline source branch |
| `USE_CLOUDFRONT`, `REQUIRE_HTTPS` | Both `yes` for the CloudFront-generated HTTPS URL |
| `ALLOWED_CIDR` | `AUTO` detects your current public IPv4 and restricts access to it. Set a fixed IPv4 CIDR if needed |
| `CERTIFICATE_ARN`, `DOMAIN_NAME`, `HOSTED_ZONE_ID` | Leave blank for the demo's CloudFront-generated hostname |

CloudFront forwards uncached quiz and API requests to the ALB using an origin header. The ALB accepts traffic from CloudFront's managed origin prefix list. Confirm the account can provision VPC resources, public IPs, IAM roles, Fargate, ALB, CloudFront, Secrets Manager, ECR, DynamoDB, S3, CodeBuild, and CodePipeline. Peak blue/green capacity with one task per service is six tasks.

Setup validates the quiz bank before seeding DynamoDB. It uses `private-data/quiz-data.js` when present and otherwise uses the tracked `data/quiz-data.js`.

## Demo operations

The [project README](../../README.md) lists the steps to deploy, capture a baseline, create the pipeline, and verify the release. Verification compares the deployed task definitions and production target groups with the baseline and runs application checks. Capture a fresh baseline before each release and archive any earlier evidence you need.

Pause and resume use the existing three ECS services and require a completed CI/CD stack. Finish or stop any active pipeline execution before pausing or resuming. While paused, avoid starting a new execution or pushing commits to the pipeline branch. Pause disables the inbound Deploy transition and scales the services to zero. Resume restores the recorded counts, checks the application, and restores the Deploy transition if it was enabled before pause. If a command fails after saving state, retry with the same state file. The default personal config uses `evidence/personal/paused-capacity.json`.

### Resume a previously paused deployment

Keep the original config and the exact pause-state file from the checkout that paused the deployment. The state is tied to the original AWS account, region, and CloudFormation stacks.

In Git Bash, set each override separately using your actual paths. Use absolute paths if the files are in another checkout.

```bash
export CAPSTONE_CONFIG=infrastructure/cloudformation/parameters/github-personal.env
```

```bash
export CAPSTONE_PAUSE_STATE=evidence/github-rehearsal/paused-capacity.json
```

```bash
bash capstone.sh resume
```

The overrides apply to commands run in that shell. Clear them when returning to the default config and state.

```bash
unset CAPSTONE_CONFIG CAPSTONE_PAUSE_STATE
```

## Decommission

Export data you want to keep and finish or stop any pending pipeline runs. Cleanup permanently deletes the capstone stacks, their ECR images and DynamoDB tables, and the dedicated build artifact bucket and its versions. The external GitHub repository and CodeConnections connection remain available.

```bash
bash capstone.sh cleanup
```

Check the target account before confirming. If teardown fails partway through, use the same command so it can reuse `evidence/cleanup.json`. Check CloudFormation and billing after deletion.
