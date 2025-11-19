;; Healthcare License Verification System
;; Blockchain-based system for verifying and tracking medical professional licenses

;; Administrative Constants
(define-constant LICENSE_AUTHORITY tx-sender)
(define-constant ERR_UNAUTHORIZED_ACCESS (err u300))
(define-constant ERR_LICENSE_NOT_FOUND (err u301))
(define-constant ERR_INVALID_MEDICAL_FACILITY (err u302))
(define-constant ERR_VALIDATION_FAILED (err u303))
(define-constant ERR_LICENSE_EXPIRED (err u304))
(define-constant ERR_DUPLICATE_LICENSE (err u305))
(define-constant ERR_VERIFICATION_PENDING (err u306))
(define-constant ERR_INVALID_CREDENTIAL_HASH (err u307))

;; System State Management
(define-data-var next-license-id uint u1)
(define-data-var system-active bool true)
(define-data-var minimum-practice-score uint u80)
(define-data-var license-validity-blocks uint u262800) ;; ~5 years in blocks

;; Core Medical License Data Structures
(define-map medical-licenses
  { license-id: uint }
  {
    practitioner-hash: (buff 32),
    license-title: (string-ascii 100),
    issuing-facility: principal,
    current-status: (string-ascii 70),
    issue-block-height: uint,
    last-verified-height: uint,
    verification-count: uint,
    competency-score: uint
  }
)

(define-map license-milestones
  { license-id: uint, milestone-id: uint }
  {
    milestone-type: (string-ascii 70),
    verifying-authority: principal,
    facility-details: (string-ascii 120),
    verification-block-height: uint,
    competency-rating: uint,
    is-verified: bool,
    verification-proof: (buff 32)
  }
)

(define-map accredited-facilities
  { facility: principal }
  {
    facility-name: (string-ascii 120),
    medical-specialty: (string-ascii 70),
    accreditation-level: uint,
    is-active: bool,
    licenses-issued: uint,
    last-audit-height: uint
  }
)

(define-map practitioner-records
  { practitioner-hash: (buff 32), facility: principal }
  {
    is-licensed: bool,
    license-start-height: uint,
    practice-standing: uint,
    termination-height: (optional uint)
  }
)

;; Input Validation Functions
(define-private (validate-string-100 (input (string-ascii 100)))
  (and (> (len input) u0) (<= (len input) u100))
)

(define-private (validate-string-120 (input (string-ascii 120)))
  (and (> (len input) u0) (<= (len input) u120))
)

(define-private (validate-string-70 (input (string-ascii 70)))
  (and (> (len input) u0) (<= (len input) u70))
)

(define-private (validate-competency-score (score uint))
  (and (>= score u0) (<= score u100))
)

(define-private (validate-facility-principal (facility principal))
  (not (is-eq facility 'SP000000000000000000002Q6VF78))
)

(define-private (validate-practitioner-hash (hash (buff 32)))
  (is-eq (len hash) u32)
)

(define-private (validate-system-operational)
  (var-get system-active)
)

(define-private (validate-accreditation-level (level uint))
  (and (>= level u1) (<= level u5))
)

(define-private (validate-license-id (id uint))
  (and (> id u0) (<= id u10000000))
)

(define-private (validate-milestone-id (id uint))
  (and (>= id u0) (<= id u1000))
)

(define-private (validate-practice-standing (standing uint))
  (and (>= standing u1) (<= standing u4))
)

(define-private (validate-proof-hash (hash (buff 32)))
  (is-eq (len hash) u32)
)

;; Facility Accreditation System
(define-public (register-medical-facility 
  (facility principal) 
  (facility-name (string-ascii 120)) 
  (medical-specialty (string-ascii 70))
  (accreditation-level uint))
  (begin
    (asserts! (is-eq tx-sender LICENSE_AUTHORITY) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (validate-system-operational) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (validate-facility-principal facility) ERR_VALIDATION_FAILED)
    (asserts! (validate-string-120 facility-name) ERR_VALIDATION_FAILED)
    (asserts! (validate-string-70 medical-specialty) ERR_VALIDATION_FAILED)
    (asserts! (validate-accreditation-level accreditation-level) ERR_VALIDATION_FAILED)
    
    (ok (map-set accredited-facilities
      { facility: facility }
      { 
        facility-name: facility-name, 
        medical-specialty: medical-specialty,
        accreditation-level: accreditation-level,
        is-active: true,
        licenses-issued: u0,
        last-audit-height: stacks-block-height
      }
    ))
  )
)

(define-public (deactivate-system)
  (begin
    (asserts! (is-eq tx-sender LICENSE_AUTHORITY) ERR_UNAUTHORIZED_ACCESS)
    (var-set system-active false)
    (ok true)
  )
)

(define-public (reactivate-system)
  (begin
    (asserts! (is-eq tx-sender LICENSE_AUTHORITY) ERR_UNAUTHORIZED_ACCESS)
    (var-set system-active true)
    (ok true)
  )
)

;; Practitioner Registration
(define-public (register-practitioner 
  (practitioner-hash (buff 32))
  (facility principal)
  (practice-standing uint))
  (begin
    (asserts! (validate-system-operational) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (validate-practitioner-hash practitioner-hash) ERR_VALIDATION_FAILED)
    (asserts! (validate-facility-principal facility) ERR_VALIDATION_FAILED)
    (asserts! (is-facility-accredited facility) ERR_INVALID_MEDICAL_FACILITY)
    (asserts! (validate-practice-standing practice-standing) ERR_VALIDATION_FAILED)
    
    (ok (map-set practitioner-records
      { practitioner-hash: practitioner-hash, facility: facility }
      {
        is-licensed: true,
        license-start-height: stacks-block-height,
        practice-standing: practice-standing,
        termination-height: none
      }
    ))
  )
)

;; Core License Issuance
(define-public (issue-medical-license 
  (practitioner-hash (buff 32))
  (license-title (string-ascii 100))
  (competency-score uint))
  (let ((license-id (var-get next-license-id)))
    (asserts! (validate-system-operational) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (is-facility-accredited tx-sender) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (validate-practitioner-hash practitioner-hash) ERR_VALIDATION_FAILED)
    (asserts! (validate-string-100 license-title) ERR_VALIDATION_FAILED)
    (asserts! (validate-competency-score competency-score) ERR_VALIDATION_FAILED)
    (asserts! (has-valid-registration practitioner-hash tx-sender) ERR_UNAUTHORIZED_ACCESS)
    
    (map-set medical-licenses
      { license-id: license-id }
      {
        practitioner-hash: practitioner-hash,
        license-title: license-title,
        issuing-facility: tx-sender,
        current-status: "active",
        issue-block-height: stacks-block-height,
        last-verified-height: stacks-block-height,
        verification-count: u0,
        competency-score: competency-score
      }
    )
    
    (map-set license-milestones
      { license-id: license-id, milestone-id: u0 }
      {
        milestone-type: "license-issuance",
        verifying-authority: tx-sender,
        facility-details: "Initial license issuance",
        verification-block-height: stacks-block-height,
        competency-rating: competency-score,
        is-verified: true,
        verification-proof: practitioner-hash
      }
    )
    
    (map-set accredited-facilities
      { facility: tx-sender }
      (merge (unwrap-panic (map-get? accredited-facilities { facility: tx-sender }))
             { licenses-issued: (+ (get licenses-issued (unwrap-panic (map-get? accredited-facilities { facility: tx-sender }))) u1) })
    )
    
    (var-set next-license-id (+ license-id u1))
    (ok license-id)
  )
)

(define-public (add-verification-milestone 
  (license-id uint) 
  (milestone-type (string-ascii 70)) 
  (facility-details (string-ascii 120)) 
  (competency-rating uint)
  (verification-proof (buff 32)))
  (let ((milestone-id (+ (get-milestone-count license-id) u1))
        (license-data (unwrap! (map-get? medical-licenses { license-id: license-id }) ERR_LICENSE_NOT_FOUND)))
    (asserts! (validate-system-operational) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (is-facility-accredited tx-sender) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (validate-license-id license-id) ERR_VALIDATION_FAILED)
    (asserts! (validate-proof-hash verification-proof) ERR_VALIDATION_FAILED)
    (asserts! (validate-string-70 milestone-type) ERR_VALIDATION_FAILED)
    (asserts! (validate-string-120 facility-details) ERR_VALIDATION_FAILED)
    (asserts! (validate-competency-score competency-rating) ERR_VALIDATION_FAILED)
    (asserts! (>= competency-rating (var-get minimum-practice-score)) ERR_VERIFICATION_PENDING)
    (asserts! (has-valid-registration (get practitioner-hash license-data) tx-sender) ERR_UNAUTHORIZED_ACCESS)
    
    (map-set license-milestones
      { license-id: license-id, milestone-id: milestone-id }
      {
        milestone-type: milestone-type,
        verifying-authority: tx-sender,
        facility-details: facility-details,
        verification-block-height: stacks-block-height,
        competency-rating: competency-rating,
        is-verified: true,
        verification-proof: verification-proof
      }
    )
    
    (map-set medical-licenses
      { license-id: license-id }
      (merge license-data
             { 
               current-status: milestone-type,
               last-verified-height: stacks-block-height,
               verification-count: (+ (get verification-count license-data) u1)
             })
    )
    
    (ok milestone-id)
  )
)

(define-public (suspend-practice (practitioner-hash (buff 32)) (facility principal))
  (let ((record-data (unwrap! (map-get? practitioner-records { practitioner-hash: practitioner-hash, facility: facility }) ERR_LICENSE_NOT_FOUND)))
    (asserts! (validate-system-operational) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (is-eq tx-sender facility) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (validate-practitioner-hash practitioner-hash) ERR_VALIDATION_FAILED)
    (asserts! (get is-licensed record-data) ERR_UNAUTHORIZED_ACCESS)
    
    (map-set practitioner-records
      { practitioner-hash: practitioner-hash, facility: facility }
      (merge record-data
             { 
               is-licensed: false,
               termination-height: (some stacks-block-height)
             })
    )
    
    (ok true)
  )
)

;; Query and Verification Functions
(define-read-only (get-medical-license (license-id uint))
  (if (validate-license-id license-id)
    (map-get? medical-licenses { license-id: license-id })
    none
  )
)

(define-read-only (get-verification-milestone (license-id uint) (milestone-id uint))
  (if (and (validate-license-id license-id) (validate-milestone-id milestone-id))
    (map-get? license-milestones { license-id: license-id, milestone-id: milestone-id })
    none
  )
)

(define-read-only (get-practitioner-record (practitioner-hash (buff 32)) (facility principal))
  (map-get? practitioner-records { practitioner-hash: practitioner-hash, facility: facility })
)

(define-read-only (is-facility-accredited (facility principal))
  (match (map-get? accredited-facilities { facility: facility })
    facility-data (and (get is-active facility-data) 
                      (< (- stacks-block-height (get last-audit-height facility-data)) (var-get license-validity-blocks)))
    false
  )
)

(define-read-only (get-facility-profile (facility principal))
  (map-get? accredited-facilities { facility: facility })
)

(define-read-only (has-valid-registration (practitioner-hash (buff 32)) (facility principal))
  (match (map-get? practitioner-records { practitioner-hash: practitioner-hash, facility: facility })
    record-data (get is-licensed record-data)
    false
  )
)

(define-read-only (get-milestone-count (license-id uint))
  (match (map-get? medical-licenses { license-id: license-id })
    license-data (get verification-count license-data)
    u0
  )
)

(define-read-only (get-system-status)
  {
    is-active: (var-get system-active),
    next-license-id: (var-get next-license-id),
    minimum-practice-score: (var-get minimum-practice-score),
    license-validity-blocks: (var-get license-validity-blocks)
  }
)

(define-read-only (verify-license-validity (license-id uint))
  (let ((license-data (map-get? medical-licenses { license-id: license-id })))
    (match license-data
      license (and (> (get verification-count license) u0)
                  (>= (get competency-score license) (var-get minimum-practice-score))
                  (< (- stacks-block-height (get issue-block-height license)) (var-get license-validity-blocks)))
      false
    )
  )
)

(define-read-only (check-practitioner-status (practitioner-hash (buff 32)) (facility principal))
  (map-get? practitioner-records { practitioner-hash: practitioner-hash, facility: facility })
)
