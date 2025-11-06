;; nap-hyperparameter-tuner
;; Tunes nap length for maximal grogginess avoidance
;; Optimizes rest periods using historical data and adaptive algorithms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-insufficient-data (err u205))
(define-constant err-optimization-failed (err u206))

;; Nap type constants
(define-constant nap-type-power u1) ;; 10-20 minutes
(define-constant nap-type-short u2) ;; 20-45 minutes
(define-constant nap-type-full u3) ;; 45-90 minutes

;; Data Variables
(define-constant min-nap-duration u600) ;; 10 minutes
(define-constant max-nap-duration u5400) ;; 90 minutes
(define-data-var total-profiles uint u0)
(define-data-var total-naps-recorded uint u0)
(define-data-var learning-rate uint u10) ;; 10% adjustment factor
(define-data-var optimization-threshold uint u5) ;; Minimum naps for optimization

;; Data Maps
(define-map user-profiles
  principal
  {
    created-at: uint,
    total-naps: uint,
    optimal-duration: uint,
    preferred-type: uint,
    average-grogginess: uint,
    last-optimized: uint,
    is-active: bool
  }
)

(define-map nap-records
  { user: principal, nap-id: uint }
  {
    timestamp: uint,
    duration: uint,
    nap-type: uint,
    grogginess-score: uint,
    alertness-score: uint,
    time-of-day: uint,
    optimization-applied: bool
  }
)

(define-map hyperparameters
  principal
  {
    alpha: uint, ;; Learning rate multiplier
    beta: uint, ;; Grogginess weight
    gamma: uint, ;; Alertness weight
    delta: uint, ;; Time-of-day adjustment
    epsilon: uint ;; Individual variance tolerance
  }
)

(define-map optimization-history
  { user: principal, optimization-id: uint }
  {
    performed-at: uint,
    previous-duration: uint,
    new-duration: uint,
    confidence-score: uint,
    data-points-used: uint
  }
)

(define-map daily-recommendations
  { user: principal, day: uint }
  {
    morning-duration: uint,
    afternoon-duration: uint,
    evening-duration: uint,
    total-recommended: uint
  }
)

(define-map performance-metrics
  principal
  {
    average-alertness: uint,
    average-duration: uint,
    optimization-count: uint,
    improvement-rate: uint
  }
)

;; Private Functions
(define-private (calculate-optimal-duration (total-grogginess uint) (total-alertness uint) (nap-count uint))
  (let
    (
      (avg-grogginess (/ total-grogginess nap-count))
      (avg-alertness (/ total-alertness nap-count))
      (grogginess-factor (- u100 avg-grogginess))
      (alertness-factor avg-alertness)
      (combined-score (/ (+ grogginess-factor alertness-factor) u2))
    )
    (if (> combined-score u70)
      u1200 ;; 20 minutes for high performance
      (if (> combined-score u40)
        u1800 ;; 30 minutes for medium performance
        u2700 ;; 45 minutes for low performance - need more rest
      )
    )
  )
)

(define-private (calculate-grogginess-index (duration uint) (time-of-day uint))
  (let
    (
      (duration-penalty (if (and (> duration u2700) (< duration u4500)) u30 u0)) ;; Avoid sleep inertia zone
      (time-adjustment (if (> time-of-day u80) u10 u0)) ;; Evening naps slightly worse
    )
    (+ duration-penalty time-adjustment)
  )
)

(define-private (calculate-alertness-boost (duration uint) (nap-type uint))
  (if (is-eq nap-type nap-type-power)
    (if (and (>= duration u600) (<= duration u1200)) u90 u60)
    (if (is-eq nap-type nap-type-short)
      (if (and (>= duration u1200) (<= duration u2700)) u80 u50)
      (if (and (>= duration u2700) (<= duration u5400)) u85 u40)
    )
  )
)

(define-private (determine-nap-type (duration uint))
  (if (<= duration u1200)
    nap-type-power
    (if (<= duration u2700)
      nap-type-short
      nap-type-full
    )
  )
)

(define-private (get-current-day)
  (/ stacks-block-height u144)
)

(define-private (calculate-time-of-day)
  (mod stacks-block-height u144) ;; Returns position within day (0-143)
)

(define-private (is-valid-nap-duration (duration uint))
  (and
    (>= duration min-nap-duration)
    (<= duration max-nap-duration)
  )
)

(define-private (calculate-confidence-score (data-points uint))
  (if (>= data-points u20)
    u95
    (if (>= data-points u10)
      u75
      (if (>= data-points u5)
        u50
        u25
      )
    )
  )
)

;; Public Functions - Profile Management
(define-public (create-profile)
  (let
    (
      (user tx-sender)
      (existing-profile (map-get? user-profiles user))
    )
    (asserts! (is-none existing-profile) err-already-exists)
    (map-set user-profiles user
      {
        created-at: stacks-block-height,
        total-naps: u0,
        optimal-duration: u1800, ;; Default 30 minutes
        preferred-type: nap-type-short,
        average-grogginess: u50,
        last-optimized: u0,
        is-active: true
      }
    )
    (map-set hyperparameters user
      {
        alpha: u100,
        beta: u50,
        gamma: u50,
        delta: u20,
        epsilon: u15
      }
    )
    (map-set performance-metrics user
      {
        average-alertness: u50,
        average-duration: u1800,
        optimization-count: u0,
        improvement-rate: u0
      }
    )
    (var-set total-profiles (+ (var-get total-profiles) u1))
    (ok true)
  )
)

(define-public (update-hyperparameters (alpha uint) (beta uint) (gamma uint) (delta uint) (epsilon uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
    )
    (asserts! (<= alpha u100) err-invalid-input)
    (asserts! (<= beta u100) err-invalid-input)
    (asserts! (<= gamma u100) err-invalid-input)
    (map-set hyperparameters user
      {
        alpha: alpha,
        beta: beta,
        gamma: gamma,
        delta: delta,
        epsilon: epsilon
      }
    )
    (ok true)
  )
)

;; Public Functions - Nap Recording
(define-public (record-nap (duration uint) (grogginess-score uint) (alertness-score uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (nap-id (get total-naps profile))
      (nap-type (determine-nap-type duration))
      (time-of-day (calculate-time-of-day))
      (current-day (get-current-day))
    )
    (asserts! (is-valid-nap-duration duration) err-invalid-input)
    (asserts! (<= grogginess-score u100) err-invalid-input)
    (asserts! (<= alertness-score u100) err-invalid-input)
    (map-set nap-records { user: user, nap-id: nap-id }
      {
        timestamp: stacks-block-height,
        duration: duration,
        nap-type: nap-type,
        grogginess-score: grogginess-score,
        alertness-score: alertness-score,
        time-of-day: time-of-day,
        optimization-applied: false
      }
    )
    (map-set user-profiles user
      (merge profile
        {
          total-naps: (+ nap-id u1),
          average-grogginess: (/ (+ (* (get average-grogginess profile) nap-id) grogginess-score) (+ nap-id u1))
        }
      )
    )
    (var-set total-naps-recorded (+ (var-get total-naps-recorded) u1))
    (update-performance-metrics user alertness-score duration)
    (ok nap-id)
  )
)

(define-private (update-performance-metrics (user principal) (alertness uint) (duration uint))
  (let
    (
      (current-metrics (unwrap-panic (map-get? performance-metrics user)))
      (profile (unwrap-panic (map-get? user-profiles user)))
      (total-naps (get total-naps profile))
    )
    (map-set performance-metrics user
      (merge current-metrics
        {
          average-alertness: (/ (+ (* (get average-alertness current-metrics) total-naps) alertness) (+ total-naps u1)),
          average-duration: (/ (+ (* (get average-duration current-metrics) total-naps) duration) (+ total-naps u1))
        }
      )
    )
  )
)

;; Public Functions - Optimization
(define-public (optimize-nap-duration)
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (total-naps (get total-naps profile))
      (metrics (unwrap! (map-get? performance-metrics user) err-not-found))
    )
    (asserts! (>= total-naps (var-get optimization-threshold)) err-insufficient-data)
    (let
      (
        (avg-alertness (get average-alertness metrics))
        (avg-grogginess (get average-grogginess profile))
        (new-optimal (calculate-optimal-duration 
          (* avg-grogginess total-naps)
          (* avg-alertness total-naps)
          total-naps
        ))
        (old-optimal (get optimal-duration profile))
        (confidence (calculate-confidence-score total-naps))
        (optimization-id (get optimization-count metrics))
      )
      (map-set optimization-history { user: user, optimization-id: optimization-id }
        {
          performed-at: stacks-block-height,
          previous-duration: old-optimal,
          new-duration: new-optimal,
          confidence-score: confidence,
          data-points-used: total-naps
        }
      )
      (map-set user-profiles user
        (merge profile
          {
            optimal-duration: new-optimal,
            preferred-type: (determine-nap-type new-optimal),
            last-optimized: stacks-block-height
          }
        )
      )
      (map-set performance-metrics user
        (merge metrics
          {
            optimization-count: (+ optimization-id u1)
          }
        )
      )
      (ok { new-duration: new-optimal, confidence: confidence })
    )
  )
)

(define-public (generate-daily-recommendations)
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (optimal (get optimal-duration profile))
      (current-day (get-current-day))
    )
    (let
      (
        (morning-rec optimal)
        (afternoon-rec (+ optimal u300)) ;; Slightly longer afternoon nap
        (evening-rec (- optimal u300)) ;; Shorter evening nap
      )
      (map-set daily-recommendations { user: user, day: current-day }
        {
          morning-duration: morning-rec,
          afternoon-duration: afternoon-rec,
          evening-duration: evening-rec,
          total-recommended: (+ morning-rec (+ afternoon-rec evening-rec))
        }
      )
      (ok {
        morning: morning-rec,
        afternoon: afternoon-rec,
        evening: evening-rec
      })
    )
  )
)

;; Read-Only Functions
(define-read-only (get-profile (user principal))
  (ok (map-get? user-profiles user))
)

(define-read-only (get-nap-record (user principal) (nap-id uint))
  (ok (map-get? nap-records { user: user, nap-id: nap-id }))
)

(define-read-only (get-hyperparameters (user principal))
  (ok (map-get? hyperparameters user))
)

(define-read-only (get-optimization-history (user principal) (optimization-id uint))
  (ok (map-get? optimization-history { user: user, optimization-id: optimization-id }))
)

(define-read-only (get-daily-recommendations (user principal) (day uint))
  (ok (map-get? daily-recommendations { user: user, day: day }))
)

(define-read-only (get-performance-metrics (user principal))
  (ok (map-get? performance-metrics user))
)

(define-read-only (get-contract-stats)
  (ok {
    total-profiles: (var-get total-profiles),
    total-naps: (var-get total-naps-recorded),
    optimization-threshold: (var-get optimization-threshold),
    learning-rate: (var-get learning-rate)
  })
)

(define-read-only (get-recommended-duration (user principal))
  (let
    (
      (profile (map-get? user-profiles user))
    )
    (match profile
      profile-data (ok (get optimal-duration profile-data))
      (err err-not-found)
    )
  )
)

(define-read-only (calculate-current-recommendation (user principal))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (time-of-day (calculate-time-of-day))
      (base-duration (get optimal-duration profile))
    )
    (ok
      (if (< time-of-day u48) ;; Morning (first third of day)
        base-duration
        (if (< time-of-day u96) ;; Afternoon (second third)
          (+ base-duration u300)
          (- base-duration u300) ;; Evening (last third)
        )
      )
    )
  )
)

;; title: nap-hyperparameter-tuner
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

