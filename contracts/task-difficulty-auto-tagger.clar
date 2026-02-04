;; title: task-difficulty-auto-tagger
;; version: 1.0.0
;; summary: Assigns energy cost to activities via completion patterns
;; description: Analyzes task completion patterns, automatically assigns energy cost ratings,
;;              and learns from user behavior to optimize task-energy matching.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-difficulty (err u202))
(define-constant err-invalid-duration (err u203))
(define-constant err-already-exists (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-task-not-found (err u206))

(define-constant min-difficulty u1)
(define-constant max-difficulty u10)
(define-constant min-duration u1)
(define-constant max-duration u480) ;; 8 hours in minutes

;; Difficulty thresholds
(define-constant difficulty-very-easy u2)
(define-constant difficulty-easy u4)
(define-constant difficulty-medium u6)
(define-constant difficulty-hard u8)
(define-constant difficulty-very-hard u10)

;; Data Variables
(define-data-var total-tasks uint u0)
(define-data-var total-completions uint u0)
(define-data-var system-active bool true)
(define-data-var next-task-id uint u1)

;; Data Maps

;; Store task definitions and their learned difficulty
;; Key: {user: principal, task-id: uint}
;; Value: {name: (string-ascii 100), category: (string-ascii 50), 
;;         learned-difficulty: uint, completion-count: uint, created-at: uint}
(define-map tasks
  {user: principal, task-id: uint}
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    learned-difficulty: uint,
    completion-count: uint,
    created-at: uint
  }
)

;; Store task completion history
;; Key: {user: principal, task-id: uint, completion-id: uint}
;; Value: {duration-minutes: uint, energy-cost: uint, timestamp: uint, successful: bool}
(define-map task-completions
  {user: principal, task-id: uint, completion-id: uint}
  {
    duration-minutes: uint,
    energy-cost: uint,
    timestamp: uint,
    successful: bool
  }
)

;; Store category statistics
;; Key: {user: principal, category: (string-ascii 50)}
;; Value: {total-tasks: uint, avg-difficulty: uint, total-completions: uint}
(define-map category-stats
  {user: principal, category: (string-ascii 50)}
  {total-tasks: uint, avg-difficulty: uint, total-completions: uint}
)

;; Store user task counter
;; Key: principal
;; Value: {task-count: uint, total-completions: uint, registered-at: uint}
(define-map user-task-data
  principal
  {task-count: uint, total-completions: uint, registered-at: uint}
)

;; Store task pattern analytics
;; Key: {user: principal, task-id: uint}
;; Value: {total-duration: uint, total-energy: uint, avg-duration: uint, avg-energy: uint}
(define-map task-analytics
  {user: principal, task-id: uint}
  {total-duration: uint, total-energy: uint, avg-duration: uint, avg-energy: uint}
)

;; Public Functions

;; Register a new user in the system
(define-public (register-user)
  (let ((caller tx-sender))
    (asserts! (var-get system-active) (err u207))
    (asserts! (is-none (map-get? user-task-data caller)) err-already-exists)
    (map-set user-task-data caller {
      task-count: u0,
      total-completions: u0,
      registered-at: stacks-block-height
    })
    (ok true)
  )
)

;; Create a new task
(define-public (create-task (name (string-ascii 100)) (category (string-ascii 50)))
  (let (
    (caller tx-sender)
    (user-data (unwrap! (map-get? user-task-data caller) err-not-found))
    (task-id (get task-count user-data))
  )
    (asserts! (var-get system-active) (err u207))
    
    ;; Create task with initial neutral difficulty
    (map-set tasks
      {user: caller, task-id: task-id}
      {
        name: name,
        category: category,
        learned-difficulty: u5,
        completion-count: u0,
        created-at: stacks-block-height
      }
    )
    
    ;; Update user data
    (map-set user-task-data caller
      (merge user-data {task-count: (+ task-id u1)})
    )
    
    ;; Update total tasks
    (var-set total-tasks (+ (var-get total-tasks) u1))
    
    (ok task-id)
  )
)

;; Record a task completion and update difficulty
(define-public (record-completion 
  (task-id uint) 
  (duration-minutes uint) 
  (energy-cost uint) 
  (successful bool)
)
  (let (
    (caller tx-sender)
    (task-data (unwrap! (map-get? tasks {user: caller, task-id: task-id}) err-task-not-found))
    (completion-id (get completion-count task-data))
  )
    (asserts! (var-get system-active) (err u207))
    (asserts! (and (>= duration-minutes min-duration) (<= duration-minutes max-duration)) err-invalid-duration)
    (asserts! (and (>= energy-cost min-difficulty) (<= energy-cost max-difficulty)) err-invalid-difficulty)
    
    ;; Store completion record
    (map-set task-completions
      {user: caller, task-id: task-id, completion-id: completion-id}
      {
        duration-minutes: duration-minutes,
        energy-cost: energy-cost,
        timestamp: stacks-block-height,
        successful: successful
      }
    )
    
    ;; Update task analytics
    (update-task-analytics caller task-id duration-minutes energy-cost)
    
    ;; Update learned difficulty
    (let (
      (new-difficulty (calculate-difficulty caller task-id))
    )
      (map-set tasks
        {user: caller, task-id: task-id}
        (merge task-data {
          learned-difficulty: new-difficulty,
          completion-count: (+ completion-id u1)
        })
      )
    )
    
    ;; Update category stats
    (update-category-stats caller (get category task-data))
    
    ;; Update counters
    (var-set total-completions (+ (var-get total-completions) u1))
    
    (ok true)
  )
)

;; Update the difficulty of a task manually (for calibration)
(define-public (update-task-difficulty (task-id uint) (new-difficulty uint))
  (let (
    (caller tx-sender)
    (task-data (unwrap! (map-get? tasks {user: caller, task-id: task-id}) err-task-not-found))
  )
    (asserts! (var-get system-active) (err u207))
    (asserts! (and (>= new-difficulty min-difficulty) (<= new-difficulty max-difficulty)) err-invalid-difficulty)
    
    (map-set tasks
      {user: caller, task-id: task-id}
      (merge task-data {learned-difficulty: new-difficulty})
    )
    (ok true)
  )
)

;; Toggle system status (admin only)
(define-public (toggle-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)

;; Read-Only Functions

;; Get task details
(define-read-only (get-task (user principal) (task-id uint))
  (ok (map-get? tasks {user: user, task-id: task-id}))
)

;; Get task completion record
(define-read-only (get-completion (user principal) (task-id uint) (completion-id uint))
  (ok (map-get? task-completions {user: user, task-id: task-id, completion-id: completion-id}))
)

;; Get task analytics
(define-read-only (get-task-analytics (user principal) (task-id uint))
  (ok (map-get? task-analytics {user: user, task-id: task-id}))
)

;; Get category statistics
(define-read-only (get-category-stats (user principal) (category (string-ascii 50)))
  (ok (map-get? category-stats {user: user, category: category}))
)

;; Get user task data
(define-read-only (get-user-data (user principal))
  (ok (map-get? user-task-data user))
)

;; Get recommended energy level for a task
(define-read-only (get-recommended-energy (user principal) (task-id uint))
  (let (
    (task-data (map-get? tasks {user: user, task-id: task-id}))
  )
    (ok (match task-data
      task (some (get learned-difficulty task))
      none
    ))
  )
)

;; Check if task is difficult (requires high energy)
(define-read-only (is-high-difficulty-task (user principal) (task-id uint))
  (let (
    (task-data (map-get? tasks {user: user, task-id: task-id}))
  )
    (ok (match task-data
      task (>= (get learned-difficulty task) difficulty-hard)
      false
    ))
  )
)

;; Get total system stats
(define-read-only (get-system-stats)
  (ok {
    total-tasks: (var-get total-tasks),
    total-completions: (var-get total-completions),
    active: (var-get system-active)
  })
)

;; Get difficulty category label
(define-read-only (get-difficulty-label (difficulty uint))
  (ok 
    (if (<= difficulty difficulty-very-easy)
      "very-easy"
      (if (<= difficulty difficulty-easy)
        "easy"
        (if (<= difficulty difficulty-medium)
          "medium"
          (if (<= difficulty difficulty-hard)
            "hard"
            "very-hard"
          )
        )
      )
    )
  )
)

;; Private Functions

;; Update task analytics based on completion
(define-private (update-task-analytics 
  (user principal) 
  (task-id uint) 
  (duration uint) 
  (energy uint)
)
  (let (
    (current-analytics (default-to
      {total-duration: u0, total-energy: u0, avg-duration: u0, avg-energy: u0}
      (map-get? task-analytics {user: user, task-id: task-id})
    ))
    (task-data (unwrap-panic (map-get? tasks {user: user, task-id: task-id})))
    (completion-count (+ (get completion-count task-data) u1))
    (new-total-duration (+ (get total-duration current-analytics) duration))
    (new-total-energy (+ (get total-energy current-analytics) energy))
    (new-avg-duration (/ new-total-duration completion-count))
    (new-avg-energy (/ new-total-energy completion-count))
  )
    (map-set task-analytics
      {user: user, task-id: task-id}
      {
        total-duration: new-total-duration,
        total-energy: new-total-energy,
        avg-duration: new-avg-duration,
        avg-energy: new-avg-energy
      }
    )
    true
  )
)

;; Calculate difficulty based on completion patterns
(define-private (calculate-difficulty (user principal) (task-id uint))
  (let (
    (analytics (map-get? task-analytics {user: user, task-id: task-id}))
  )
    (match analytics
      data (get avg-energy data)
      u5 ;; Default to medium difficulty
    )
  )
)

;; Update category statistics
(define-private (update-category-stats (user principal) (category (string-ascii 50)))
  (let (
    (current-stats (default-to
      {total-tasks: u0, avg-difficulty: u0, total-completions: u0}
      (map-get? category-stats {user: user, category: category})
    ))
    (new-completions (+ (get total-completions current-stats) u1))
  )
    (map-set category-stats
      {user: user, category: category}
      (merge current-stats {total-completions: new-completions})
    )
    true
  )
)

