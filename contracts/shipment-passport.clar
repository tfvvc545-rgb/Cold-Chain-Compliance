;; shipment-passport.clar
;; A simple non-fungible shipment ledger with HACCP-style checkpoints.
;; No cross-contract calls or traits are used.

(define-constant ERR-NOT-OWNER u100)
(define-constant ERR-NOT-FOUND u101)
(define-constant ERR-FROZEN u102)
(define-constant ERR-BAD-INPUT u103)

(define-data-var next-id uint u1)

;; Ownership of each shipment id
(define-map ownership
  { id: uint }
  { owner: principal })

;; Metadata per shipment id
(define-map metadata
  { id: uint }
  { description: (string-utf8 200), extra: (string-utf8 200) })

;; Frozen state per shipment id
(define-map frozen
  { id: uint }
  { frozen: bool })

;; Count of checkpoints per shipment id
(define-map cp-count
  { id: uint }
  { count: uint })

;; Checkpoint log: composite key (id, idx -> 1-based)
(define-map checkpoints
  { id: uint, idx: uint }
  { when: uint, actor: principal, note: (string-utf8 120), status: (string-utf8 30) })

;; Helpers
(define-read-only (get-owner (id uint))
  (match (map-get? ownership { id: id })
    owner-data (some (get owner owner-data))
    none))

(define-read-only (is-frozen (id uint))
  (match (map-get? frozen { id: id })
    f (get frozen f)
    false))

(define-private (err-not-owner)
  (err ERR-NOT-OWNER))

(define-private (err-not-found)
  (err ERR-NOT-FOUND))

(define-private (assert-owner (id uint) (sender principal))
  (match (map-get? ownership { id: id })
    owner-data (if (is-eq sender (get owner owner-data)) (ok true) (err ERR-NOT-OWNER))
    (err ERR-NOT-FOUND)))

(define-read-only (get-meta (id uint))
  (map-get? metadata { id: id }))

(define-read-only (get-checkpoint-count (id uint))
  (match (map-get? cp-count { id: id })
    d (get count d)
    u0))

(define-read-only (get-checkpoint (id uint) (idx uint))
  (map-get? checkpoints { id: id, idx: idx }))

(define-read-only (exists (id uint))
  (is-some (map-get? ownership { id: id })))

;; Public API
(define-public (create-shipment (recipient principal)
                                (description (string-utf8 200))
                                (extra (string-utf8 200)))
  (let (
        (id (var-get next-id))
       )
    (begin
      (map-set ownership { id: id } { owner: recipient })
      (map-set metadata  { id: id } { description: description, extra: extra })
      (map-set cp-count  { id: id } { count: u0 })
      (map-set frozen    { id: id } { frozen: false })
      (var-set next-id (+ id u1))
      (ok id))))

(define-public (set-meta (id uint)
                         (description (string-utf8 200))
                         (extra (string-utf8 200)))
  (if (is-frozen id)
      (err ERR-FROZEN)
      (match (assert-owner id tx-sender)
        okv (begin
              (map-set metadata { id: id } { description: description, extra: extra })
              (ok true))
        e (err e))))

(define-public (add-checkpoint (id uint)
                               (note (string-utf8 120))
                               (status (string-utf8 30)))
  (if (is-frozen id)
      (err ERR-FROZEN)
      (match (assert-owner id tx-sender)
        okv (let ((count (match (map-get? cp-count { id: id }) d (get count d) u0))
                  (next (+ count u1)))
               (begin
                 (map-set checkpoints { id: id, idx: next }
                          { when: next, actor: tx-sender, note: note, status: status })
                 (map-set cp-count { id: id } { count: next })
                 (ok next)))
        e (err e))))

(define-public (transfer (id uint) (new-owner principal))
  (if (is-frozen id)
      (err ERR-FROZEN)
      (match (assert-owner id tx-sender)
        okv (begin
              (map-set ownership { id: id } { owner: new-owner })
              (ok true))
        e (err e))))

(define-public (freeze (id uint))
  (match (assert-owner id tx-sender)
    okv (begin (map-set frozen { id: id } { frozen: true }) (ok true))
    e (err e)))

;; Views
(define-read-only (get-next-id)
  (var-get next-id))

(define-read-only (is-owner (id uint) (who principal))
  (match (map-get? ownership { id: id })
    owner-data (is-eq who (get owner owner-data))
    false))

(define-read-only (list-last-checkpoint (id uint))
  (let ((count (match (map-get? cp-count { id: id }) d (get count d) u0)))
    (if (is-eq count u0)
        none
        (map-get? checkpoints { id: id, idx: count }))))

(define-read-only (get-shipment-summary (id uint))
  (let (
        (owner (match (map-get? ownership { id: id }) o (some (get owner o)) none))
        (fzn   (match (map-get? frozen { id: id }) d (get frozen d) false))
        (count (match (map-get? cp-count { id: id }) d (get count d) u0))
       )
    { id: id, owner: owner, frozen: fzn, checkpoints: count }))


