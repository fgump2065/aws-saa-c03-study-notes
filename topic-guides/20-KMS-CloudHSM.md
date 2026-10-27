# Section 20: KMS & CloudHSM

## The idea

Encryption is easy to say and hard to do well — the hard part is never the math, it's **key management**: where do keys live, who can use them, how do you rotate them, and how do you prove who touched them?

Picture a **bank vault with a signing register**. **KMS** (**Key Management Service**) is the bank's shared vault: your keys live in safe-deposit boxes, the bank's staff (AWS) run the vault, almost every AWS service knows how to walk up to it, and **KMS API calls can be recorded in CloudTrail (unless excluded or filtered from the trail)** — use a trail that includes KMS read events for ongoing audit. KMS cryptographic operations are high-volume and can be excluded from a trail, so verify its selectors and retention. **CloudHSM** is different: it's you renting an **entire private vault room** — dedicated hardware, your rules, and even the bank staff **cannot see inside**.

Spell out the jargon: **KMS** stores and manages **encryption keys** centrally; it integrates with essentially every AWS service (S3, EBS, RDS, Lambda env vars...). **HSM** = **Hardware Security Module**, a tamper-resistant physical device that performs crypto operations.

## KMS key types

| Type | Cost | Rotation | Control |
|---|---|---|---|
| **AWS-managed** (`aws/s3` etc.) | free | automatic | none — AWS runs it |
| **Customer-managed KMS key** | pricing varies by Region/key type | optional auto-rotation (symmetric keys with AWS-generated material; 365-day default, configurable 90–2,560 days) | full: key policy, disable/delete |
| **AWS-owned** | invisible | — | none; shared across accounts, you never see it |

Need control — your own key policy, grants, disable/delete, or configurable rotation → **customer-managed KMS key**. Automatic rotation does not apply to asymmetric/HMAC keys, imported key material, or keys in custom key stores; those require manual rotation strategies. Verify current regional pricing before budgeting.

**Key policies + IAM: understand the delegation path.** Every key has a key policy. For same-account access, the key policy can grant access directly, or it can enable IAM policies and the identity policy can grant access. IAM `kms:*` alone is ineffective when the key policy has not enabled IAM delegation. For cross-account use, both the key-owning account's key policy and the caller account's IAM policy must allow the operation. Grants can also delegate permissions.

## Envelope encryption — the 4KB symmetric-key rule

The symmetric `Encrypt` API supports plaintext up to **4,096 bytes**; asymmetric limits are smaller and depend on key spec and algorithm. **KMS does not directly encrypt arbitrary large files.** For anything bigger, use the **GenerateDataKey** pattern (**envelope encryption**):

```
 You: "GenerateDataKey" ──▶ KMS
 KMS returns: ┌─ plaintext data key  (use it to encrypt your 100MB locally, then discard)
              └─ encrypted data key  (store it next to the ciphertext)
 Decrypt later: send encrypted data key ─▶ KMS unwraps it ─▶ decrypt locally
```

The big data never travels to KMS; KMS only wraps/unwraps the small **data key**. `GenerateDataKey` uses a symmetric KMS key. The caller must protect and promptly discard the returned plaintext data key after use. "Encrypt a large file with KMS" → **envelope encryption / GenerateDataKey**, never "KMS encrypts it directly".

## Deletion, multi-Region, and Bucket Keys

**THE trap: there is NO immediate key deletion.** Scheduling deletion imposes a **mandatory 7–30 day waiting period** (default 30). Any answer that "deletes the KMS key immediately" is wrong — deleting a key makes everything it encrypted unrecoverable, so AWS forces you to wait. Need to stop use *right now*? **Disable** the key (instant, reversible).

**Multi-Region keys**: a primary and replica key share **key material and key ID** across Regions — ciphertext encrypted with one can be decrypted with a related key in another Region without a cross-Region KMS call. The keys are separate regional resources: policies, grants, aliases, tags, and enable/disable state are managed independently. They do not make AWS services globally replicated or automatically change service encryption workflows; for example, S3 cross-Region replication decrypts and re-encrypts data keys. Check service-specific guidance.

**Encryption context:** optional non-secret key/value data that adds authenticated context to a symmetric KMS cryptographic operation. The exact, case-sensitive context must be supplied again for decryption; it can appear in CloudTrail, so never put secrets in it.

**S3 Bucket Key recap**: instead of calling KMS for every object, S3 uses a bucket-level key hierarchy → **far fewer KMS API calls → lower KMS request costs** (often up to 99% fewer calls). This reduces the granularity of **KMS key-use events** in CloudTrail; it does not replace S3 object-level CloudTrail data events when those are enabled.

## CloudHSM — when the shared vault isn't enough

**CloudHSM** = **dedicated, single-tenant** hardware security modules in your VPC.

- AWS KMS standard keys use HSMs validated to **FIPS 140-3 Level 3**. Choose **CloudHSM** when the requirement calls for a dedicated customer-controlled HSM cluster, direct HSM administration, or customer custody—not solely because the question says Level 3. CloudHSM modules are FIPS Level 3 validated (certification version depends on HSM type).
- **YOU manage HSM users and keys.** The CloudHSM data plane is end-to-end encrypted; AWS cannot view or modify your keys or perform cryptographic operations with them. AWS still operates the managed service infrastructure and hardware lifecycle.
- Use cases: strict **regulatory/compliance** mandates, **BYOK**-style full key custody, **SSL/TLS offload**, running your own certificate authority.

**Decision rule:** "AWS must not be able to access the keys" / "customer-controlled dedicated HSM" → **CloudHSM**; FIPS Level 3 alone does not require it. Everything else — integration, audit, low cost, ease → **KMS**.

## Question patterns

> *"Security team must audit every use of an encryption key."* → **KMS + CloudTrail**; ensure the trail records KMS management events, including read events such as Encrypt/Decrypt/GenerateDataKey, and has not excluded KMS events. Event history is limited; use a trail for ongoing retention.

> *"Encrypt a 100MB file using KMS."* → **Envelope encryption via GenerateDataKey**: use the plaintext data key to encrypt the file locally, then store the encrypted data key with the ciphertext (symmetric KMS Encrypt limit is 4,096 bytes).

> *"A compromised key must be deleted immediately."* → **Impossible — 7–30 day mandatory waiting period; disable it now instead**.

> *"Compliance requires FIPS 140-3 Level 3 validated HSMs."* → **AWS KMS standard keys already use Level 3 validated HSMs**; choose CloudHSM only if the scenario also requires dedicated HSM control or customer custody.

> *"Keys must be inaccessible even to AWS."* → **CloudHSM** (single-tenant, customer-controlled).

> *"Encrypt ciphertext in one Region and decrypt it locally in another Region without a cross-Region KMS call."* → **Related KMS multi-Region keys** (service integrations may have their own regional behavior; verify before relying on this for a managed service).

> *"Keys must rotate automatically every year under company control."* → **Customer-managed key with auto-rotation enabled**.

> *"KMS request costs grew with millions of S3 objects using SSE-KMS."* → **Enable S3 Bucket Key** (reduces KMS key-use events; retain S3 object-level data events if needed for object audit).

> *"User has full IAM KMS permissions but still gets AccessDenied on a key."* → check whether the key policy enables IAM delegation or grants that principal directly; cross-account use requires allows from both accounts.

## Pocket card

| Keyword | Answer |
|---|---|
| Audit every key use | KMS + CloudTrail |
| Free, AWS-rotated key | AWS-managed key |
| Your policies and configurable rotation | Customer-managed KMS key (check current regional pricing) |
| Encrypt large data | Envelope encryption / GenerateDataKey; symmetric Encrypt limit is 4,096 bytes |
| Bind encryption to non-secret metadata | Encryption context; same exact context required to decrypt |
| Delete key now | Impossible — 7–30 day wait (disable instead) |
| Move/share ciphertext across Regions and decrypt locally | Related multi-Region keys; verify service-specific integration |
| Cut KMS request costs for S3 SSE-KMS | S3 Bucket Key (fewer KMS key-use events; object audit still uses S3 data events) |
| FIPS 140-3 Level 3 only | Standard AWS KMS keys use Level 3 validated HSMs |
| "AWS cannot see keys" / dedicated hardware | CloudHSM |
| SSL offload / own CA | CloudHSM |
| KMS authorization | Key policy required; IAM delegation depends on key policy; cross-account needs both accounts |

### Official references

- [AWS KMS key policies](https://docs.aws.amazon.com/kms/latest/developerguide/key-policies.html)
- [Using IAM policies with KMS](https://docs.aws.amazon.com/kms/latest/developerguide/iam-policies.html)
- [KMS Encrypt API limits](https://docs.aws.amazon.com/kms/latest/APIReference/API_Encrypt.html)
- [KMS encryption context](https://docs.aws.amazon.com/kms/latest/developerguide/encrypt_context.html)
- [Enable automatic key rotation](https://docs.aws.amazon.com/kms/latest/developerguide/rotating-keys-enable.html)
- [Multi-Region keys](https://docs.aws.amazon.com/kms/latest/developerguide/multi-region-keys-overview.html)
- [Logging KMS API calls with CloudTrail](https://docs.aws.amazon.com/kms/latest/developerguide/logging-using-cloudtrail.html)
- [Schedule KMS key deletion](https://docs.aws.amazon.com/kms/latest/developerguide/deleting-keys.html)
- [AWS KMS key stores](https://docs.aws.amazon.com/kms/latest/developerguide/key-store-overview.html)
- [CloudHSM compliance validation](https://docs.aws.amazon.com/cloudhsm/latest/userguide/fips-validation.html)
- [CloudHSM key management](https://docs.aws.amazon.com/cloudhsm/latest/userguide/manage-keys.html)

You now hold the keys — next, the safes where applications keep their passwords: Secrets Manager and Parameter Store.
