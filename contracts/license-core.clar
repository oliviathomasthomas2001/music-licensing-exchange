;; Music Licensing Exchange - Core Contract
;; Handles track registration, license issuance, royalty splits, and payment processing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-price (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-percentage (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-invalid-duration (err u108))

;; License type constants
(define-constant license-type-personal u1)
(define-constant license-type-commercial u2)
(define-constant license-type-broadcast u3)
(define-constant license-type-sync u4)
(define-constant license-type-performance u5)

;; Data Variables
(define-data-var track-id-nonce uint u0)
(define-data-var license-id-nonce uint u0)

;; Data Maps

;; Track registry: stores track metadata and ownership
(define-map tracks
  { track-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    artist: (string-ascii 100),
    metadata-uri: (string-ascii 256),
    created-at: uint,
    active: bool
  }
)

;; License configurations for each track
(define-map license-configs
  { track-id: uint, license-type: uint }
  {
    price: uint,
    duration-blocks: uint,
    max-uses: uint,
    active: bool
  }
)

;; Issued licenses
(define-map licenses
  { license-id: uint }
  {
    track-id: uint,
    licensee: principal,
    license-type: uint,
    purchase-price: uint,
    issued-at: uint,
    expires-at: uint,
    uses-remaining: uint,
    active: bool
  }
)

;; Royalty splits for tracks (supports multiple rights holders)
(define-map royalty-splits
  { track-id: uint, beneficiary: principal }
  { percentage: uint }
)

;; Track ownership verification
(define-map track-owners
  { owner: principal, track-id: uint }
  { registered: bool }
)

;; License ownership tracking
(define-map license-owners
  { licensee: principal, license-id: uint }
  { owned: bool }
)

;; Private Functions

(define-private (calculate-royalty-amount (total-price uint) (percentage uint))
  (/ (* total-price percentage) u100)
)

(define-private (is-license-valid (license-id uint))
  (let (
    (license-data (unwrap! (map-get? licenses { license-id: license-id }) false))
  )
    (and
      (get active license-data)
      (> (get expires-at license-data) stacks-block-height)
      (> (get uses-remaining license-data) u0)
    )
  )
)

;; Public Functions

;; Register a new track
(define-public (register-track (title (string-ascii 100)) (artist (string-ascii 100)) (metadata-uri (string-ascii 256)))
  (let (
    (new-track-id (+ (var-get track-id-nonce) u1))
  )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-none (map-get? tracks { track-id: new-track-id })) err-already-exists)
    
    (map-set tracks
      { track-id: new-track-id }
      {
        owner: tx-sender,
        title: title,
        artist: artist,
        metadata-uri: metadata-uri,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (map-set track-owners
      { owner: tx-sender, track-id: new-track-id }
      { registered: true }
    )
    
    (var-set track-id-nonce new-track-id)
    (ok new-track-id)
  )
)

;; Configure license terms for a track
(define-public (set-license-config (track-id uint) (license-type uint) (price uint) (duration-blocks uint) (max-uses uint))
  (let (
    (track-data (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get owner track-data)) err-owner-only)
    (asserts! (> price u0) err-invalid-price)
    (asserts! (> duration-blocks u0) err-invalid-duration)
    (asserts! (and (>= license-type license-type-personal) (<= license-type license-type-performance)) err-not-found)
    
    (map-set license-configs
      { track-id: track-id, license-type: license-type }
      {
        price: price,
        duration-blocks: duration-blocks,
        max-uses: max-uses,
        active: true
      }
    )
    (ok true)
  )
)

;; Set royalty split for a track
(define-public (set-royalty-split (track-id uint) (beneficiary principal) (percentage uint))
  (let (
    (track-data (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get owner track-data)) err-owner-only)
    (asserts! (and (> percentage u0) (<= percentage u100)) err-invalid-percentage)
    
    (map-set royalty-splits
      { track-id: track-id, beneficiary: beneficiary }
      { percentage: percentage }
    )
    (ok true)
  )
)

;; Purchase a license
(define-public (purchase-license (track-id uint) (license-type uint))
  (let (
    (track-data (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
    (config (unwrap! (map-get? license-configs { track-id: track-id, license-type: license-type }) err-not-found))
    (new-license-id (+ (var-get license-id-nonce) u1))
    (price (get price config))
    (track-owner (get owner track-data))
  )
    (asserts! (get active track-data) err-not-found)
    (asserts! (get active config) err-not-found)
    
    ;; Transfer payment to track owner
    (try! (stx-transfer? price tx-sender track-owner))
    
    ;; Issue license
    (map-set licenses
      { license-id: new-license-id }
      {
        track-id: track-id,
        licensee: tx-sender,
        license-type: license-type,
        purchase-price: price,
        issued-at: stacks-block-height,
        expires-at: (+ stacks-block-height (get duration-blocks config)),
        uses-remaining: (get max-uses config),
        active: true
      }
    )
    
    (map-set license-owners
      { licensee: tx-sender, license-id: new-license-id }
      { owned: true }
    )
    
    (var-set license-id-nonce new-license-id)
    (ok new-license-id)
  )
)

;; Record license usage
(define-public (record-usage (license-id uint))
  (let (
    (license-data (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get licensee license-data)) err-unauthorized)
    (asserts! (is-license-valid license-id) err-expired)
    
    (map-set licenses
      { license-id: license-id }
      (merge license-data { uses-remaining: (- (get uses-remaining license-data) u1) })
    )
    (ok true)
  )
)

;; Deactivate a track
(define-public (deactivate-track (track-id uint))
  (let (
    (track-data (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get owner track-data)) err-owner-only)
    (map-set tracks
      { track-id: track-id }
      (merge track-data { active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get track details
(define-read-only (get-track (track-id uint))
  (map-get? tracks { track-id: track-id })
)

;; Get license configuration
(define-read-only (get-license-config (track-id uint) (license-type uint))
  (map-get? license-configs { track-id: track-id, license-type: license-type })
)

;; Get license details
(define-read-only (get-license (license-id uint))
  (map-get? licenses { license-id: license-id })
)

;; Get royalty split
(define-read-only (get-royalty-split (track-id uint) (beneficiary principal))
  (map-get? royalty-splits { track-id: track-id, beneficiary: beneficiary })
)

;; Check if license is valid
(define-read-only (check-license-valid (license-id uint))
  (ok (is-license-valid license-id))
)

;; Get total tracks registered
(define-read-only (get-total-tracks)
  (ok (var-get track-id-nonce))
)

;; Get total licenses issued
(define-read-only (get-total-licenses)
  (ok (var-get license-id-nonce))
)

;; Check track ownership
(define-read-only (is-track-owner (owner principal) (track-id uint))
  (default-to false (get registered (map-get? track-owners { owner: owner, track-id: track-id })))
)

;; Check license ownership
(define-read-only (is-license-owner (licensee principal) (license-id uint))
  (default-to false (get owned (map-get? license-owners { licensee: licensee, license-id: license-id })))
)
