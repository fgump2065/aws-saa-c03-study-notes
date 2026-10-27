# Section 22: WAF, Shield & the Security Service Zoo

## The idea

Picture your application as a nightclub. Traffic pours in from the internet — most of it friendly, some of it trying to sneak SQL injection through the front door, some of it a mob of 10 million bots trying to trample the entrance. AWS gives you a **layered security crew**: a smart bouncer at the door who reads every ID (WAF), riot police who handle mobs (Shield), a head of security who makes sure *every* club in your chain follows the same door policy (Firewall Manager), and a whole back office of detectives watching camera feeds for suspicious behavior (GuardDuty, Macie, Inspector, and friends).

The exam loves this section because it's mostly a **matching game**: read the scenario, name the right crew member. Let's meet them.

### WAF — the Layer 7 bouncer

**AWS WAF** (Web Application Firewall) inspects **HTTP(S) requests**: URLs, headers, query strings, and an inspectable portion of the body. Body inspection has configured size limits; larger inspection limits can add cost. Jargon check: "Layer 7" is the top of the OSI networking model, where HTTP lives; Layers 3/4 are raw IP packets and TCP connections.

Because WAF reads HTTP, it can catch things a packet firewall never could:

| Rule type | What it catches |
|---|---|
| **SQL injection rules** | `' OR 1=1 --` hiding in a form field |
| **XSS rules** | Cross-Site Scripting — malicious `<script>` tags in input |
| **Rate-based rules** | Count requests by source IP by default, or configured aggregation keys; evaluation window is 1, 2, 5, or 10 minutes (default 5) |
| **Geo-match** | Block or allow by country |
| **IP sets** | Explicit allow/deny lists of IP addresses |
| **Managed rule groups** | Pre-built rule packs from AWS/vendors (e.g., AWS Core Rule Set for common web vulnerabilities, including some OWASP-aligned threats) |

**Exam pattern:** *"rate limit requests per IP"* → **WAF rate-based rule**. Source IP is the default aggregation key, but you can configure other keys or combinations. Behind a proxy, use a forwarded-IP header only when the proxy controls and sanitizes it; otherwise clients may spoof the value. A rate rule applies its configured action to requests over the limit; if that action is **Count**, it only counts and continues evaluation—it does not block or limit them. Enforcement is approximate, not an exact quota or precise per-minute counter.

Rule actions include **Allow**, **Block**, **Count**, **CAPTCHA**, and **Challenge**. **Count** is non-terminating: it records matches and continues evaluating later rules, making it useful for testing against live traffic without blocking users. CAPTCHA and Challenge can incur extra charges.

**Where can WAF attach?** Only to **Layer 7 fronts**:

```
        WAF can attach to:                WAF CANNOT attach to:
  ┌──────────────────────────┐         ┌─────────────────────┐
  │  CloudFront              │         │  NLB  (Layer 4!)     │
  │  ALB                     │         │  EC2 directly        │
  │  API Gateway REST API    │         │  Route 53            │
  │  AppSync                 │         └─────────────────────┘
  │  Cognito User Pools      │
  │  App Runner              │
  │  AWS Verified Access     │
  │  AWS Amplify             │
  │  Bedrock AgentCore GW    │
  └──────────────────────────┘
```

THE trap: *"attach WAF to a Network Load Balancer"* → **impossible**. NLB is Layer 4 (TCP) — it never parses HTTP, so a Layer 7 firewall has nothing to read. WAF can protect **CloudFront distributions** (create the web ACL and its rule resources in `us-east-1`) and regional **ALBs, API Gateway REST APIs, AppSync APIs, Cognito user pools, App Runner, Verified Access, Amplify, and Bedrock AgentCore gateways**. It does not directly attach to API Gateway HTTP APIs, NLBs, EC2 instances, or Route 53. For an ECS service, protect its supported front end such as an ALB or CloudFront distribution.

### Shield — the riot police (DDoS)

**DDoS** = Distributed Denial of Service — thousands of machines flooding you with traffic to knock you offline.

- **Shield Standard**: **free, automatic, for everyone**. Protects against common **Layer 3/4** attacks (SYN floods, UDP reflection). You already have it — nothing to enable.
- **Shield Advanced**: **$3,000/month per organization** subscription with a **1-year commitment**, plus data-transfer-out charges for protected resources. Adds application-layer DDoS protections and Shield Response Team support (requires an eligible Support plan, currently including Business Support+, Enterprise Support, or Unified Operations). DDoS cost protection is conditional; check eligible resources, attack attribution, and current terms. Confirm current pricing before purchase.

**Memory hook:** **application-layer DDoS mitigation, Shield Response Team, or eligible DDoS cost protection** → **Shield Advanced**. Response Team support has a separate Support plan requirement; Advanced itself does not mean AWS operates your application or guarantees availability.

### Firewall Manager — the head of security for the whole chain

You have many AWS accounts in an **AWS Organization** and need centrally managed security policies for in-scope resources. **AWS Firewall Manager** is the **central policy manager** for policies such as WAF, Shield Advanced, security groups, Network Firewall, and Route 53 Resolver DNS Firewall. Policies can include new accounts and resources as they appear, subject to the policy scope and remediation settings.

**Prerequisites (exam-tested):** use an AWS Organizations organization with **all features** enabled, designate a Firewall Manager administrator, and enable **AWS Config in each account and Region containing resources to protect**.

THE trap: *"every new account automatically gets the security policies"* → that word **automatically across accounts** means **Firewall Manager**, not WAF alone. WAF is the rule; Firewall Manager is the rollout machine.

### Network Firewall — the VPC-wide inspector

**AWS Network Firewall** is a managed VPC firewall/IDS/IPS with **stateless packet rules** and **stateful flow-aware Suricata-compatible rules** that can inspect supported application protocols. Optional TLS inspection decrypts and re-encrypts eligible traffic for deeper inspection. You deploy firewall endpoints and configure routes so intended traffic flows through them; it does not automatically inspect every VPC flow. Symmetric routing is important for stateful inspection.

### The detection zoo — one-liners you must know cold

These are pure matching questions. Burn in the one-liners:

| Service | One-liner |
|---|---|
| **GuardDuty** | Threat detection using foundational CloudTrail management events, VPC Flow Logs, and DNS logs; optional protection plans add sources such as S3 data events, EKS audit/runtime, RDS login activity, malware scanning, and Lambda network activity |
| **Macie** | S3 security/privacy monitoring plus sensitive-data discovery using managed/custom identifiers and allow lists; can run jobs or automated discovery |
| **Inspector** | Vulnerability scanning for **EC2, ECR images, and Lambda**; EC2 can use SSM agent or eligible EBS-snapshot agentless scanning. Optional Code Security scans code/dependencies/IaC; network reachability findings focus on EC2 |
| **Security Hub** | Unified experience to prioritize/correlate findings and exposures, and manage response workflows |
| **Security Hub CSPM** | Security posture evaluation against controls/standards (AWS FSBP, CIS, PCI); uses AWS Config for many controls |
| **Detective** | **Investigate AFTER a finding** — builds a graph of relationships to find **root cause** |
| **Artifact** | **Download AWS compliance reports** (SOC, PCI, ISO) to hand to auditors |

Mental model of the flow:

```
GuardDuty/Macie/Inspector ──findings──▶ Security Hub (prioritize/correlate)
Security Hub CSPM ──posture controls/standards──▶ findings and exposures
                                              │
                              "wait, WHY did this happen?"
                                              ▼
                                          Detective (root cause)
```

THE trap: *"GuardDuty vs Inspector"* — GuardDuty watches **behavior in logs** (threats happening now); Inspector scans **software for vulnerabilities** (holes that *could* be exploited). Threat = GuardDuty; CVE = Inspector.

THE trap: *"Macie for EC2 or RDS"* → no. Macie discovers sensitive data in **supported objects in S3 general purpose buckets**; it does not scan an RDS database directly. To analyze a database export, first place a supported export in S3.

## Question patterns

> *"Block SQL injection attacks against an application behind an ALB"* → **WAF on the ALB** (L7 rules read HTTP).

> *"Limit each client IP to 2,000 requests per 5 minutes"* → **WAF rate-based rule** ("per IP rate limit" is WAF's signature move).

> *"Protection against common DDoS attacks at no additional cost"* → **Shield Standard** (free, automatic, L3/L4).

> *"Company needs application-layer DDoS protection, eligible expert response, and cost protection"* → **Shield Advanced** (check Support plan, subscription, and program eligibility; price includes usage fees).

> *"Ensure WAF rules are applied to all ALBs across 50 accounts, including future accounts"* → **Firewall Manager** (org-wide auto-apply; needs Organizations + Config).

> *"Identify S3 buckets containing personally identifiable information"* → **Macie** (PII in S3, full stop).

> *"Detect cryptomining or compromised credentials using AWS threat signals"* → **GuardDuty** (foundational CloudTrail/Flow/DNS sources, with optional protection plans for additional telemetry).

> *"Continuously scan EC2 instances and container images for software vulnerabilities (CVEs)"* → **Inspector** (EC2 agent-based or eligible agentless scans; ECR and Lambda scanning also available).

> *"Single pane of glass for security findings across all accounts and services"* → **Security Hub** for prioritizing/correlating findings; **Security Hub CSPM** for security posture controls and standards.

> *"After a GuardDuty finding, analyze and identify the root cause of the incident"* → **Detective** (post-finding investigation graph).

> *"Auditor requests AWS's SOC 2 / PCI compliance reports"* → **Artifact** (self-service report downloads).

## Pocket card

| Keyword | Answer |
|---|---|
| SQLi / XSS / HTTP filtering | WAF |
| Approximate rate control | WAF rate-based rule; Count action only measures, it does not enforce limit |
| Test rule without blocking | WAF Count (non-terminating; continues rule evaluation) |
| WAF attach points | CloudFront, ALB, API Gateway REST, AppSync, Cognito, App Runner, Verified Access, Amplify, AgentCore GW; CloudFront ACL in us-east-1 |
| Free automatic DDoS (L3/L4) | Shield Standard |
| Application-layer DDoS / DRT / eligible cost protection | Shield Advanced ($3k/mo + usage; 1-year commitment; DRT support-plan requirements) |
| Security policies across org, auto for in-scope new accounts/resources | Firewall Manager (Organizations all-features + delegated admin + Config in relevant accounts/Regions) |
| Inspect routed VPC traffic | Network Firewall stateless packet + stateful Suricata-compatible rules; route flows through endpoints |
| Threat findings from AWS telemetry | GuardDuty; optional plans add data/runtime sources |
| Sensitive data / PII in S3 | Macie (jobs or automated discovery) |
| Vulnerabilities on EC2/ECR/Lambda; code/IaC | Inspector; EC2 agent-based or eligible agentless scanning; optional Code Security |
| Prioritize/correlate security findings and exposures | Security Hub |
| Configuration posture / CIS, PCI, FSBP controls | Security Hub CSPM (uses Config for many controls) |
| Root cause after a finding | Detective |
| SOC/PCI/ISO reports for auditors | Artifact |

### Official references

- [AWS WAF protected resources and scope](https://docs.aws.amazon.com/waf/latest/developerguide/how-aws-waf-works-resources.html)
- [AWS WAF rate-based rules](https://docs.aws.amazon.com/waf/latest/developerguide/waf-rule-statement-type-rate-based-high-level-settings.html)
- [AWS WAF rule actions](https://docs.aws.amazon.com/waf/latest/developerguide/waf-rule-action.html)
- [AWS Firewall Manager prerequisites](https://docs.aws.amazon.com/waf/latest/developerguide/getting-started-fms.html)
- [Shield Advanced capabilities](https://docs.aws.amazon.com/waf/latest/developerguide/ddos-advanced-summary-capabilities.html)
- [Shield Response Team support requirements](https://docs.aws.amazon.com/whitepapers/latest/aws-best-practices-ddos-resiliency/support.html)
- [Shield Advanced pricing](https://aws.amazon.com/shield/pricing/)
- [AWS Network Firewall rule engines](https://docs.aws.amazon.com/network-firewall/latest/developerguide/firewall-rules-engines.html)
- [AWS Network Firewall TLS inspection](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tls-inspection-configurations.html)
- [Macie automated sensitive data discovery](https://docs.aws.amazon.com/macie/latest/user/discovery-asdd.html)
- [Amazon Inspector scan types](https://docs.aws.amazon.com/inspector/latest/user/scanning-resources.html)
- [Security Hub and Security Hub CSPM](https://docs.aws.amazon.com/securityhub/latest/userguide/)
- [AWS GuardDuty data sources](https://docs.aws.amazon.com/guardduty/latest/ug/)

You've now got the security crew sorted — next up, the service that decides who your app's *users* even are: Cognito.
