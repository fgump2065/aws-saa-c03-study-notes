# Section 16: API Gateway

## The idea

API Gateway is the **front desk of a busy office building**. Nobody wanders straight to your engineers' desks (your Lambda functions, your backends). Everyone checks in at the front desk first, where the receptionist **routes** them to the right floor, can **check identity** (authorization), can **throttle crowds**, and can **record access logs when configured** — before your backend handles the request.

That's API Gateway: a fully managed service that sits in front of your backend and handles routing, auth, rate limiting, caching, and monitoring.

Burn in the canonical serverless chain — the exam's favorite architecture:

```
Client --> [optional CloudFront] --> API Gateway --> Lambda --> DynamoDB
```

A common serverless pattern is API Gateway → Lambda → DynamoDB, with CloudFront added when global edge caching or distribution is needed. Each service has its own configuration, limits, and charges.

## Three API types

| Type | Personality | Features | Trigger phrase |
|---|---|---|---|
| **REST API** | Full-featured flagship | **API keys, usage plans, caching, WAF, request validation** | Need API keys/usage plans, per-client throttling, caching, AWS WAF, request validation, or private API endpoints |
| **HTTP API** | Minimalist, lower priced for many simple use cases (compare current pricing) | Simple proxy to Lambda/HTTP, built-in **JWT** auth, low latency | **"Lowest cost"** simple Lambda proxy |
| **WebSocket API** | **Persistent two-way** connection | Server can push to clients | **"Real-time chat"**, "live push", live dashboards |

**Feature-selection trap:** API keys/usage plans, per-client throttling, caching, request validation, AWS WAF integration, and private API endpoints are available on **REST APIs**, not HTTP APIs. HTTP API is lower priced for many simple use cases, but has fewer features. **API keys/usage plans are for metering and throttling, not authentication or authorization**; secure access with IAM, Cognito, or a Lambda authorizer.

## Endpoint types (where does it live?)

| Endpoint | For | Note |
|---|---|---|
| **Edge-Optimized (REST only)** | **Globally distributed clients** | Routed through CloudFront's edge network automatically; default REST endpoint type. HTTP APIs do not offer it. |
| **Regional** | Clients in the **same region** | Or when you want to bolt on **your own CloudFront** distribution |
| **Private (REST only)** | **Private client-to-API access** | Reached via an **Interface VPC Endpoint / PrivateLink**; traffic stays on the AWS network. Restrict callers with a resource policy. |

## Choosing an authorization method

Match the caller identity and credential format to the API type and authorization requirement:

| Authorizer | Use when the caller is... | Mechanism |
|---|---|---|
| **IAM / SigV4** | **AWS-native**: internal services, EC2 roles, IAM users | Requests signed with AWS credentials (Signature Version 4) |
| **Cognito User Pool authorizer (REST)** / **JWT authorizer (HTTP)** | **App users who sign in** | Validate Cognito-issued JWTs; HTTP API JWT authorizers also support other OIDC issuers. |
| **Lambda Authorizer** | **Custom logic**: third-party identity provider or bespoke tokens | Your Lambda authorizes the caller. REST authorizers return an IAM policy; HTTP API Lambda authorizers can use IAM-policy or simple-response formats. |

Hook: **IAM = AWS credentials/SigV4, Cognito/JWT authorizer = validated user tokens, Lambda authorizer = custom authorization logic.**

## Traffic control & performance

- **Default account throttle quota: 10,000 requests/second per Region** across API Gateway API types, with a token-bucket burst quota (commonly 5,000; some Regions differ). This is adjustable in many Regions. Stage/route throttles are target rates, applied best-effort rather than guaranteed hard ceilings. Exceeding limits can return **HTTP 429 Too Many Requests** — "clients receiving 429" → check throttling and retry with backoff.
- **Usage Plans + API Keys** (REST only): per-customer request quotas and target rate tiers. They identify/meter API consumers; they are **not an authentication mechanism** and limits are best-effort. Trigger: **"SaaS company sells API access in Basic/Pro tiers"** → usage plans with API keys, plus a separate authorizer for access control.
- **Caching (REST APIs)**: enable a stage cache to cache eligible endpoint responses and reduce backend load/latency. Default TTL is **300 seconds**; caching is best-effort, costs extra, and is not available for HTTP APIs.

## Timeout, private networking, and CORS

1. **Timeout depends on API type and response mode.** Buffered integrations default to 29 seconds for REST APIs; edge-optimized REST integrations cannot exceed 29 seconds. Regional/private REST timeout limits can be raised, sometimes in exchange for a lower account throttle quota. HTTP APIs have a 30-second maximum integration timeout. REST API response streaming supports proxy integrations for up to 15 minutes, with integration, caching, and idle-timeout constraints. For work that does not need an open client connection, asynchronous **202 Accepted** + **SQS or Step Functions** is often a better fit.

```
Client --> API GW --202--> (immediately)
              |
              +--> SQS --> Lambda/worker (takes 2 min; client need not wait)
```

2. **CORS (Cross-Origin Resource Sharing).** When browser JavaScript calls an API on a different origin, the browser enforces CORS response headers and may send a preflight `OPTIONS` request. Configure CORS at the correct layer. With HTTP APIs, API Gateway can add CORS headers based on API configuration. With REST proxy integrations, the backend must return the required headers; non-proxy REST integrations need suitable `OPTIONS` handling and response configuration. A CORS error is a browser policy issue, not API authentication.

## Private API endpoint versus private integration

- A **private API endpoint** makes the API Gateway REST API callable privately through an interface VPC endpoint (PrivateLink). Use a resource policy, commonly with `aws:SourceVpce` or `aws:SourceVpc`, to restrict access.
- A **private integration** connects API Gateway to a backend inside a VPC through a VPC Link. The API endpoint itself can still be Regional/public; this is about the backend path, not client access to API Gateway.

## Current AWS references

- [REST API versus HTTP API feature matrix](https://docs.aws.amazon.com/apigateway/latest/developerguide/http-api-vs-rest.html)
- [API Gateway quotas and throttling](https://docs.aws.amazon.com/apigateway/latest/developerguide/limits.html)
- [Private REST API endpoints](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-private-apis.html)
- [API Gateway private integrations](https://docs.aws.amazon.com/apigateway/latest/developerguide/private-integration.html)
- [REST API response streaming](https://docs.aws.amazon.com/apigateway/latest/developerguide/response-transfer-mode.html)
- [REST API caching](https://docs.aws.amazon.com/apigateway/latest/developerguide/api-gateway-caching.html)
- [CORS for REST APIs](https://docs.aws.amazon.com/apigateway/latest/developerguide/how-to-cors.html)

## Question patterns

> *"Build a REST API with no servers to manage, pay only per request"* → **API Gateway + Lambda + DynamoDB** (the canonical serverless chain)
> *"SaaS company wants to meter customers and set different target request tiers"* → **REST API Usage Plans + API Keys** (not authentication; pair with an authorizer/IAM if access control is required)
> *"Mobile app users must sign in before calling the API"* → **Cognito User Pool authorizer (REST)** or **JWT authorizer (HTTP API)** for Cognito-issued JWTs
> *"Company has an existing custom/third-party token system for API auth"* → **Lambda Authorizer** (custom logic = your Lambda decides)
> *"Lowest-priced way to expose a simple Lambda function over HTTP with JWT auth"* → **HTTP API** (lower priced for many simple use cases; compare current pricing)
> *"Push live updates to a real-time dashboard / chat application"* → **WebSocket API** (persistent two-way connection)
> *"API must be accessible only from within the VPC, never the internet"* → **Private REST API endpoint + Interface VPC Endpoint**, with resource policy restrictions
> *"Backend takes minutes and the client need not wait"* → **Return 202 and queue work to SQS/Step Functions**; if the client must receive a long response, assess supported REST response streaming and its constraints
> *"Browser JavaScript from another domain gets blocked calling the API"* → **Enable CORS** on API Gateway
> *"Clients suddenly receive HTTP 429 errors"* → **Throttling** — inspect account/stage/route limits, request an adjustable quota increase if needed, and have clients retry with backoff

## Pocket card

| Keyword | Answer |
|---|---|
| Serverless REST API | API GW + Lambda + DynamoDB |
| API keys / usage plans / caching / WAF / private API endpoint | REST API (not HTTP API); keys meter usage, not auth |
| Lowest cost, simple proxy, JWT | HTTP API |
| Real-time / chat / live push | WebSocket API |
| Global clients | Edge-Optimized REST endpoint; HTTP API: Regional + optional CloudFront |
| VPC-only API | Private REST API endpoint + Interface Endpoint + resource policy |
| AWS-service callers | IAM / SigV4 auth |
| App users sign in | Cognito User Pool authorizer (REST) / JWT authorizer (HTTP) |
| Custom/third-party tokens | Lambda Authorizer |
| 429 errors | Throttling; default quota commonly 10,000 RPS/Region plus burst; best-effort |
| Long/buffered backend response | Consider async; Regional/private REST timeout increase or supported REST response streaming may fit |
| REST API cache TTL default | 300 seconds (stage cache; extra cost; best-effort) |
| Browser cross-origin call | Configure CORS on API and integration/backend, including OPTIONS preflight as needed |

When work should outlive an API request, decouple it with a queue or workflow. The next section covers those messaging services.
