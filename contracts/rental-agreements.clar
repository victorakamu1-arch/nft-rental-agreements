;; NFT-Based Real Estate Rental Agreements
;; A smart contract for managing property lease agreements as NFTs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-not-active (err u105))
(define-constant err-already-paid (err u106))
(define-constant err-insufficient-amount (err u107))
(define-constant err-lease-expired (err u108))
(define-constant err-lease-not-expired (err u109))
(define-constant err-property-occupied (err u110))
(define-constant err-invalid-status (err u111))
(define-constant err-not-tenant (err u112))
(define-constant err-not-landlord (err u113))

;; Agreement status constants
(define-constant status-pending u0)
(define-constant status-active u1)
(define-constant status-expired u2)
(define-constant status-terminated u3)
(define-constant status-renewed u4)

;; Property status constants
(define-constant property-available u0)
(define-constant property-occupied u1)
(define-constant property-maintenance u2)

;; Data Variables
(define-data-var last-property-id uint u0)
(define-data-var last-agreement-id uint u0)
(define-data-var last-payment-id uint u0)
(define-data-var late-fee-percentage uint u5) ;; 5% late fee
(define-data-var grace-period-days uint u5) ;; 5 days grace period

;; Data Maps

;; Property records
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    property-address: (string-ascii 256),
    property-type: (string-ascii 64),
    monthly-rent: uint,
    security-deposit: uint,
    bedrooms: uint,
    bathrooms: uint,
    square-footage: uint,
    status: uint,
    created-at: uint,
    current-agreement-id: (optional uint)
  }
)

;; Rental agreement records
(define-map rental-agreements
  { agreement-id: uint }
  {
    property-id: uint,
    landlord: principal,
    tenant: (optional principal),
    monthly-rent: uint,
    security-deposit-amount: uint,
    lease-start-date: uint,
    lease-end-date: uint,
    deposit-paid: bool,
    total-paid: uint,
    last-payment-date: uint,
    status: uint,
    created-at: uint,
    terms-hash: (buff 32)
  }
)

;; Payment records
(define-map payments
  { payment-id: uint }
  {
    agreement-id: uint,
    payer: principal,
    amount: uint,
    payment-type: (string-ascii 32),
    payment-date: uint,
    period-start: uint,
    period-end: uint,
    late-fee: uint
  }
)

;; NFT ownership tracking
(define-map agreement-owners
  { agreement-id: uint }
  { owner: principal }
)

;; Tenant to agreement mapping
(define-map tenant-agreements
  { tenant: principal }
  { agreement-ids: (list 50 uint) }
)

;; Landlord to property mapping
(define-map landlord-properties
  { landlord: principal }
  { property-ids: (list 100 uint) }
)

;; Payment history per agreement
(define-map agreement-payments
  { agreement-id: uint }
  { payment-ids: (list 200 uint) }
)

;; Read-only functions

(define-read-only (get-property-info (property-id uint))
  (ok (map-get? properties { property-id: property-id }))
)

(define-read-only (get-agreement-details (agreement-id uint))
  (ok (map-get? rental-agreements { agreement-id: agreement-id }))
)

(define-read-only (get-payment-info (payment-id uint))
  (ok (map-get? payments { payment-id: payment-id }))
)

(define-read-only (get-agreement-owner (agreement-id uint))
  (ok (map-get? agreement-owners { agreement-id: agreement-id }))
)

(define-read-only (get-tenant-agreements (tenant principal))
  (ok (map-get? tenant-agreements { tenant: tenant }))
)

(define-read-only (get-landlord-properties (landlord principal))
  (ok (map-get? landlord-properties { landlord: landlord }))
)

(define-read-only (get-agreement-payments (agreement-id uint))
  (ok (map-get? agreement-payments { agreement-id: agreement-id }))
)

(define-read-only (get-late-fee-percentage)
  (ok (var-get late-fee-percentage))
)

(define-read-only (get-grace-period)
  (ok (var-get grace-period-days))
)

(define-read-only (verify-tenant (agreement-id uint) (tenant principal))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) (err err-not-found)))
    )
    (ok (is-eq (some tenant) (get tenant agreement)))
  )
)

(define-read-only (calculate-outstanding-balance (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
      (current-time stacks-block-height)
      (lease-start (get lease-start-date agreement))
      (lease-end (get lease-end-date agreement))
      (monthly-rent (get monthly-rent agreement))
      (total-paid (get total-paid agreement))
      (months-elapsed (/ (- current-time lease-start) u144)) ;; Assuming ~144 blocks per day, 30 days per month
      (expected-payment (* monthly-rent months-elapsed))
    )
    (if (> expected-payment total-paid)
      (ok (- expected-payment total-paid))
      (ok u0)
    )
  )
)

(define-read-only (check-lease-status (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
      (current-time stacks-block-height)
      (lease-end (get lease-end-date agreement))
    )
    (if (>= current-time lease-end)
      (ok "expired")
      (if (is-eq (get status agreement) status-active)
        (ok "active")
        (if (is-eq (get status agreement) status-pending)
          (ok "pending")
          (if (is-eq (get status agreement) status-terminated)
            (ok "terminated")
            (ok "renewed")
          )
        )
      )
    )
  )
)

;; Private functions

(define-private (add-property-to-landlord (landlord principal) (property-id uint))
  (let
    (
      (current-properties (default-to { property-ids: (list) } (map-get? landlord-properties { landlord: landlord })))
      (property-list (get property-ids current-properties))
    )
    (map-set landlord-properties
      { landlord: landlord }
      { property-ids: (unwrap-panic (as-max-len? (append property-list property-id) u100)) }
    )
  )
)

(define-private (add-agreement-to-tenant (tenant principal) (agreement-id uint))
  (let
    (
      (current-agreements (default-to { agreement-ids: (list) } (map-get? tenant-agreements { tenant: tenant })))
      (agreement-list (get agreement-ids current-agreements))
    )
    (map-set tenant-agreements
      { tenant: tenant }
      { agreement-ids: (unwrap-panic (as-max-len? (append agreement-list agreement-id) u50)) }
    )
  )
)

(define-private (add-payment-to-agreement (agreement-id uint) (payment-id uint))
  (let
    (
      (current-payments (default-to { payment-ids: (list) } (map-get? agreement-payments { agreement-id: agreement-id })))
      (payment-list (get payment-ids current-payments))
    )
    (map-set agreement-payments
      { agreement-id: agreement-id }
      { payment-ids: (unwrap-panic (as-max-len? (append payment-list payment-id) u200)) }
    )
  )
)

(define-private (calculate-late-fee (amount uint))
  (* amount (/ (var-get late-fee-percentage) u100))
)

;; Public functions

;; Initialize a new property
(define-public (initialize-property 
  (property-address (string-ascii 256))
  (property-type (string-ascii 64))
  (monthly-rent uint)
  (security-deposit uint)
  (bedrooms uint)
  (bathrooms uint)
  (square-footage uint)
  )
  (let
    (
      (new-property-id (+ (var-get last-property-id) u1))
    )
    (asserts! (> monthly-rent u0) err-invalid-params)
    (asserts! (> security-deposit u0) err-invalid-params)
    
    (map-set properties
      { property-id: new-property-id }
      {
        owner: tx-sender,
        property-address: property-address,
        property-type: property-type,
        monthly-rent: monthly-rent,
        security-deposit: security-deposit,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        square-footage: square-footage,
        status: property-available,
        created-at: stacks-block-height,
        current-agreement-id: none
      }
    )
    
    (add-property-to-landlord tx-sender new-property-id)
    (var-set last-property-id new-property-id)
    (ok new-property-id)
  )
)

;; Update property status
(define-public (update-property-status (property-id uint) (new-status uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    (asserts! (<= new-status property-maintenance) err-invalid-status)
    
    (map-set properties
      { property-id: property-id }
      (merge property { status: new-status })
    )
    (ok true)
  )
)

;; Create a new rental agreement
(define-public (create-rental-agreement
  (property-id uint)
  (lease-duration-blocks uint)
  (terms-hash (buff 32))
  )
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (new-agreement-id (+ (var-get last-agreement-id) u1))
      (lease-start stacks-block-height)
      (lease-end (+ stacks-block-height lease-duration-blocks))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    (asserts! (is-eq (get status property) property-available) err-property-occupied)
    (asserts! (> lease-duration-blocks u0) err-invalid-params)
    
    (map-set rental-agreements
      { agreement-id: new-agreement-id }
      {
        property-id: property-id,
        landlord: tx-sender,
        tenant: none,
        monthly-rent: (get monthly-rent property),
        security-deposit-amount: (get security-deposit property),
        lease-start-date: lease-start,
        lease-end-date: lease-end,
        deposit-paid: false,
        total-paid: u0,
        last-payment-date: u0,
        status: status-pending,
        created-at: stacks-block-height,
        terms-hash: terms-hash
      }
    )
    
    (map-set agreement-owners
      { agreement-id: new-agreement-id }
      { owner: tx-sender }
    )
    
    (map-set properties
      { property-id: property-id }
      (merge property { 
        status: property-occupied,
        current-agreement-id: (some new-agreement-id)
      })
    )
    
    (var-set last-agreement-id new-agreement-id)
    (ok new-agreement-id)
  )
)

;; Tenant accepts the rental agreement
(define-public (accept-agreement (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
    )
    (asserts! (is-eq (get status agreement) status-pending) err-invalid-status)
    (asserts! (is-none (get tenant agreement)) err-already-exists)
    
    (map-set rental-agreements
      { agreement-id: agreement-id }
      (merge agreement { 
        tenant: (some tx-sender),
        status: status-active
      })
    )
    
    (add-agreement-to-tenant tx-sender agreement-id)
    
    (map-set agreement-owners
      { agreement-id: agreement-id }
      { owner: tx-sender }
    )
    
    (ok true)
  )
)

;; Record a payment
(define-public (record-payment
  (agreement-id uint)
  (amount uint)
  (payment-type (string-ascii 32))
  (period-start uint)
  (period-end uint)
  )
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
      (new-payment-id (+ (var-get last-payment-id) u1))
      (current-time stacks-block-height)
      (is-late (> current-time (+ period-end (* (var-get grace-period-days) u144))))
      (late-fee-amount (if is-late (calculate-late-fee amount) u0))
      (total-amount (+ amount late-fee-amount))
    )
    (asserts! (is-eq (get status agreement) status-active) err-not-active)
    (asserts! (is-eq (some tx-sender) (get tenant agreement)) err-not-tenant)
    (asserts! (> amount u0) err-invalid-params)
    
    (map-set payments
      { payment-id: new-payment-id }
      {
        agreement-id: agreement-id,
        payer: tx-sender,
        amount: amount,
        payment-type: payment-type,
        payment-date: current-time,
        period-start: period-start,
        period-end: period-end,
        late-fee: late-fee-amount
      }
    )
    
    (map-set rental-agreements
      { agreement-id: agreement-id }
      (merge agreement {
        total-paid: (+ (get total-paid agreement) total-amount),
        last-payment-date: current-time
      })
    )
    
    (add-payment-to-agreement agreement-id new-payment-id)
    (var-set last-payment-id new-payment-id)
    (ok new-payment-id)
  )
)

;; Process security deposit payment
(define-public (pay-security-deposit (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get tenant agreement)) err-not-tenant)
    (asserts! (not (get deposit-paid agreement)) err-already-paid)
    
    (map-set rental-agreements
      { agreement-id: agreement-id }
      (merge agreement { deposit-paid: true })
    )
    
    (ok true)
  )
)

;; Release security deposit back to tenant
(define-public (release-deposit (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get landlord agreement)) err-not-landlord)
    (asserts! (get deposit-paid agreement) err-not-found)
    (asserts! (or 
      (is-eq (get status agreement) status-expired)
      (is-eq (get status agreement) status-terminated)
    ) err-lease-not-expired)
    
    (ok true)
  )
)

;; Claim security deposit for damages
(define-public (claim-deposit (agreement-id uint) (claim-amount uint))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get landlord agreement)) err-not-landlord)
    (asserts! (get deposit-paid agreement) err-not-found)
    (asserts! (<= claim-amount (get security-deposit-amount agreement)) err-insufficient-amount)
    (asserts! (or 
      (is-eq (get status agreement) status-expired)
      (is-eq (get status agreement) status-terminated)
    ) err-lease-not-expired)
    
    (ok true)
  )
)

;; Terminate agreement
(define-public (terminate-agreement (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
      (property (unwrap! (map-get? properties { property-id: (get property-id agreement) }) err-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get landlord agreement))
      (is-eq (some tx-sender) (get tenant agreement))
    ) err-unauthorized)
    (asserts! (is-eq (get status agreement) status-active) err-invalid-status)
    
    (map-set rental-agreements
      { agreement-id: agreement-id }
      (merge agreement { status: status-terminated })
    )
    
    (map-set properties
      { property-id: (get property-id agreement) }
      (merge property { 
        status: property-available,
        current-agreement-id: none
      })
    )
    
    (ok true)
  )
)

;; Renew agreement
(define-public (renew-agreement (agreement-id uint) (new-duration-blocks uint) (new-rent uint))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get landlord agreement)) err-not-landlord)
    (asserts! (>= current-time (get lease-end-date agreement)) err-lease-not-expired)
    (asserts! (> new-duration-blocks u0) err-invalid-params)
    (asserts! (> new-rent u0) err-invalid-params)
    
    (map-set rental-agreements
      { agreement-id: agreement-id }
      (merge agreement {
        lease-start-date: current-time,
        lease-end-date: (+ current-time new-duration-blocks),
        monthly-rent: new-rent,
        status: status-renewed,
        total-paid: u0,
        last-payment-date: u0
      })
    )
    
    (ok true)
  )
)

;; Transfer lease to new tenant
(define-public (transfer-lease (agreement-id uint) (new-tenant principal))
  (let
    (
      (agreement (unwrap! (map-get? rental-agreements { agreement-id: agreement-id }) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get tenant agreement)) err-not-tenant)
    (asserts! (is-eq (get status agreement) status-active) err-not-active)
    
    (map-set rental-agreements
      { agreement-id: agreement-id }
      (merge agreement { tenant: (some new-tenant) })
    )
    
    (map-set agreement-owners
      { agreement-id: agreement-id }
      { owner: new-tenant }
    )
    
    (add-agreement-to-tenant new-tenant agreement-id)
    
    (ok true)
  )
)

;; Administrative function to update late fee percentage
(define-public (set-late-fee-percentage (new-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-percentage u20) err-invalid-params) ;; Max 20% late fee
    (var-set late-fee-percentage new-percentage)
    (ok true)
  )
)

;; Administrative function to update grace period
(define-public (set-grace-period (new-days uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-days u30) err-invalid-params) ;; Max 30 days grace
    (var-set grace-period-days new-days)
    (ok true)
  )
)

;; title: rental-agreements
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

