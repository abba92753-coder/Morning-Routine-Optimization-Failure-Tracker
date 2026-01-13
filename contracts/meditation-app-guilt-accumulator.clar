;; title: meditation-app-guilt-accumulator
;; version: 1.0.0
;; summary: Tracks skipped mindfulness reminders and produces an integer "guilt" score.
;; description: This contract models the tension between planned meditation sessions
;;              and actual behavior, keeping a transparent record of effort,
;;              skips, and a rolling guilt measure.

;; -----------------------------------------------------------------------------
;; constants
;; -----------------------------------------------------------------------------

(define-constant ERR-NO-RECORD (err u200))
(define-constant MAX-GUILT u1000)
(define-constant GUILT-PER-SKIP u5)
(define-constant GUILT-PER-DISMISS u2)
(define-constant GUILT-DECAY u1)

;; -----------------------------------------------------------------------------
;; data maps
;; -----------------------------------------------------------------------------

;; Per-user meditation tracking:
;; - planned:   how many sessions were scheduled
;; - completed: how many sessions actually happened
;; - skipped:   scheduled but not done
;; - dismissed: notifications the user actively swiped away
;; - guilt:     accumulated guilt score (0..MAX-GUILT)
(define-map user-meditation
  { user: principal }
  { planned: uint,
    completed: uint,
    skipped: uint,
    dismissed: uint,
    guilt: uint })

;; -----------------------------------------------------------------------------
;; helpers
;; -----------------------------------------------------------------------------

(define-private (get-or-init-meditation (who principal))
  (default-to
    { planned: u0,
      completed: u0,
      skipped: u0,
      dismissed: u0,
      guilt: u0 }
    (map-get? user-meditation { user: who })))

(define-private (clamp-guilt (score uint))
  (if (> score MAX-GUILT) MAX-GUILT score))

(define-private (increase-guilt (current uint) (delta uint))
  (clamp-guilt (+ current delta)))

(define-private (decrease-guilt (current uint) (delta uint))
  (if (> current delta)
      (- current delta)
      u0))

;; -----------------------------------------------------------------------------
;; public functions
;; -----------------------------------------------------------------------------

;; Plan additional meditation sessions.
(define-public (plan-sessions (count uint))
  (let
    (
      (who tx-sender)
      (state (get-or-init-meditation tx-sender))
      (current-planned (get planned state))
    )
    (if (is-eq count u0)
        (ok false)
        (let
          (
            (new-planned (+ current-planned count))
          )
          (begin
            (map-set user-meditation
              { user: who }
              { planned: new-planned,
                completed: (get completed state),
                skipped: (get skipped state),
                dismissed: (get dismissed state),
                guilt: (get guilt state) })
            (ok true))))))

;; Mark a session as completed. This slightly reduces guilt.
(define-public (complete-session)
  (let
    (
      (who tx-sender)
      (state (get-or-init-meditation tx-sender))
      (new-completed (+ (get completed state) u1))
      (new-guilt (decrease-guilt (get guilt state) GUILT-PER-DISMISS))
    )
    (begin
      (map-set user-meditation
        { user: who }
        { planned: (get planned state),
          completed: new-completed,
          skipped: (get skipped state),
          dismissed: (get dismissed state),
          guilt: new-guilt })
      (ok { completed: new-completed, guilt: new-guilt }))))

;; Explicitly record a skipped session.
(define-public (skip-session)
  (let
    (
      (who tx-sender)
      (state (get-or-init-meditation tx-sender))
      (new-skipped (+ (get skipped state) u1))
      (new-guilt (increase-guilt (get guilt state) GUILT-PER-SKIP))
    )
    (begin
      (map-set user-meditation
        { user: who }
        { planned: (get planned state),
          completed: (get completed state),
          skipped: new-skipped,
          dismissed: (get dismissed state),
          guilt: new-guilt })
      (ok { skipped: new-skipped, guilt: new-guilt }))))

;; Record that a meditation reminder was dismissed without a session.
(define-public (dismiss-reminder)
  (let
    (
      (who tx-sender)
      (state (get-or-init-meditation tx-sender))
      (new-dismissed (+ (get dismissed state) u1))
      (new-guilt (increase-guilt (get guilt state) GUILT-PER-DISMISS))
    )
    (begin
      (map-set user-meditation
        { user: who }
        { planned: (get planned state),
          completed: (get completed state),
          skipped: (get skipped state),
          dismissed: new-dismissed,
          guilt: new-guilt })
      (ok { dismissed: new-dismissed, guilt: new-guilt }))))

;; Let users actively reduce guilt over time without requiring a session.
(define-public (decay-guilt)
  (let
    (
      (who tx-sender)
      (state (get-or-init-meditation tx-sender))
      (new-guilt (decrease-guilt (get guilt state) GUILT-DECAY))
    )
    (begin
      (map-set user-meditation
        { user: who }
        { planned: (get planned state),
          completed: (get completed state),
          skipped: (get skipped state),
          dismissed: (get dismissed state),
          guilt: new-guilt })
      (ok new-guilt))))

;; -----------------------------------------------------------------------------
;; read-only functions
;; -----------------------------------------------------------------------------

(define-read-only (get-meditation-stats (who principal))
  (ok (get-or-init-meditation who)))

(define-read-only (get-guilt-score (who principal))
  (let ((state (map-get? user-meditation { user: who })))
    (match state
      some-state (ok (get guilt some-state))
      ERR-NO-RECORD)))

;; Convenience view for the caller.
(define-read-only (get-my-guilt)
  (get-guilt-score tx-sender))
