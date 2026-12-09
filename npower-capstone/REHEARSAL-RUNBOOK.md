# Personal AWS capstone rehearsal

Use Git Bash from the capstone root. This runbook assumes the personal account, the CloudFront-generated HTTPS URL, one allowed viewer IPv4 address, and CodeCommit. The original release passed HTTPS and quiz smoke checks and verified three ECS blue/green cutovers. The revised clean-rebuild sequence still needs a live run.

## 1. Preserve evidence and decommission

```bash
base=infrastructure/cloudformation
config="$base/parameters/personal.env"
mkdir -p evidence/rehearsal-01 evidence/rehearsal-02
cp -n evidence/before.json evidence/before.verified.json evidence/rehearsal-01/
bash "$base/scripts/lifecycle.sh" "$config" cleanup evidence/rehearsal-01/cleanup.json
```

At the prompt, enter your personal AWS account ID only when ready to permanently delete the deployment. The cleanup deletes the CodeCommit repository, ECR images, DynamoDB tables, CloudFront distribution and ALB, and versioned build artifacts owned by these stacks. Export anything you need to keep first. Keep the local private quiz bank and configuration. If a release is active, stop or let it finish. Retry partial teardown with the same cleanup inventory file and read CloudFormation events if a stack reports a deletion failure. Wait for the cleanup verification message before reusing the stack prefix.

## 2. Rebuild from a clean account state

Start Docker Desktop in Linux container mode. Keep `USE_CLOUDFRONT=yes`, `REQUIRE_HTTPS=yes`, `ALLOWED_CIDR=AUTO`, and empty custom domain settings in the personal config. Confirm the account and region in the launcher output before accepting deployment prompts.

```bash
bash "$base/scripts/setup.sh" "$config" &&
bash "$base/scripts/lifecycle.sh" "$config" snapshot evidence/rehearsal-02/before.json &&
bash "$base/scripts/seed-source.sh" "$config" &&
bash "$base/scripts/deploy.sh" "$config" cicd yes
```

The first command creates the application and CI/CD supporting resources. The pipeline itself is created after the baseline is recorded and the source branch exists. If the baseline fails, resolve the error before publishing source. Use the same network for the CloudFront browser and command-line checks. If the pipeline has no initial execution after creation, start one from CodePipeline.

## 3. Approve and verify

Watch **Source** and **BuildAndTest** succeed. Approve **ApproveRelease** and wait for **Deploy** to succeed for Questions, Scoring and Frontend. Run:

```bash
bash "$base/scripts/lifecycle.sh" "$config" verify evidence/rehearsal-02/before.json
```

Success writes `evidence/rehearsal-02/before.verified.json`. It records the changed task revisions and production target groups and checks quiz behavior over CloudFront HTTPS. Keep this file with the new baseline. A second teardown uses a new inventory path under `evidence/rehearsal-02`.

## What failed in the first rehearsal

| Symptom | Fix or checkpoint |
| --- | --- |
| Route 53 Domains rejected the AWS Free plan account | Use CloudFront's generated HTTPS hostname. Confirm CloudFront access and origin prefix list in preflight. |
| CloudFormation rejected nested boolean operands to `Fn::Equals` | Compare each string parameter to the empty string and combine the results with boolean functions. |
| Docker could not resolve the Git Bash temporary path | Enter the build directory and pass `.` as the context. |
| Nginx image could not rewrite `app.js` | Rewrite as root at build time and restore unprivileged runtime user 101. |
| Git clone succeeded but commit reported no staged files | Run clone, checkout, add, commit, and push from inside the temporary directory. |
| Source action treated the CodeCommit UUID as its repository name | Use the repository's CloudFormation `Name` attribute. A misleading console decryption banner prompted diagnosis. The CLI confirmed the repository and branch. |
| Source ran before the repository was seeded | Create the pipeline only after the branch is present. |
| CodeBuild pre-build reported `Bad substitution` | Generate the tag with POSIX-compatible `printf` and `cut`. |
| Verifier reported no cutover while approval was pending | Compare against the original baseline after all Deploy actions succeed and ECS completes its bake period. |

If a later setup phase fails, keep the bootstrap tag printed by the launcher. ECR tags are immutable. For an incomplete build, use the bootstrap phase with the same tag and an explicit list of only missing services. For application deployment with an `AUTO` CIDR, resume with a trusted config copy that sets `ALLOWED_CIDR` to your current public IPv4 address followed by `/32`. Keep each run's evidence separate.
