;; title: grooming_salon_registry
;; version: 1.0.0
;; summary: Smart contract for Grooming Salon Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INACTIVE u403)

(define-data-var salon-count uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map salons
  { salon-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    address: (string-ascii 200),
    phone: (string-ascii 20),
    is-active: bool,
    created-at: uint,
    rating: uint,
    total-services: uint
  }
)

(define-map salon-ownership
  { owner: principal }
  { salon-ids: (list 10 uint) }
)

(define-map service-offerings
  { salon-id: uint, service-name: (string-ascii 50) }
  { price: uint, duration-minutes: uint }
)

(define-read-only (get-salon (salon-id uint))
  (map-get? salons { salon-id: salon-id })
)

(define-read-only (get-salon-count)
  (var-get salon-count)
)

(define-read-only (get-service-price (salon-id uint) (service-name (string-ascii 50)))
  (map-get? service-offerings { salon-id: salon-id, service-name: service-name })
)

(define-public (register-salon (name (string-ascii 100)) (address (string-ascii 200)) (phone (string-ascii 20)))
  (let
    (
      (new-id (+ (var-get salon-count) u1))
    )
    (if (> (len name) u0)
      (begin
        (map-set salons
          { salon-id: new-id }
          {
            name: name,
            owner: tx-sender,
            address: address,
            phone: phone,
            is-active: true,
            created-at: burn-block-height,
            rating: u0,
            total-services: u0
          }
        )
        (var-set salon-count new-id)
        (ok new-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (add-service (salon-id uint) (service-name (string-ascii 50)) (price uint) (duration uint))
  (let
    (
      (salon (map-get? salons { salon-id: salon-id }))
    )
    (match salon
      salon-data
      (if (is-eq (get owner salon-data) tx-sender)
        (begin
          (map-set service-offerings
            { salon-id: salon-id, service-name: service-name }
            { price: price, duration-minutes: duration }
          )
          (map-set salons
            { salon-id: salon-id }
            (merge salon-data { total-services: (+ (get total-services salon-data) u1) })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-salon-status (salon-id uint) (active bool))
  (let
    (
      (salon (map-get? salons { salon-id: salon-id }))
    )
    (match salon
      salon-data
      (if (is-eq (get owner salon-data) tx-sender)
        (begin
          (map-set salons
            { salon-id: salon-id }
            (merge salon-data { is-active: active })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (rate-salon (salon-id uint) (rating uint))
  (let
    (
      (salon (map-get? salons { salon-id: salon-id }))
    )
    (if (and (>= rating u1) (<= rating u5))
      (match salon
        salon-data
        (begin
          (map-set salons
            { salon-id: salon-id }
            (merge salon-data { rating: rating })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)
