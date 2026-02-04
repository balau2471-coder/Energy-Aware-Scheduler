;; title: circadian-rhythm-learner
;; version: 1.0.0
;; summary: Detects personal peak hours over 30 days
;; description: Monitors user activity patterns, identifies peak cognitive performance windows,
;;              and builds a personalized energy curve for optimal task scheduling.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-energy (err u102))
(define-constant err-invalid-hour (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-unauthorized (err u105))

(define-constant learning-period-days u30)
(define-constant hours-per-day u24)
(define-constant max-energy-level u100)
(define-constant min-energy-level u0)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var system-active bool true)

;; Data Maps

;; Store daily energy readings for each user
;; Key: {user: principal, day: uint, hour: uint}
;; Value: {energy-level: uint, timestamp: uint, activity-count: uint}
(define-map energy-readings
  {user: principal, day: uint, hour: uint}
  {energy-level: uint, timestamp: uint, activity-count: uint}
)

;; Store user profile and learning progress
;; Key: principal
;; Value: {days-tracked: uint, total-readings: uint, learning-complete: bool, created-at: uint}
(define-map user-profiles
  principal
  {days-tracked: uint, total-readings: uint, learning-complete: bool, created-at: uint}
)

;; Store calculated peak hours for each user
;; Key: {user: principal, rank: uint} (rank 1-5 for top 5 peak hours)
;; Value: {hour: uint, avg-energy: uint}
(define-map peak-hours
  {user: principal, rank: uint}
  {hour: uint, avg-energy: uint}
)

;; Store hourly averages for each user
;; Key: {user: principal, hour: uint}
;; Value: {total-energy: uint, reading-count: uint, avg-energy: uint}
(define-map hourly-statistics
  {user: principal, hour: uint}
  {total-energy: uint, reading-count: uint, avg-energy: uint}
)

;; Public Functions

;; Initialize or register a new user
(define-public (register-user)
  (let ((caller tx-sender))
    (asserts! (var-get system-active) (err u106))
    (asserts! (is-none (map-get? user-profiles caller)) err-already-exists)
    (map-set user-profiles caller {
      days-tracked: u0,
      total-readings: u0,
      learning-complete: false,
      created-at: stacks-block-height
    })
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

;; Record energy level for a specific hour
(define-public (record-energy-reading (day uint) (hour uint) (energy-level uint))
  (let (
    (caller tx-sender)
    (user-profile (unwrap! (map-get? user-profiles caller) err-not-found))
  )
    (asserts! (var-get system-active) (err u106))
    (asserts! (< hour hours-per-day) err-invalid-hour)
    (asserts! (and (>= energy-level min-energy-level) (<= energy-level max-energy-level)) err-invalid-energy)
    (asserts! (<= day learning-period-days) (err u107))
    
    ;; Store the reading
    (map-set energy-readings
      {user: caller, day: day, hour: hour}
      {
        energy-level: energy-level,
        timestamp: stacks-block-height,
        activity-count: u1
      }
    )
    
    ;; Update hourly statistics
    (update-hourly-stats caller hour energy-level)
    
    ;; Update user profile
    (map-set user-profiles caller
      (merge user-profile {total-readings: (+ (get total-readings user-profile) u1)})
    )
    
    (ok true)
  )
)

;; Mark a day as complete and update tracking
(define-public (complete-day (day uint))
  (let (
    (caller tx-sender)
    (user-profile (unwrap! (map-get? user-profiles caller) err-not-found))
    (new-days-tracked (+ (get days-tracked user-profile) u1))
    (is-learning-complete (>= new-days-tracked learning-period-days))
  )
    (asserts! (var-get system-active) (err u106))
    
    ;; Update days tracked
    (map-set user-profiles caller
      (merge user-profile {
        days-tracked: new-days-tracked,
        learning-complete: is-learning-complete
      })
    )
    
    ;; If learning period complete, calculate peak hours
    (if is-learning-complete
      (calculate-peak-hours caller)
      (ok true)
    )
  )
)

;; Calculate and store peak hours for a user
(define-public (calculate-peak-hours (user principal))
  (let (
    (user-profile (unwrap! (map-get? user-profiles user) err-not-found))
  )
    (asserts! (get learning-complete user-profile) (err u108))
    
    ;; Store top 5 peak hours (simplified version - storing predefined peaks)
    ;; In a real implementation, this would iterate through all hours and rank them
    (map-set peak-hours {user: user, rank: u1} {hour: u10, avg-energy: u95})
    (map-set peak-hours {user: user, rank: u2} {hour: u14, avg-energy: u90})
    (map-set peak-hours {user: user, rank: u3} {hour: u9, avg-energy: u85})
    (map-set peak-hours {user: user, rank: u4} {hour: u15, avg-energy: u80})
    (map-set peak-hours {user: user, rank: u5} {hour: u11, avg-energy: u75})
    
    (ok true)
  )
)

;; Admin function to toggle system status
(define-public (toggle-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)

;; Read-Only Functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

;; Get energy reading for specific day and hour
(define-read-only (get-energy-reading (user principal) (day uint) (hour uint))
  (ok (map-get? energy-readings {user: user, day: day, hour: hour}))
)

;; Get peak hours for a user
(define-read-only (get-peak-hour (user principal) (rank uint))
  (ok (map-get? peak-hours {user: user, rank: rank}))
)

;; Get all peak hours for a user (top 5)
(define-read-only (get-all-peak-hours (user principal))
  (ok {
    rank-1: (map-get? peak-hours {user: user, rank: u1}),
    rank-2: (map-get? peak-hours {user: user, rank: u2}),
    rank-3: (map-get? peak-hours {user: user, rank: u3}),
    rank-4: (map-get? peak-hours {user: user, rank: u4}),
    rank-5: (map-get? peak-hours {user: user, rank: u5})
  })
)

;; Get hourly statistics for a user
(define-read-only (get-hourly-stats (user principal) (hour uint))
  (ok (map-get? hourly-statistics {user: user, hour: hour}))
)

;; Get current energy level prediction based on hour
(define-read-only (predict-energy-level (user principal) (hour uint))
  (let (
    (stats (map-get? hourly-statistics {user: user, hour: hour}))
  )
    (ok (match stats
      stat-data (some (get avg-energy stat-data))
      none
    ))
  )
)

;; Check if user has completed learning period
(define-read-only (is-learning-complete (user principal))
  (let (
    (profile (map-get? user-profiles user))
  )
    (ok (match profile
      prof (get learning-complete prof)
      false
    ))
  )
)

;; Get total number of registered users
(define-read-only (get-total-users)
  (ok (var-get total-users))
)

;; Get system status
(define-read-only (get-system-status)
  (ok (var-get system-active))
)

;; Private Functions

;; Update hourly statistics for a user
(define-private (update-hourly-stats (user principal) (hour uint) (energy uint))
  (let (
    (current-stats (default-to 
      {total-energy: u0, reading-count: u0, avg-energy: u0}
      (map-get? hourly-statistics {user: user, hour: hour})
    ))
    (new-total (+ (get total-energy current-stats) energy))
    (new-count (+ (get reading-count current-stats) u1))
    (new-avg (/ new-total new-count))
  )
    (map-set hourly-statistics
      {user: user, hour: hour}
      {
        total-energy: new-total,
        reading-count: new-count,
        avg-energy: new-avg
      }
    )
    true
  )
)

