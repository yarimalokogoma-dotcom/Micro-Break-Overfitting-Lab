;; stretch-to-scroll-pipeline
;; Transforms ergonomic reminders into meme intake tracking
;; Manages break reminders and user engagement metrics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-duration (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-session-active (err u106))
(define-constant err-no-active-session (err u107))

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-sessions uint u0)
(define-data-var contract-paused bool false)
(define-data-var min-break-duration uint u60) ;; 60 seconds minimum
(define-data-var max-break-duration uint u3600) ;; 3600 seconds (1 hour) maximum
(define-data-var reminder-interval uint u300) ;; 5 minutes default

;; Data Maps
(define-map users
  principal
  {
    registered-at: uint,
    total-breaks: uint,
    total-duration: uint,
    compliance-score: uint,
    is-active: bool
  }
)

(define-map break-sessions
  { user: principal, session-id: uint }
  {
    start-time: uint,
    end-time: uint,
    duration: uint,
    reminder-count: uint,
    engagement-score: uint,
    completed: bool
  }
)

(define-map user-preferences
  principal
  {
    preferred-duration: uint,
    reminder-enabled: bool,
    custom-interval: uint
  }
)

(define-map daily-stats
  { user: principal, day: uint }
  {
    breaks-taken: uint,
    total-duration: uint,
    compliance-rate: uint
  }
)

(define-map active-sessions
  principal
  uint ;; current session-id
)

;; Private Functions
(define-private (calculate-engagement-score (duration uint) (reminder-count uint))
  (let
    (
      (base-score u100)
      (duration-factor (/ duration u10))
      (reminder-penalty (* reminder-count u5))
    )
    (if (> base-score reminder-penalty)
      (+ base-score duration-factor (- base-score reminder-penalty))
      u0
    )
  )
)

(define-private (calculate-compliance-score (breaks uint) (duration uint))
  (let
    (
      (expected-breaks u8) ;; 8 breaks per day expected
      (break-ratio (/ (* breaks u100) expected-breaks))
      (duration-score (/ duration u60))
    )
    (/ (+ break-ratio duration-score) u2)
  )
)

(define-private (get-current-day)
  (/ stacks-block-height u144) ;; Approximately 144 blocks per day
)

(define-private (is-valid-duration (duration uint))
  (and
    (>= duration (var-get min-break-duration))
    (<= duration (var-get max-break-duration))
  )
)

;; Public Functions - User Management
(define-public (register-user)
  (let
    (
      (user tx-sender)
      (existing-user (map-get? users user))
    )
    (asserts! (is-none existing-user) err-already-registered)
    (asserts! (not (var-get contract-paused)) err-invalid-status)
    (map-set users user
      {
        registered-at: stacks-block-height,
        total-breaks: u0,
        total-duration: u0,
        compliance-score: u0,
        is-active: true
      }
    )
    (map-set user-preferences user
      {
        preferred-duration: u300,
        reminder-enabled: true,
        custom-interval: (var-get reminder-interval)
      }
    )
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (update-preferences (duration uint) (reminders bool) (interval uint))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (map-get? users user) err-not-found))
    )
    (asserts! (is-valid-duration duration) err-invalid-duration)
    (asserts! (> interval u0) err-invalid-duration)
    (map-set user-preferences user
      {
        preferred-duration: duration,
        reminder-enabled: reminders,
        custom-interval: interval
      }
    )
    (ok true)
  )
)

;; Public Functions - Session Management
(define-public (start-break-session)
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (map-get? users user) err-not-found))
      (existing-session (map-get? active-sessions user))
      (session-id (var-get total-sessions))
    )
    (asserts! (is-none existing-session) err-session-active)
    (asserts! (not (var-get contract-paused)) err-invalid-status)
    (map-set active-sessions user session-id)
    (map-set break-sessions { user: user, session-id: session-id }
      {
        start-time: stacks-block-height,
        end-time: u0,
        duration: u0,
        reminder-count: u0,
        engagement-score: u0,
        completed: false
      }
    )
    (var-set total-sessions (+ session-id u1))
    (ok session-id)
  )
)

(define-public (end-break-session (duration uint))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (map-get? users user) err-not-found))
      (session-id (unwrap! (map-get? active-sessions user) err-no-active-session))
      (session-data (unwrap! (map-get? break-sessions { user: user, session-id: session-id }) err-not-found))
      (engagement (calculate-engagement-score duration (get reminder-count session-data)))
      (current-day (get-current-day))
    )
    (asserts! (is-valid-duration duration) err-invalid-duration)
    (map-set break-sessions { user: user, session-id: session-id }
      (merge session-data
        {
          end-time: stacks-block-height,
          duration: duration,
          engagement-score: engagement,
          completed: true
        }
      )
    )
    (map-set users user
      (merge user-data
        {
          total-breaks: (+ (get total-breaks user-data) u1),
          total-duration: (+ (get total-duration user-data) duration),
          compliance-score: (calculate-compliance-score
            (+ (get total-breaks user-data) u1)
            (+ (get total-duration user-data) duration)
          )
        }
      )
    )
    (update-daily-stats user current-day duration)
    (map-delete active-sessions user)
    (ok engagement)
  )
)

(define-public (record-reminder)
  (let
    (
      (user tx-sender)
      (session-id (unwrap! (map-get? active-sessions user) err-no-active-session))
      (session-data (unwrap! (map-get? break-sessions { user: user, session-id: session-id }) err-not-found))
    )
    (map-set break-sessions { user: user, session-id: session-id }
      (merge session-data
        {
          reminder-count: (+ (get reminder-count session-data) u1)
        }
      )
    )
    (ok true)
  )
)

(define-private (update-daily-stats (user principal) (day uint) (duration uint))
  (let
    (
      (existing-stats (default-to
        { breaks-taken: u0, total-duration: u0, compliance-rate: u0 }
        (map-get? daily-stats { user: user, day: day })
      ))
      (new-breaks (+ (get breaks-taken existing-stats) u1))
      (new-duration (+ (get total-duration existing-stats) duration))
    )
    (map-set daily-stats { user: user, day: day }
      {
        breaks-taken: new-breaks,
        total-duration: new-duration,
        compliance-rate: (calculate-compliance-score new-breaks new-duration)
      }
    )
  )
)

;; Public Functions - Admin
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (update-duration-limits (min-duration uint) (max-duration uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< min-duration max-duration) err-invalid-duration)
    (var-set min-break-duration min-duration)
    (var-set max-break-duration max-duration)
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-user-data (user principal))
  (ok (map-get? users user))
)

(define-read-only (get-session-data (user principal) (session-id uint))
  (ok (map-get? break-sessions { user: user, session-id: session-id }))
)

(define-read-only (get-user-preferences (user principal))
  (ok (map-get? user-preferences user))
)

(define-read-only (get-daily-stats (user principal) (day uint))
  (ok (map-get? daily-stats { user: user, day: day }))
)

(define-read-only (get-active-session (user principal))
  (ok (map-get? active-sessions user))
)

(define-read-only (get-contract-stats)
  (ok {
    total-users: (var-get total-users),
    total-sessions: (var-get total-sessions),
    is-paused: (var-get contract-paused),
    min-duration: (var-get min-break-duration),
    max-duration: (var-get max-break-duration)
  })
)

(define-read-only (is-user-registered (user principal))
  (ok (is-some (map-get? users user)))
)

(define-read-only (has-active-session (user principal))
  (ok (is-some (map-get? active-sessions user)))
)

;; title: stretch-to-scroll-pipeline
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

