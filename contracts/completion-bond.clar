;; Film Completion Bond Platform
;; Risk assessment, budget monitoring, production oversight, and completion assurance

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))

(define-map film-productions
  { production-id: uint }
  {
    guarantor: principal,
    production-name: (string-ascii 100),
    total-budget: uint,
    bond-amount: uint,
    risk-level: (string-ascii 20),
    completion-status: (string-ascii 20),
    registered-at: uint
  }
)

(define-map risk-assessments
  { production-id: uint, assessment-id: uint }
  {
    assessor: principal,
    financial-risk: uint,
    creative-risk: uint,
    operational-risk: uint,
    mitigation-plan: (string-ascii 200),
    assessed-at: uint
  }
)

(define-map budget-monitoring
  { production-id: uint, report-id: uint }
  {
    reporting-period: (string-ascii 50),
    spent-amount: uint,
    remaining-budget: uint,
    variance-percentage: uint,
    notes: (string-ascii 200),
    reported-at: uint
  }
)

(define-map oversight-activities
  { production-id: uint, activity-id: uint }
  {
    supervisor: principal,
    activity-type: (string-ascii 40),
    findings: (string-ascii 200),
    action-items: (string-ascii 200),
    conducted-at: uint
  }
)

(define-data-var production-nonce uint u0)
(define-data-var assessment-nonce uint u0)
(define-data-var report-nonce uint u0)
(define-data-var activity-nonce uint u0)

(define-public (register-production (production-name (string-ascii 100)) (total-budget uint) (bond-amount uint) (risk-level (string-ascii 20)))
  (let
    (
      (production-id (var-get production-nonce))
    )
    (asserts! (> total-budget u0) err-invalid-amount)
    (asserts! (> bond-amount u0) err-invalid-amount)
    (map-set film-productions
      { production-id: production-id }
      {
        guarantor: tx-sender,
        production-name: production-name,
        total-budget: total-budget,
        bond-amount: bond-amount,
        risk-level: risk-level,
        completion-status: "pre-production",
        registered-at: stacks-block-height
      }
    )
    (var-set production-nonce (+ production-id u1))
    (ok production-id)
  )
)

(define-public (submit-risk-assessment (production-id uint) (financial-risk uint) (creative-risk uint) (operational-risk uint) (mitigation-plan (string-ascii 200)))
  (let
    (
      (assessment-id (var-get assessment-nonce))
      (production (unwrap! (map-get? film-productions { production-id: production-id }) err-not-found))
    )
    (asserts! (<= financial-risk u100) (err u104))
    (asserts! (<= creative-risk u100) (err u105))
    (asserts! (<= operational-risk u100) (err u106))
    (map-set risk-assessments
      { production-id: production-id, assessment-id: assessment-id }
      {
        assessor: tx-sender,
        financial-risk: financial-risk,
        creative-risk: creative-risk,
        operational-risk: operational-risk,
        mitigation-plan: mitigation-plan,
        assessed-at: stacks-block-height
      }
    )
    (var-set assessment-nonce (+ assessment-id u1))
    (ok assessment-id)
  )
)

(define-public (report-budget-status (production-id uint) (reporting-period (string-ascii 50)) (spent-amount uint) (remaining-budget uint))
  (let
    (
      (report-id (var-get report-nonce))
      (production (unwrap! (map-get? film-productions { production-id: production-id }) err-not-found))
      (total-budget (get total-budget production))
      (variance (if (> total-budget u0)
                   (/ (* (- spent-amount (- total-budget remaining-budget)) u100) total-budget)
                   u0))
    )
    (map-set budget-monitoring
      { production-id: production-id, report-id: report-id }
      {
        reporting-period: reporting-period,
        spent-amount: spent-amount,
        remaining-budget: remaining-budget,
        variance-percentage: variance,
        notes: "",
        reported-at: stacks-block-height
      }
    )
    (var-set report-nonce (+ report-id u1))
    (ok report-id)
  )
)

(define-public (record-oversight-activity (production-id uint) (activity-type (string-ascii 40)) (findings (string-ascii 200)) (action-items (string-ascii 200)))
  (let
    (
      (activity-id (var-get activity-nonce))
      (production (unwrap! (map-get? film-productions { production-id: production-id }) err-not-found))
    )
    (map-set oversight-activities
      { production-id: production-id, activity-id: activity-id }
      {
        supervisor: tx-sender,
        activity-type: activity-type,
        findings: findings,
        action-items: action-items,
        conducted-at: stacks-block-height
      }
    )
    (var-set activity-nonce (+ activity-id u1))
    (ok activity-id)
  )
)

(define-public (update-completion-status (production-id uint) (new-status (string-ascii 20)))
  (let
    (
      (production (unwrap! (map-get? film-productions { production-id: production-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get guarantor production)) err-unauthorized)
    (map-set film-productions
      { production-id: production-id }
      (merge production { completion-status: new-status })
    )
    (ok true)
  )
)

(define-read-only (get-production (production-id uint))
  (ok (map-get? film-productions { production-id: production-id }))
)

(define-read-only (get-risk-assessment (production-id uint) (assessment-id uint))
  (ok (map-get? risk-assessments { production-id: production-id, assessment-id: assessment-id }))
)

(define-read-only (get-budget-report (production-id uint) (report-id uint))
  (ok (map-get? budget-monitoring { production-id: production-id, report-id: report-id }))
)

(define-read-only (get-oversight-activity (production-id uint) (activity-id uint))
  (ok (map-get? oversight-activities { production-id: production-id, activity-id: activity-id }))
)

(define-read-only (get-production-count)
  (ok (var-get production-nonce))
)
