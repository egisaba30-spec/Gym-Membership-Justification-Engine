;; title: workout-gear-to-usage-ratio-calculator
;; version: 1.0.0
;; summary: Computes the dollar amount spent on athleisure per actual squat performed
;; description: Tracks workout equipment purchases and actual exercise performance to calculate ROI on fitness investments

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-PARAMETER (err u104))
(define-constant ERR-DIVISION-BY-ZERO (err u105))

;; Equipment categories
(define-constant CATEGORY-SHOES "shoes")
(define-constant CATEGORY-APPAREL "apparel")
(define-constant CATEGORY-EQUIPMENT "equipment")
(define-constant CATEGORY-ACCESSORIES "accessories")
(define-constant CATEGORY-SUPPLEMENTS "supplements")

;; Exercise types
(define-constant EXERCISE-SQUATS "squats")
(define-constant EXERCISE-PUSHUPS "pushups")
(define-constant EXERCISE-PULLUPS "pullups")
(define-constant EXERCISE-RUNNING "running")
(define-constant EXERCISE-CYCLING "cycling")
(define-constant EXERCISE-WEIGHTS "weights")

;; Conversion constants (for normalization)
(define-constant CENTS-PER-DOLLAR u100)
(define-constant PRECISION-MULTIPLIER u1000)

;; Data Variables
(define-data-var purchase-id-nonce uint u0)
(define-data-var workout-id-nonce uint u0)
(define-data-var total-spent-all-users uint u0)
(define-data-var total-reps-all-users uint u0)

;; Data Maps

;; Purchase tracking
(define-map purchases
  { purchase-id: uint }
  {
    user: principal,
    amount: uint,
    item-name: (string-utf8 128),
    category: (string-ascii 20),
    purchase-date: uint,
    expected-uses: uint
  }
)

;; User purchase index
(define-map user-purchases
  { user: principal }
  { purchase-ids: (list 200 uint), total-spent: uint, purchase-count: uint }
)

;; Workout session tracking
(define-map workout-sessions
  { workout-id: uint }
  {
    user: principal,
    exercise-type: (string-ascii 20),
    reps: uint,
    sets: uint,
    duration-minutes: uint,
    session-date: uint,
    notes: (string-utf8 128)
  }
)

;; User workout index
(define-map user-workouts
  { user: principal }
  { workout-ids: (list 200 uint), total-reps: uint, workout-count: uint }
)

;; Exercise-specific tracking
(define-map exercise-stats
  { user: principal, exercise-type: (string-ascii 20) }
  {
    total-reps: uint,
    total-sessions: uint,
    best-single-session: uint,
    last-workout-date: uint
  }
)

;; Category spending tracking
(define-map category-spending
  { user: principal, category: (string-ascii 20) }
  { total-spent: uint, item-count: uint }
)

;; Equipment utilization tracking
(define-map equipment-usage
  { purchase-id: uint }
  { times-used: uint, last-used: uint }
)

;; Public Functions

;; Record a new purchase
(define-public (record-purchase (amount uint) (item-name (string-utf8 128)) (category (string-ascii 20)) (expected-uses uint))
  (let
    (
      (new-id (+ (var-get purchase-id-nonce) u1))
      (sender tx-sender)
      (current-time stacks-block-height)
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-category category) ERR-INVALID-PARAMETER)
    
    ;; Store purchase
    (map-set purchases
      { purchase-id: new-id }
      {
        user: sender,
        amount: amount,
        item-name: item-name,
        category: category,
        purchase-date: current-time,
        expected-uses: expected-uses
      }
    )
    
    ;; Initialize equipment usage
    (map-set equipment-usage
      { purchase-id: new-id }
      { times-used: u0, last-used: u0 }
    )
    
    ;; Update user purchase index
    (match (map-get? user-purchases { user: sender })
      existing-data
        (map-set user-purchases
          { user: sender }
          {
            purchase-ids: (unwrap-panic (as-max-len? (append (get purchase-ids existing-data) new-id) u200)),
            total-spent: (+ (get total-spent existing-data) amount),
            purchase-count: (+ (get purchase-count existing-data) u1)
          }
        )
      ;; First purchase for user
      (map-set user-purchases
        { user: sender }
        { purchase-ids: (list new-id), total-spent: amount, purchase-count: u1 }
      )
    )
    
    ;; Update category spending
    (match (map-get? category-spending { user: sender, category: category })
      existing-cat
        (map-set category-spending
          { user: sender, category: category }
          {
            total-spent: (+ (get total-spent existing-cat) amount),
            item-count: (+ (get item-count existing-cat) u1)
          }
        )
      ;; First purchase in this category
      (map-set category-spending
        { user: sender, category: category }
        { total-spent: amount, item-count: u1 }
      )
    )
    
    ;; Update global counters
    (var-set purchase-id-nonce new-id)
    (var-set total-spent-all-users (+ (var-get total-spent-all-users) amount))
    
    (ok new-id)
  )
)

;; Record a workout session
(define-public (record-workout (exercise-type (string-ascii 20)) (reps uint) (sets uint) (duration uint) (notes (string-utf8 128)))
  (let
    (
      (new-id (+ (var-get workout-id-nonce) u1))
      (sender tx-sender)
      (current-time stacks-block-height)
      (total-reps (* reps sets))
    )
    (asserts! (is-valid-exercise exercise-type) ERR-INVALID-PARAMETER)
    (asserts! (> reps u0) ERR-INVALID-AMOUNT)
    (asserts! (> sets u0) ERR-INVALID-AMOUNT)
    
    ;; Store workout session
    (map-set workout-sessions
      { workout-id: new-id }
      {
        user: sender,
        exercise-type: exercise-type,
        reps: reps,
        sets: sets,
        duration-minutes: duration,
        session-date: current-time,
        notes: notes
      }
    )
    
    ;; Update user workout index
    (match (map-get? user-workouts { user: sender })
      existing-data
        (map-set user-workouts
          { user: sender }
          {
            workout-ids: (unwrap-panic (as-max-len? (append (get workout-ids existing-data) new-id) u200)),
            total-reps: (+ (get total-reps existing-data) total-reps),
            workout-count: (+ (get workout-count existing-data) u1)
          }
        )
      ;; First workout for user
      (map-set user-workouts
        { user: sender }
        { workout-ids: (list new-id), total-reps: total-reps, workout-count: u1 }
      )
    )
    
    ;; Update exercise-specific stats
    (match (map-get? exercise-stats { user: sender, exercise-type: exercise-type })
      existing-stats
        (map-set exercise-stats
          { user: sender, exercise-type: exercise-type }
          {
            total-reps: (+ (get total-reps existing-stats) total-reps),
            total-sessions: (+ (get total-sessions existing-stats) u1),
            best-single-session: (if (> total-reps (get best-single-session existing-stats)) total-reps (get best-single-session existing-stats)),
            last-workout-date: current-time
          }
        )
      ;; First time doing this exercise
      (map-set exercise-stats
        { user: sender, exercise-type: exercise-type }
        {
          total-reps: total-reps,
          total-sessions: u1,
          best-single-session: total-reps,
          last-workout-date: current-time
        }
      )
    )
    
    ;; Update global counters
    (var-set workout-id-nonce new-id)
    (var-set total-reps-all-users (+ (var-get total-reps-all-users) total-reps))
    
    (ok new-id)
  )
)

;; Record equipment usage
(define-public (log-equipment-use (purchase-id uint))
  (let
    (
      (purchase (unwrap! (map-get? purchases { purchase-id: purchase-id }) ERR-NOT-FOUND))
      (usage (unwrap! (map-get? equipment-usage { purchase-id: purchase-id }) ERR-NOT-FOUND))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get user purchase)) ERR-NOT-AUTHORIZED)
    
    (map-set equipment-usage
      { purchase-id: purchase-id }
      {
        times-used: (+ (get times-used usage) u1),
        last-used: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get purchase details
(define-read-only (get-purchase (purchase-id uint))
  (ok (map-get? purchases { purchase-id: purchase-id }))
)

;; Get workout details
(define-read-only (get-workout (workout-id uint))
  (ok (map-get? workout-sessions { workout-id: workout-id }))
)

;; Get user's total spending
(define-read-only (get-user-spending (user principal))
  (ok (map-get? user-purchases { user: user }))
)

;; Get user's total workouts
(define-read-only (get-user-workout-stats (user principal))
  (ok (map-get? user-workouts { user: user }))
)

;; Get exercise-specific stats
(define-read-only (get-exercise-stats (user principal) (exercise-type (string-ascii 20)))
  (ok (map-get? exercise-stats { user: user, exercise-type: exercise-type }))
)

;; Get category spending
(define-read-only (get-category-spending (user principal) (category (string-ascii 20)))
  (ok (map-get? category-spending { user: user, category: category }))
)

;; Get equipment usage
(define-read-only (get-equipment-usage (purchase-id uint))
  (ok (map-get? equipment-usage { purchase-id: purchase-id }))
)

;; Calculate cost per rep for user
(define-read-only (calculate-cost-per-rep (user principal))
  (let
    (
      (spending-data (default-to { purchase-ids: (list), total-spent: u0, purchase-count: u0 } (map-get? user-purchases { user: user })))
      (workout-data (default-to { workout-ids: (list), total-reps: u0, workout-count: u0 } (map-get? user-workouts { user: user })))
      (total-spent (get total-spent spending-data))
      (total-reps (get total-reps workout-data))
    )
    (if (is-eq total-reps u0)
      (ok u0)  ;; Return 0 if no workouts yet (to avoid division by zero)
      (ok (/ (* total-spent PRECISION-MULTIPLIER) total-reps))
    )
  )
)

;; Calculate cost per rep for specific exercise
(define-read-only (calculate-exercise-cost-per-rep (user principal) (exercise-type (string-ascii 20)))
  (let
    (
      (spending-data (default-to { purchase-ids: (list), total-spent: u0, purchase-count: u0 } (map-get? user-purchases { user: user })))
      (exercise-data (default-to { total-reps: u0, total-sessions: u0, best-single-session: u0, last-workout-date: u0 } 
                                  (map-get? exercise-stats { user: user, exercise-type: exercise-type })))
      (total-spent (get total-spent spending-data))
      (exercise-reps (get total-reps exercise-data))
    )
    (if (is-eq exercise-reps u0)
      (ok u0)
      (ok (/ (* total-spent PRECISION-MULTIPLIER) exercise-reps))
    )
  )
)

;; Calculate ROI for specific purchase
(define-read-only (calculate-purchase-roi (purchase-id uint))
  (let
    (
      (purchase (unwrap! (map-get? purchases { purchase-id: purchase-id }) ERR-NOT-FOUND))
      (usage (unwrap! (map-get? equipment-usage { purchase-id: purchase-id }) ERR-NOT-FOUND))
      (times-used (get times-used usage))
      (expected-uses (get expected-uses purchase))
      (amount (get amount purchase))
    )
    (if (is-eq expected-uses u0)
      (ok { cost-per-use: u0, usage-percentage: u0 })
      (ok {
        cost-per-use: (if (is-eq times-used u0) amount (/ amount times-used)),
        usage-percentage: (/ (* times-used u100) expected-uses)
      })
    )
  )
)

;; Get justification level (higher = more justification needed)
(define-read-only (get-justification-level (user principal))
  (let
    (
      (spending-data (default-to { purchase-ids: (list), total-spent: u0, purchase-count: u0 } (map-get? user-purchases { user: user })))
      (workout-data (default-to { workout-ids: (list), total-reps: u0, workout-count: u0 } (map-get? user-workouts { user: user })))
      (total-spent (get total-spent spending-data))
      (total-workouts (get workout-count workout-data))
    )
    (if (is-eq total-workouts u0)
      (ok total-spent)  ;; Maximum justification needed if no workouts
      (ok (/ total-spent total-workouts))  ;; Cost per workout session
    )
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-spent: (var-get total-spent-all-users),
    total-reps: (var-get total-reps-all-users),
    total-purchases: (var-get purchase-id-nonce),
    total-workouts: (var-get workout-id-nonce),
    average-cost-per-rep: (if (is-eq (var-get total-reps-all-users) u0)
                            u0
                            (/ (* (var-get total-spent-all-users) PRECISION-MULTIPLIER) (var-get total-reps-all-users)))
  })
)

;; Calculate spending vs activity ratio
(define-read-only (calculate-spending-activity-ratio (user principal))
  (let
    (
      (spending-data (default-to { purchase-ids: (list), total-spent: u0, purchase-count: u0 } (map-get? user-purchases { user: user })))
      (workout-data (default-to { workout-ids: (list), total-reps: u0, workout-count: u0 } (map-get? user-workouts { user: user })))
      (items (get purchase-count spending-data))
      (sessions (get workout-count workout-data))
    )
    (ok {
      items-purchased: items,
      workout-sessions: sessions,
      ratio: (if (is-eq sessions u0) u0 (/ (* items PRECISION-MULTIPLIER) sessions))
    })
  )
)

;; Private Functions

;; Validate category
(define-private (is-valid-category (category (string-ascii 20)))
  (or
    (is-eq category CATEGORY-SHOES)
    (or
      (is-eq category CATEGORY-APPAREL)
      (or
        (is-eq category CATEGORY-EQUIPMENT)
        (or
          (is-eq category CATEGORY-ACCESSORIES)
          (is-eq category CATEGORY-SUPPLEMENTS)
        )
      )
    )
  )
)

;; Validate exercise type
(define-private (is-valid-exercise (exercise (string-ascii 20)))
  (or
    (is-eq exercise EXERCISE-SQUATS)
    (or
      (is-eq exercise EXERCISE-PUSHUPS)
      (or
        (is-eq exercise EXERCISE-PULLUPS)
        (or
          (is-eq exercise EXERCISE-RUNNING)
          (or
            (is-eq exercise EXERCISE-CYCLING)
            (is-eq exercise EXERCISE-WEIGHTS)
          )
        )
      )
    )
  )
)

