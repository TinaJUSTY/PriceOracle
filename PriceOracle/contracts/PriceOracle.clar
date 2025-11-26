;; PriceOracle - Decentralized Price Feed Protocol
;; A decentralized network for tracking and publishing asset price data on Stacks blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u600))
(define-constant err-invalid-price (err u601))
(define-constant err-invalid-confidence (err u602))
(define-constant err-unauthorized (err u603))
(define-constant err-already-exists (err u604))
(define-constant err-not-found (err u605))

;; Data Variables
(define-data-var minimum-price uint u1000) ;; Minimum price in micro-units
(define-data-var confidence-multiplier uint u150) ;; 1.5x multiplier (150%)
(define-data-var oracle-count uint u0)

;; Data Maps
(define-map price-snapshots
  { snapshot-height: uint }
  {
    low-confidence: uint,
    medium-confidence: uint,
    high-confidence: uint,
    confidence-score: uint,
    timestamp: uint
  }
)

(define-map oracle-providers
  { provider: principal }
  { is-active: bool, submissions-count: uint }
)

(define-map subscriber-settings
  { subscriber: principal }
  {
    price-limit: uint,
    auto-update: bool,
    tier-preference: (string-ascii 10)
  }
)

(define-map price-queries
  { query-id: (buff 32) }
  {
    requester: principal,
    returned-price: uint,
    confidence-tier: (string-ascii 10),
    block-height: uint,
    fulfilled: bool
  }
)

;; Read-only functions

(define-read-only (get-current-prices)
  (let ((current-height stacks-block-height))
    (default-to
      {
        low-confidence: (var-get minimum-price),
        medium-confidence: (* (var-get minimum-price) u2),
        high-confidence: (* (var-get minimum-price) u3),
        confidence-score: u50,
        timestamp: u0
      }
      (map-get? price-snapshots { snapshot-height: current-height })
    )
  )
)

(define-read-only (get-price-by-tier (confidence-tier (string-ascii 10)))
  (let ((prices (get-current-prices)))
    (if (is-eq confidence-tier "basic")
      (ok (get low-confidence prices))
      (if (is-eq confidence-tier "standard")
        (ok (get medium-confidence prices))
        (if (is-eq confidence-tier "premium")
          (ok (get high-confidence prices))
          (ok (get medium-confidence prices))
        )
      )
    )
  )
)

(define-read-only (get-subscriber-settings (subscriber principal))
  (default-to
    {
      price-limit: u10000000,
      auto-update: false,
      tier-preference: "standard"
    }
    (map-get? subscriber-settings { subscriber: subscriber })
  )
)

(define-read-only (calculate-price (confidence-tier (string-ascii 10)) (multiplier uint))
  (let ((price (unwrap! (get-price-by-tier confidence-tier) (err u0))))
    (ok (* price multiplier))
  )
)

(define-read-only (get-confidence-score)
  (ok (get confidence-score (get-current-prices)))
)

(define-read-only (is-oracle-active (provider-address principal))
  (match (map-get? oracle-providers { provider: provider-address })
    provider-info (ok (get is-active provider-info))
    (ok false)
  )
)

;; Public functions

(define-public (register-as-oracle)
  (let ((existing-provider (map-get? oracle-providers { provider: tx-sender })))
    (asserts! (is-none existing-provider) err-already-exists)
    (map-set oracle-providers
      { provider: tx-sender }
      { is-active: true, submissions-count: u0 }
    )
    (var-set oracle-count (+ (var-get oracle-count) u1))
    (ok true)
  )
)

(define-public (submit-price-data 
    (low uint) 
    (medium uint) 
    (high uint) 
    (confidence uint))
  (let ((provider-info (unwrap! (map-get? oracle-providers { provider: tx-sender }) err-unauthorized)))
    (asserts! (get is-active provider-info) err-unauthorized)
    (asserts! (and (> low u0) (> medium low) (> high medium)) err-invalid-price)
    (asserts! (<= confidence u100) err-invalid-confidence)
    
    (map-set price-snapshots
      { snapshot-height: stacks-block-height }
      {
        low-confidence: low,
        medium-confidence: medium,
        high-confidence: high,
        confidence-score: confidence,
        timestamp: stacks-block-height
      }
    )
    
    (map-set oracle-providers
      { provider: tx-sender }
      { 
        is-active: true, 
        submissions-count: (+ (get submissions-count provider-info) u1)
      }
    )
    (ok true)
  )
)

(define-public (configure-subscription 
    (limit uint) 
    (auto-updates bool) 
    (confidence-tier (string-ascii 10)))
  (begin
    (map-set subscriber-settings
      { subscriber: tx-sender }
      {
        price-limit: limit,
        auto-update: auto-updates,
        tier-preference: confidence-tier
      }
    )
    (ok true)
  )
)

(define-public (create-price-query 
    (query-id (buff 32)) 
    (confidence-tier (string-ascii 10)))
  (let ((tier-price (unwrap! (get-price-by-tier confidence-tier) err-invalid-price)))
    (map-set price-queries
      { query-id: query-id }
      {
        requester: tx-sender,
        returned-price: tier-price,
        confidence-tier: confidence-tier,
        block-height: stacks-block-height,
        fulfilled: false
      }
    )
    (ok tier-price)
  )
)

(define-public (fulfill-query (query-id (buff 32)))
  (let ((query-info (unwrap! (map-get? price-queries { query-id: query-id }) err-not-found)))
    (asserts! (is-eq (get requester query-info) tx-sender) err-unauthorized)
    (map-set price-queries
      { query-id: query-id }
      (merge query-info { fulfilled: true })
    )
    (ok true)
  )
)

;; Admin functions

(define-public (set-minimum-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-invalid-price)
    (var-set minimum-price new-price)
    (ok true)
  )
)

(define-public (set-confidence-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-multiplier u100) err-invalid-price)
    (var-set confidence-multiplier new-multiplier)
    (ok true)
  )
)

(define-public (deactivate-oracle (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((provider-info (unwrap! (map-get? oracle-providers { provider: provider }) err-not-found)))
      (map-set oracle-providers
        { provider: provider }
        (merge provider-info { is-active: false })
      )
      (ok true)
    )
  )
)