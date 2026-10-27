# Section 32: Direct Connect & VPN

## The idea

Everything so far has lived *inside* AWS. But real companies have an office, or a whole datacenter, full of servers that need to talk to their VPCs (Virtual Private Clouds — your private networks in AWS). This section is about building that bridge.

You have two ways to connect your building to AWS. A **Site-to-Site VPN** (Virtual Private Network) is like sending an **armored car on public roads**: your data travels over the ordinary public internet, but wrapped in an encrypted IPsec tunnel so nobody can peek inside. It's fast to arrange and cheap, but you share the roads — traffic jams (latency) happen. **Direct Connect (DX)** is like building **your own private toll road** straight from your building to AWS: a dedicated physical fiber line. Consistent, fast, private — but it takes a long time to pave.

## Site-to-Site VPN

- **Encrypted IPsec tunnel over the public internet.**
- **Setup time: HOURS.** Cheap — you pay a small hourly charge plus data transfer.
- Standard tunnel throughput is up to **1.25 Gbps per tunnel**; a **large bandwidth tunnel** supports up to 5 Gbps, but only when attached to a Transit Gateway or Cloud WAN. End-to-end performance depends on both networks and the path.
- A Site-to-Site VPN connection includes **two tunnels** for high availability; configure both on the customer gateway and use dynamic routing (BGP) where possible for route-based failover. A VPN does not guarantee fixed throughput or latency.
- Two components, one on each side:

| Component | Lives where | What it is |
|---|---|---|
| **Virtual Private Gateway (VGW)** | AWS side | The VPN endpoint attached to your VPC |
| **Customer Gateway (CGW)** | Your side | Represents your on-prem router/firewall |

- **Client VPN** is the cousin: it connects **individual laptops** to a VPC — think "remote employees working from home," not "connect the datacenter."

## Direct Connect (DX)

- **Dedicated private network connection** from your location to AWS; customer traffic does not traverse the public internet. It is not encrypted by default, and access to AWS public services uses a public VIF with AWS public IP prefixes.
- **Consistent bandwidth and low latency**: connection speeds include 1, 10, 100, and 400 Gbps options (location/port availability varies).
- **Setup time: WEEKS to MONTHS** (someone has to physically run fiber).
- **THE trap: Direct Connect traffic is not encrypted by default.** Dedicated DX connections at supported speeds/locations can use **MACsec** for Layer 2 link encryption. For end-to-end IP encryption, use an **IPsec Site-to-Site VPN overlay** over DX. Match the required encryption scope to the option.

Virtual interfaces (VIFs) — how traffic gets sorted on the fiber:

| VIF type | Goes to |
|---|---|
| **Private VIF** | Private IP access to a VPC, through a VGW or a DX Gateway associated with VGWs |
| **Public VIF** | AWS public services (S3, DynamoDB endpoints) |
| **Transit VIF** | A Direct Connect Gateway associated with one or more Transit Gateways |

A **Direct Connect Gateway** associates DX with VGWs through a private VIF, or with Transit Gateways through a transit VIF. This can extend private connectivity to multiple VPCs and Regions without a separate physical DX connection per VPC. It is not itself a VPC attachment; route propagation, allowed prefixes, non-overlapping CIDRs, and association rules still apply. A DX Gateway cannot simultaneously use VGW and TGW association models.

## Resiliency patterns

- **DX + VPN failover** — THE classic exam pattern. "We need a **cost-effective backup** for our Direct Connect" → add a **Site-to-Site VPN** as standby and configure routing preference/failover (commonly BGP). The VPN provides an independent encrypted path over the internet; avoid assuming it is automatically configured.
- **Two DX connections** (ideally at different locations) → maximum resiliency, maximum cost.
- **VPN now, DX later** — need connectivity this week while the fiber is being installed? Start with VPN, cut over when DX is ready.

## The decision in one breath

- Need it in **hours**, **cheap**, **encrypted** → **Site-to-Site VPN**
- Need **consistent performance**, **large steady data volumes**, or compliance says **"must not traverse the public internet"** → **Direct Connect**
- Want both reliability worlds → **DX primary + VPN backup**

## Question patterns

> *"Transferring 5 TB nightly; VPN performance is inconsistent"* → **Direct Connect** (dedicated fiber = consistent throughput for big regular transfers)

> *"Cost-effective backup for an existing Direct Connect link"* → **Site-to-Site VPN failover** ("cost-effective backup" is the VPN's middle name)

> *"Encrypt the DX cross-connect at Layer 2 where supported"* → **MACsec**; *"require IPsec encryption over the path"* → **Site-to-Site VPN over DX**

> *"Must connect on-premises to AWS within days"* → **Site-to-Site VPN** (DX takes weeks–months; VPN takes hours)

> *"Remote employees' laptops need secure access to the VPC"* → **AWS Client VPN** (individual devices, not a site)

> *"One Direct Connect must reach VPCs in multiple regions"* → **Direct Connect Gateway** (one physical connection can reach multiple VGW-associated VPCs, or Transit Gateways through transit VIF; routing and allowed-prefix design still required)

> *"On-prem must reach AWS with no traffic on the public internet"* → **Direct Connect** (the only option that skips the internet entirely)

## Pocket card

| Keyword | Answer |
|---|---|
| Encrypted tunnel, quick, cheap | Site-to-Site VPN |
| VGW + CGW | Site-to-Site VPN components (AWS + customer side) |
| Consistent bandwidth, dedicated | Direct Connect |
| Setup in hours | VPN |
| Setup in weeks–months | Direct Connect |
| Encrypt DX link at supported locations | MACsec |
| End-to-end IPsec over DX | Site-to-Site VPN overlay |
| Cost-effective DX backup | Site-to-Site VPN |
| One DX → many VPCs/regions | Direct Connect Gateway plus VIF/associations/routes |
| Remote workers → VPC | Client VPN |
| Private VIF / Public VIF / Transit VIF | VPC / public services / Transit Gateway |

You now know how ONE office connects to AWS — next up, what happens when dozens of VPCs and offices all need to talk to each other without a wiring nightmare: Transit Gateway.




## Exam updates and authoritative references

- [Site-to-Site VPN tunnel bandwidth and requirements](https://docs.aws.amazon.com/vpn/latest/s2svpn/modify-vpn-connection-options.html): standard tunnels support up to 1.25 Gbps; large tunnels up to 5 Gbps and require Transit Gateway or Cloud WAN.
- [Direct Connect Gateway associations](https://docs.aws.amazon.com/directconnect/latest/UserGuide/direct-connect-gateways-intro.html), [VGW associations](https://docs.aws.amazon.com/directconnect/latest/UserGuide/virtualgateways.html), and [allowed-prefix behavior](https://docs.aws.amazon.com/directconnect/latest/UserGuide/allowed-to-prefixes.html): the gateway is not a VPC attachment and association models have constraints.
- [MACsec](https://docs.aws.amazon.com/directconnect/latest/UserGuide/MACsec.html): availability depends on dedicated connection speed and location.
- [Site-to-Site VPN tunnels](https://docs.aws.amazon.com/vpn/latest/s2svpn/VPNTunnels.html): each connection has two tunnels; both should be configured for resilient connectivity.
