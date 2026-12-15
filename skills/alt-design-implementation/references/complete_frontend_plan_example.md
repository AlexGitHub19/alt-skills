status: draft

# Home delivery frontend

> **Reference example.** An invented plan that shows the format and the level of detail. It has fewer items than a real plan: a real plan lists every decision, component, failure, and check of its change.

Members can ask for borrowed books to be delivered home. The backend plan saves the delivery and books a courier for it. This plan adds the screens: on the book bag page, a member types an address and clicks **Request delivery**. The delivery page then shows "Waiting for a courier" until the courier service books one. Delivery tracking and cancelling a delivery are out of scope.

**Change markers:** 🟩 added · 🟨 changed · 🟥 removed

## Decisions

| Decision | Chosen |
| --- | --- |
| Where the delivery id lives until the delivery is requested | In the book bag, saved in local storage with the books. It is cleared with the books when the delivery is `WAITING_FOR_BOOKING`. |
| What the member sees after a failed request | The page reads the delivery. A requested delivery opens its page as after a success. Otherwise the error shows, and **Request delivery** sends the same delivery id again. |
| How the delivery page learns that a courier is booked | It reads the delivery every 30 seconds while the delivery is `WAITING_FOR_BOOKING`. |

## Signatures and responsibilities

```text
src
├── features
│   ├── bookBag
│   │   ├── 🟨 BookBagPage
│   │   └── helpers
│   │       ├── 🟨 book-bag-store
│   │       └── 🟩 use-request-delivery
│   └── deliveries
│       ├── pages
│       │   └── 🟩 DeliveryPage
│       └── helpers
│           └── 🟩 use-delivery-status
└── routes
    └── deliveries
        └── 🟩 $deliveryId
```

- 🟨 `BookBagPage` is extended with the address field and the **Request delivery** button. The button is disabled while a request runs.
- 🟨 `book-bag-store` is extended with the delivery id. It creates the id on the first request and clears it with the books.
- 🟩 `use-request-delivery` sends `POST /api/deliveries` with the delivery id from `book-bag-store`. After an error, it reads the delivery to find out whether the request succeeded.
- 🟩 `DeliveryPage` shows the delivery with its books, its address, and "Waiting for a courier" or "Courier booked".
- 🟩 `use-delivery-status` reads the delivery every 30 seconds while it is `WAITING_FOR_BOOKING`, and stops at `BOOKED`.
- 🟩 The `deliveries/$deliveryId` route renders `DeliveryPage` at `/deliveries/{deliveryId}`.

## Data flow

1. The member types an address on the book bag page and clicks **Request delivery**.
2. `book-bag-store` creates the delivery id, unless the book bag already has one from an earlier attempt.
3. `use-request-delivery` sends `POST /api/deliveries` with the delivery id, the books, and the address.
4. On success, `book-bag-store` clears the books and the delivery id, and the browser opens `/deliveries/{deliveryId}`.
5. `DeliveryPage` shows "Waiting for a courier". `use-delivery-status` reads the delivery every 30 seconds.
6. When the backend has booked the courier, the next read returns `BOOKED`, and the page shows "Courier booked".

```mermaid
sequenceDiagram
    participant Bag as BookBagPage
    participant API as Backend
    participant Page as DeliveryPage

    Bag->>API: POST /api/deliveries with the delivery id
    API-->>Bag: Success
    Bag->>Page: Open /deliveries/{deliveryId}
    loop Every 30 seconds while WAITING_FOR_BOOKING
        Page->>API: GET /api/deliveries/{deliveryId}
    end
    API-->>Page: BOOKED
```

## Failures

| Failure point | State left behind | Recovery | Check |
| --- | --- | --- | --- |
| The response of `POST /api/deliveries` is lost, or the backend answers an error. | The backend may have saved the delivery in any status. The book bag still has the books and the delivery id. | `use-request-delivery` reads the delivery. A `WAITING_FOR_BOOKING` or `BOOKED` delivery counts as requested: the book bag is cleared, and the delivery page opens. A `DRAFT` or missing delivery shows the error, and the next click sends the same id. | 1 |
| The page reloads, or the member closes the tab, after a failed request. | The delivery id stays in local storage with the books. | The next click sends the same delivery id, so the backend continues the same delivery. | 1, 4 |

## Implementation steps

Step 1 depends on the backend contract. Steps 2 and 3 depend on step 1 and can run at the same time. Step 4 depends on step 2.

- [ ] 1. Regenerate the API client from the backend OpenAPI while the backend runs with the new contract. \
  From the frontend folder, run:

```sh
npm run generate:api
```

- [ ] 2. Extend `book-bag-store` with the delivery id, and add `use-request-delivery`.

- [ ] 3. Add `DeliveryPage`, `use-delivery-status`, and the `deliveries/$deliveryId` route.

- [ ] 4. Extend `BookBagPage` with the address field and the **Request delivery** button.

## Verification

Positive flows:
- A member requests a delivery from the book bag, and the delivery page opens (check 2)
- The delivery page shows the booked courier without a reload (check 3)

Negative flows:
- The request fails, but the backend requested the delivery: the delivery page opens as after a success (check 1)
- The request fails before the delivery is requested: the error shows, and the next click continues the same delivery (check 1)
- The page reloads after a failed request: the next click continues the same delivery (checks 1, 4)

**Check status:** ⏳ not run · ✅ passed · ❌ failed

- ⏳ 1. `UNIT TEST CHECK` A failed request keeps or completes the same delivery. \
  After an error, a `WAITING_FOR_BOOKING` delivery clears the book bag and opens the delivery page. A `DRAFT` or missing delivery keeps the delivery id. A repeated click sends the same id.

- ⏳ 2. `BROWSER CHECK` Request delivery opens the delivery page and empties the book bag.
  1. Sign in as the test member. Add a book to the book bag, type an address, and click **Request delivery**. Expected: the address is `/deliveries/{deliveryId}`, and the page shows "Waiting for a courier".
  2. Open the book bag. Expected: it is empty.

- ⏳ 3. `SCENARIO CHECK` The delivery page shows the booked courier without a reload.
  1. `BROWSER` Request a delivery as in check 2. The page shows "Waiting for a courier".
  2. `DATABASE` Read the shipment id of that delivery.
  3. `API` `POST /api/courier-webhook` with a signed `shipment.booked` for that shipment.
  4. `BROWSER` Within 30 seconds, without a reload, the page shows "Courier booked".

- ⏳ 4. `SCENARIO CHECK` A reload after a failed request continues the same delivery.
  1. `APPLICATION` Stop the backend.
  2. `BROWSER` Add a book to the book bag, type an address, and click **Request delivery**. The error shows.
  3. `APPLICATION` Start the backend.
  4. `BROWSER` Reload the page. The book bag still has the book. Click **Request delivery**. The delivery page opens.
  5. `DATABASE` The backend has one delivery for the book.

## Implementation notes

> For the agent that implements this plan. The user does not review this section.

### Reasons for the decisions

- Where the delivery id lives until the delivery is requested: a reload after a failed request must send the same id, or the backend creates a second delivery and a second courier comes.
- What the member sees after a failed request: the backend may have finished the delivery even though the response was lost. Reading the delivery is the only way to know.
- How the delivery page learns that a courier is booked: a courier is booked within minutes, so reading every 30 seconds is fast enough.

### Settled in the conversation

- The page texts are "Waiting for a courier" and "Courier booked".
- After a failed request, the member sees "The courier service is not available, try again later".

### Checked facts

- `book-bag-store` already saves the books in local storage. Source: `features/bookBag/helpers/book-bag-store`.
- `GET /api/deliveries/{deliveryId}` answers "not found" for an id that has no delivery. Source: the backend plan.

### Rejected approaches

- Server-sent events instead of reading every 30 seconds. The backend has no event stream, and the user did not want one for this change.

### Constraints from the user

- Read the delivery with the existing query client. Add no new library.

### Code pointers

- `use-checkout` in `features/bookBag/helpers` shows how the book bag calls the API and shows its errors.

### Left to the implementation

- Where the delivery page places the address and the books.
