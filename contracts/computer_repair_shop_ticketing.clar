;; title: computer_repair_shop_ticketing
;; version: 1.0.0
;; summary: Smart contract for Computer Repair Shop Ticketing

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-TICKET-CLOSED u409)

(define-data-var ticket-counter uint u0)
(define-data-var shop-owner principal tx-sender)

(define-map tickets
  { ticket-id: uint }
  {
    customer: principal,
    device-type: (string-ascii 50),
    issue-description: (string-ascii 256),
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint,
    estimated-cost: uint,
    repair-notes: (string-ascii 256)
  }
)

(define-map ticket-history
  { ticket-id: uint, entry-num: uint }
  {
    status-change: (string-ascii 20),
    timestamp: uint,
    notes: (string-ascii 128)
  }
)

(define-public (create-ticket (device-type (string-ascii 50)) (issue-description (string-ascii 256)))
  (let
    (
      (ticket-id (+ (var-get ticket-counter) u1))
    )
    (map-set tickets
      { ticket-id: ticket-id }
      {
        customer: tx-sender,
        device-type: device-type,
        issue-description: issue-description,
        status: "open",
        created-at: burn-block-height,
        updated-at: burn-block-height,
        estimated-cost: u0,
        repair-notes: ""
      }
    )
    (var-set ticket-counter ticket-id)
    (ok ticket-id)
  )
)

(define-public (update-ticket-status (ticket-id uint) (new-status (string-ascii 20)) (notes (string-ascii 128)))
  (if (not (is-eq tx-sender (var-get shop-owner)))
    (err ERR-UNAUTHORIZED)
    (match (map-get? tickets { ticket-id: ticket-id })
      ticket (begin
        (map-set tickets
          { ticket-id: ticket-id }
          (merge ticket {
            status: new-status,
            updated-at: burn-block-height
          })
        )
        (map-set ticket-history
          { ticket-id: ticket-id, entry-num: ticket-id }
          {
            status-change: new-status,
            timestamp: burn-block-height,
            notes: notes
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (set-estimated-cost (ticket-id uint) (cost uint))
  (if (not (is-eq tx-sender (var-get shop-owner)))
    (err ERR-UNAUTHORIZED)
    (match (map-get? tickets { ticket-id: ticket-id })
      ticket (begin
        (map-set tickets
          { ticket-id: ticket-id }
          (merge ticket { estimated-cost: cost })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (add-repair-notes (ticket-id uint) (notes (string-ascii 256)))
  (if (not (is-eq tx-sender (var-get shop-owner)))
    (err ERR-UNAUTHORIZED)
    (match (map-get? tickets { ticket-id: ticket-id })
      ticket (begin
        (map-set tickets
          { ticket-id: ticket-id }
          (merge ticket { repair-notes: notes, updated-at: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-ticket (ticket-id uint))
  (map-get? tickets { ticket-id: ticket-id })
)

(define-read-only (get-ticket-status (ticket-id uint))
  (match (map-get? tickets { ticket-id: ticket-id })
    ticket (ok (get status ticket))
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-next-ticket-id)
  (ok (+ (var-get ticket-counter) u1))
)
