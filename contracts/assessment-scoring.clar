
(define-map test-scores
  { test-id: uint, student-id: principal }
  { score: uint, rubric-applied: bool, timestamp: uint }
)

(define-map rubric-definitions
  { rubric-id: uint }
  { name: (string-ascii 64), max-points: uint, criteria-count: uint }
)

(define-map quality-checks
  { check-id: uint }
  { test-id: uint, validated: bool, validator: principal, check-timestamp: uint }
)

(define-data-var next-test-id uint u0)
(define-data-var next-rubric-id uint u0)
(define-data-var next-check-id uint u0)
(define-data-var platform-owner principal tx-sender)

(define-public (record-test-score (test-id uint) (student-id principal) (score uint) (rubric-applied bool))
  (begin
    (asserts! (and (>= score u0) (<= score u100)) (err u1))
    (asserts! (is-eq tx-sender (var-get platform-owner)) (err u2))
    (ok (map-set test-scores
      { test-id: test-id, student-id: student-id }
      { score: score, rubric-applied: rubric-applied, timestamp: u0 }
    ))
  )
)

(define-public (apply-rubric (rubric-id uint) (test-id uint) (student-id principal) (score uint))
  (begin
    (asserts! (is-some (map-get? rubric-definitions { rubric-id: rubric-id })) (err u3))
    (asserts! (is-eq tx-sender (var-get platform-owner)) (err u2))
    (ok (map-set test-scores
      { test-id: test-id, student-id: student-id }
      { score: score, rubric-applied: true, timestamp: u0 }
    ))
  )
)

(define-public (create-rubric (name (string-ascii 64)) (max-points uint) (criteria-count uint))
  (begin
    (asserts! (is-eq tx-sender (var-get platform-owner)) (err u2))
    (asserts! (> max-points u0) (err u4))
    (let ((rubric-id (var-get next-rubric-id)))
      (begin
        (map-set rubric-definitions { rubric-id: rubric-id } { name: name, max-points: max-points, criteria-count: criteria-count })
        (var-set next-rubric-id (+ rubric-id u1))
        (ok rubric-id)
      )
    )
  )
)

(define-public (submit-quality-check (check-id uint) (test-id uint))
  (begin
    (asserts! (is-some (map-get? test-scores { test-id: test-id, student-id: tx-sender })) (err u5))
    (asserts! (is-eq tx-sender (var-get platform-owner)) (err u2))
    (ok (map-set quality-checks
      { check-id: check-id }
      { test-id: test-id, validated: false, validator: tx-sender, check-timestamp: u0 }
    ))
  )
)

(define-public (validate-quality-check (check-id uint) (validated bool))
  (begin
    (asserts! (is-some (map-get? quality-checks { check-id: check-id })) (err u6))
    (asserts! (is-eq tx-sender (var-get platform-owner)) (err u2))
    (let ((check-data (unwrap! (map-get? quality-checks { check-id: check-id }) (err u6))))
      (ok (map-set quality-checks
        { check-id: check-id }
        { test-id: (get test-id check-data), validated: validated, validator: (get validator check-data), check-timestamp: (get check-timestamp check-data) }
      ))
    )
  )
)

(define-read-only (get-test-score (test-id uint) (student-id principal))
  (map-get? test-scores { test-id: test-id, student-id: student-id })
)

(define-read-only (get-rubric (rubric-id uint))
  (map-get? rubric-definitions { rubric-id: rubric-id })
)

(define-read-only (get-quality-check (check-id uint))
  (map-get? quality-checks { check-id: check-id })
)

(define-read-only (get-platform-owner)
  (var-get platform-owner)
)

