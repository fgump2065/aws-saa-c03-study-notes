# Section 6: VPC — Virtual Private Cloud

## The idea

A VPC is your own **private, fenced-off patch of the AWS cloud** — a network that belongs entirely to you. Think of it as buying a plot of land in a huge city: you decide the street layout (IP ranges), you build rooms (subnets), you decide which rooms have doors to the street (internet access), and you hire guards to check who comes and goes (security groups and NACLs). Nothing gets in or out unless *you* built a door for it.

VPC networking is a foundational part of SAA-C03 architecture questions and connects to security, availability, and hybrid networking. Learn the route, access-control, and endpoint patterns first; AWS does not publish reliable service-by-service question counts.

## Boxes in boxes

Everything in VPC-land nests:

```
┌──────────────── AWS Region (e.g., us-east-1) ────────────────┐
│  ┌──────────────── VPC  10.0.0.0/16 ────────────────────┐    │
│  │  ┌──── AZ-a ──────────────┐  ┌──── AZ-b ───────────┐ │    │
│  │  │ Public subnet          │  │ Public subnet       │ │    │
│  │  │  10.0.1.0/24           │  │  10.0.2.0/24        │ │    │
│  │  │  [web EC2]  [NAT GW]   │  │  [web EC2] [NAT GW] │ │    │
│  │  ├────────────────────────┤  ├─────────────────────┤ │    │
│  │  │ Private subnet         │  │ Private subnet      │ │    │
│  │  │  10.0.11.0/24          │  │  10.0.12.0/24       │ │    │
│  │  │  [app EC2]  [database] │  │  [app EC2] [db]     │ │    │
│  │  └────────────────────────┘  └─────────────────────┘ │    │
│  │            ▲ Internet Gateway (IGW) — the front door  │    │
│  └────────────┼──────────────────────────────────────────┘    │
└───────────────┼───────────────────────────────────────────────┘
                ▼  Internet
```

- **Region > VPC > subnets > instances.** A VPC lives in ONE region; a **subnet lives in ONE Availability Zone** (so multi-AZ = multiple subnets).
- **Route tables are the road signs.** Each subnet has a route table saying "traffic for X goes via Y." Change the signs, change the network.

## Public vs private: it's all about the route

- An **Internet Gateway (IGW)** is the VPC's **two-way front door** — traffic can go out AND the internet can come in (to public IPs).
- **Subnet definition:** a subnet is **public** when its route table has a route to an Internet Gateway (`0.0.0.0/0 → IGW` for IPv4 or `::/0 → IGW` for IPv6). A route alone does **not** make an instance internet-reachable: it also needs a public IPv4/EIP or global IPv6 address, routes, and security-group/NACL rules that allow the traffic. An IGW does not automatically assign a public IP.

### NAT Gateway — the outbound-only door

Private instances still need to download patches and call external APIs. Enter the **NAT Gateway** (Network Address Translation). Picture a **receptionist who mails letters for everyone in the building**: she takes your letter, **swaps the return address for the building's front-desk address**, and **remembers who asked** — so when the reply comes back, she hands it to the right person. But a stranger can't walk up and mail a letter *IN* to you; if nobody inside asked for it, she bins it.

That's public NAT: **private IPv4 instances can initiate outbound connections; unsolicited inbound connections from the internet are not forwarded.** Return traffic for connections initiated inside is allowed. A **private NAT Gateway** can translate traffic between private networks, but it does not provide internet access.

Lock in these facts:

- A **zonal public NAT Gateway** lives in a public subnet and uses an Elastic IP to reach the internet through the IGW; private IPv4 subnets route `0.0.0.0/0 → nat-xxx`. A **Regional NAT Gateway** is a newer multi-AZ option: it expands across AZs with workloads, needs no hosting public subnet, and can simplify high availability. Regional NAT is not supported for private NAT use cases; use zonal NAT for those. It can take up to 60 minutes to expand into a newly used AZ, so traffic may temporarily cross AZs during expansion.
- A **zonal** NAT Gateway is per-AZ. THE trap: one zonal NAT Gateway shared by private subnets in all AZs = a hidden single point of failure and cross-AZ traffic; if its AZ fails, other AZs lose that egress path. For zonal NAT, use one per AZ and route each private subnet locally. A **Regional NAT Gateway** is an alternative that expands across AZs automatically.
- NAT Gateway is **managed, scales automatically (standard documented bandwidth scales from 5 to 100 Gbps), has no security groups**, and is billed per hour plus per GB. Check current service documentation for quotas and charges.
- **NAT Instance** = the legacy DIY version: an EC2 instance doing NAT. It CAN have a security group, you manage/patch/size it yourself, and — THE NAT-instance answer — you must **disable the source/destination check** on it (EC2 normally drops traffic not addressed to itself; a NAT forwards other people's traffic, so the check must go).
- For IPv6 internet egress, use an **egress-only Internet Gateway** when instances should initiate connections but not accept unsolicited internet connections. AWS NAT Gateway also supports **NAT64** (with DNS64) so IPv6 workloads can reach IPv4 destinations; it is not general-purpose IPv6-to-IPv6 NAT.

## CIDR essentials

CIDR (Classless Inter-Domain Routing) notation like `10.0.0.0/16` means "the first 16 bits are fixed; the rest are yours" — /16 ≈ 65,536 addresses, /24 = 256.

- VPC CIDR can be **/16 (largest) to /28 (smallest)**.
- **AWS reserves 5 IP addresses in every subnet** (network, router, DNS, future, broadcast) — a /24 gives you 251 usable, not 256.
- **Plan non-overlapping CIDRs** for straightforward routing. **VPC peering cannot be created** if any CIDRs overlap. A Transit Gateway can have overlapping attachments, but it does not propagate routes or route traffic between the overlapping VPCs; use TGW 1:1 NAT when that design is required. On-prem/VPN or Direct Connect routing also needs non-overlapping reachable prefixes unless you deliberately translate addresses.

## The two guards: Security Groups vs NACLs

Two firewalls, different posts, different memories:

| | Security Group (SG) | Network ACL (NACL) |
|---|---|---|
| Guards | The **instance** (its network interface) | The **subnet** boundary |
| State | **STATEFUL** — remembers | **STATELESS** — no memory |
| Rules | **Allow only** (default deny) | Allow **and DENY** |
| Order | All rules evaluated together | **Numbered**, lowest first, first match wins |
| Can reference | **Other SGs** | Only CIDR blocks |

- **Stateful** = a receptionist **with memory**: if she let your request out, she automatically lets the reply back in. With SGs you never write a rule for return traffic.
- **Stateless** = a gate guard with **no memory**: every direction needs its own explicit rule. The client chooses its ephemeral source port based on its operating system (for example, many Linux systems use 32768–61000; ELB and NAT Gateway use 1024–65535). For a request initiated by an EC2 instance, the response returns to that instance on its ephemeral port, so its subnet NACL needs an **inbound** rule for the relevant range. For a request initiated from the internet to a server, the response leaves the server subnet toward the internet client ephemeral port, so the server subnet NACL needs an **outbound** rule for the client range. THE trap: *"private instance requests go out but responses never return"* → check the **inbound ephemeral-port rule** on its subnet NACL.
- **SG referencing**: instead of IPs, an SG rule can say "allow port 3306 **from the app-tier's security group**." *"Only app servers may reach the database"* → **DB SG allows inbound from the app SG** — elegant, survives IP changes.
- SGs **cannot deny**. THE trap: *"block traffic from a specific malicious IP"* → **NACL DENY rule** (a SG physically has no deny button).

## VPC Endpoints — private hallways to AWS services

Normally, a private instance calling S3 would go out through NAT → internet → S3. Wasteful and exposed. VPC Endpoints let you reach AWS services **without leaving the AWS network**:

| | Gateway Endpoint | Interface Endpoint (PrivateLink) |
|---|---|---|
| Services | **S3 and DynamoDB ONLY** | Nearly **any** AWS service (+ SaaS) |
| Cost | **FREE** | Paid (per hour + per GB) |
| How | A **route-table entry** | An **ENI** (private network card) in your subnet |
| Reach | **VPC-local only** — not directly usable from peered VPCs or on-prem | Can be reached over routed connectivity when routes, endpoint security groups, and DNS are configured |

- *"Private EC2 needs to reach S3, cheapest / most secure way"* → **Gateway Endpoint**, NOT a NAT Gateway. (NAT charges per GB; Gateway Endpoints are free.) This is a common cost-and-security pattern.
- Interface endpoint reachability across peering/TGW/VPN requires routing, security-group rules, and suitable DNS (often private hosted zones/resolver configuration or endpoint-specific names). A **centralized endpoints pattern** can serve multiple connected VPCs. An **S3 interface endpoint** can provide private S3 access from on-premises; S3 gateway endpoints are VPC-local.

## Connecting VPCs: three very different tools

### VPC Peering — a 1:1 cable

A direct private link between exactly two VPCs (cross-account and cross-region work fine).

- **NOT transitive**: A↔B and B↔C does NOT give A↔C. Every pair needs its own peering + route-table entries.
- **No CIDR overlap allowed.**
- Cheap (free to create; you pay data transfer). Great for **2–3 VPCs**.
- The mesh math kills it: full mesh of n VPCs = **n(n−1)/2** connections. **10 VPCs = 45 peerings.** 25 VPCs = 300. Nobody manages that → …

### Transit Gateway (TGW) — the hub

A regional **hub-and-spoke router**: attach VPCs, **Site-to-Site VPNs, and Direct Connect through a Direct Connect gateway**, and route traffic transitively through the hub — one attachment per VPC instead of a mesh.

- Share it **cross-account with AWS RAM** (Resource Access Manager).
- **Peer TGWs across regions** for a global network.
- TGW supports multicast between participating VPC attachments; multicast does not extend over VPN, Direct Connect, Connect, or TGW peering.
- **Per-attachment route tables** let you segment: e.g., prod VPCs can't reach dev VPCs even though both hang off the hub.
- Keyword: *"many VPCs (and/or on-prem) need to communicate, minimal management"* → **Transit Gateway**. "Many" starts around 4+; at 25 it's not even a question.

### PrivateLink — a service window, not a network marriage

Peering/TGW **provide network-level routing** subject to routes and security controls. PrivateLink instead opens **one service window**: the provider puts an **NLB or GWLB** in front of their service and creates an **endpoint service**; consumers create the corresponding **interface endpoint (NLB service)** or **Gateway Load Balancer endpoint (GWLB service)** in their VPC and reach *that one service, one-direction, and nothing else*.

- **Overlapping CIDRs are fine** (no routing between networks — it's just an ENI).
- Scales to **thousands of consumer VPCs** without route-table sprawl.
- Keywords: *"SaaS provider exposes a service to many customer VPCs"*, *"partner must access ONE API only, not our whole network"* → **PrivateLink**.

**VPC Lattice** is another option for managed application-layer service-to-service connectivity and discovery across VPCs/accounts, with auth policies and observability; it does not replace general IP routing.

Quick chooser: **2–3 VPCs, full network routing → Peering. Many VPCs + VPN/DX, transitive routing → TGW. Expose one service privately to consumers → PrivateLink. Connect/discover application services across VPCs with service-level auth → VPC Lattice.**

## Observability & admin access

- **VPC Flow Logs** capture traffic **metadata** — source/destination IP, port, protocol, **ACCEPT or REJECT** — to CloudWatch Logs or S3. Not packet contents. Use for traffic/security analysis; a REJECT can point to an SG/NACL issue, though logs do not identify every cause. **Reachability Analyzer** statically analyzes a path between supported VPC resources and identifies the blocking component without sending packets. Need the **full packets**? That's **Traffic Mirroring** (copies packets to an inspection appliance).
- **Bastion host** = a DIY **EC2 jump box in a public subnet**: you SSH to it, then hop to private instances. You build, patch, and guard it. The SG chain: bastion's SG allows port 22 **from your corporate IP only**; private instances' SG allows 22 **from the bastion's SG**.
- **SSM Session Manager** provides access through SSM Agent without inbound port 22, a public IP, or a bastion, when IAM, agent, and network prerequisites are met. CloudTrail records session API activity; command and output logging to S3/CloudWatch is configurable. Logging is not available for port-forwarding or SSH sessions. THE tie-breaker: *"MOST secure way to administer private instances"* → **Session Manager**, with appropriate IAM and logging configuration. It avoids inbound SSH/RDP, but command/output logging is configurable and unavailable for SSH or port-forwarding sessions.
- **VPC Sharing (via RAM)**: one account owns the VPC, other accounts launch resources into its subnets — **many accounts, one network**, no peering needed. *"Central network team, application accounts deploy into shared subnets"* → VPC sharing.

## Current VPC references

- [VPC Reachability Analyzer](https://docs.aws.amazon.com/vpc/latest/reachability/what-is-reachability-analyzer.html)
- [Regional NAT Gateways](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateways-regional.html)
- [VPC Flow Logs](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs.html)
- [NACL ephemeral port rules](https://docs.aws.amazon.com/vpc/latest/userguide/custom-network-acl.html)
- [Amazon VPC Lattice](https://docs.aws.amazon.com/vpc-lattice/latest/ug/what-is-vpc-lattice.html)

## Question patterns

> *"Block all traffic from a specific IP address"* → **NACL deny rule** (security groups can't deny)

> *"Only the app tier may connect to the database"* → **DB security group allows inbound from the app tier's SG** (SG-to-SG reference)

> *"Private EC2 must access S3 privately at the lowest cost"* → **Gateway VPC Endpoint** (free — NAT Gateway is the expensive decoy)

> *"25 VPCs plus on-premises via VPN must all communicate"* → **Transit Gateway** (peering mesh = 300 connections; TGW is the hub)

> *"Expose one application to a partner VPC; CIDR ranges overlap"* → **PrivateLink** (NLB + endpoint service; overlap doesn't matter)

> *"Zonal NAT Gateway — make multi-AZ egress highly available"* → **One zonal NAT Gateway per AZ**, each private subnet routing locally (or evaluate Regional NAT Gateway)

> *"Private instances need to download OS updates"* → **NAT Gateway in the public subnet** + private route `0.0.0.0/0 → NAT`

> *"Most secure way for admins to access private instances without inbound SSH/RDP"* → **SSM Session Manager** (no bastion required; configure command/output logging where supported)

> *"Determine why traffic to an instance is being rejected"* → **VPC Flow Logs** (metadata shows ACCEPT/REJECT; full packets = Traffic Mirroring)

> *"IPv6 instances need outbound internet, no unsolicited inbound"* → **Egress-only Internet Gateway** (for IPv6 egress); NAT64/DNS64 is for IPv6-to-IPv4 access

> *"NAT instance stopped forwarding traffic"* → **Disable the source/destination check**

> *"Private instance outbound requests succeed but responses never arrive"* → **check inbound ephemeral-port rule on its subnet NACL** (range depends on the client OS; stateless!)

## Pocket card

| Keyword | Answer |
|---|---|
| Public subnet definition | Route to IGW |
| Outbound-only internet for private subnet | NAT Gateway (in a public subnet) |
| Zonal NAT high availability | One zonal NAT Gateway per AZ (Regional NAT is an alternative) |
| NAT instance fix | Disable source/dest check |
| IPv6 outbound-only | Egress-only IGW (NAT64/DNS64 for IPv6-to-IPv4) |
| Reserved IPs per subnet | 5 |
| VPC CIDR size | /16 to /28 |
| Block a specific IP | NACL (deny) |
| Stateful / instance-level | Security Group |
| Stateless / subnet-level / ephemeral ports (response direction matters) | NACL |
| Tier-to-tier access control | SG referencing another SG |
| S3/DynamoDB private + free | Gateway Endpoint |
| Endpoint reachable across routed networks | Interface Endpoint (PrivateLink), with routing/DNS/SG configured |
| 2–3 VPCs, full access | VPC Peering (not transitive!) |
| Many VPCs + VPN/DX, transitive hub | Transit Gateway (RAM sharing; multicast within supported VPC attachments) |
| One service, overlapping CIDRs, SaaS | PrivateLink (NLB/GWLB endpoint service) |
| Managed service-to-service discovery/connectivity across VPCs | VPC Lattice (application layer; not general routing) |
| Traffic metadata, accept/reject | Flow Logs |
| Full packet capture | Traffic Mirroring |
| Analyze a network path and find a blocking component | VPC Reachability Analyzer (static analysis) |
| Most secure admin access | SSM Session Manager |
| One network, many accounts | VPC Sharing via RAM |

You now own the network — next up are the roads leading into it from the outside world: Route 53, Direct Connect, and Site-to-Site VPN, plus the load balancers from Section 5 that stand at its public doors.


