# Filing & Receipts

[← Back to README](../README.md)

**Each application is sent once, even if the department portal is down or a request is retried.**

## 1. Sequence

```mermaid
sequenceDiagram
    actor C as Citizen
    participant PS as Parivar Setu
    participant DB as Operational DB
    participant W as Outbox worker
    participant P as Department portal (mock)

    C->>PS: Approves the final form (final_review interrupt)
    PS->>DB: One transaction: draft → QUEUED + outbox row (idem_key)
    PS-->>C: status QUEUED (SSE)
    loop until DELIVERED
        W->>P: POST application, Idempotency-Key: idem_key
        alt portal down
            P--xW: timeout / 5xx
            W->>DB: attempts++, next_try_at (backoff), breaker
        else accepted
            P-->>W: application_no (same on every retry)
            W->>DB: outbox DELIVERED, draft ACKNOWLEDGED
        end
    end
    W->>W: receipt.sign() — Ed25519
    PS-->>C: Application no. + signed QR receipt
```

If the portal is down, the outbox keeps retrying. When it gets through, **the application number is the same and there is no duplicate**. In the demo, we switch the mock portal off and on to show this.

## 2. Guarantees

| Mechanism | What it prevents |
|---|---|
| Draft status + outbox row written in **one DB transaction** | Lost applications if the process crashes between steps |
| Idempotency key taken **only from graph state** | Double filing if LangGraph replays a node |
| Portal **dedupes by idempotency key** (own DB) | Duplicate applications on network retries |
| `Idempotency-Key` header on every `POST /turn` | Double taps on a slow 2G network replay the stored response |
| Retry with backoff + circuit breaker | Hammering a portal that is down |
| `approved_hash` on the draft | Filing a form that differs from what the citizen approved |

## 3. Draft states

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> CONFIRMING: risky fields need confirmation
    CONFIRMING --> APPROVED: citizen approves final review
    APPROVED --> QUEUED: outbox row written
    QUEUED --> SUBMITTED: worker sends
    SUBMITTED --> ACKNOWLEDGED: portal returns application_no
    SUBMITTED --> REJECTED: portal rejects
    SUBMITTED --> FAILED: retries exhausted
```

## 4. The signed receipt

```text
Application received
Nirashrit Mahila Pension
NMP/BBK/2026/004521
Filed 11:42, demo day
[QR] Scan to check the signature and the current status
```

- The receipt payload (application number, scheme, masked name, timestamp) is signed with **Ed25519**.
- The QR encodes the payload + signature + a verify token.
- `GET /verify/{token}` is public: anyone (a bank, an officer, a relative) can check the signature and current status without logging in.
