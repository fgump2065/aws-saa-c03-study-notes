# SAA-C03 Topic Guides — Study Index

37 self-contained topic guides for the AWS Solutions Architect Associate (SAA-C03) exam. Use them as a structured review set, then close gaps with the official exam guide, hands-on practice, and timed exam-style questions. Each file follows the same pattern:

1. **The idea** — the service explained from zero with a real-world analogy
2. **Core concepts** — exam-relevant facts, service limits, comparisons, and common traps
3. **Question patterns** — exam-style scenarios with answers, reasoning, and clues to notice
4. **Pocket card** — a keyword → answer table for rapid review

## Suggested reading order (a learning sequence, not a service-frequency ranking)

### 🏗️ Core infrastructure (foundational topics — do these first)
| # | Guide | Owns the questions about |
|---|---|---|
| 06 | [VPC](06-VPC.md) | subnets, NAT, SG vs NACL, endpoints, peering/TGW/PrivateLink |
| 02 | [S3](02-S3.md) | storage classes, encryption, Object Lock |
| 03 | [EC2](03-EC2.md) | instance families, pricing options, placement groups |
| 04 | [EBS, EFS & Instance Store](04-EBS-EFS-InstanceStore.md) | volume types, shared storage, ephemeral |
| 05 | [ELB & Auto Scaling](05-ELB-AutoScaling.md) | ALB/NLB/GLB, scaling policies |
| 01 | [IAM](01-IAM.md) | roles, policies, SCPs, STS |

### 🗄️ Databases
| # | Guide | Focus |
|---|---|---|
| 09 | [RDS & Aurora](09-RDS-Aurora.md) | high availability, read scaling, and replicas |
| 10 | [DynamoDB](10-DynamoDB.md) | DAX, Global Tables, Streams, GSI/LSI |
| 11 | [ElastiCache](11-ElastiCache.md) | Redis vs Memcached, caching strategies |
| 12 | [Other Databases](12-Other-Databases.md) | the keyword zoo: Redshift, Athena, Neptune, and specialty databases (including retired/limited-availability services) |

### ⚡ Serverless & application integration
| # | Guide | Focus |
|---|---|---|
| 13 | [Lambda](13-Lambda.md) | 15-min limit, concurrency, VPC access |
| 14 | [ECS, EKS & Fargate](14-ECS-EKS-Fargate.md) | containers, the two roles |
| 15 | [Elastic Beanstalk](15-Elastic-Beanstalk.md) | deployment policies |
| 16 | [API Gateway](16-API-Gateway.md) | authorization, integration choices, and throttling |
| 17 | [SQS, SNS & Kinesis](17-SQS-SNS-Kinesis.md) | decoupling and messaging patterns |
| 18 | [EventBridge & Step Functions](18-EventBridge-StepFunctions.md) | events, workflows |

### 🌍 Networking & edge
| # | Guide | Focus |
|---|---|---|
| 07 | [Route 53](07-Route53.md) | routing policies, Alias vs CNAME |
| 08 | [CloudFront & Global Accelerator](08-CloudFront-GlobalAccelerator.md) | CDN vs backbone |
| 32 | [Direct Connect & VPN](32-DirectConnect-VPN.md) | hybrid connectivity |
| 33 | [Transit Gateway](33-Transit-Gateway.md) | hub-and-spoke |

### 🔐 Security & identity
| # | Guide | Focus |
|---|---|---|
| 20 | [KMS & CloudHSM](20-KMS-CloudHSM.md) | encryption keys |
| 21 | [Secrets Manager & Parameter Store](21-SecretsManager-ParameterStore.md) | rotation |
| 22 | [WAF, Shield & Security Services](22-WAF-Shield-SecurityServices.md) | + GuardDuty/Macie/Inspector zoo |
| 23 | [Cognito](23-Cognito.md) | User Pools vs Identity Pools |
| 24 | [Directory Services](24-Directory-Services.md) | Managed AD / Connector / Simple |

### 📊 Monitoring, management & governance
| # | Guide | Focus |
|---|---|---|
| 19 | [CloudWatch, CloudTrail & Config](19-CloudWatch-CloudTrail-Config.md) | who watches what |
| 28 | [CloudFormation](28-CloudFormation.md) | IaC |
| 29 | [Organizations & Control Tower](29-Organizations-ControlTower.md) | SCPs, multi-account |
| 30 | [Service Catalog & Trusted Advisor](30-ServiceCatalog-TrustedAdvisor.md) | governance tools |
| 31 | [Cost Management](31-Cost-Management.md) | Explorer/Budgets/CUR |

### 📦 Hybrid storage & migration
| # | Guide | Focus |
|---|---|---|
| 25 | [Storage Gateway, DataSync & Transfer Family](25-StorageGateway-DataSync-TransferFamily.md) | hybrid bridges |
| 26 | [FSx Family](26-FSx.md) | Windows/Lustre/ONTAP/OpenZFS |
| 27 | [Snow Family](27-Snow-Family.md) | offline transfer |

### 🎯 Final review (read last, and on exam morning)
| # | Guide | Focus |
|---|---|---|
| 34 | [Well-Architected Framework](34-Well-Architected.md) | the 6 pillars as question framing |
| 35 | [Disaster Recovery](35-Disaster-Recovery.md) | RPO/RTO, the 4 strategies |
| 37 | [Gap-Fill Services](37-GapFill-Services.md) | MQ, ACM, Textract, SSM, and other focused topics |
| 36 | [Exam Traps & Key Patterns](36-Exam-Traps-KeyPatterns.md) | ⭐ the greatest-hits trap list + exam technique |

## Exam blueprint and readiness

AWS currently describes SAA-C03 as 65 questions in 130 minutes: 50 scored and 15 unscored (unidentified). The scaled score ranges from 100 to 1,000; 720 is the passing score. Multiple-response questions can have more than one correct answer, and unanswered questions are scored as incorrect. AWS uses compensatory scoring, so a section-level weakness does not by itself determine the result.

The scored-content domain weights are:

| Domain | Weight |
|---|---:|
| Design Secure Architectures | 30% |
| Design Resilient Architectures | 26% |
| Design High-Performing Architectures | 24% |
| Design Cost-Optimized Architectures | 20% |

Use these weights to allocate review time across domains, not to predict the number of questions on any particular service. AWS publishes domain weights, but not a dependable service-by-service question frequency; the reading order is a learning sequence, not a ranking of guaranteed exam appearance.

Before booking, take a timed practice exam and review every miss and every guessed answer. For each miss, identify the requirement in the prompt (security, recovery objective, latency, throughput, operational effort, or cost), why the selected option fails it, and what wording would make the competing design correct. Revisit weak domains and repeat with a fresh practice set. A perfect 1,000/1,000 score cannot be promised by any notes; the practical goal is broad command of the objectives and consistent performance under timed conditions.
## How to use these guides
1. **First pass:** read in the suggested order above — the analogies do the heavy lifting.
2. **Second pass:** cover the pocket cards' right columns and quiz yourself from the keywords.
3. **After practice tests:** for every miss, come back to that topic's "Question patterns" section — the crack explanations show which signal words you skipped.
4. **Exam morning:** skim guide 36 (traps) and each guide's pocket card only. Nothing new on exam day.
## Scope and currency

These guides are a focused study aid, not a complete or authoritative syllabus. The SAA-C03 exam can test architecture decisions and AWS services beyond the examples here, and AWS's in-scope service list is explicitly non-exhaustive. Use the [official SAA-C03 exam guide](https://docs.aws.amazon.com/pdfs/aws-certification/latest/solutions-architect-associate-03/solutions-architect-associate-03.pdf) and [current in-scope services list](https://docs.aws.amazon.com/aws-certification/latest/solutions-architect-associate-03/saa-03-in-scope-services.html) alongside these notes. Service availability, quotas, features, and prices change; verify time-sensitive details in current AWS documentation before relying on them. Last reviewed: October 2026.

