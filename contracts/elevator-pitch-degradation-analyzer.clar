;; Elevator Pitch Degradation Analyzer Smart Contract
;; Tracks the inevitable decline from professional introductions to incoherent mumbling

;; Define constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))

;; Define data variables
(define-data-var next-pitch-id uint u1)
(define-data-var global-degradation-rate uint u0)
(define-data-var total-pitches-tracked uint u0)

;; Define data maps
(define-map pitch-records 
  uint 
  {
    presenter: principal,
    initial-confidence: uint,
    current-confidence: uint,
    word-count: uint,
    coherence-score: uint,
    mumbling-incidents: uint,
    timestamp: uint,
    event-id: uint,
    pitch-duration: uint,
    audience-size: uint
  }
)

(define-map user-pitch-history
  principal
  {
    total-pitches: uint,
    average-confidence: uint,
    worst-performance: uint,
    best-performance: uint,
    total-mumbling-incidents: uint
  }
)

(define-map event-analytics
  uint
  {
    event-name: (string-ascii 100),
    total-pitches: uint,
    average-degradation: uint,
    worst-pitch-id: uint,
    best-pitch-id: uint,
    created-at: uint
  }
)

(define-map degradation-patterns
  uint
  {
    time-interval: uint,
    confidence-drop: uint,
    coherence-loss: uint,
    vocabulary-entropy: uint
  }
)

;; Public functions

;; Initialize a new pitch tracking session
(define-public (start-pitch-tracking (presenter principal) (initial-confidence uint) (event-id uint) (audience-size uint))
  (let (
    (pitch-id (var-get next-pitch-id))
    (current-time u1000)
  )
    (asserts! (and (>= initial-confidence u1) (<= initial-confidence u100)) err-invalid-input)
    (asserts! (> audience-size u0) err-invalid-input)
    
    ;; Create new pitch record
    (map-set pitch-records pitch-id {
      presenter: presenter,
      initial-confidence: initial-confidence,
      current-confidence: initial-confidence,
      word-count: u0,
      coherence-score: u100,
      mumbling-incidents: u0,
      timestamp: current-time,
      event-id: event-id,
      pitch-duration: u0,
      audience-size: audience-size
    })
    
    ;; Update counters
    (var-set next-pitch-id (+ pitch-id u1))
    (var-set total-pitches-tracked (+ (var-get total-pitches-tracked) u1))
    
    ;; Update user history
    (update-user-pitch-history presenter)
    
    (ok pitch-id)
  )
)

;; Record pitch degradation metrics
(define-public (record-degradation (pitch-id uint) (new-confidence uint) (word-count uint) (coherence-score uint) (mumbling-incidents uint))
  (let (
    (pitch-record (unwrap! (map-get? pitch-records pitch-id) err-not-found))
  )
    (asserts! (and (>= new-confidence u0) (<= new-confidence u100)) err-invalid-input)
    (asserts! (and (>= coherence-score u0) (<= coherence-score u100)) err-invalid-input)
    
    ;; Update pitch record
    (map-set pitch-records pitch-id (merge pitch-record {
      current-confidence: new-confidence,
      word-count: word-count,
      coherence-score: coherence-score,
      mumbling-incidents: mumbling-incidents
    }))
    
    ;; Calculate and store degradation pattern
    (let (
      (confidence-drop (if (> (get initial-confidence pitch-record) new-confidence)
                        (- (get initial-confidence pitch-record) new-confidence)
                        u0))
      (coherence-loss (if (> u100 coherence-score)
                       (- u100 coherence-score)
                       u0))
      (vocabulary-entropy (calculate-vocabulary-entropy word-count coherence-score))
    )
      (map-set degradation-patterns pitch-id {
        time-interval: (get pitch-duration pitch-record),
        confidence-drop: confidence-drop,
        coherence-loss: coherence-loss,
        vocabulary-entropy: vocabulary-entropy
      })
    )
    
    (ok true)
  )
)

;; Complete pitch tracking and calculate final metrics
(define-public (complete-pitch-tracking (pitch-id uint) (final-duration uint))
  (let (
    (pitch-record (unwrap! (map-get? pitch-records pitch-id) err-not-found))
    (current-time u1000)
  )
    ;; Update pitch duration
    (map-set pitch-records pitch-id (merge pitch-record {
      pitch-duration: final-duration
    }))
    
    ;; Update global degradation rate
    (update-global-degradation-rate pitch-id)
    
    ;; Update user statistics
    (update-user-final-stats (get presenter pitch-record) pitch-id)
    
    (ok true)
  )
)

;; Create or update event analytics
(define-public (update-event-analytics (event-id uint) (event-name (string-ascii 100)))
  (let (
    (current-time u1000)
    (existing-event (map-get? event-analytics event-id))
  )
    (match existing-event
      some-event 
        (map-set event-analytics event-id (merge some-event {
          total-pitches: (+ (get total-pitches some-event) u1)
        }))
      (map-set event-analytics event-id {
        event-name: event-name,
        total-pitches: u1,
        average-degradation: u0,
        worst-pitch-id: u0,
        best-pitch-id: u0,
        created-at: current-time
      })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get pitch record by ID
(define-read-only (get-pitch-record (pitch-id uint))
  (map-get? pitch-records pitch-id)
)

;; Get user pitch history
(define-read-only (get-user-pitch-history (user principal))
  (map-get? user-pitch-history user)
)

;; Get event analytics
(define-read-only (get-event-analytics (event-id uint))
  (map-get? event-analytics event-id)
)

;; Get degradation pattern
(define-read-only (get-degradation-pattern (pitch-id uint))
  (map-get? degradation-patterns pitch-id)
)

;; Get global statistics
(define-read-only (get-global-stats)
  {
    total-pitches: (var-get total-pitches-tracked),
    global-degradation-rate: (var-get global-degradation-rate),
    next-pitch-id: (var-get next-pitch-id)
  }
)

;; Calculate pitch degradation severity
(define-read-only (calculate-degradation-severity (pitch-id uint))
  (let (
    (pitch-record (unwrap! (map-get? pitch-records pitch-id) err-not-found))
    (degradation-pattern (unwrap! (map-get? degradation-patterns pitch-id) err-not-found))
  )
    (let (
      (confidence-factor (* (get confidence-drop degradation-pattern) u2))
      (coherence-factor (get coherence-loss degradation-pattern))
      (mumbling-factor (* (get mumbling-incidents pitch-record) u5))
      (entropy-factor (/ (get vocabulary-entropy degradation-pattern) u2))
    )
      (ok (+ confidence-factor coherence-factor mumbling-factor entropy-factor))
    )
  )
)

;; Private functions

;; Update user pitch history
(define-private (update-user-pitch-history (user principal))
  (let (
    (existing-history (map-get? user-pitch-history user))
  )
    (match existing-history
      some-history
        (map-set user-pitch-history user (merge some-history {
          total-pitches: (+ (get total-pitches some-history) u1)
        }))
      (map-set user-pitch-history user {
        total-pitches: u1,
        average-confidence: u100,
        worst-performance: u100,
        best-performance: u100,
        total-mumbling-incidents: u0
      })
    )
  )
)

;; Update user final statistics after pitch completion
(define-private (update-user-final-stats (user principal) (pitch-id uint))
  (let (
    (pitch-record (unwrap-panic (map-get? pitch-records pitch-id)))
    (user-history (unwrap-panic (map-get? user-pitch-history user)))
    (final-confidence (get current-confidence pitch-record))
  )
    (map-set user-pitch-history user (merge user-history {
      average-confidence: (/ (+ (* (get average-confidence user-history) 
                                   (- (get total-pitches user-history) u1))
                                final-confidence)
                             (get total-pitches user-history)),
      worst-performance: (if (< final-confidence (get worst-performance user-history))
                            final-confidence
                            (get worst-performance user-history)),
      best-performance: (if (> final-confidence (get best-performance user-history))
                           final-confidence
                           (get best-performance user-history)),
      total-mumbling-incidents: (+ (get total-mumbling-incidents user-history)
                                   (get mumbling-incidents pitch-record))
    }))
  )
)

;; Update global degradation rate
(define-private (update-global-degradation-rate (pitch-id uint))
  (let (
    (pitch-record (unwrap-panic (map-get? pitch-records pitch-id)))
    (confidence-drop (if (> (get initial-confidence pitch-record) (get current-confidence pitch-record))
                        (- (get initial-confidence pitch-record) (get current-confidence pitch-record))
                        u0))
    (current-rate (var-get global-degradation-rate))
    (total-pitches (var-get total-pitches-tracked))
  )
    (var-set global-degradation-rate 
      (/ (+ (* current-rate (- total-pitches u1)) confidence-drop) total-pitches))
  )
)

;; Calculate vocabulary entropy based on word count and coherence
(define-private (calculate-vocabulary-entropy (word-count uint) (coherence-score uint))
  (if (> word-count u0)
      (/ (* (- u100 coherence-score) word-count) u10)
      u0
  )
)

