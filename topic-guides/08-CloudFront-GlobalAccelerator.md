# Section 8: CloudFront & Global Accelerator

## The idea

Here's the physics problem AWS can't wish away: **far away = slow**. Your app lives in us-east-1, your user sits in Singapore, and every request has to cross half the planet — hundreds of milliseconds of lag, packet loss on the choppy public internet, unhappy users.

AWS gives you **two opposite strategies** to fight distance, and the exam loves testing whether you can tell them apart:

1. **CloudFront: bring the CONTENT closer.** Cache copies of your files at edge locations and regional edge caches around the world. Think of a **bookstore chain**: instead of every customer flying to one warehouse, the chain stocks the popular books on the shelves of local stores. First customer waits for delivery (cache miss); everyone after grabs it off the shelf (cache hit).
2. **Global Accelerator: make the JOURNEY faster.** Nothing is cached, nothing is copied. Instead, the user's traffic **enters the AWS private backbone at the nearest edge location** and rides AWS's own fiber the rest of the way — a **private highway** instead of the congested public internet. Same warehouse, much better road.

```
CloudFront:            Global Accelerator:
User → edge (CACHED!)  User → nearest edge → AWS backbone → your app
       done.                   (in the path, no caching, every packet)
```

Content closer vs journey faster. Hold on to that, and most questions solve themselves.

## CloudFront (CDN — Content Delivery Network)

- **Origins** = where CloudFront fetches the real content: **S3 buckets, ALBs, or any HTTP server** (even outside AWS).
- **TTL (Time To Live)** = how long an edge keeps a cached copy. **Longer TTL → fewer trips to the origin → less origin load** ("reduce load on origin" = increase TTL / improve caching).
- **Invalidation** = force-expire cached content early (by path, or by cache tag when enabled). Charges depend on the monthly free allowance and current pricing; versioned filenames (`app-v2.js`) are a common way to serve changed assets without invalidating old paths. Cache-tag invalidation is a 2026 feature that must be enabled on the distribution and requires the origin to return configured tags; it invalidates all cached variants carrying that tag.
- **CloudFront also accelerates DYNAMIC content** — even uncacheable requests benefit from riding AWS's network from the edge to the origin. Don't dismiss CloudFront just because the content isn't static.
- **Cache policy vs origin request policy:** the cache policy controls what varies the cache key (headers, cookies, query strings); the origin request policy forwards additional viewer values to the origin without adding them to the cache key. Include only values needed for correct content variation in the cache key, or you can reduce cache hits or serve the wrong variant.

**Locking the bucket: OAC.** If users can hit your S3 bucket directly, they bypass CloudFront (and your caching, and your paywall). **OAC (Origin Access Control)** with a regular S3 bucket origin lets you keep the bucket private and grant the selected CloudFront distribution access. OAC does **not** work with an S3 static website endpoint; website endpoints are configured as custom origins and cannot use OAC/OAI.

**THE trap:** *"S3 content must be accessible ONLY via CloudFront"* → **OAC**. You'll see **OAI (Origin Access Identity)** as a distractor — it is the legacy mechanism; OAC is preferred for regular S3 bucket origins. Neither works with an S3 website endpoint.

**Private VPC origins:** CloudFront can serve an application from an ALB, NLB, or EC2 instance in a VPC private subnet using a **VPC origin**. This lets CloudFront be the public entry point while the origin has no public access. A VPC origin is different from OAC: OAC is for private S3 bucket origins; VPC origins are for supported private compute/load-balancer origins.

**Edge code and web filtering:** Use **CloudFront Functions** for lightweight, fast viewer request/response changes such as URL rewrites or header manipulation; they do not run at origin events and have no network or request-body access. Use **Lambda@Edge** when logic needs origin request/response events, network access, or request-body access. **AWS WAF** can protect CloudFront distributions as well as ALBs.
**Paid/private content:**

| Mechanism | Scope | Signal |
|---|---|---|
| **Signed URL** | **ONE file** | "give a customer access to a single video/file" |
| **Signed Cookies** | **MANY files** | "subscribers can access the whole premium library" |

**Geo Restriction** = allow-list or block-list entire **countries** at the edge. Signal: *"licensing agreements"*, *"block users from country X"*.

**THE trap:** *"custom SSL certificate for a CloudFront distribution"* → the ACM certificate **must be in us-east-1**, no matter where anything else lives. Free exam point.

**Field-level encryption** encrypts up to 10 selected fields in viewer **POST** requests at the edge using a public key. The fields remain encrypted through the origin path; only components with the matching private key can decrypt them.

## Global Accelerator

- Gives you **2 static anycast IP addresses** — the same two IPs work worldwide, and they **never change**. Anycast means internet routing directs each user to an AWS edge that announces those IPs, typically a nearby edge. **Static IPs = usually the whitelisting answer**: Global Accelerator provides a global entry point with two static IPv4 anycast IPs by default (four addresses for dual-stack). CloudFront does not provide fixed IPs by default, but now supports Anycast Static IP lists using a specific BYOIP/IPAM setup and all-edge-locations price class; recognize this as a specialized CloudFront option when the scenario explicitly asks for CloudFront plus existing owned IP space.
- Handles **ANY TCP or UDP traffic** — not just HTTP. Signal words: **gaming (UDP!), VoIP, IoT, MQTT**.
- **No caching, ever.** GA is a road, not a warehouse.
- **Health-based failover for new connections**: a standard accelerator continuously checks endpoint health and directs new connections to healthy endpoints after it detects a failure. Health checks commonly run every 10 or 30 seconds, so this is not instant or a guaranteed 30-second recovery. Existing connections are not moved, and if no endpoints are healthy, GA fails open and sends traffic to endpoints. Custom routing accelerators do not perform health checks or failover. Static IPs avoid changing DNS answers, but do not remove health-detection or connection-recovery time.

## THE comparison table

| | **CloudFront** | **Global Accelerator** |
|---|---|---|
| Strategy | Content closer (cache) | Journey faster (backbone) |
| Protocol | HTTP/HTTPS | **Any TCP/UDP** |
| Caching | **Yes** — that's the point | **No** — never |
| Static IPs | Not by default; specialized Anycast Static IP list requires BYOIP/IPAM and all-edge-locations price class | **Yes — 2 static IPv4 anycast IPs by default (4 for dual-stack)** |
| Failover | Origin groups retry GET/HEAD/OPTIONS requests on configured status codes (not POST/PUT) | **In-path health-based routing for new connections; timing depends on health detection** |
| Use cases | Websites, video, HTTP APIs, downloads | TCP/UDP apps, whitelisting, multi-region health-based routing |

## The three-way direction trap

The exam loves this triangle — read the **direction and protocol** of the traffic:

```
Global users DOWNLOAD/view content (HTTP)   → CloudFront
Global users UPLOAD to an S3 bucket         → S3 Transfer Acceleration
Global users use a TCP/UDP app (non-HTTP)   → Global Accelerator
```

(S3 Transfer Acceleration uses the same edge network, but for **uploads into S3** — "users worldwide upload large files to a central bucket" is its exact sentence.)

### Two easy-to-miss CloudFront features (practice-test lessons)

- **Origin group** = a **primary + secondary origin** pair: when the primary returns a configured status code, CloudFront retries the same `GET`, `HEAD`, or `OPTIONS` request against the secondary. `POST` and `PUT` do not fail over. This is the answer to "configure CloudFront for high availability / origin failover" when these request-method limits fit. (Geo restriction next to it is the false twin — that's country blocking, not HA.)
- **Price class** = which **edge locations** your distribution uses (all = best latency, fewer = cheaper). It's a **cost dial** — it has nothing to do with routing to origins. "Reduce CloudFront costs, tolerate higher latency in some regions" → price class.

## Current AWS references

- [CloudFront VPC origins](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-vpc-origins.html)
- [CloudFront origin failover limits](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/high_availability_origin_failover.html)
- [CloudFront Anycast Static IP lists](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/bring-your-own-ip-address-using-ipam.html)
- [Cache and origin request policies](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/controlling-origin-requests.html)
- [Cache-tag invalidation](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/invalidation-by-tags.html)
- [CloudFront Functions and Lambda@Edge](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/edge-functions-choosing.html)
- [AWS WAF with CloudFront](https://docs.aws.amazon.com/waf/latest/developerguide/cloudfront-features.html)
## Question patterns

> *"Serve a static website to users worldwide with low latency; the S3 bucket must not be publicly accessible"* → **CloudFront + regular S3 bucket origin + OAC** (cache at edges and restrict bucket access to the distribution; do not use the S3 website endpoint if OAC is required).

> *"Publish an app through CloudFront while keeping its ALB in private subnets"* → **CloudFront VPC origin** (OAC is for S3 bucket origins; VPC origins support private ALB/NLB/EC2 origins).

> *"Paying subscribers should stream any video in the premium catalog"* → **Signed Cookies** (MANY files = cookies; ONE file = signed URL).

> *"Send a customer a link to download a single report"* → **Signed URL** (one file, one URL).

> *"Multiplayer game over UDP has high latency for global players"* → **Global Accelerator** (UDP rules out CloudFront instantly).

> *"Enterprise clients' firewalls require a small set of FIXED IP addresses to whitelist for a global application"* → usually **Global Accelerator** (2 static IPv4 anycast IPs by default; 4 for dual-stack). If the requirement is specifically a CloudFront distribution and the organization can use BYOIP/IPAM with the required all-edge-locations price class, CloudFront Anycast Static IP lists are also an option.

> *"Multi-region app needs failover in seconds, without waiting for DNS caches"* → **Global Accelerator standard accelerator** (in-path health checks; new connections use the same static IPs before and after; failover is not instantaneous).

> *"Licensing forbids streaming the content in certain countries"* → **CloudFront Geo Restriction** (country-level allow/block based on IP geolocation; not a precise residency or compliance control).

> *"Reduce the load on the origin server behind CloudFront"* → **Increase TTL / improve cache hit ratio** (more hits at the edge = fewer origin fetches).

> *"Users around the world upload large files into one S3 bucket, uploads are slow"* → **S3 Transfer Acceleration** (UPLOAD direction — not CloudFront; bucket must have Transfer Acceleration enabled).

> *"Attach a custom domain certificate to a CloudFront distribution"* → **ACM certificate in us-east-1** (always, regardless of your app's region).

## Pocket card

| Keyword in question | Answer |
|---|---|
| global static content, low latency | **CloudFront** |
| "S3 only via CloudFront", private bucket | **OAC** for a regular S3 bucket origin (OAI = legacy; neither supports S3 website endpoint origins) |
| CloudFront serves a private ALB/NLB/EC2 origin | **VPC origin** in a private subnet |
| Rewrite URLs / lightweight viewer request logic | CloudFront Functions |
| Broader edge logic / origin request event | Lambda@Edge |
| Vary cache by cookies, headers, query | Cache policy defines cache key; origin request policy forwards extra values |
| Block malicious HTTP requests at edge | AWS WAF on CloudFront |
| one paid file | **Signed URL** |
| whole paid library | **Signed Cookies** |
| block/allow countries | **Geo Restriction** |
| CloudFront custom cert | **ACM in us-east-1** |
| encrypt selected POST fields end-to-end | Field-level encryption (up to 10 fields) |
| reduce origin load | Longer TTL / better caching |
| force-refresh cached files | Invalidation by path or (enabled) cache tag |
| UDP / gaming / VoIP / non-HTTP | **Global Accelerator** |
| fixed IPs for whitelisting | **Global Accelerator** (2 IPv4 / 4 dual-stack by default); CloudFront Anycast Static IP list is a specialized BYOIP/IPAM option |
| static IPs and health-based failover without DNS record updates | **Global Accelerator** (new connections; health detection takes time) |
| global UPLOADS to S3 | **S3 Transfer Acceleration** |

Both services help users reach content or applications efficiently. Section 9 covers relational databases with RDS and Aurora.


