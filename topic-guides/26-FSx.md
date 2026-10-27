# Section 26: FSx Family

## The idea

You already know EFS: the generic, elastic, shared filesystem for Linux. But some workloads don't want "generic" — they were born and raised on a *specific* filesystem technology, and they refuse to run on anything else. A .NET app expects Windows file shares. A supercomputing cluster expects Lustre. A company that spent ten years on NetApp hardware expects NetApp.

FSx is AWS's answer: **fully managed versions of famous third-party filesystems**. Think of it like a food court. EFS is the everyday cafeteria — fine for everyone eating plain Linux food. FSx is the row of specialty restaurants next to it: one only serves Windows, one only serves high-performance computing, one only serves NetApp loyalists, one only serves ZFS fans. You don't pick a restaurant by taste — you pick it because **the exam question names the technology**, and you match the name.

**Key vocab spelled out:** SMB = Server Message Block (the Windows file-sharing protocol). NFS = Network File System (the Linux one). HPC = High-Performance Computing. NTFS = the Windows filesystem format.

## The four specialists

| FSx flavor | Trigger words | What it is |
|---|---|---|
| **FSx for Windows File Server** | Windows, SMB, NTFS, Active Directory, .NET, "user home directories" | Managed Windows file share |
| **FSx for Lustre** | HPC, ML training, video rendering, financial simulation, "process S3 data fast" | Parallel filesystem, hundreds of GB/s throughput |
| **FSx for NetApp ONTAP** | NetApp, SnapMirror, multi-protocol | Managed NetApp; supports NFS, SMB, iSCSI, and (on eligible systems) NVMe/TCP |
| **FSx for OpenZFS** | ZFS, "Linux NFS file server migration" | Managed ZFS with snapshots/clones |

### FSx for Windows File Server
- Native **SMB protocol and NTFS**, integrates with **Active Directory** (both AWS Managed AD and your on-prem AD).
- Choose **Multi-AZ** for automatic failover across two AZs; Single-AZ is a lower-cost option and is not AZ-resilient. Both deployment and storage type choices affect availability, performance, and cost. Supports AWS Managed Microsoft AD or self-managed AD; selecting the directory does not remove network, DNS, and security-group prerequisites.
- THE trap: **EFS is Linux-only — it cannot serve Windows/SMB clients.** The moment you see "Windows," EFS is eliminated.

### FSx for Lustre
- "Lustre" = Linux + cluster. Built for **massively parallel access**: machine learning training, video rendering farms, genomics, financial modeling. Scales to **hundreds of GB/s** and millions of IOPS.
- **S3 integration uses a data repository association (DRA)** on supported SSD/HDD deployments. Intelligent-Tiering does not support linking S3 data repositories. FSx for Lustre imports S3 object metadata into the file namespace, then loads file content on first access (or by preloading). Optional automatic import tracks selected S3 changes; export tasks or automatic export can send file changes back. This is a linked filesystem view/cache workflow, not a general-purpose direct S3 mount. Check association support and sync behavior in the question.
- Two deployment types:

| Type | Use | Durability |
|---|---|---|
| **Scratch** | Temporary processing; Scratch 2 is the current scratch generation | No data replication; data might not persist after a file-server failure |
| **Persistent** | Longer-term workloads; Persistent 2 is the latest generation | SSD/HDD data is replicated within its AZ; Intelligent-Tiering data is replicated across AZs |

### FSx for NetApp ONTAP
- The migration landing pad for on-prem **NetApp** appliances. Supports **SnapMirror** replication, so you can mirror on-prem NetApp straight into AWS.
- **Multi-protocol**: supports NFS, SMB, and iSCSI; eligible second-generation systems also support NVMe/TCP. Concurrent NFS and SMB access to the same volume is supported. This is the clearest FSx choice when a question requires shared cross-platform protocol access.

### FSx for OpenZFS
- For migrating **ZFS-based** or generic NFS Linux file servers, with ZFS goodies: instant **snapshots and clones**, low-latency performance. Current deployment options include Multi-AZ (HA), Single-AZ (HA), and Single-AZ (non-HA); check availability requirements instead of assuming every FSx family has the same deployment choices.

**Availability trap:** FSx for Lustre Persistent SSD/HDD replicates within one AZ; Persistent Intelligent-Tiering replicates across AZs. “Persistent” alone does not mean Multi-AZ. For Windows and ONTAP, explicitly select a Multi-AZ deployment for AZ failover.

**The decision algorithm:** scan the question for a named technology. Windows/SMB/AD → FSx for Windows. HPC or S3-as-a-filesystem → Lustre. NetApp → ONTAP. ZFS → OpenZFS. No named tech, just "shared storage for Linux EC2 instances" → plain EFS.

## Question patterns

> *"Windows applications need shared storage with Active Directory authentication"* → **FSx for Windows File Server** (SMB + AD = Windows FSx; EFS can't do Windows)

> *"ML training job needs high-throughput access to a dataset stored in S3"* → **FSx for Lustre** (only Lustre mounts S3 as a filesystem at HPC speed)

> *"Migrate on-premises NetApp storage to AWS with minimal changes"* → **FSx for NetApp ONTAP** (the word "NetApp" is the whole answer)

> *"Short-term, cost-optimized high-performance storage for a batch processing job"* → **FSx for Lustre Scratch** (temporary + cheap + no replication = Scratch)

> *"File share accessed by both Linux (NFS) and Windows (SMB) clients"* → **FSx for NetApp ONTAP** (the only multi-protocol option)

> *".NET application storing user home directories, must survive AZ failure"* → **FSx for Windows, Multi-AZ** (Windows workload + HA = Multi-AZ Windows FSx)

> *"Replace an on-prem ZFS file server serving NFS to Linux clients"* → **FSx for OpenZFS** (ZFS named → OpenZFS)

## Pocket card

| Keyword | Answer |
|---|---|
| Windows / SMB / NTFS / AD / .NET | FSx for Windows File Server |
| HPC / ML training / rendering / GB/s | FSx for Lustre |
| Process S3 data with a high-performance parallel filesystem | FSx for Lustre (DRA; metadata import, lazy content load, and configured export) |
| Temporary + cheapest Lustre | Scratch deployment |
| Long-term Lustre | Persistent deployment (replication scope depends on storage class) |
| NetApp / SnapMirror | FSx for NetApp ONTAP |
| NFS + SMB + iSCSI together | FSx for NetApp ONTAP |
| NVMe/TCP block access | FSx for ONTAP (eligible second-generation systems) |
| ZFS | FSx for OpenZFS |
| Plain Linux shared storage | EFS (not FSx at all) |

FSx moves files at specialty speed — but when the data is too big to move over a wire at all, you put it on a truck, which is exactly where the Snow Family comes in.





## Exam updates and authoritative references

- [FSx for Windows availability and deployment types](https://docs.aws.amazon.com/fsx/latest/WindowsGuide/high-availability-multiAZ.html): Multi-AZ uses active/standby file servers across two AZs; Single-AZ is not AZ failover.
- [FSx for Lustre deployment and storage classes](https://docs.aws.amazon.com/fsx/latest/LustreGuide/using-fsx-lustre.html) and [S3 linking requirements](https://docs.aws.amazon.com/fsx/latest/LustreGuide/create-dra-linked-data-repo.html): deployment type and storage class are separate choices; DRA support varies by class.
- [FSx for ONTAP deployment options](https://docs.aws.amazon.com/fsx/latest/ONTAPGuide/high-availability-AZ.html) and [NVMe/TCP support](https://docs.aws.amazon.com/fsx/latest/ONTAPGuide/provision-nvme-linux.html): ONTAP generations and HA pair count constrain features.
- [FSx for OpenZFS deployment options](https://docs.aws.amazon.com/fsx/latest/OpenZFSGuide/what-is-fsx.html): supports Multi-AZ HA and two Single-AZ choices.
