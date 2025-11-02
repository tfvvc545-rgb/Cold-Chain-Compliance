;; temp-oracle.clar
;; Append-only temperature logger with simple threshold breach logic.
;; No cross-contract calls or traits are used.

(define-constant ERR-NOT-MANAGER u200)
(define-constant ERR-NOT-ATTESTOR u201)
(define-constant ERR-NOT-FOUND u202)
(define-constant ERR-BAD-RANGE u203)

;; Manager (controller) per shipment id
(define-map manager
  { id: uint }
  { who: principal })

;; Thresholds per id
(define-map thresholds
  { id: uint }
  { min: int, max: int })

;; Breach flag per id
(define-map breaches
  { id: uint }
  { breached: bool })

;; Optional attestor per id
(define-map attestor
  { id: uint }
  { who: principal })

;; Sample count per id
(define-map sample-count
  { id: uint }
  { count: uint })

;; Sample log (id, idx) -> reading
(define-map samples
  { id: uint, idx: uint }
  { when: uint, temp: int, actor: principal })

;; Helpers
(define-read-only (get-manager (id uint))
  (match (map-get? manager { id: id }) m (some (get who m)) none))

(define-private (is-manager (id uint) (p principal))
  (match (map-get? manager { id: id })
    m (is-eq p (get who m))
    false))

(define-private (assert-manager (id uint) (p principal))
  (if (is-manager id p) (ok true) (err ERR-NOT-MANAGER)))

(define-private (set-breach (id uint) (flag bool))
  (begin (map-set breaches { id: id } { breached: flag }) true))

(define-read-only (get-thresholds (id uint))
  (map-get? thresholds { id: id }))

(define-read-only (get-status (id uint))
  (let (
        (th (map-get? thresholds { id: id }))
        (bc (match (map-get? breaches { id: id }) b (get breached b) false))
        (ct (match (map-get? sample-count { id: id }) c (get count c) u0))
       )
    { thresholds: th, breached: bc, samples: ct }))

(define-read-only (get-sample (id uint) (idx uint))
  (map-get? samples { id: id, idx: idx }))

(define-read-only (get-sample-count (id uint))
  (match (map-get? sample-count { id: id }) c (get count c) u0))

;; Public API
(define-public (set-manager (id uint) (who principal))
  (let ((curr (map-get? manager { id: id })))
    (if (is-some curr)
(match (assert-manager id tx-sender)
          okv (begin (map-set manager { id: id } { who: who }) (ok true))
          e (err e))
        (begin (map-set manager { id: id } { who: who }) (ok true)))))

(define-public (set-attestor (id uint) (who principal))
(match (assert-manager id tx-sender)
    okv (begin (map-set attestor { id: id } { who: who }) (ok true))
    e (err e)))

(define-public (set-thresholds (id uint) (min int) (max int))
  (if (> min max)
      (err ERR-BAD-RANGE)
(match (assert-manager id tx-sender)
        okv (begin (map-set thresholds { id: id } { min: min, max: max }) (ok true))
        e (err e))))

(define-public (append-sample (id uint) (temp int))
  (let (
        (ct (match (map-get? sample-count { id: id }) c (get count c) u0))
        (next (+ ct u1))
        (th (map-get? thresholds { id: id }))
       )
    (begin
      (map-set samples { id: id, idx: next } { when: next, temp: temp, actor: tx-sender })
      (map-set sample-count { id: id } { count: next })
      (if (is-some th)
          (let ((t (unwrap-panic th)))
            (if (or (< temp (get min t)) (> temp (get max t)))
                (begin (set-breach id true) (ok next))
                (ok next)))
          (ok next)))))

(define-public (clear-breach (id uint))
(match (assert-manager id tx-sender)
    okv (begin (set-breach id false) (ok true))
    e (err e)))

(define-public (attest-breach (id uint) (flag bool))
  (let ((a (map-get? attestor { id: id })))
    (if (and (is-some a) (is-eq tx-sender (get who (unwrap-panic a))))
        (begin (set-breach id flag) (ok true))
        (err ERR-NOT-ATTESTOR))))

;; Views
(define-read-only (latest-sample (id uint))
  (let ((ct (match (map-get? sample-count { id: id }) c (get count c) u0)))
    (if (is-eq ct u0) none (map-get? samples { id: id, idx: ct }))))

(define-read-only (summarize (id uint))
  (let (
        (st (get-status id))
        (last (latest-sample id))
       )
    { status: st, last: last }))


