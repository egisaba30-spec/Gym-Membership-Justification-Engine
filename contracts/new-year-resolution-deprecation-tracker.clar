;; title: new-year-resolution-deprecation-tracker
;; version: 1.0.0
;; summary: Monitors the half-life of January fitness commitments with exponential decay modeling
;; description: Tracks fitness resolutions, calculates decay over time, and provides justification metrics for gym memberships

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-STATUS (err u104))
(define-constant ERR-INVALID-DECAY (err u105))

;; Resolution statuses
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-STRUGGLING "struggling")
(define-constant STATUS-ABANDONED "abandoned")
(define-constant STATUS-COMPLETED "completed")

;; Decay constants (in basis points, 10000 = 100%)
(define-constant DECAY-RATE-WEEKLY u200)  ;; 2% decay per week
(define-constant MAX-COMMITMENT-LEVEL u100)
(define-constant MIN-COMMITMENT-LEVEL u0)

;; Data Variables
(define-data-var resolution-id-nonce uint u0)
(define-data-var total-resolutions uint u0)
(define-data-var total-abandoned uint u0)
(define-data-var total-completed uint u0)

;; Data Maps

;; Resolution storage
(define-map resolutions
  { resolution-id: uint }
  {
    user: principal,
    commitment-level: uint,
    start-date: uint,
    last-checkin: uint,
    description: (string-utf8 256),
    status: (string-ascii 20),
    check-ins: uint,
    current-decay: uint,
    weeks-elapsed: uint
  }
)

;; User resolution index
(define-map user-resolutions
  { user: principal }
  { resolution-ids: (list 100 uint), count: uint }
)

;; Check-in history
(define-map checkin-history
  { resolution-id: uint, checkin-number: uint }
  {
    checkin-date: uint,
    attendance-count: uint,
    motivation-level: uint,
    notes: (string-utf8 128)
  }
)

;; Gym visit tracking
(define-map gym-visits
  { user: principal, visit-id: uint }
  {
    visit-date: uint,
    duration-minutes: uint,
    activities: (string-utf8 128)
  }
)

(define-map user-visit-counter
  { user: principal }
  { visit-count: uint }
)

;; Public Functions

;; Create a new fitness resolution
(define-public (create-resolution (commitment uint) (description (string-utf8 256)))
  (let
    (
      (new-id (+ (var-get resolution-id-nonce) u1))
      (sender tx-sender)
      (current-time stacks-block-height)
    )
    (asserts! (<= commitment MAX-COMMITMENT-LEVEL) ERR-INVALID-AMOUNT)
    (asserts! (>= commitment MIN-COMMITMENT-LEVEL) ERR-INVALID-AMOUNT)
    
    ;; Store resolution
    (map-set resolutions
      { resolution-id: new-id }
      {
        user: sender,
        commitment-level: commitment,
        start-date: current-time,
        last-checkin: current-time,
        description: description,
        status: STATUS-ACTIVE,
        check-ins: u0,
        current-decay: u0,
        weeks-elapsed: u0
      }
    )
    
    ;; Update user index
    (match (map-get? user-resolutions { user: sender })
      existing-data
        (map-set user-resolutions
          { user: sender }
          {
            resolution-ids: (unwrap-panic (as-max-len? (append (get resolution-ids existing-data) new-id) u100)),
            count: (+ (get count existing-data) u1)
          }
        )
      ;; First resolution for user
      (map-set user-resolutions
        { user: sender }
        { resolution-ids: (list new-id), count: u1 }
      )
    )
    
    ;; Update counters
    (var-set resolution-id-nonce new-id)
    (var-set total-resolutions (+ (var-get total-resolutions) u1))
    
    (ok new-id)
  )
)

;; Record a check-in for a resolution
(define-public (record-checkin (resolution-id uint) (attendance uint) (motivation uint) (notes (string-utf8 128)))
  (let
    (
      (resolution (unwrap! (map-get? resolutions { resolution-id: resolution-id }) ERR-NOT-FOUND))
      (sender tx-sender)
      (current-time stacks-block-height)
      (weeks-passed (calculate-weeks-elapsed (get last-checkin resolution) current-time))
      (new-decay (calculate-decay (get current-decay resolution) weeks-passed))
      (new-checkin-count (+ (get check-ins resolution) u1))
    )
    ;; Verify authorization
    (asserts! (is-eq sender (get user resolution)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status resolution) STATUS-ABANDONED)) ERR-INVALID-STATUS)
    
    ;; Store check-in
    (map-set checkin-history
      { resolution-id: resolution-id, checkin-number: new-checkin-count }
      {
        checkin-date: current-time,
        attendance-count: attendance,
        motivation-level: motivation,
        notes: notes
      }
    )
    
    ;; Update resolution with new decay and check-in
    (map-set resolutions
      { resolution-id: resolution-id }
      (merge resolution {
        last-checkin: current-time,
        check-ins: new-checkin-count,
        current-decay: new-decay,
        weeks-elapsed: (+ (get weeks-elapsed resolution) weeks-passed),
        status: (determine-status motivation new-decay)
      })
    )
    
    (ok true)
  )
)

;; Record gym visit
(define-public (record-gym-visit (duration uint) (activities (string-utf8 128)))
  (let
    (
      (sender tx-sender)
      (visit-count (default-to { visit-count: u0 } (map-get? user-visit-counter { user: sender })))
      (new-visit-id (+ (get visit-count visit-count) u1))
    )
    (map-set gym-visits
      { user: sender, visit-id: new-visit-id }
      {
        visit-date: stacks-block-height,
        duration-minutes: duration,
        activities: activities
      }
    )
    
    (map-set user-visit-counter
      { user: sender }
      { visit-count: new-visit-id }
    )
    
    (ok new-visit-id)
  )
)

;; Update resolution status manually
(define-public (update-resolution-status (resolution-id uint) (new-status (string-ascii 20)))
  (let
    (
      (resolution (unwrap! (map-get? resolutions { resolution-id: resolution-id }) ERR-NOT-FOUND))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get user resolution)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    
    ;; Update global counters
    (if (is-eq new-status STATUS-ABANDONED)
      (var-set total-abandoned (+ (var-get total-abandoned) u1))
      (if (is-eq new-status STATUS-COMPLETED)
        (var-set total-completed (+ (var-get total-completed) u1))
        true
      )
    )
    
    (map-set resolutions
      { resolution-id: resolution-id }
      (merge resolution { status: new-status })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get resolution details
(define-read-only (get-resolution (resolution-id uint))
  (ok (map-get? resolutions { resolution-id: resolution-id }))
)

;; Get user's resolutions
(define-read-only (get-user-resolutions (user principal))
  (ok (map-get? user-resolutions { user: user }))
)

;; Get check-in details
(define-read-only (get-checkin (resolution-id uint) (checkin-number uint))
  (ok (map-get? checkin-history { resolution-id: resolution-id, checkin-number: checkin-number }))
)

;; Get gym visit
(define-read-only (get-gym-visit (user principal) (visit-id uint))
  (ok (map-get? gym-visits { user: user, visit-id: visit-id }))
)

;; Get user visit count
(define-read-only (get-user-visit-count (user principal))
  (ok (default-to { visit-count: u0 } (map-get? user-visit-counter { user: user })))
)

;; Calculate decay factor
(define-read-only (calculate-decay-factor (resolution-id uint))
  (match (map-get? resolutions { resolution-id: resolution-id })
    resolution
      (ok (get current-decay resolution))
    ERR-NOT-FOUND
  )
)

;; Calculate cost per visit
(define-read-only (calculate-cost-per-visit (user principal) (monthly-fee uint))
  (let
    (
      (visit-data (default-to { visit-count: u0 } (map-get? user-visit-counter { user: user })))
      (visits (get visit-count visit-data))
    )
    (if (is-eq visits u0)
      (ok monthly-fee)  ;; If no visits, cost per visit equals full monthly fee
      (ok (/ monthly-fee visits))
    )
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-resolutions: (var-get total-resolutions),
    total-abandoned: (var-get total-abandoned),
    total-completed: (var-get total-completed),
    abandonment-rate: (calculate-abandonment-rate)
  })
)

;; Get survival rate (opposite of abandonment)
(define-read-only (get-survival-rate)
  (let
    (
      (total (var-get total-resolutions))
      (abandoned (var-get total-abandoned))
    )
    (if (is-eq total u0)
      (ok u100)  ;; 100% if no data
      (ok (/ (* (- total abandoned) u100) total))
    )
  )
)

;; Private Functions

;; Calculate weeks elapsed between two block heights
(define-private (calculate-weeks-elapsed (start uint) (end uint))
  (let
    (
      (blocks-diff (- end start))
      ;; Assuming ~144 blocks per day, ~1008 blocks per week
      (weeks (/ blocks-diff u1008))
    )
    weeks
  )
)

;; Calculate exponential decay
(define-private (calculate-decay (current-decay uint) (weeks uint))
  (if (is-eq weeks u0)
    current-decay
    (+ current-decay (* weeks DECAY-RATE-WEEKLY))
  )
)

;; Determine status based on motivation and decay
(define-private (determine-status (motivation uint) (decay uint))
  (if (>= decay u5000)  ;; 50% decay
    STATUS-ABANDONED
    (if (and (< motivation u30) (>= decay u2000))  ;; Low motivation + 20% decay
      STATUS-STRUGGLING
      STATUS-ACTIVE
    )
  )
)

;; Validate status string
(define-private (is-valid-status (status (string-ascii 20)))
  (or
    (is-eq status STATUS-ACTIVE)
    (or
      (is-eq status STATUS-STRUGGLING)
      (or
        (is-eq status STATUS-ABANDONED)
        (is-eq status STATUS-COMPLETED)
      )
    )
  )
)

;; Calculate abandonment rate
(define-private (calculate-abandonment-rate)
  (let
    (
      (total (var-get total-resolutions))
      (abandoned (var-get total-abandoned))
    )
    (if (is-eq total u0)
      u0
      (/ (* abandoned u100) total)
    )
  )
)

