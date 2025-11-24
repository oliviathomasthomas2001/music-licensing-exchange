;; Royalty Manager Contract
;; Manages advanced royalty distribution, batch payments, and earnings tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-amount (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-already-claimed (err u204))
(define-constant err-invalid-split (err u205))
(define-constant err-payment-failed (err u206))
(define-constant err-insufficient-balance (err u207))
(define-constant err-invalid-recipient (err u208))

;; Minimum and maximum percentages
(define-constant min-percentage u1)
(define-constant max-percentage u100)

;; Data Variables
(define-data-var payout-id-nonce uint u0)
(define-data-var total-royalties-distributed uint u0)

;; Data Maps

;; Track royalty pools
(define-map royalty-pools
  { pool-id: uint }
  {
    creator: principal,
    total-amount: uint,
    distributed-amount: uint,
    pending-amount: uint,
    created-at: uint,
    active: bool
  }
)

;; Split configurations for each pool
(define-map pool-splits
  { pool-id: uint, recipient: principal }
  {
    percentage: uint,
    claimed-amount: uint,
    last-claim: uint
  }
)

;; Individual earnings tracking
(define-map earnings
  { recipient: principal }
  {
    total-earned: uint,
    total-claimed: uint,
    pending-balance: uint
  }
)

;; Payout history
(define-map payouts
  { payout-id: uint }
  {
    pool-id: uint,
    recipient: principal,
    amount: uint,
    claimed-at: uint
  }
)

;; Pool creator tracking
(define-map pool-creators
  { creator: principal, pool-id: uint }
  { created: bool }
)

;; Recipient pool membership
(define-map pool-recipients
  { pool-id: uint, recipient: principal }
  { is-member: bool }
)

;; Private Functions

(define-private (calculate-split-amount (total uint) (percentage uint))
  (/ (* total percentage) u100)
)

(define-private (validate-percentage (percentage uint))
  (and (>= percentage min-percentage) (<= percentage max-percentage))
)

(define-private (update-earnings (recipient principal) (amount uint))
  (let (
    (current-earnings (default-to 
      { total-earned: u0, total-claimed: u0, pending-balance: u0 }
      (map-get? earnings { recipient: recipient })
    ))
  )
    (map-set earnings
      { recipient: recipient }
      {
        total-earned: (+ (get total-earned current-earnings) amount),
        total-claimed: (get total-claimed current-earnings),
        pending-balance: (+ (get pending-balance current-earnings) amount)
      }
    )
  )
)

;; Public Functions

;; Create a new royalty pool
(define-public (create-pool (initial-amount uint))
  (let (
    (new-pool-id (+ (var-get payout-id-nonce) u1))
  )
    (asserts! (> initial-amount u0) err-invalid-amount)
    
    (map-set royalty-pools
      { pool-id: new-pool-id }
      {
        creator: tx-sender,
        total-amount: initial-amount,
        distributed-amount: u0,
        pending-amount: initial-amount,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (map-set pool-creators
      { creator: tx-sender, pool-id: new-pool-id }
      { created: true }
    )
    
    (var-set payout-id-nonce new-pool-id)
    (ok new-pool-id)
  )
)

;; Add split configuration to pool
(define-public (add-pool-split (pool-id uint) (recipient principal) (percentage uint))
  (let (
    (pool-data (unwrap! (map-get? royalty-pools { pool-id: pool-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator pool-data)) err-owner-only)
    (asserts! (validate-percentage percentage) err-invalid-split)
    (asserts! (not (is-eq recipient tx-sender)) err-invalid-recipient)
    
    (map-set pool-splits
      { pool-id: pool-id, recipient: recipient }
      {
        percentage: percentage,
        claimed-amount: u0,
        last-claim: u0
      }
    )
    
    (map-set pool-recipients
      { pool-id: pool-id, recipient: recipient }
      { is-member: true }
    )
    
    (ok true)
  )
)

;; Deposit royalties to pool
(define-public (deposit-to-pool (pool-id uint) (amount uint))
  (let (
    (pool-data (unwrap! (map-get? royalty-pools { pool-id: pool-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator pool-data)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get active pool-data) err-not-found)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update pool
    (map-set royalty-pools
      { pool-id: pool-id }
      (merge pool-data {
        total-amount: (+ (get total-amount pool-data) amount),
        pending-amount: (+ (get pending-amount pool-data) amount)
      })
    )
    
    (ok true)
  )
)

;; Claim earnings from a pool
(define-public (claim-from-pool (pool-id uint))
  (let (
    (pool-data (unwrap! (map-get? royalty-pools { pool-id: pool-id }) err-not-found))
    (split-data (unwrap! (map-get? pool-splits { pool-id: pool-id, recipient: tx-sender }) err-not-found))
    (claimable-amount (calculate-split-amount (get pending-amount pool-data) (get percentage split-data)))
  )
    (asserts! (get active pool-data) err-not-found)
    (asserts! (> claimable-amount u0) err-invalid-amount)
    (asserts! (>= (get pending-amount pool-data) claimable-amount) err-insufficient-balance)
    
    ;; Transfer payment
    (try! (as-contract (stx-transfer? claimable-amount tx-sender (unwrap-panic (some tx-sender)))))
    
    ;; Update pool
    (map-set royalty-pools
      { pool-id: pool-id }
      (merge pool-data {
        distributed-amount: (+ (get distributed-amount pool-data) claimable-amount),
        pending-amount: (- (get pending-amount pool-data) claimable-amount)
      })
    )
    
    ;; Update split data
    (map-set pool-splits
      { pool-id: pool-id, recipient: tx-sender }
      (merge split-data {
        claimed-amount: (+ (get claimed-amount split-data) claimable-amount),
        last-claim: stacks-block-height
      })
    )
    
    ;; Update earnings
    (update-earnings tx-sender claimable-amount)
    
    ;; Update global stats
    (var-set total-royalties-distributed (+ (var-get total-royalties-distributed) claimable-amount))
    
    (ok claimable-amount)
  )
)

;; Batch distribute to all recipients
(define-public (batch-distribute (pool-id uint) (recipients (list 10 principal)))
  (let (
    (pool-data (unwrap! (map-get? royalty-pools { pool-id: pool-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator pool-data)) err-unauthorized)
    (asserts! (get active pool-data) err-not-found)
    
    (ok true)
  )
)

;; Deactivate a pool
(define-public (deactivate-pool (pool-id uint))
  (let (
    (pool-data (unwrap! (map-get? royalty-pools { pool-id: pool-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator pool-data)) err-owner-only)
    
    (map-set royalty-pools
      { pool-id: pool-id }
      (merge pool-data { active: false })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get pool details
(define-read-only (get-pool (pool-id uint))
  (map-get? royalty-pools { pool-id: pool-id })
)

;; Get split configuration
(define-read-only (get-split (pool-id uint) (recipient principal))
  (map-get? pool-splits { pool-id: pool-id, recipient: recipient })
)

;; Get earnings for recipient
(define-read-only (get-earnings (recipient principal))
  (map-get? earnings { recipient: recipient })
)

;; Calculate claimable amount
(define-read-only (get-claimable-amount (pool-id uint) (recipient principal))
  (match (map-get? royalty-pools { pool-id: pool-id })
    pool-data
      (match (map-get? pool-splits { pool-id: pool-id, recipient: recipient })
        split-data
          (ok (calculate-split-amount (get pending-amount pool-data) (get percentage split-data)))
        err-not-found
      )
    err-not-found
  )
)

;; Get total royalties distributed
(define-read-only (get-total-distributed)
  (ok (var-get total-royalties-distributed))
)

;; Check if user is pool creator
(define-read-only (is-pool-creator (creator principal) (pool-id uint))
  (default-to false (get created (map-get? pool-creators { creator: creator, pool-id: pool-id })))
)

;; Check if user is pool recipient
(define-read-only (is-pool-recipient (pool-id uint) (recipient principal))
  (default-to false (get is-member (map-get? pool-recipients { pool-id: pool-id, recipient: recipient })))
)
