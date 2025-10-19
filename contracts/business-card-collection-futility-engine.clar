;; Business Card Collection Futility Engine Smart Contract
;; Calculates the probability that exchanged contact information will result in anything beyond LinkedIn connection purgatory

;; Define constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant linkedin-limbo-threshold u30) ;; Days before connection becomes futile
(define-constant max-futility-score u100)

;; Define data variables
(define-data-var next-card-id uint u1)
(define-data-var global-futility-rate uint u75) ;; Start pessimistic
(define-data-var total-cards-tracked uint u0)
(define-data-var successful-connections uint u0)

;; Define data maps
(define-map business-card-records
  uint
  {
    exchanger: principal,
    recipient-info: (string-ascii 200),
    exchange-context: (string-ascii 100),
    initial-enthusiasm: uint,
    current-enthusiasm: uint,
    follow-up-probability: uint,
    days-since-exchange: uint,
    linkedin-connected: bool,
    actual-follow-up: bool,
    connection-quality: uint,
    event-id: uint,
    timestamp: uint
  }
)

(define-map user-networking-stats
  principal
  {
    total-cards-collected: uint,
    total-cards-given: uint,
    successful-connections: uint,
    linkedin-connections: uint,
    average-follow-up-rate: uint,
    networking-efficiency: uint,
    purgatory-cards: uint
  }
)

(define-map connection-outcomes
  uint
  {
    outcome-type: (string-ascii 50),
    success-probability: uint,
    value-generated: uint,
    time-to-outcome: uint,
    relationship-depth: uint
  }
)

(define-map event-networking-metrics
  uint
  {
    event-name: (string-ascii 100),
    total-exchanges: uint,
    average-futility: uint,
    most-promising-connection: uint,
    biggest-networking-fail: uint,
    event-networking-roi: uint
  }
)

(define-map futility-patterns
  uint
  {
    exchange-enthusiasm-drop: uint,
    time-decay-factor: uint,
    linkedin-limbo-score: uint,
    follow-up-failure-rate: uint
  }
)

;; Public functions

;; Record a new business card exchange
(define-public (record-card-exchange (exchanger principal) (recipient-info (string-ascii 200)) (exchange-context (string-ascii 100)) (initial-enthusiasm uint) (event-id uint))
  (let (
    (card-id (var-get next-card-id))
    (current-time u1000)
  )
    (asserts! (and (>= initial-enthusiasm u1) (<= initial-enthusiasm u100)) err-invalid-input)
    (asserts! (> (len recipient-info) u0) err-invalid-input)
    
    ;; Create new card record
    (map-set business-card-records card-id {
      exchanger: exchanger,
      recipient-info: recipient-info,
      exchange-context: exchange-context,
      initial-enthusiasm: initial-enthusiasm,
      current-enthusiasm: initial-enthusiasm,
      follow-up-probability: (calculate-initial-follow-up-probability initial-enthusiasm exchange-context),
      days-since-exchange: u0,
      linkedin-connected: false,
      actual-follow-up: false,
      connection-quality: u0,
      event-id: event-id,
      timestamp: current-time
    })
    
    ;; Update counters
    (var-set next-card-id (+ card-id u1))
    (var-set total-cards-tracked (+ (var-get total-cards-tracked) u1))
    
    ;; Update user stats
    (update-user-networking-stats exchanger card-id)
    
    (ok card-id)
  )
)

;; Update connection status and calculate futility
(define-public (update-connection-status (card-id uint) (days-passed uint) (linkedin-connected bool) (actual-follow-up bool) (connection-quality uint))
  (let (
    (card-record (unwrap! (map-get? business-card-records card-id) err-not-found))
  )
    (asserts! (and (>= connection-quality u0) (<= connection-quality u100)) err-invalid-input)
    
    ;; Calculate enthusiasm decay
    (let (
      (enthusiasm-decay (calculate-enthusiasm-decay (get initial-enthusiasm card-record) days-passed))
      (new-enthusiasm (if (> (get initial-enthusiasm card-record) enthusiasm-decay)
                         (- (get initial-enthusiasm card-record) enthusiasm-decay)
                         u0))
    )
      ;; Update card record
      (map-set business-card-records card-id (merge card-record {
        days-since-exchange: days-passed,
        linkedin-connected: linkedin-connected,
        actual-follow-up: actual-follow-up,
        connection-quality: connection-quality,
        current-enthusiasm: new-enthusiasm
      }))
      
      ;; Calculate and store futility patterns
      (calculate-and-store-futility-pattern card-id)
      
      ;; Update global stats if successful connection
      (if actual-follow-up
          (var-set successful-connections (+ (var-get successful-connections) u1))
          true
      )
    )
    
    (ok true)
  )
)

;; Record connection outcome
(define-public (record-connection-outcome (card-id uint) (outcome-type (string-ascii 50)) (success-probability uint) (value-generated uint) (relationship-depth uint))
  (let (
    (card-record (unwrap! (map-get? business-card-records card-id) err-not-found))
    (time-to-outcome (get days-since-exchange card-record))
  )
    (asserts! (and (>= success-probability u0) (<= success-probability u100)) err-invalid-input)
    (asserts! (and (>= value-generated u0) (<= value-generated u100)) err-invalid-input)
    
    (map-set connection-outcomes card-id {
      outcome-type: outcome-type,
      success-probability: success-probability,
      value-generated: value-generated,
      time-to-outcome: time-to-outcome,
      relationship-depth: relationship-depth
    })
    
    ;; Update user final networking stats
    (update-user-final-networking-stats (get exchanger card-record) card-id)
    
    (ok true)
  )
)

;; Calculate networking ROI for an event
(define-public (calculate-event-networking-roi (event-id uint) (event-name (string-ascii 100)))
  (let (
    (current-time u1000)
  )
    ;; This would aggregate all cards for the event - simplified for demo
    (map-set event-networking-metrics event-id {
      event-name: event-name,
      total-exchanges: u10, ;; Would be calculated from actual data
      average-futility: (var-get global-futility-rate),
      most-promising-connection: u1,
      biggest-networking-fail: u2,
      event-networking-roi: u10
    })
    
    (ok true)
  )
)

;; Read-only functions

;; Get business card record
(define-read-only (get-card-record (card-id uint))
  (map-get? business-card-records card-id)
)

;; Get user networking statistics
(define-read-only (get-user-networking-stats (user principal))
  (map-get? user-networking-stats user)
)

;; Get connection outcome
(define-read-only (get-connection-outcome (card-id uint))
  (map-get? connection-outcomes card-id)
)

;; Get event networking metrics
(define-read-only (get-event-networking-metrics (event-id uint))
  (map-get? event-networking-metrics event-id)
)

;; Get futility pattern
(define-read-only (get-futility-pattern (card-id uint))
  (map-get? futility-patterns card-id)
)

;; Calculate current futility score for a card
(define-read-only (calculate-current-futility (card-id uint))
  (let (
    (card-record (unwrap! (map-get? business-card-records card-id) err-not-found))
    (futility-pattern (unwrap! (map-get? futility-patterns card-id) err-not-found))
  )
    (let (
      (time-factor (get time-decay-factor futility-pattern))
      (enthusiasm-factor (get exchange-enthusiasm-drop futility-pattern))
      (linkedin-factor (get linkedin-limbo-score futility-pattern))
      (follow-up-factor (get follow-up-failure-rate futility-pattern))
    )
      (let ((total-futility (+ time-factor enthusiasm-factor linkedin-factor follow-up-factor)))
        (ok (if (> total-futility max-futility-score) max-futility-score total-futility)))
    )
  )
)

;; Get global networking statistics
(define-read-only (get-global-networking-stats)
  {
    total-cards-tracked: (var-get total-cards-tracked),
    global-futility-rate: (var-get global-futility-rate),
    successful-connections: (var-get successful-connections),
    success-rate: (if (> (var-get total-cards-tracked) u0)
                     (/ (* (var-get successful-connections) u100) (var-get total-cards-tracked))
                     u0),
    next-card-id: (var-get next-card-id)
  }
)

;; Predict networking success probability
(define-read-only (predict-networking-success (initial-enthusiasm uint) (exchange-context (string-ascii 100)) (event-type (string-ascii 50)))
  (let (
    (enthusiasm-score (* initial-enthusiasm u60))
    (context-score (calculate-context-score exchange-context))
    (event-score (calculate-event-type-score event-type))
  )
    (let ((total-score (/ (+ enthusiasm-score context-score event-score) u100)))
      (ok (if (> total-score u100) u100 total-score)))
  )
)

;; Private functions

;; Calculate initial follow-up probability based on enthusiasm and context
(define-private (calculate-initial-follow-up-probability (enthusiasm uint) (context (string-ascii 100)))
  (let (
    (base-probability (/ enthusiasm u2)) ;; Start with half of enthusiasm
    (context-bonus (calculate-context-score context))
  )
    (if (> (+ base-probability context-bonus) u100) u100 (+ base-probability context-bonus))
  )
)

;; Calculate enthusiasm decay over time
(define-private (calculate-enthusiasm-decay (initial-enthusiasm uint) (days-passed uint))
  ;; Enthusiasm decays exponentially: 2% per day
  (/ (* initial-enthusiasm days-passed u2) u100)
)

;; Calculate context score bonus
(define-private (calculate-context-score (context (string-ascii 100)))
  ;; Simplified scoring - would be more sophisticated in real implementation
  (if (> (len context) u20)
      u20  ;; Detailed context = higher probability
      u10  ;; Brief context = lower probability
  )
)

;; Calculate event type score
(define-private (calculate-event-type-score (event-type (string-ascii 50)))
  ;; Different event types have different networking success rates
  u15  ;; Simplified - would check actual event type
)

;; Update user networking statistics
(define-private (update-user-networking-stats (user principal) (card-id uint))
  (let (
    (existing-stats (map-get? user-networking-stats user))
  )
    (match existing-stats
      some-stats
        (map-set user-networking-stats user (merge some-stats {
          total-cards-collected: (+ (get total-cards-collected some-stats) u1)
        }))
      (map-set user-networking-stats user {
        total-cards-collected: u1,
        total-cards-given: u0,
        successful-connections: u0,
        linkedin-connections: u0,
        average-follow-up-rate: u0,
        networking-efficiency: u0,
        purgatory-cards: u0
      })
    )
  )
)

;; Update user final networking statistics
(define-private (update-user-final-networking-stats (user principal) (card-id uint))
  (let (
    (user-stats (unwrap-panic (map-get? user-networking-stats user)))
    (card-record (unwrap-panic (map-get? business-card-records card-id)))
    (outcome (unwrap-panic (map-get? connection-outcomes card-id)))
  )
    (map-set user-networking-stats user (merge user-stats {
      successful-connections: (if (get actual-follow-up card-record)
                                 (+ (get successful-connections user-stats) u1)
                                 (get successful-connections user-stats)),
      linkedin-connections: (if (get linkedin-connected card-record)
                               (+ (get linkedin-connections user-stats) u1)
                               (get linkedin-connections user-stats)),
      networking-efficiency: (calculate-networking-efficiency user)
    }))
  )
)

;; Calculate and store futility pattern
(define-private (calculate-and-store-futility-pattern (card-id uint))
  (let (
    (card-record (unwrap-panic (map-get? business-card-records card-id)))
  )
    (let (
      (enthusiasm-drop (if (> (get initial-enthusiasm card-record) (get current-enthusiasm card-record))
                         (- (get initial-enthusiasm card-record) (get current-enthusiasm card-record))
                         u0))
      (time-decay (/ (* (get days-since-exchange card-record) u10) u7)) ;; Decay factor
      (linkedin-score (if (and (get linkedin-connected card-record) (not (get actual-follow-up card-record)))
                         u25  ;; LinkedIn limbo penalty
                         u0))
      (follow-up-failure (if (not (get actual-follow-up card-record))
                           u30
                           u0))
    )
      (map-set futility-patterns card-id {
        exchange-enthusiasm-drop: enthusiasm-drop,
        time-decay-factor: time-decay,
        linkedin-limbo-score: linkedin-score,
        follow-up-failure-rate: follow-up-failure
      })
    )
  )
)

;; Calculate networking efficiency for a user
(define-private (calculate-networking-efficiency (user principal))
  (let (
    (user-stats (unwrap-panic (map-get? user-networking-stats user)))
  )
    (if (> (get total-cards-collected user-stats) u0)
        (/ (* (get successful-connections user-stats) u100) (get total-cards-collected user-stats))
        u0
    )
  )
)

;; Calculate ROI score for an event
(define-private (calculate-roi-score (event-id uint))
  ;; Simplified calculation - would aggregate actual event data
  (if (> (var-get successful-connections) u0)
      (/ (* (var-get successful-connections) u100) (var-get total-cards-tracked))
      u5  ;; Default low ROI
  )
)

