# Section 25: Storage Gateway, DataSync & Transfer Family

## The idea

Here's the hybrid-storage problem: your on-prem servers speak the old languages — **NFS and SMB file shares** (network drives), **iSCSI block volumes** (raw disks over the network), **tape backups**. Meanwhile the cheap, infinite storage lives in AWS. The servers can't be rewritten overnight, so you need cloud storage that **looks local** to them.

The analogy: your office has a cramped filing room, and you've rented an infinite warehouse across town (S3). Three different companies help you use it:

- **Storage Gateway** = a **magic filing cabinet** installed in your office. It looks and behaves like a normal cabinet, but its drawers secretly extend into the warehouse — frequently used folders stay in the drawer (**local cache**), everything else lives across town. This is an **ongoing bridge** for continued hybrid access.
- **DataSync** = a **professional moving company**. It transfers files one time or on a schedule and can preserve supported metadata when configured; what carries over depends on the source and destination.
- **Transfer Family** = a **staffed loading dock** on the warehouse itself, so outside partners can keep delivering packages the old way (**SFTP**) while everything lands directly in S3.

Jargon check: **NFS** (Network File System, the Linux share protocol), **SMB** (Server Message Block, the Windows share protocol), **iSCSI** (block storage — raw disk — over the network), **SFTP/FTPS/FTP** (classic file-transfer protocols).

### Storage Gateway — the ongoing hybrid bridge

Deployed as a **VM (or hardware appliance) on-premises**, backed by cloud storage, with a **local cache** for low-latency access to hot data. Four flavors — the exam tests which flavor fits:

| Type | Protocol | Backed by | The exam phrase |
|---|---|---|---|
| **S3 File Gateway** | NFS / SMB | **S3** (real objects!) | *"Replace the NAS; files in S3; keep local file access"* |
| **FSx File Gateway** | SMB | **FSx for Windows** | Legacy option for existing customers only; no longer available to new customers since Oct. 28, 2024 |
| **Volume Gateway — Cached** | iSCSI | **Primary data in S3**, hot cache local | *"Expand on-prem storage capacity"* — the disk is bigger than your building |
| **Volume Gateway — Stored** | iSCSI | **Primary data LOCAL**, async **snapshots to S3** | *"Low-latency access to the ENTIRE dataset"* + cloud backup / DR |
| **Tape Gateway** | iSCSI VTL | S3 → **Glacier** | *"Replace physical tape backup infrastructure"* — near-verbatim question |

```
 Volume Gateway, the two minds:

 CACHED: cloud is primary          STORED: local is primary
 ┌──────────┐                      ┌──────────────┐
 │ S3 (ALL) │◀── everything        │ Local (ALL)  │◀── everything
 └────▲─────┘                      └──────┬───────┘
      │ hot cache                         │ async snapshots
 ┌────┴─────┐                      ┌──────▼───────┐
 │local cache│  → grow capacity    │  S3 (backup) │  → DR, full-speed local
 └──────────┘                      └──────────────┘
```

**Memory hook:** Cached = **capacity** (cloud holds it all); Stored = **speed + safety** (local holds it all, cloud holds the backup).

THE trap: *"low-latency access to the FULL dataset"* → **Stored**, not Cached — a cache only keeps the hot slice; if latency must be low for *everything*, everything must live locally.

Also worth a point: **Tape Gateway** presents a **Virtual Tape Library (VTL)** so existing backup software (Veeam, NetBackup) keeps working unchanged — the tapes are just... S3 and Glacier now. Any scenario with the word **"tape"** ends at Tape Gateway.

### DataSync — the moving company

**AWS DataSync** is the **migration / scheduled-transfer engine**: one-time or scheduled transfers from on-prem **NFS/SMB** into **S3, EFS, or FSx**. On-prem NFS/SMB transfers generally use an **agent** near the storage. Many AWS-to-AWS transfers are agentless, but exact requirements depend on account, Region, endpoints, task mode, and storage type. DataSync can throttle bandwidth and copy supported metadata, but what it preserves depends on source and destination: POSIX permissions can be stored as S3 object metadata for supported file-to-S3 transfers; SMB/NTFS ACLs are supported only for compatible SMB-to-SMB destinations such as FSx for Windows, with the right permissions configured. DataSync also transfers between many AWS storage services without an agent when supported; cross-account and service-specific cases can differ. Choose task mode when creating the task: **Basic mode** supports all supported location combinations but has dataset quotas and sequential preparation/transfer/verification; **Enhanced mode** parallelizes work, supports virtually unlimited objects, and is available only for selected pairs (including S3/EFS/FSx for Lustre/FSx for OpenZFS, and selected on-prem NFS/SMB/HDFS and cloud-object transfers). Enhanced mode does not support every FSx type; for example, FSx for Windows File Server requires Basic mode. You cannot change task mode after task creation.

**THE distinction of this whole section:**

- **DataSync = MOVE the data** (one-time migration or scheduled copy — the truck leaves).
- **Storage Gateway = ongoing hybrid ACCESS** (the bridge stays; on-prem apps keep reading/writing after — or instead of — migrating).

THE trap: *"migrate 50 TB from on-prem NAS to S3, preserving permissions"* offers "S3 File Gateway" as a shiny wrong answer. A gateway is for *continuing access*, not bulk moves — a **migration** is **DataSync**; configure metadata options based on the source and destination. Flip side: *"keep using on-prem apps against files that must live in S3"* → gateway, not DataSync.

### Transfer Family — the managed SFTP dock

**AWS Transfer Family** is a managed file-transfer service for **SFTP, FTPS, FTP, and AS2**, with S3 or EFS storage for supported protocols; **AS2 uses S3**. Browser-based transfer is also supported. Endpoint choice matters: a public endpoint supports SFTP; VPC internet-facing supports SFTP/FTPS/AS2; VPC internal supports SFTP/FTP/FTPS/AS2. The legacy `VPC_ENDPOINT` endpoint type is deprecated for new servers. Public endpoints do not provide static IP attachment or source-IP allow lists; VPC endpoints allow network controls, and internet-facing VPC endpoints can use Elastic IPs. Use it when partners must keep an established transfer workflow; AS2 is the signal for structured B2B exchange. FTP is unencrypted; prefer SFTP or FTPS when security is required.

**S3 File Gateway detail:** clients see an NFS/SMB file share, but the backing data is S3 objects. Gateway writes are cached locally and uploaded asynchronously; reads use local cache and fetch misses from S3. If applications or users change bucket objects directly, outside the gateway workflow, refresh the gateway object inventory before expecting those changes to appear in the share. Cache refresh updates inventory; it does not prefetch the file contents into local cache.

## One pointer

Everything above assumes a network path. If the scenario is **offline, or the data is so huge the network math doesn't work** (weeks of transfer time, remote sites, limited bandwidth), that's the **Snow Family** — Section 27's story.

## Question patterns

> *"Company wants to eliminate its physical tape backup infrastructure but keep existing backup software"* → **Tape Gateway** (virtual tape library → S3/Glacier; software sees tapes).

> *"Replace an aging NAS; store files in S3 but keep low-latency local access over SMB/NFS"* → **S3 File Gateway** (cloud-backed share with local cache).

> *"Migrate 50 TB from an on-prem NAS to S3, preserving supported POSIX metadata"* → **DataSync** (file-to-S3 can preserve selected POSIX permissions/ownership as object metadata). If preserving Windows ACLs is required, use a compatible SMB destination such as FSx for Windows and configure DataSync ACL-copy options; S3 does not preserve NTFS ACLs.

> *"Business partners upload files via SFTP and cannot change their workflow; files must land in S3"* → **Transfer Family** (managed SFTP endpoint).

> *"On-prem app needs low-latency access to the ENTIRE dataset, with backups to AWS for DR"* → **Volume Gateway — Stored** (full data local, async snapshots to S3).

> *"On-prem storage is running out of space; extend capacity while keeping frequently used data fast"* → **Volume Gateway — Cached** (primary in S3, hot cache local).

> *"Copy files nightly from on-prem SMB shares to EFS, with bandwidth throttling"* → **DataSync** (scheduled transfers + throttling are its signature features).

> *"Existing FSx File Gateway customer needs low-latency on-prem access to FSx for Windows shares"* → **FSx File Gateway** (legacy; unavailable to new customers). New deployments generally access FSx directly over private connectivity.

> *"Transfer data between S3 and EFS in the same AWS account"* → **DataSync** (agentless; check account/Region/mode requirements for other combinations).

## Pocket card

| Keyword | Answer |
|---|---|
| Replace tape backups | Tape Gateway (VTL → S3/Glacier) |
| NAS replacement, files in S3, local access | S3 File Gateway |
| SMB cache for FSx Windows | FSx File Gateway (existing customers only; unavailable to new customers since Oct. 28, 2024) |
| Extend on-prem capacity, primary in cloud | Volume Gateway — Cached |
| Full dataset local + snapshots to cloud | Volume Gateway — Stored |
| Migrate / scheduled sync | DataSync; metadata preservation depends on source/destination and task options |
| Bandwidth throttling, on-prem agent | DataSync |
| AWS storage-service transfers | DataSync; many same-account transfers are agentless |
| Partner file transfer via SFTP/FTPS/FTP, or B2B AS2 | Transfer Family (AS2 uses S3) |
| Ongoing hybrid access vs. one-time move | Storage Gateway vs. DataSync |
| Offline / massive data, no bandwidth | Snow Family (Section 27) |

That's the online bridge to the cloud sorted — when the pipe is too small for the payload, you put the data on a truck, and that's where the Snow Family rolls in.


## Exam updates and authoritative references

- Storage Gateway [product types](https://docs.aws.amazon.com/storagegateway/latest/userguide/WhatIsStorageGateway.html) and [FSx File Gateway availability notice](https://docs.aws.amazon.com/storagegateway/latest/vgw/DocumentHistory.html): FSx File Gateway is unavailable to new customers; existing customers may continue using it.
- [S3 File Gateway cache refresh](https://docs.aws.amazon.com/filegateway/latest/files3/refresh-cache.html): refresh is for objects modified outside the gateway workflow; it updates inventory rather than warming file contents.
- DataSync [task modes](https://docs.aws.amazon.com/datasync/latest/userguide/choosing-task-mode.html), [agent requirements](https://docs.aws.amazon.com/datasync/latest/userguide/do-i-need-datasync-agent.html), and [supported transfer matrix](https://docs.aws.amazon.com/datasync/latest/userguide/working-with-locations.html): check mode, account/Region, and storage-type compatibility.
- Transfer Family [service overview](https://docs.aws.amazon.com/transfer/latest/userguide/) and [server endpoint matrix](https://docs.aws.amazon.com/transfer/latest/userguide/sftp-for-transfer-family.html): protocol availability depends on endpoint type.
