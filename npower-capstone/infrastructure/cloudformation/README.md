# Quiz capstone deployment

Use the same package for the personal rehearsal and NPower. Each environment needs a separate AWS CLI profile, account ID, stack prefix and an HTTPS hostname you control. CloudFormation creates the network, ECR repositories, DynamoDB tables, Fargate services, ALB and CI/CD stack.

## 1. Set up the environment

From the extracted project root in Git Bash, start Docker Desktop with Linux containers, then run the following. Use `npower` instead of `personal` for the school environment.

```bash
py -3.12 -m venv .venv
.venv/Scripts/python.exe -m pip install --upgrade boto3 Flask
base=infrastructure/cloudformation
config="$base/parameters/personal.env"
cp "$config.example" "$config"
mkdir -p evidence
```

Edit the local config. Use the account ID from STS, your configured profile, and the approved region. Set the approved IAM permissions boundary if required. Place the approved quiz bank at `private-data/quiz-data.js`. The seeder checks that its catalog metadata matches the packaged catalog before writing to the new tables.

| Setting | Value |
| --- | --- |
| `CERTIFICATE_ARN` | An issued ACM certificate accessible in this account and in the ALB region |
| `DOMAIN_NAME` | A dedicated public DNS hostname covered by the certificate |
| `HOSTED_ZONE_ID` | An existing public Route 53 zone in the account. Leave empty if DNS is managed elsewhere |
| `ALLOWED_CIDR` | `AUTO` detects your public IPv4. Use a fixed CIDR if multiple approved testers need access |
| `SOURCE_PROVIDER` | `CodeCommit`, or `Connection` with an existing authorized connection ARN and repository |

Use a delegated zone and an unused hostname. With a hosted zone ID, the stack creates the ALB alias and removes it during teardown. With external DNS, create a CNAME to the ALB DNS name after deployment and remove it after the demo. Keep the ACM DNS validation record for renewal of any certificate you retain. The application output uses the custom hostname, and port 80 redirects to it. HTTP-only rehearsals require `REQUIRE_HTTPS=no` and blank TLS settings.

For a practice rehearsal without a domain, set `USE_CLOUDFRONT=yes`, `REQUIRE_HTTPS=yes`, and `ALLOWED_CIDR=AUTO`. Leave the certificate, domain and hosted zone blank. The application stack creates a generated CloudFront HTTPS URL and redirects viewer HTTP to HTTPS. The viewer function allows your configured IPv4 /32. CloudFront forwards requests to the ALB over HTTP using a generated origin header, and the ALB accepts traffic from CloudFront's managed origin prefix list. Caching is disabled for the full quiz and API demo. Use practice data and allow time for distribution creation and deletion. The account needs CloudFront, Secrets Manager, and access to describe the CloudFront managed EC2 prefix list.

For NPower, confirm access to VPC and public IP provisioning, IAM role creation and pass-role permissions, ECS infrastructure role policy, Fargate, ALB, ECR, DynamoDB, S3, ACM, Route 53 if applicable, CodeBuild privileged Docker builds and CodePipeline. Peak blue/green capacity at one task per service is six tasks. If NPower requires CodeDeploy as a graded component, confirm the native ECS substitution before using this package for submission.

## 2. Deploy the personal rehearsal

```bash
bash "$base/scripts/setup.sh" "$config"
bash "$base/scripts/lifecycle.sh" "$config" snapshot evidence/before.json
```

The launcher checks STS, local tools, seed data and HTTPS inputs before provisioning. It validates the templates with AWS, creates the foundation, imports approved data, publishes bootstrap images, and deploys the application and CI/CD supporting resources. Use the printed application URL from an allowed IP. Open a quiz set and submit a known answer to exercise both DynamoDB-backed APIs.

## 3. Demonstrate blue/green

```bash
bash "$base/scripts/seed-source.sh" "$config"
bash "$base/scripts/deploy.sh" "$config" cicd yes
# Approve the release in CodePipeline after BuildAndTest succeeds.
# Run verification once the release and ECS bake period have finished.
bash "$base/scripts/lifecycle.sh" "$config" verify evidence/before.json
```

For a connected external repository, publish the allowlisted project files through that repository instead of running the CodeCommit helper. Creating the pipeline after the source branch has content avoids an empty-repository failure. Keep the private quiz bank, local config and evidence out of source control. The three ECS services release independently. ECS registers replacement tasks in the alternate target groups, shifts production traffic after health checks, and keeps the previous tasks for a two-minute bake period. CodePipeline builds the images and submits ECS updates. ECS performs the traffic shift using its native controller.

The verifier requires a new successful deployment, a different task revision and production target group, and healthy ALB targets for each service. It checks the HTTPS certificate using normal client validation, follows the HTTP redirect and records the before/after evidence. During the demo, open ECS deployment history and the ALB rules to show the cutover. For a second release, capture a new baseline under a new filename. A CloudFormation update after a pipeline release can reapply the template's image tag or listener configuration. Review the change set and current target-group weights before updating infrastructure.

## 4. Decommission after the demo

Export any data or source you need to keep. Stop new commits and finish or stop pending pipeline runs before cleanup.

```bash
bash "$base/scripts/lifecycle.sh" "$config" cleanup evidence/cleanup.json
```

The script verifies the account, asks for the account ID, inventories stack-owned resources, and deletes CI/CD, application and foundation in order. It also removes all versions and delete markers from the dedicated artifact bucket and deletes the bucket. The inventory makes retries possible after a partial teardown. Retry with the same file. DynamoDB tables, ECR images and the stack-created CodeCommit repository are deleted. Externally supplied certificates, hosted zones, connections, repositories and pre-existing personal-account lab resources are outside the three stacks. Remove any manually created DNS record. Check the inventory against CloudFormation and billing after teardown. Replaced resources retained by earlier stack updates and automatic service-linked roles can require separate review.
