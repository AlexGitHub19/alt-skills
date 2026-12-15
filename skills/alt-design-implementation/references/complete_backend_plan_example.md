status: draft

# Home delivery backend

> **Reference example.** An invented plan that shows the format and the level of detail. It has fewer items than a real plan: a real plan lists every decision, component, failure, and check of its change.

Members can ask for borrowed books to be delivered home. Today a librarian books every courier by phone. After this change, a member clicks **Request delivery**: the library saves the delivery and creates a shipment through the courier service's API, which answers at once. The courier service assigns a courier later and reports it through a webhook, which marks the delivery as booked. Delivery tracking and cancelling a delivery are out of scope.

**Change markers:** 🟩 added · 🟨 changed · 🟥 removed

## Decisions

| Decision | Chosen |
| --- | --- |
| When the delivery is saved | As `DRAFT`, before the courier service is called. It moves to `WAITING_FOR_BOOKING` when the courier API returns the shipment id. |
| Who creates the delivery id | The frontend, before it sends the request. |
| How a repeated request continues a `DRAFT` delivery | The backend looks for the shipment in the courier API by the idempotency key, which is the delivery id. It saves the shipment it finds, or creates one with that key. |

## Domain model changes

🟨 `Delivery` is extended with the status, the courier shipment, and the time it was booked. A new delivery is `DRAFT`. Only a `DRAFT` delivery can get a shipment id, and it then becomes `WAITING_FOR_BOOKING`. Only a `WAITING_FOR_BOOKING` delivery can be booked. Booking a `BOOKED` delivery again changes nothing.

```diff
class Delivery {
    ...
+   status: DeliveryStatus
+   courierShipmentId: string | null
+   bookedAt: datetime | null
}

+enum DeliveryStatus {
+   DRAFT
+   WAITING_FOR_BOOKING
+   BOOKED
+}
```

## API changes

🟩 `POST /api/deliveries` creates a delivery, or continues the delivery with the same id.

```diff
+model CreateDeliveryRequest {
+  deliveryId: string;
+  bookIds: string[];
+  address: string;
+}
```

---

🟨 `GET /api/deliveries/{deliveryId}` response is extended with the status and the booking time.

```diff
 model GetDeliveryResponse {
   ...
+  status: DeliveryStatus;
+  bookedAt: datetime | null;
 }
```

---

🟩 `POST /api/courier-webhook` receives the events of the courier service. It has no user session. The courier service signs each event.

## Signatures and responsibilities

### Request delivery

```text
src
├── endpoints
│   └── deliveries
│       └── createDelivery
│           └── 🟩 CreateDeliveryHandler
├── entities
│   └── 🟨 Delivery
└── shared
    └── courier
        ├── 🟩 ICourierService
        └── 🟩 CourierService
```

- 🟩 `CreateDeliveryHandler` continues the delivery from its status. A new delivery is saved as `DRAFT`. A `DRAFT` delivery gets its shipment, found or created by the idempotency key, and moves to `WAITING_FOR_BOOKING`. A later status is returned as it is.
- 🟨 `Delivery` is extended with the status, the shipment id, the booking time, and the status rules.
- 🟩 `ICourierService` is the seam to the courier service. Tests replace it.
- 🟩 `CourierService` finds a shipment by its idempotency key and creates a shipment with that key. It turns every courier error and timeout into a failure result.

### Courier webhook

```text
src
└── endpoints
    └── courierWebhook
        ├── 🟩 CourierWebhookController
        ├── 🟩 CourierSignatureService
        └── 🟩 CourierEventHandler
```

- 🟩 `CourierWebhookController` receives events at `POST /api/courier-webhook`, checks each one with `CourierSignatureService`, and passes it to `CourierEventHandler`.
- 🟩 `CourierSignatureService` rejects an event that the courier service did not sign.
- 🟩 `CourierEventHandler` finds the delivery by the shipment id and books it. It answers an error when no delivery has that shipment id yet, so the courier service sends the event again later.

## Data flow

1. The member clicks **Request delivery**. The frontend creates the delivery id and sends `POST /api/deliveries`.
2. `CreateDeliveryHandler` saves a `DRAFT` delivery with that id.
3. `CreateDeliveryHandler` looks for a shipment with the delivery id as the idempotency key. When there is none, it creates the shipment with that key. The courier API answers at once with the shipment id. No courier is assigned yet.
4. `CreateDeliveryHandler` saves the shipment id, moves the delivery to `WAITING_FOR_BOOKING`, and returns.
5. Later, the courier service assigns a courier and sends `shipment.booked` to `POST /api/courier-webhook`.
6. `CourierEventHandler` finds the delivery by the shipment id and moves it to `BOOKED`.

```mermaid
sequenceDiagram
    participant Handler as CreateDeliveryHandler
    participant DB
    participant Courier as Courier service
    participant Webhook as CourierEventHandler

    Handler->>DB: Save DRAFT delivery
    Handler->>Courier: Find shipment by idempotency key
    Courier-->>Handler: None
    Handler->>Courier: Create shipment with idempotency key
    Courier-->>Handler: Shipment id, no courier yet
    Handler->>DB: Shipment id, WAITING_FOR_BOOKING
    Note over Courier: Assigns a courier later
    Courier->>Webhook: shipment.booked
    Webhook->>DB: BOOKED
```

## Failures

| Failure point | State left behind | Recovery | Check |
| --- | --- | --- | --- |
| The application stops after the `DRAFT` delivery is saved and before the courier API is called. | The delivery is `DRAFT`. The courier service knows nothing about it. | The frontend reads the delivery, finds it `DRAFT`, and shows the error. **Request delivery** sends the same id: `CreateDeliveryHandler` finds no shipment by the idempotency key and creates one. | 5 |
| The courier service saves the shipment, but its answer is lost, or the application stops before the shipment id is saved. | The delivery is `DRAFT`. The shipment exists, and the library does not know it. | **Request delivery** sends the same id: `CreateDeliveryHandler` finds the shipment by the idempotency key, saves its id, and moves the delivery to `WAITING_FOR_BOOKING`. No second shipment is created. | 6 |
| The application stops after the delivery is `WAITING_FOR_BOOKING` and before it responds. | The delivery is complete, but the member sees an error. | The frontend reads the delivery, finds it `WAITING_FOR_BOOKING`, and shows it as requested. A repeated **Request delivery** sends the same id: `CreateDeliveryHandler` returns the delivery unchanged. | 1, 4 |
| `shipment.booked` arrives before the shipment id is saved. | No delivery has that shipment id. | `CourierEventHandler` answers an error, and the courier service sends the event again later. Once a repeated request saved the shipment id, the event books the delivery. | 6 |

## Idempotency

These components must be idempotent and safe to run twice:
- `CreateDeliveryHandler`: a request with the id of an existing delivery continues it from its status. Two requests at the same time use the same idempotency key, so the courier service returns the same shipment to both.
- `CourierEventHandler`: a repeated `shipment.booked` finds the delivery `BOOKED`, keeps the first booking time, and answers success.

## Data integrity

🟩 Unique constraint `uk_deliveries_courier_shipment_id` on `deliveries`. One shipment belongs to one delivery.

## Database query performance

`CreateDeliveryHandler` reads the delivery by the primary key of `deliveries`.
`CourierEventHandler` finds the delivery by the shipment id, through the unique constraint `uk_deliveries_courier_shipment_id`.

## Implementation steps

Step 1 comes first. Steps 2 and 3 depend on step 1 and can run at the same time. Step 4 depends on steps 1 and 3. Step 5 depends on no step and can run at any time.

- [ ] 1. Extend `Delivery` with the status, the shipment id, the booking time, and the status rules.

- [ ] 2. Generate the migration with the new columns and the unique constraint. \
  From the backend folder, run:

```sh
make migration name=delivery-courier-booking
```

- [ ] 3. Add `ICourierService` and `CourierService`, and the `POST /api/deliveries` endpoint.

- [ ] 4. Add the courier webhook: the controller, the signature check, and the event handler.

- [ ] 5. You create the webhook in the courier dashboard and copy its signing secret into the local configuration.

## Verification

Positive flows:
- A member requests a delivery, and the courier books it (checks 2, 3, 7)

Negative flows:
- The application stops before the courier API is called: the next request creates the shipment (checks 1, 5)
- The courier's answer is lost: the next request finds the shipment, and no second courier comes (checks 1, 6)
- The answer to the member is lost: a repeated request returns the same delivery, and no second courier comes (checks 1, 4)
- The booking event arrives before the shipment is saved: the delivery is booked later (check 6)
- An event for an unknown shipment is rejected, and a repeated event keeps the first booking time (check 2)

**Check status:** ⏳ not run · ✅ passed · ❌ failed

- ⏳ 1. `UNIT TEST CHECK` A repeated request continues the delivery. \
  A `DRAFT` delivery whose shipment exists gets that shipment and no new one. A `DRAFT` delivery without one gets a new shipment with its id as the key. A `WAITING_FOR_BOOKING` delivery is returned unchanged.

- ⏳ 2. `UNIT TEST CHECK` The courier event books the delivery once. \
  A repeated `shipment.booked` keeps the first booking time. An unknown shipment id answers an error.

- ⏳ 3. `SCENARIO CHECK` A requested delivery is booked by the courier.
  1. `API` `POST /api/deliveries` with a new delivery id and one book. `GET /api/deliveries/{id}` returns `WAITING_FOR_BOOKING`.
  2. `DATABASE` The delivery has a shipment id.
  3. `API` `POST /api/courier-webhook` with a signed `shipment.booked` for that shipment.
  4. `API` `GET /api/deliveries/{id}` returns `BOOKED` with a booking time.

- ⏳ 4. `SCENARIO CHECK` A repeated request sends no second courier.
  1. `API` `POST /api/deliveries` with a new delivery id and one book.
  2. `API` `POST /api/deliveries` again with the same delivery id. The response is a success.
  3. `DATABASE` There is one delivery with that id, `WAITING_FOR_BOOKING`, with the shipment id from step 1.

- ⏳ 5. `SCENARIO CHECK` A `DRAFT` delivery that the courier service never saw gets one shipment.
  1. `⚠️ DATABASE WRITE` Insert a `DRAFT` delivery with a new id and one book. No API stops the application before the courier call.
  2. `API` `GET /api/deliveries/{id}` returns `DRAFT`.
  3. `API` `POST /api/deliveries` with the same delivery id. The response is a success.
  4. `DATABASE` The delivery is `WAITING_FOR_BOOKING` with a shipment id.

- ⏳ 6. `SCENARIO CHECK` A lost courier answer is recovered without a second shipment, and an early event books the delivery later.
  1. `API` `POST /api/deliveries` with a new delivery id and one book.
  2. `DATABASE` Read the shipment id of the delivery.
  3. `⚠️ DATABASE WRITE` Set the delivery back to `DRAFT` and clear its shipment id. No API loses the courier's answer.
  4. `API` `GET /api/deliveries/{id}` returns `DRAFT`.
  5. `API` `POST /api/courier-webhook` with a signed `shipment.booked` for the shipment from step 2. The response is an error.
  6. `API` `POST /api/deliveries` again with the same delivery id. The response is a success.
  7. `DATABASE` The delivery is `WAITING_FOR_BOOKING` with the shipment id from step 2.
  8. `API` Send the event from step 5 again. `GET /api/deliveries/{id}` returns `BOOKED`.

- ⏳ 7. `DATABASE CHECK` The webhook finds the delivery through the unique constraint. \
  Take the query that the webhook sent in check 3 from the database statement log. `EXPLAIN` shows an index scan on `uk_deliveries_courier_shipment_id`.

## Implementation notes

> For the agent that implements this plan. The user does not review this section.

### Reasons for the decisions

- When the delivery is saved: the member's request is never lost. When the courier call fails, the `DRAFT` delivery still shows what the member asked for.
- Who creates the delivery id: when the response is lost, the frontend still knows the id. It reads the delivery, and a repeated click continues the same delivery instead of creating a second one.
- How a repeated request continues a `DRAFT` delivery: the courier service may have saved the first request even though its answer was lost. A new shipment would send a second courier.

### Settled in the conversation

- When the courier call fails, the member sees "The courier service is not available, try again later".
- `ICourierService` and `CourierService` follow the layout of the existing `IMailService` and `MailService`.

### Checked facts

- The courier API accepts an idempotency key when it creates a shipment, and finds a shipment by that key. Source: the courier API documentation, "Idempotent requests", and a call to the sandbox during the design.
- The courier service sends a webhook event again every hour for 3 days while the endpoint answers an error. Source: the courier API documentation, "Webhooks".
- The courier service signs each event with the webhook's signing secret, in the `Courier-Signature` header. Source: the courier API documentation, "Verifying events".
- The courier sandbox answers `202 Accepted`, not `201 Created`, when it creates a shipment. Both mean success. Source: a call to the sandbox during the design.

### Rejected approaches

- A background job that finishes old `DRAFT` deliveries. The member's repeated request finishes them, and the user did not want a job in this change.

### Constraints from the user

- Add no new library for the courier client. Use the HTTP client that `MailService` already uses.
- Do not change the librarian screens.

### Code pointers

- The existing delivery endpoints live in `endpoints/deliveries`. `GetDeliveryHandler` builds `GetDeliveryResponse`.
- `MailService` shows how an external client turns errors and timeouts into a failure result.

### Left to the implementation

- The timeout of the courier API call. Use the response time that the courier API documentation guarantees, or 10 seconds when it gives none.
