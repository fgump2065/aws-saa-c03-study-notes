# Section 24: Directory Services

## The idea

First, what *is* Active Directory? If you've never worked in a Windows shop: **Active Directory (AD)** is Microsoft's on-premises system that acts as the **corporate phonebook plus the master keyring**. It stores every **user, computer, and group** in the company, and when Alice logs into her laptop, AD is what checks her password and decides which shared drives and printers she can use. Users log into a **domain** (like `corp.example.com`), and nearly every large enterprise on Earth runs it. Related jargon: **LDAP** is the standard protocol for talking to directories like AD; **domain join** means enrolling a machine into the AD domain so it obeys its rules.

Now the cloud problem: your company moves workloads to AWS, but the phonebook still lives in the on-prem server room. **FSx for Windows File Server, WorkSpaces Personal, and RDS for SQL Server Windows Authentication** commonly integrate with a directory. WorkSpaces Pools can also use SAML 2.0 with Active Directory configuration optional. AWS gives you **four directory patterns** to distinguish: AWS Managed Microsoft AD Standard/Enterprise, AWS Managed Microsoft AD Hybrid Edition, AD Connector, and Simple AD. The exam tests which pattern fits the identity and workload requirements.

The analogy: your on-prem AD is the head office's filing room.
- **AWS Managed Microsoft AD Standard/Enterprise** = build a **new full branch-office filing room** in AWS, and optionally connect it to head office with an AD trust.
- **AWS Managed Microsoft AD Hybrid Edition** = add AWS-managed domain controllers to the **same existing AD domain**, with directory replication and no new trust.
- **AD Connector** = install only a **phone line**: every lookup rings head office; nothing is stored in the branch.
- **Simple AD** = a **budget Samba-based AD-compatible directory** for supported basic workloads. As of **July 30, 2026, it is closed to new customers**; existing customers retain functionality.

### The directory patterns (the table to memorize)

| | **Managed Microsoft AD Standard/Enterprise** | **Managed Microsoft AD Hybrid Edition** | **AD Connector** | **Simple AD** |
|---|---|---|---|
| What it really is | A **new Microsoft AD domain/resource forest** managed in AWS | AWS-managed domain controllers extend your **existing AD domain** into AWS | A **proxy** that redirects directory requests | Standalone **Samba-based** AD-compatible directory |
| Directory data in AWS? | Yes; AWS hosts this new domain | Yes; existing domain data replicates to AWS domain controllers | **No directory data cached** | Yes; directory hosted in AWS |
| Works with existing/on-prem AD? | Optional **one-way or two-way trust**; trust does not copy identities | Extends the same domain; replication, **no separate trust** | Redirects requests to existing AD; requires reliable connectivity | **No trust**; standalone only |
| MFA support | RADIUS for supported AWS application sign-ins; not EC2 Windows logon | Confirm Hybrid Edition and app-specific support; not EC2 Windows logon | RADIUS for supported AWS application sign-ins; not EC2 Windows logon | **No MFA** |
| Best for | New AWS-hosted AD domain, directory-aware workloads, trust-based hybrid, supported RDS/FSx integrations; Enterprise adds multi-Region replication | Same existing AD domain in one AWS Region with AWS-managed DCs and no trust setup | Keep directory data on-prem for compatible AWS services | Legacy/basic Samba-compatible workloads; small 500 or large 5,000 users; generally unavailable to new customers |

Jargon check: a **trust relationship** links two AD domains or forests. It can be **one-way or two-way**; direction determines which domain trusts the other. Trust does not copy or synchronize users, and resource permissions still determine access.

```
 Managed AD Standard/Enterprise   Managed AD Hybrid          AD Connector           Simple AD
 ┌───────────────────┐       ┌───────────────────┐     ┌──────────────┐     ┌──────────────┐
 │ New AD domain in  │◀trust▶│ Same domain; AWS   │     │ proxy to     │     │ standalone   │
 │ AWS; users stored │       │ DCs + replication │     │ existing AD  │     │ Samba clone  │
 └───────────────────┘       └───────────────────┘     └──────────────┘     └──────────────┘
    optional trust              no trust needed          no cache              no trust/MFA
```

### How the exam distinguishes them

- **Managed Microsoft AD Standard/Enterprise** is the answer for a **new Microsoft AD domain in AWS**, directory-aware workloads, a resource forest with a trust, and supported RDS/FSx integrations. Standard supports about 30,000 directory objects; Enterprise about 500,000 and supports multi-Region replication. Hybrid Edition currently provides a same-domain extension in one Region. Trust preserves separate identity directories; it does not copy users. Phrase to spot: *"new full AD domain in AWS"* or *"separate AWS resource forest with trust"*.
- **Managed Microsoft AD Hybrid Edition** is the answer when you need AWS-managed domain controllers in the **same existing AD domain**, with directory replication and no separate trust to configure. It requires a successful readiness assessment and network connectivity to the existing domain controllers.
- **AD Connector** is the answer when compatible AWS services should authenticate against an **existing on-prem AD without caching directory data in AWS**. It requires reliable network connectivity; if that connection fails, directory authentication fails. An EC2 instance joined through AD Connector communicates directly with the domain controllers after joining, bypassing the Connector for its normal domain traffic.
- **Simple AD** is a legacy answer for existing customers who need a low-scale, low-cost Samba-compatible directory. It does not support trust, MFA, FSx for Windows, or RDS SQL Server; it is generally not available to new customers since July 30, 2026, with a documented WorkSpaces Personal Quick Setup exception.

THE trap: *"connect Simple AD to on-prem AD with a trust"* → **can't**. Simple AD supports **no trust and no MFA** — the moment either word appears, Simple AD is eliminated.

THE trap: *"AD Connector as a standalone directory"* → also can't. A phone line with no head office on the other end connects to nothing — **AD Connector requires an existing on-prem AD**.

### The common pairing pattern

FSx for Windows + existing on-prem AD → use **Hybrid Edition**, a supported **Managed Microsoft AD** directory with a trust, or join FSx directly to self-managed AD; **AD Connector and Simple AD are not supported for FSx**. RDS SQL Server Windows Authentication supports **AWS Managed Microsoft AD or self-managed AD**, but not AD Connector. WorkSpaces Personal uses Directory Service directories; WorkSpaces Pools can also use SAML 2.0 with AD configuration optional.

**Memory hook:** **Managed AD Standard/Enterprise = new AWS domain and optional trust; Hybrid Edition = same existing domain with AWS-managed DCs; Connector = no-cache proxy; Simple AD = legacy Samba directory.**

## Question patterns

> *"Deploy FSx for Windows File Server with existing on-prem identities"* → join FSx directly to self-managed AD, use **Managed Microsoft AD Hybrid Edition**, or use **Managed Microsoft AD Standard/Enterprise with a trust**. FSx does not support AD Connector or Simple AD.

> *"Keep directory data authoritative on-prem and do not cache it in AWS"* → **AD Connector** (proxy only). Hybrid Edition instead replicates the existing domain to AWS-managed domain controllers.

> *"Existing Simple AD customer needs a low-scale, Samba-compatible directory for a supported application"* → **Simple AD** (small: up to 500 users; large: up to 5,000). It is no longer generally open to new customers; WorkSpaces Personal Quick Setup has a documented exception.

> *"EC2 Windows instances must join an existing on-prem domain without caching directory data in AWS"* → **AD Connector** can assist with domain join; after joining, the instance contacts on-prem domain controllers directly. Alternatively, directly join through network connectivity. RADIUS MFA for supported AWS application sign-ins does not add MFA to Windows EC2 logon.

> *"Establish a two-way trust between a new AWS AD domain and on-prem AD"* → **Managed Microsoft AD Standard/Enterprise**. For the same existing domain extended into AWS without a trust, consider **Hybrid Edition**.

> *"RDS for SQL Server with Windows Authentication for corporate users"* → **AWS Managed Microsoft AD** (add a trust for on-prem identities) or a supported self-managed AD integration. **AD Connector is not supported** for RDS SQL Server Windows Authentication.

> *"WorkSpaces Personal users authenticate against on-prem AD without caching directory data in AWS"* → **AD Connector** (pass-through; optional RADIUS MFA for supported sign-in flows). For WorkSpaces Pools, check SAML 2.0 and optional AD configuration.


## Pocket card

| Keyword | Answer |
|---|---|
| New full AD domain in AWS | Managed Microsoft AD Standard/Enterprise |
| Extend same AD domain to AWS with AWS-managed DCs, no trust | Managed Microsoft AD Hybrid Edition (assessment + connectivity required) |
| Trust between separate AWS/on-prem AD forests | Managed Microsoft AD Standard/Enterprise (trust; identities remain separate) |
| RDS SQL Server Windows Authentication | AWS Managed Microsoft AD or supported self-managed AD; not AD Connector |
| FSx for Windows | Managed Microsoft AD (Standard/Enterprise/Hybrid) or direct self-managed AD; not AD Connector/Simple AD |
| EC2 domain join to existing AD, no cloud directory copy | AD Connector |
| RADIUS MFA for supported AWS application sign-in | Managed Microsoft AD or AD Connector where supported; verify Hybrid Edition/app support; not EC2 Windows logon |
| No identities stored in cloud | AD Connector |
| Proxy / redirect auth to on-prem | AD Connector |
| Simple AD | Legacy; small 500 / large 5,000 users; generally closed to new customers since July 30, 2026 (WorkSpaces Personal Quick Setup exception) |
| No trust, no MFA | Simple AD's limits |
| WorkSpaces Personal | Directory Service options (Managed Microsoft AD, AD Connector, legacy Simple AD); WorkSpaces Pools may use SAML 2.0 |
| Memory hook | New AWS AD domain / same-domain Hybrid / no-cache proxy / legacy Samba |

### Official references

- [AWS Directory Service comparison and use cases](https://docs.aws.amazon.com/directoryservice/latest/admin-guide/)
- [Managed Microsoft AD editions](https://docs.aws.amazon.com/directoryservice/latest/admin-guide/directory_microsoft_ad.html)
- [Managed Microsoft AD Hybrid Edition](https://docs.aws.amazon.com/directoryservice/latest/admin-guide/aws-hybrid-directory.html)
- [Hybrid directory prerequisites](https://docs.aws.amazon.com/directoryservice/latest/admin-guide/create_hybrid_directory_prereqs.html)
- [AD Connector](https://docs.aws.amazon.com/directoryservice/latest/admin-guide/directory_ad_connector.html)
- [EC2 domain join and AD Connector behavior](https://docs.aws.amazon.com/directoryservice/latest/admin-guide/ad_connector_join_instance.html)
- [Simple AD limits and availability](https://docs.aws.amazon.com/directoryservice/latest/admin-guide/directory_simple_ad.html)
- [RADIUS MFA support and limitations](https://docs.aws.amazon.com/directoryservice/latest/admin-guide/ms_ad_mfa.html)
- [FSx for Windows AD integrations](https://docs.aws.amazon.com/fsx/latest/WindowsGuide/aws-ad-integration-fsxW.html)
- [RDS SQL Server Active Directory integration](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/User.SQLServer.ActiveDirectoryWindowsAuth.html)
- [WorkSpaces Pools SAML 2.0](https://docs.aws.amazon.com/workspaces/latest/adminguide/create-directory-pools.html)

Directories solve *who* on-prem users are in the cloud — next we solve where their *files* live, with the hybrid storage bridge crew: Storage Gateway, DataSync, and Transfer Family.
