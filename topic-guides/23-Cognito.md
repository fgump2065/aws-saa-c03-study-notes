# Section 23: Cognito

## The idea

Your mobile app has a million *customers* — not employees, customers. They need to sign up, log in, maybe with Google or Facebook, and then... upload photos to S3. Two very different problems just walked in: **"who are you?"** and **"what AWS stuff may you touch?"** Amazon Cognito answers both, with two deliberately different pieces.

Here's the analogy that carries the whole section: think of an office building. At the front desk there's a **login box** — you prove who you are and get a **visitor badge** (that's the **User Pool**, and the badge is a **JWT token**). But the badge alone doesn't open doors. You take it to the **exchange desk**, which swaps your badge for a **physical keycard** that actually opens specific rooms (that's the **Identity Pool**, and the keycard is a set of **temporary AWS credentials**).

Jargon check before we dive in:
- **JWT** = JSON Web Token — a signed blob of text proving "this user authenticated, here's who they are."
- **STS** = AWS Security Token Service — the service that mints short-lived AWS credentials.
- **IdP** = Identity Provider — anything that vouches for identity (Google, Facebook, a corporate SAML server).

### The core distinction (THE thing to know)

| | **User Pools** | **Identity Pools** |
|---|---|---|
| Question answered | **Authentication and app-level claims/scopes** — *who signed in, and what claims/scopes do they present?* | **AWS credential brokerage** — *what AWS APIs may this identity call through its IAM role?* |
| What it is | A **user directory**: sign-up, sign-in, password resets | A **credential exchange desk** |
| What it returns | **ID/access JWTs** (and a refresh token) | **Identity ID, then temporary AWS credentials** (via an identity-pool exchange with **STS**) |
| Extras | **Managed login** or classic Hosted UI, **MFA**, social/OIDC/SAML federation, user groups and token scopes | **Guest / unauthenticated access**, role selection/mapping, per-identity IAM permissions |
| Plugs into | **API Gateway** and **ALB** as an **authorizer** | S3, DynamoDB, any AWS API — directly from the app |

THE trap: *"users need to call S3 directly from the mobile app"* and the choices include User Pools. A User Pool JWT by itself does not authorize a direct signed AWS API call; an **Identity Pool exchanges an accepted login proof for temporary AWS credentials**, and its IAM role controls access. A backend can still validate a User Pool JWT and access S3 server-side, or return a presigned URL, without giving the client AWS credentials.

### The classic flow (draw this in your head)

```
 User logs in (email / Google / SAML)
        │
        ▼
 ┌─────────────┐   JWT token   ┌───────────────┐   swap via STS   ┌──────────────────┐
 │  User Pool   │ ────────────▶ │ Identity Pool │ ───────────────▶ │ Temp AWS creds    │
 │ (login box)  │               │ (exchange desk)│                  │ (access key etc.) │
 └─────────────┘               └───────────────┘                  └──────────────────┘
                                                                          │
                                                                          ▼
                                                        App calls S3 / DynamoDB DIRECTLY
```

An Identity Pool can accept proof from a **User Pool**, social/OIDC/SAML providers, or a developer-authenticated provider. It issues an identity ID and then short-lived credentials using the role configured for that identity; the identity ID itself is not an AWS credential.

### The clever bits worth exam points

- **API and ALB auth**: For API Gateway **REST APIs**, use a Cognito User Pool authorizer; configure scopes when authorizing with access tokens. For **HTTP APIs**, use a JWT authorizer with the User Pool issuer and app-client audience, and require route scopes when appropriate (API Gateway does not inherently distinguish ID tokens from access tokens). An **ALB authenticate action** can use Cognito on an **HTTPS listener** and forwards authenticated user claims to the target.
- **Guest access**: Identity Pools support **unauthenticated identities** — "let users browse content *before* signing up" → Identity Pool guest access.
- **Per-identity permissions with policy variables**: the Identity Pool role policy can use `${cognito-identity.amazonaws.com:sub}` so each identity can access its own S3 prefix. This `sub` is the **Identity Pool identity ID**, not the User Pool user `sub`. For S3, grant `s3:ListBucket` on the bucket with an `s3:prefix` condition, and object actions on the object ARN prefix. **"Each user accesses only their own folder"** → Identity Pool + **IAM policy variables**.
- **Lock down role trust**: require `cognito-identity.amazonaws.com:aud` to match the specific Identity Pool ID, and constrain `cognito-identity.amazonaws.com:amr` to `authenticated` or `unauthenticated` as intended. Give guest roles only public/limited access. Prefer the enhanced flow and least-privilege IAM role policies.

### Cognito vs IAM Identity Center — don't mix up the audiences

THE trap: *"employees need single sign-on to AWS accounts"* → that's your **workforce**, and the answer is **IAM Identity Center** (the successor to AWS SSO), *not* Cognito. The rule:

- **Customers of your app** (millions of external users) → **Cognito**
- **Employees / workforce** signing into AWS accounts and business apps → **IAM Identity Center**

If the humans in the question get a paycheck from the company, Cognito is the wrong answer.

## Question patterns

> *"Mobile app needs user sign-up, sign-in, and login with Google and Facebook"* → **Cognito User Pools** (directory + federation + managed login/classic Hosted UI if a hosted sign-in page is wanted).

> *"Authenticated app users must upload directly to S3 using AWS APIs from the device"* → **Cognito Identity Pool** (provider proof → Identity Pool → temporary AWS credentials → IAM role). A backend or presigned URL is an alternate design when direct AWS credentials should not reach the app.

> *"Allow users to browse limited content without creating an account"* → **Identity Pool unauthenticated (guest) role**, scoped to public/limited resources only.

> *"Authenticate users through a Cognito user pool on API Gateway"* → **Cognito authorizer for REST API** or **JWT authorizer for HTTP API** (set issuer/audience and route scopes as needed; use access tokens for scoped authorization).

> *"Each user may only read and write objects in their own S3 prefix"* → **Identity Pool + IAM policy variable** `${cognito-identity.amazonaws.com:sub}` (this is the Identity Pool ID, not User Pool `sub`); scope both bucket listing and object actions.

> *"Company employees need SSO access to multiple AWS accounts"* → **IAM Identity Center, NOT Cognito** (workforce = Identity Center; customers = Cognito).

> *"Enterprise customers must log into your SaaS app with their corporate SAML identity provider"* → **User Pools with SAML federation** (still authentication — still the login box).

> *"Add MFA to your application's customer logins"* → **User Pools** (MFA lives where authentication lives).

## Pocket card

| Keyword | Answer |
|---|---|
| Sign-up / sign-in / user directory | User Pools |
| JWT tokens | User Pools |
| Social login (Google/Facebook/Apple), SAML | User Pools (federation) |
| Managed login or classic Hosted UI, MFA | User Pools |
| API Gateway REST authorizer / HTTP API JWT authorizer | User Pool token; configure scopes/audience appropriately |
| ALB authentication with Cognito | HTTPS listener authenticate action |
| Temporary AWS credentials for app users | Identity Pools (via STS) |
| Direct app access to S3/DynamoDB | Identity Pools |
| Guest / unauthenticated access | Identity Pools; least-privilege unauthenticated role |
| Each user only their own folder | Identity Pool role + identity-ID policy variable (bucket and object ARNs) |
| Secure Identity Pool role trust | Require `aud` = pool ID and `amr` = intended auth state |
| Employees SSO to AWS accounts | IAM Identity Center (never Cognito) |
| Memory hook | User Pool = login box (JWT); Identity Pool = exchange desk (creds) |

### Official references

- [Cognito user pools and identity pools](https://docs.aws.amazon.com/cognito/latest/developerguide/cognito-user-pools.html)
- [Cognito identity pools](https://docs.aws.amazon.com/cognito/latest/developerguide/cognito-identity.html)
- [Identity Pool authentication flow](https://docs.aws.amazon.com/cognito/latest/developerguide/authentication-flow.html)
- [Identity Pool security best practices](https://docs.aws.amazon.com/cognito/latest/developerguide/identity-pools-security-best-practices.html)
- [Cognito managed login and classic Hosted UI](https://docs.aws.amazon.com/cognito/latest/developerguide/cognito-user-pools-managed-login.html)
- [API Gateway REST API Cognito authorizer](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-integrate-with-cognito.html)
- [API Gateway HTTP API JWT authorizer](https://docs.aws.amazon.com/apigateway/latest/developerguide/http-api-jwt-authorizer.html)
- [ALB user authentication](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/listener-authenticate-users.html)
- [S3 policy example for Cognito identities](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_examples_s3_cognito-bucket.html)

Cognito handles your app's *customers* — but when the identities live in a corporate Active Directory, you're in the next section's territory: Directory Services.
