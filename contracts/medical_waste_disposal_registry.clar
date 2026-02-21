;; title: medical_waste_disposal_registry
;; version: 1.0.0
;; summary: Smart contract for Medical Waste Disposal Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-QUANTITY u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INACTIVE-FACILITY u403)

(define-map facilities
  {facility-id: uint}
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    is-active: bool,
    created-at: uint,
    total-disposed: uint
  }
)

(define-map disposal-records
  {record-id: uint}
  {
    facility-id: uint,
    waste-type: (string-ascii 50),
    quantity-kg: uint,
    disposal-method: (string-ascii 50),
    timestamp: uint,
    registered-by: principal
  }
)

(define-map facility-operators
  {facility-id: uint}
  {operator: principal}
)

(define-data-var next-facility-id uint u1)
(define-data-var next-record-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-public (register-facility
  (facility-id uint)
  (name (string-ascii 100))
  (license-number (string-ascii 50))
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? facilities {facility-id: facility-id})) (err ERR-ALREADY-EXISTS))
    (map-set facilities
      {facility-id: facility-id}
      {
        name: name,
        license-number: license-number,
        is-active: true,
        created-at: burn-block-height,
        total-disposed: u0
      }
    )
    (map-set facility-operators {facility-id: facility-id} {operator: tx-sender})
    (ok facility-id)
  )
)

(define-public (record-disposal
  (facility-id uint)
  (waste-type (string-ascii 50))
  (quantity-kg uint)
  (disposal-method (string-ascii 50))
)
  (let (
    (facility (map-get? facilities {facility-id: facility-id}))
    (record-id (var-get next-record-id))
  )
    (asserts! (is-some facility) (err ERR-NOT-FOUND))
    (asserts! (> quantity-kg u0) (err ERR-INVALID-QUANTITY))
    (match facility
      facility-data
      (begin
        (asserts! (get is-active facility-data) (err ERR-INACTIVE-FACILITY))
        (map-set disposal-records
          {record-id: record-id}
          {
            facility-id: facility-id,
            waste-type: waste-type,
            quantity-kg: quantity-kg,
            disposal-method: disposal-method,
            timestamp: burn-block-height,
            registered-by: tx-sender
          }
        )
        (map-set facilities
          {facility-id: facility-id}
          (merge facility-data
            {total-disposed: (+ (get total-disposed facility-data) quantity-kg)}
          )
        )
        (var-set next-record-id (+ record-id u1))
        (ok record-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-facility (facility-id uint))
  (let (
    (facility (map-get? facilities {facility-id: facility-id}))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-some facility) (err ERR-NOT-FOUND))
    (match facility
      facility-data
      (begin
        (map-set facilities
          {facility-id: facility-id}
          (merge facility-data {is-active: false})
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-facility-info (facility-id uint))
  (map-get? facilities {facility-id: facility-id})
)

(define-read-only (get-disposal-record (record-id uint))
  (map-get? disposal-records {record-id: record-id})
)

(define-read-only (get-facility-total-disposed (facility-id uint))
  (match (map-get? facilities {facility-id: facility-id})
    facility-data (ok (get total-disposed facility-data))
    (err ERR-NOT-FOUND)
  )
)
