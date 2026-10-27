# Section 33: Transit Gateway

## The idea

Remember VPC peering? It connects exactly **two** VPCs — a **1:1 cable** between two buildings. And it's **non-transitive**: if A peers with B and B peers with C, A still *cannot* reach C. Every pair needs its own cable.

Now do the math. Full connectivity between n VPCs needs **n(n-1)/2** peering connections. **10 VPCs = 45 peerings.** 25 VPCs = 300. Add on-premises links and you have a plate of spaghetti nobody can debug.

**Transit Gateway (TGW)** is the **airport hub**. Instead of every city flying direct to every other city, everyone flies through the hub. VPCs, Site-to-Site VPNs, and Direct Connect gateways can attach to a TGW; TGW route tables control which attachments can route to one another. This hub-and-spoke design enables transitive routing when the route tables and VPC subnet routes allow it.

## What you can attach

| Attachment | Note |
|---|---|
| **VPCs** | Thousands, one attachment each |
| **Site-to-Site VPN** | On-prem via internet |
| **Direct Connect gateway** | Through a transit VIF; DX is integrated with a TGW through a Direct Connect gateway |
| **Another TGW** | **TGW peering** for inter-Region or inter-account connectivity; peering routes are static and not transitive through a peer |
| **SD-WAN / virtual appliance** | **Transit Gateway Connect** attachment (GRE tunnels + BGP) over an underlying VPC or DX attachment |

- **Cross-account sharing**: share a TGW with other AWS accounts using **AWS RAM** (Resource Access Manager) — one hub for the whole organization.
- **Route table association vs. propagation matters.** Each attachment is associated with one TGW route table, which determines how traffic arriving from that attachment is routed. An attachment can propagate routes into multiple TGW route tables. Use separate route tables and controlled propagation/static routes to segment prod and dev; also configure the VPC subnet route tables to send traffic to TGW.
- **Multicast:** TGW supports IP multicast through a multicast domain and VPC attachments. Check supported AZs, instance types, and IGMP/static group membership requirements; the domain is not automatic just because a VPC is attached.
- **Appliance mode** on the inspection VPC attachment preserves flow symmetry by keeping both traffic directions on the same network interface/AZ for a flow. It does not create inspection routes; configure TGW and VPC routes as well. For reliable flow stickiness, use one TGW connected to that appliance VPC.

## Cost reality check

TGW charges **per attachment per hour + per GB processed**. VPC peering has **no hourly charge** (just data transfer). So:

- **2–3 VPCs** that just need to talk → **peering is still the right answer** (cheaper, simpler).
- **Many VPCs, on-prem connectivity, transitive routing** → TGW earns its keep.

TGW also supports **1:1 NAT** for selected overlapping-CIDR designs, but it requires explicit NAT rules and route planning and is not a general NAT Gateway replacement. If the need is only to expose one application/service without network-wide connectivity, **PrivateLink** is usually a tighter fit.

## TGW vs PrivateLink (quick recap)

- **TGW / peering = network marriage**: the whole networks join; everything routable can talk.
- **PrivateLink = service window**: expose ONE service through a small hatch; consumer sees only that endpoint, nothing else. "Expose one service to 100 customer VPCs, no network merge, overlapping CIDRs fine" → PrivateLink, not TGW.

## Question patterns

> *"25 VPCs and on-premises datacenter need centralized connectivity"* → **Transit Gateway** (hub-and-spoke kills the n(n-1)/2 mesh)

> *"VPC A peers with B, B peers with C, but A can't reach C"* → **Transit Gateway** (peering is non-transitive; TGW routes transitively)

> *"Prod VPCs must not communicate with dev VPCs, but all need on-prem access"* → **TGW with separate route tables per attachment** (segmentation at the hub)

> *"Application requires IP multicast"* → **Transit Gateway** (the only service that supports it)

> *"Just 2 VPCs need to communicate at lowest cost"* → **VPC peering** (free hourly, TGW would be overkill)

> *"Share the network hub across 50 AWS accounts"* → **TGW shared via AWS RAM**

> *"Connect hub networks across Regions"* → **TGW peering**; add routes on both sides (peering uses static TGW routes and does not provide transitive routing through a peer)

> *"All inter-VPC traffic must pass through a firewall appliance"* → **TGW with appliance mode** (symmetric flows through the inspection VPC; routes must steer both directions)

> *"Connect an SD-WAN appliance to a TGW with BGP over GRE"* → **Transit Gateway Connect**

> *"Overlapping VPC CIDRs must communicate through translation"* → Evaluate **TGW 1:1 NAT** with explicit translation routes, or application-level connectivity such as PrivateLink if only a service needs exposure.

## Pocket card

| Keyword | Answer |
|---|---|
| Many VPCs + on-prem, central hub | Transit Gateway |
| Transitive routing | TGW routes between attachments when both TGW and VPC routes permit |
| n(n-1)/2 peering explosion | Transit Gateway |
| Multicast | Transit Gateway (only one) |
| Isolate prod/dev at the hub | Association selects one TGW route table; propagation installs routes in tables |
| Cross-account TGW | Share via AWS RAM |
| Cross-Region hubs | TGW peering + static routes on both TGWs |
| DX into TGW | Transit VIF to Direct Connect Gateway, associated with TGW |
| SD-WAN / GRE + BGP appliance | Transit Gateway Connect |
| Overlapping CIDR translation | TGW 1:1 NAT (explicit rules/routes; narrow use case) |
| Only 2–3 VPCs, cheapest | VPC peering |
| Expose one service, no network merge | PrivateLink (not TGW) |

That's the plumbing done — next we zoom all the way out to how AWS wants you to *think* about architecture: the Well-Architected Framework.



## Exam updates and authoritative references

- [How Transit Gateway works](https://docs.aws.amazon.com/vpc/latest/tgw/how-transit-gateways-work.html): VPC subnet attachment/AZ requirements, route tables, propagated/static routes, ECMP and appliance mode behavior.
- [Transit Gateway attachments and route tables](https://docs.aws.amazon.com/vpc/latest/tgw/tgw-transit-gateways.html): an attachment has one route-table association; routes can propagate to multiple tables; peering uses static routes.
- [Transit Gateway 1:1 NAT](https://docs.aws.amazon.com/vpc/latest/tgw/tgw-nat-how-it-works.html): useful for some overlapping CIDR cases but requires explicit NAT/routing design.
- [Transit Gateway multicast domains](https://docs.aws.amazon.com/vpc/latest/tgw/multicast-domains-about.html): multicast requires a configured domain and associated VPC attachments.
