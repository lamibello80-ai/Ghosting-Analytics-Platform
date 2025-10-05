;; title: read-receipt-anxiety-calculator
;; version: 1.0.0
;; summary: Determines optimal delay between seeing a message and responding to create existential dread
;; description: Advanced AI contract that optimizes the exact moment to respond for maximum psychological impact

;; Error codes
(define-constant ERR-INVALID-USER (err u100))
(define-constant ERR-INVALID-DELAY (err u101))
(define-constant ERR-INVALID-ANXIETY-LEVEL (err u102))
(define-constant ERR-UNAUTHORIZED (err u103))
(define-constant ERR-PATTERN-NOT-FOUND (err u104))
(define-constant ERR-INVALID-PARAMETERS (err u105))

;; Constants
(define-constant MAX-ANXIETY-LEVEL u100)
(define-constant MIN-DELAY-MINUTES u1)
(define-constant MAX-DELAY-HOURS u168) ;; 1 week
(define-constant BASELINE-ANXIETY u25)
(define-constant PRIME-ANXIETY-MULTIPLIER u3)
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables
(define-data-var total-calculations uint u0)
(define-data-var average-anxiety-level uint BASELINE-ANXIETY)
(define-data-var peak-anxiety-recorded uint u0)
(define-data-var contract-enabled bool true)

;; Data maps
(define-map user-anxiety-profiles
  { user: principal }
  {
    base-anxiety: uint,
    response-patterns: uint,
    last-calculation: uint,
    total-interactions: uint,
    peak-anxiety: uint
  }
)

(define-map response-delay-history
  { user: principal, interaction-id: uint }
  {
    message-timestamp: uint,
    optimal-delay: uint,
    anxiety-level: uint,
    impact-score: uint,
    executed: bool
  }
)

(define-map anxiety-multipliers
  { context-type: (string-ascii 32) }
  { multiplier: uint }
)

(define-map psychological-patterns
  { pattern-id: uint }
  {
    pattern-name: (string-ascii 64),
    base-multiplier: uint,
    time-sensitivity: uint,
    effectiveness: uint
  }
)

;; Public functions

;; Initialize user anxiety profile
(define-public (initialize-user-profile (base-anxiety uint))
  (begin
    (asserts! (and (>= base-anxiety u1) (<= base-anxiety MAX-ANXIETY-LEVEL)) ERR-INVALID-ANXIETY-LEVEL)
    (ok (map-set user-anxiety-profiles
      { user: tx-sender }
      {
        base-anxiety: base-anxiety,
        response-patterns: u0,
        last-calculation: stacks-block-height,
        total-interactions: u0,
        peak-anxiety: base-anxiety
      }
    ))
  )
)

;; Calculate optimal anxiety-inducing delay
(define-public (calculate-anxiety-level 
    (target-user principal) 
    (message-urgency uint) 
    (relationship-closeness uint)
    (time-of-day uint)
    (context-type (string-ascii 32)))
  (let (
    (user-profile (default-to 
      { base-anxiety: BASELINE-ANXIETY, response-patterns: u0, last-calculation: u0, total-interactions: u0, peak-anxiety: u0 }
      (map-get? user-anxiety-profiles { user: target-user })
    ))
    (context-multiplier (default-to { multiplier: u1 } (map-get? anxiety-multipliers { context-type: context-type })))
    (base-calculation (+ (get base-anxiety user-profile) (* message-urgency u2)))
    (closeness-factor (if (> relationship-closeness u50) (/ relationship-closeness u2) relationship-closeness))
    (time-factor (calculate-time-anxiety-factor time-of-day))
    (calculated-anxiety (* (* base-calculation (get multiplier context-multiplier)) 
         (/ (+ closeness-factor time-factor) u2)))
    (final-anxiety (if (> calculated-anxiety MAX-ANXIETY-LEVEL) MAX-ANXIETY-LEVEL calculated-anxiety))
  )
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (and (>= message-urgency u1) (<= message-urgency u10)) ERR-INVALID-PARAMETERS)
    (asserts! (and (>= relationship-closeness u1) (<= relationship-closeness u100)) ERR-INVALID-PARAMETERS)
    
    ;; Update statistics
    (var-set total-calculations (+ (var-get total-calculations) u1))
    (if (> final-anxiety (var-get peak-anxiety-recorded))
      (var-set peak-anxiety-recorded final-anxiety)
      true
    )
    
    ;; Update user profile
    (map-set user-anxiety-profiles 
      { user: target-user }
      (merge user-profile {
        last-calculation: stacks-block-height,
        total-interactions: (+ (get total-interactions user-profile) u1),
        peak-anxiety: (if (> final-anxiety (get peak-anxiety user-profile)) final-anxiety (get peak-anxiety user-profile))
      })
    )
    
    (ok final-anxiety)
  )
)

;; Get optimal delay based on anxiety level
(define-public (get-optimal-delay (anxiety-level uint) (base-delay uint))
  (begin
    (asserts! (and (>= anxiety-level u1) (<= anxiety-level MAX-ANXIETY-LEVEL)) ERR-INVALID-ANXIETY-LEVEL)
    (asserts! (>= base-delay MIN-DELAY-MINUTES) ERR-INVALID-DELAY)
    
    (let (
      (delay-multiplier (if (> anxiety-level u75) 
        (+ u2 (/ anxiety-level u25))
        (+ u1 (/ anxiety-level u50))
      ))
      (calculated-delay (* base-delay delay-multiplier))
      (optimal-delay (if (> calculated-delay (* MAX-DELAY-HOURS u60)) (* MAX-DELAY-HOURS u60) calculated-delay))
    )
      (ok optimal-delay)
    )
  )
)

;; Update response pattern for user
(define-public (update-response-pattern 
    (target-user principal)
    (interaction-id uint)
    (actual-delay uint)
    (measured-impact uint))
  (let (
    (user-profile (unwrap! (map-get? user-anxiety-profiles { user: target-user }) ERR-INVALID-USER))
  )
    (asserts! (and (>= measured-impact u1) (<= measured-impact u100)) ERR-INVALID-PARAMETERS)
    
    (map-set response-delay-history
      { user: target-user, interaction-id: interaction-id }
      {
        message-timestamp: stacks-block-height,
        optimal-delay: actual-delay,
        anxiety-level: (get base-anxiety user-profile),
        impact-score: measured-impact,
        executed: true
      }
    )
    
    (map-set user-anxiety-profiles
      { user: target-user }
      (merge user-profile {
        response-patterns: (+ (get response-patterns user-profile) u1)
      })
    )
    
    (ok true)
  )
)

;; Set anxiety multiplier for context type
(define-public (set-anxiety-multiplier (context-type (string-ascii 32)) (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= multiplier u1) (<= multiplier u10)) ERR-INVALID-PARAMETERS)
    
    (ok (map-set anxiety-multipliers
      { context-type: context-type }
      { multiplier: multiplier }
    ))
  )
)

;; Read-only functions

;; Get user anxiety profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-anxiety-profiles { user: user })
)

;; Get response delay history
(define-read-only (get-delay-history (user principal) (interaction-id uint))
  (map-get? response-delay-history { user: user, interaction-id: interaction-id })
)

;; Get impact score for specific interaction
(define-read-only (get-impact-score (user principal) (interaction-id uint))
  (match (map-get? response-delay-history { user: user, interaction-id: interaction-id })
    history (some (get impact-score history))
    none
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-calculations: (var-get total-calculations),
    average-anxiety: (var-get average-anxiety-level),
    peak-anxiety: (var-get peak-anxiety-recorded),
    contract-enabled: (var-get contract-enabled)
  }
)

;; Calculate predicted anxiety increase
(define-read-only (predict-anxiety-increase (current-level uint) (delay-hours uint))
  (let (
    (time-factor (/ delay-hours u24)) ;; Days
    (increase-rate (if (> current-level u50) u15 u10))
    (predicted-increase (* time-factor increase-rate))
  )
    (let ((new-level (+ current-level predicted-increase)))
      (if (> new-level MAX-ANXIETY-LEVEL) MAX-ANXIETY-LEVEL new-level)
    )
  )
)

;; Private functions

;; Calculate time-based anxiety factor
(define-private (calculate-time-anxiety-factor (hour-of-day uint))
  (if (or (< hour-of-day u6) (> hour-of-day u22))
    u40  ;; Late night/early morning increases anxiety
    (if (or (and (>= hour-of-day u9) (<= hour-of-day u17)))
      u20  ;; Work hours moderate anxiety
      u30  ;; Evening hours baseline anxiety
    )
  )
)

;; Calculate compound anxiety effect using iterative approach
(define-private (compound-anxiety (base uint) (multiplier uint) (iterations uint))
  (let (
    (compound-factor (if (> iterations u0) (+ u100 (* multiplier iterations)) u100))
    (final-result (/ (* base compound-factor) u100))
  )
    (if (> final-result MAX-ANXIETY-LEVEL) MAX-ANXIETY-LEVEL final-result)
  )
)

;; Validate anxiety parameters
(define-private (validate-anxiety-params (level uint) (delay uint))
  (and 
    (>= level u1)
    (<= level MAX-ANXIETY-LEVEL)
    (>= delay MIN-DELAY-MINUTES)
    (<= delay (* MAX-DELAY-HOURS u60))
  )
)

