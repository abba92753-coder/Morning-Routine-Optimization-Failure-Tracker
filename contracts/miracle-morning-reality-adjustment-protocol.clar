;; title: miracle-morning-reality-adjustment-protocol
;; version: 1.0.0
;; summary: Calibrates ideal wake-up targets against real snooze and lateness behavior.
;; description: This contract records wake-up attempts per user and derives a
;;              "reality-based" target wake-up time from historical performance.

;; -----------------------------------------------------------------------------
;; constants
;; -----------------------------------------------------------------------------

(define-constant ERR-NO-TARGET (err u100))
(define-constant ERR-INVALID-TIME (err u101))
(define-constant MAX-DAY-MINUTES u1440)
(define-constant MIN-TARGET-MINUTES u180)   ;; 3:00 AM soft lower bound
(define-constant DEFAULT-TARGET u420)       ;; 7:00 AM default when no data exists

;; -----------------------------------------------------------------------------
;; data maps
;; -----------------------------------------------------------------------------

;; Per-user configured target wake-up time in minutes after midnight.
(define-map user-targets
  { user: principal }
  { target-minutes: uint })

;; Aggregated wake behavior per user.
;; - attempts:     number of recorded wake events
;; - total-late:   total minutes late across all attempts
;; - snoozes:      number of times the snooze flag was set
(define-map user-wake-stats
  { user: principal }
  { attempts: uint,
    total-late: uint,
    snoozes: uint })

;; -----------------------------------------------------------------------------
;; helper functions
;; -----------------------------------------------------------------------------

(define-private (get-or-init-target (who principal))
  (default-to
    { target-minutes: DEFAULT-TARGET }
    (map-get? user-targets { user: who })))

(define-private (get-or-init-stats (who principal))
  (default-to
    { attempts: u0, total-late: u0, snoozes: u0 }
    (map-get? user-wake-stats { user: who })))

(define-private (clamp-target (minutes uint))
  (let
    (
      (clamped-min
        (if (< minutes MIN-TARGET-MINUTES)
            MIN-TARGET-MINUTES
            minutes))
    )
    (if (> clamped-min MAX-DAY-MINUTES)
        MAX-DAY-MINUTES
        clamped-min)))

(define-private (compute-lateness (planned uint) (actual uint))
  (if (>= actual planned)
      (- actual planned)
      u0))

(define-private (bool->uint (b bool))
  (if b u1 u0))

(define-private (compute-adjusted-target
  (current-target uint)
  (attempts uint)
  (total-late uint))
  ;; Very simple heuristic:
  ;; - If fewer than 5 attempts, keep the configured target.
  ;; - Otherwise, compute average lateness and shift the target by
  ;;   half of that amount, capped to the 0..24h window.
  (if (< attempts u5)
      current-target
      (let
        (
          (avg-late (/ total-late attempts))
          (shift (/ avg-late u2))
        )
        (clamp-target (+ current-target shift)))))

;; -----------------------------------------------------------------------------
;; public functions
;; -----------------------------------------------------------------------------

;; Set or update the caller's target wake-up time.
(define-public (set-target-wake-time (target-minutes uint))
  (if (or (is-eq target-minutes u0) (> target-minutes MAX-DAY-MINUTES))
      ERR-INVALID-TIME
      (begin
        (map-set user-targets
          { user: tx-sender }
          { target-minutes: (clamp-target target-minutes) })
        (ok true))))

;; Record a single wake-up attempt.
;; - planned-minutes: the intended wake-up time (minutes after midnight)
;; - actual-minutes:  the actual time you got out of bed
;; - snoozed:         true if you hit snooze at least once
(define-public (record-wake
  (planned-minutes uint)
  (actual-minutes uint)
  (snoozed bool))
  (if (or (is-eq planned-minutes u0)
          (> planned-minutes MAX-DAY-MINUTES)
          (is-eq actual-minutes u0)
          (> actual-minutes MAX-DAY-MINUTES))
      ERR-INVALID-TIME
      (let
        (
          (who tx-sender)
          (stats (get-or-init-stats tx-sender))
          (lateness (compute-lateness planned-minutes actual-minutes))
          (new-attempts (+ (get attempts stats) u1))
          (new-total-late (+ (get total-late stats) lateness))
          (new-snoozes (+ (get snoozes stats) (bool->uint snoozed)))
        )
        (begin
          (map-set user-wake-stats
            { user: who }
            { attempts: new-attempts,
              total-late: new-total-late,
              snoozes: new-snoozes })
          (ok { attempts: new-attempts,
                total-late: new-total-late,
                snoozes: new-snoozes,
                last-late: lateness })))))

;; -----------------------------------------------------------------------------
;; read-only functions
;; -----------------------------------------------------------------------------

(define-read-only (get-target-wake-time (who principal))
  (match (map-get? user-targets { user: who })
    target (ok target)
    ERR-NO-TARGET))

(define-read-only (get-wake-stats (who principal))
  (ok (get-or-init-stats who)))

(define-read-only (get-adjusted-target-wake-time (who principal))
  (let
    (
      (target (get-or-init-target who))
      (stats (get-or-init-stats who))
      (adjusted (compute-adjusted-target
                  (get target-minutes target)
                  (get attempts stats)
                  (get total-late stats)))
    )
    (ok
      { configured-target: (get target-minutes target),
        attempts: (get attempts stats),
        total-late: (get total-late stats),
        adjusted-target: adjusted })))

;; -----------------------------------------------------------------------------
;; private helper views
;; -----------------------------------------------------------------------------

(define-private (get-or-init-target-for-caller)
  (get-or-init-target tx-sender))

(define-private (get-or-init-stats-for-caller)
  (get-or-init-stats tx-sender))
