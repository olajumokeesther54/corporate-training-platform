;; Certification Issuer Contract
;; Issues and manages verifiable training certifications and digital credentials

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_CERTIFICATE_NOT_FOUND (err u201))
(define-constant ERR_INVALID_EMPLOYEE (err u202))
(define-constant ERR_CERTIFICATE_EXPIRED (err u203))
(define-constant ERR_CERTIFICATE_REVOKED (err u204))
(define-constant ERR_INSUFFICIENT_SCORE (err u205))
(define-constant ERR_INVALID_DURATION (err u206))
(define-constant ERR_TEMPLATE_NOT_FOUND (err u207))

;; Data Variables
(define-data-var contract-owner principal tx-sender)
(define-data-var certificate-counter uint u0)
(define-data-var template-counter uint u0)
(define-data-var renewal-grace-period uint u720) ;; 30 days in blocks
(define-data-var minimum-score-threshold uint u70) ;; 70% minimum for certification

;; Data Maps
(define-map certificate-templates
    { template-id: uint }
    {
        template-name: (string-ascii 100),
        skill-category: (string-ascii 50),
        certification-level: (string-ascii 30), ;; "beginner", "intermediate", "advanced", "expert"
        validity-period-blocks: uint, ;; How long certificate is valid
        renewal-required: bool,
        minimum-score: uint, ;; Minimum score required for this certification
        prerequisites: (list 10 uint), ;; Other certificate template IDs required
        issuing-authority: (string-ascii 100),
        compliance-standards: (list 5 (string-ascii 50)), ;; Standards this cert meets
        is-active: bool,
        created-by: principal,
        created-at: uint
    }
)

(define-map issued-certificates
    { certificate-id: uint }
    {
        employee-id: principal,
        template-id: uint,
        certificate-hash: (string-ascii 64), ;; SHA-256 hash for verification
        issue-date: uint,
        expiry-date: uint,
        issued-by: principal,
        training-hours: uint,
        final-score: uint,
        assessment-ids: (list 10 uint), ;; Related skill assessments
        certificate-status: (string-ascii 20), ;; "active", "expired", "revoked", "suspended"
        verification-url: (string-ascii 200),
        metadata: (string-ascii 500) ;; Additional certificate data
    }
)

(define-map certificate-renewals
    { renewal-id: uint }
    {
        original-certificate-id: uint,
        new-certificate-id: uint,
        renewal-date: uint,
        renewal-reason: (string-ascii 100),
        additional-training-hours: uint,
        renewed-by: principal
    }
)

(define-map employee-certificates
    { employee-id: principal }
    { certificate-ids: (list 50 uint), total-certificates: uint, active-certificates: uint }
)

(define-map certificate-verification
    { certificate-hash: (string-ascii 64) }
    {
        certificate-id: uint,
        employee-id: principal,
        is-valid: bool,
        verification-count: uint,
        last-verified: uint
    }
)

(define-map competency-pathways
    { pathway-id: uint }
    {
        pathway-name: (string-ascii 100),
        skill-domain: (string-ascii 50),
        required-certificates: (list 10 uint), ;; Template IDs in sequence
        total-duration: uint, ;; Expected completion time
        career-level: (string-ascii 30),
        pathway-description: (string-ascii 500)
    }
)

(define-map revocation-records
    { revocation-id: uint }
    {
        certificate-id: uint,
        revoked-by: principal,
        revocation-date: uint,
        revocation-reason: (string-ascii 200),
        is-appealable: bool,
        appeal-deadline: uint
    }
)

;; Private Functions
(define-private (get-next-certificate-id)
    (begin
        (var-set certificate-counter (+ (var-get certificate-counter) u1))
        (var-get certificate-counter)
    )
)

(define-private (get-next-template-id)
    (begin
        (var-set template-counter (+ (var-get template-counter) u1))
        (var-get template-counter)
    )
)

(define-private (generate-certificate-hash (certificate-id uint) (employee-id principal) (issue-date uint))
    ;; Simplified hash generation - in real implementation would use proper hashing
    "abcd1234567890abcdef1234567890abcdef1234567890abcdef1234567890ab"
)

(define-private (check-certificate-prerequisites (employee-id principal) (prerequisites (list 10 uint)))
    ;; Simplified prerequisite check - would verify employee has required certificates
    true
)

(define-private (is-certificate-expired (expiry-date uint))
    (> block-height expiry-date)
)

(define-private (calculate-expiry-date (issue-date uint) (validity-period uint))
    (+ issue-date validity-period)
)

(define-private (update-employee-certificate-count (employee-id principal) (increment bool))
    (let (
        (current-data (default-to {certificate-ids: (list), total-certificates: u0, active-certificates: u0} (map-get? employee-certificates {employee-id: employee-id})))
        (new-total (if increment (+ (get total-certificates current-data) u1) (get total-certificates current-data)))
        (new-active (if increment (+ (get active-certificates current-data) u1) (- (get active-certificates current-data) u1)))
    )
        (map-set employee-certificates
            { employee-id: employee-id }
            (merge current-data {
                total-certificates: new-total,
                active-certificates: new-active
            })
        )
        (ok true)
    )
)

;; Public Functions
(define-public (create-certificate-template
    (template-name (string-ascii 100))
    (skill-category (string-ascii 50))
    (certification-level (string-ascii 30))
    (validity-period-blocks uint)
    (minimum-score uint)
    (prerequisites (list 10 uint))
    (issuing-authority (string-ascii 100))
    (compliance-standards (list 5 (string-ascii 50)))
)
    (let (
        (template-id (get-next-template-id))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (asserts! (> validity-period-blocks u0) ERR_INVALID_DURATION)
        (asserts! (<= minimum-score u100) ERR_INSUFFICIENT_SCORE)
        
        (map-set certificate-templates
            { template-id: template-id }
            {
                template-name: template-name,
                skill-category: skill-category,
                certification-level: certification-level,
                validity-period-blocks: validity-period-blocks,
                renewal-required: true,
                minimum-score: minimum-score,
                prerequisites: prerequisites,
                issuing-authority: issuing-authority,
                compliance-standards: compliance-standards,
                is-active: true,
                created-by: tx-sender,
                created-at: block-height
            }
        )
        
        (ok template-id)
    )
)

(define-public (issue-certificate
    (employee-id principal)
    (template-id uint)
    (training-hours uint)
    (final-score uint)
    (assessment-ids (list 10 uint))
    (metadata (string-ascii 500))
)
    (let (
        (certificate-id (get-next-certificate-id))
        (template-data (unwrap! (map-get? certificate-templates {template-id: template-id}) ERR_TEMPLATE_NOT_FOUND))
        (certificate-hash (generate-certificate-hash certificate-id employee-id block-height))
        (expiry-date (calculate-expiry-date block-height (get validity-period-blocks template-data)))
        (verification-url (unwrap-panic (as-max-len? (concat "https://verify.company.com/cert/" (unwrap-panic (as-max-len? (int-to-ascii certificate-id) u20))) u200)))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (asserts! (get is-active template-data) ERR_TEMPLATE_NOT_FOUND)
        (asserts! (>= final-score (get minimum-score template-data)) ERR_INSUFFICIENT_SCORE)
        (asserts! (check-certificate-prerequisites employee-id (get prerequisites template-data)) ERR_NOT_AUTHORIZED)
        
        ;; Create certificate record
        (map-set issued-certificates
            { certificate-id: certificate-id }
            {
                employee-id: employee-id,
                template-id: template-id,
                certificate-hash: certificate-hash,
                issue-date: block-height,
                expiry-date: expiry-date,
                issued-by: tx-sender,
                training-hours: training-hours,
                final-score: final-score,
                assessment-ids: assessment-ids,
                certificate-status: "active",
                verification-url: verification-url,
                metadata: metadata
            }
        )
        
        ;; Update verification mapping
        (map-set certificate-verification
            { certificate-hash: certificate-hash }
            {
                certificate-id: certificate-id,
                employee-id: employee-id,
                is-valid: true,
                verification-count: u0,
                last-verified: block-height
            }
        )
        
        ;; Update employee certificate tracking
        (let (
            (current-certs (default-to {certificate-ids: (list), total-certificates: u0, active-certificates: u0} (map-get? employee-certificates {employee-id: employee-id})))
        )
            (map-set employee-certificates
                { employee-id: employee-id }
                {
                    certificate-ids: (unwrap! (as-max-len? (append (get certificate-ids current-certs) certificate-id) u50) ERR_INVALID_EMPLOYEE),
                    total-certificates: (+ (get total-certificates current-certs) u1),
                    active-certificates: (+ (get active-certificates current-certs) u1)
                }
            )
        )
        
        (ok certificate-id)
    )
)

(define-public (verify-certificate (certificate-hash (string-ascii 64)))
    (let (
        (verification-data (unwrap! (map-get? certificate-verification {certificate-hash: certificate-hash}) ERR_CERTIFICATE_NOT_FOUND))
        (certificate-data (unwrap! (map-get? issued-certificates {certificate-id: (get certificate-id verification-data)}) ERR_CERTIFICATE_NOT_FOUND))
    )
        ;; Update verification count
        (map-set certificate-verification
            { certificate-hash: certificate-hash }
            (merge verification-data {
                verification-count: (+ (get verification-count verification-data) u1),
                last-verified: block-height
            })
        )
        
        ;; Check certificate validity
        (let (
            (is-active (is-eq (get certificate-status certificate-data) "active"))
            (not-expired (not (is-certificate-expired (get expiry-date certificate-data))))
        )
            (ok {
                is-valid: (and is-active not-expired),
                certificate-id: (get certificate-id verification-data),
                employee-id: (get employee-id verification-data),
                issue-date: (get issue-date certificate-data),
                expiry-date: (get expiry-date certificate-data),
                status: (get certificate-status certificate-data)
            })
        )
    )
)

(define-public (renew-certificate
    (original-certificate-id uint)
    (additional-training-hours uint)
    (new-assessment-ids (list 10 uint))
    (renewal-reason (string-ascii 100))
)
    (let (
        (original-cert (unwrap! (map-get? issued-certificates {certificate-id: original-certificate-id}) ERR_CERTIFICATE_NOT_FOUND))
        (template-data (unwrap! (map-get? certificate-templates {template-id: (get template-id original-cert)}) ERR_TEMPLATE_NOT_FOUND))
        (new-certificate-id (get-next-certificate-id))
        (new-expiry-date (calculate-expiry-date block-height (get validity-period-blocks template-data)))
        (new-hash (generate-certificate-hash new-certificate-id (get employee-id original-cert) block-height))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (asserts! (get renewal-required template-data) ERR_NOT_AUTHORIZED)
        (asserts! (or (is-certificate-expired (get expiry-date original-cert)) 
                     (<= (- (get expiry-date original-cert) block-height) (var-get renewal-grace-period))) ERR_CERTIFICATE_NOT_FOUND)
        
        ;; Create new certificate
        (map-set issued-certificates
            { certificate-id: new-certificate-id }
            (merge original-cert {
                certificate-hash: new-hash,
                issue-date: block-height,
                expiry-date: new-expiry-date,
                training-hours: (+ (get training-hours original-cert) additional-training-hours),
                assessment-ids: new-assessment-ids,
                certificate-status: "active"
            })
        )
        
        ;; Mark original certificate as expired
        (map-set issued-certificates
            { certificate-id: original-certificate-id }
            (merge original-cert { certificate-status: "expired" })
        )
        
        ;; Record renewal
        (map-set certificate-renewals
            { renewal-id: new-certificate-id }
            {
                original-certificate-id: original-certificate-id,
                new-certificate-id: new-certificate-id,
                renewal-date: block-height,
                renewal-reason: renewal-reason,
                additional-training-hours: additional-training-hours,
                renewed-by: tx-sender
            }
        )
        
        ;; Update verification mapping for new certificate
        (map-set certificate-verification
            { certificate-hash: new-hash }
            {
                certificate-id: new-certificate-id,
                employee-id: (get employee-id original-cert),
                is-valid: true,
                verification-count: u0,
                last-verified: block-height
            }
        )
        
        (ok new-certificate-id)
    )
)

(define-public (revoke-certificate
    (certificate-id uint)
    (revocation-reason (string-ascii 200))
    (is-appealable bool)
)
    (let (
        (certificate-data (unwrap! (map-get? issued-certificates {certificate-id: certificate-id}) ERR_CERTIFICATE_NOT_FOUND))
        (revocation-id certificate-id)
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get certificate-status certificate-data) "active") ERR_CERTIFICATE_REVOKED)
        
        ;; Update certificate status
        (map-set issued-certificates
            { certificate-id: certificate-id }
            (merge certificate-data { certificate-status: "revoked" })
        )
        
        ;; Record revocation
        (map-set revocation-records
            { revocation-id: revocation-id }
            {
                certificate-id: certificate-id,
                revoked-by: tx-sender,
                revocation-date: block-height,
                revocation-reason: revocation-reason,
                is-appealable: is-appealable,
                appeal-deadline: (+ block-height u4320) ;; 180 days for appeal
            }
        )
        
        ;; Update employee active certificate count
        (unwrap-panic (update-employee-certificate-count (get employee-id certificate-data) false))
        
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-certificate-details (certificate-id uint))
    (map-get? issued-certificates {certificate-id: certificate-id})
)

(define-read-only (get-certificate-template (template-id uint))
    (map-get? certificate-templates {template-id: template-id})
)

(define-read-only (get-employee-certificates (employee-id principal))
    (map-get? employee-certificates {employee-id: employee-id})
)

(define-read-only (get-certificate-by-hash (certificate-hash (string-ascii 64)))
    (let (
        (verification-data (unwrap! (map-get? certificate-verification {certificate-hash: certificate-hash}) ERR_CERTIFICATE_NOT_FOUND))
    )
        (ok (get-certificate-details (get certificate-id verification-data)))
    )
)

(define-read-only (get-renewal-history (renewal-id uint))
    (map-get? certificate-renewals {renewal-id: renewal-id})
)

(define-read-only (get-revocation-record (revocation-id uint))
    (map-get? revocation-records {revocation-id: revocation-id})
)

(define-read-only (is-certificate-valid (certificate-id uint))
    (let (
        (certificate-data (unwrap! (map-get? issued-certificates {certificate-id: certificate-id}) ERR_CERTIFICATE_NOT_FOUND))
    )
        (ok (and 
            (is-eq (get certificate-status certificate-data) "active")
            (not (is-certificate-expired (get expiry-date certificate-data)))
        ))
    )
)

(define-read-only (get-certificates-expiring-soon (blocks-ahead uint))
    ;; Simplified - would return list of certificates expiring within specified blocks
    (ok (list))
)

(define-read-only (get-employee-skill-certifications (employee-id principal) (skill-category (string-ascii 50)))
    ;; Simplified - would filter employee certificates by skill category
    (ok (list))
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-certificate-count)
    (var-get certificate-counter)
)

(define-read-only (get-template-count)
    (var-get template-counter)
)

(define-read-only (get-minimum-score-threshold)
    (var-get minimum-score-threshold)
)

;; Admin functions
(define-public (deactivate-template (template-id uint))
    (let (
        (template-data (unwrap! (map-get? certificate-templates {template-id: template-id}) ERR_TEMPLATE_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        
        (map-set certificate-templates
            { template-id: template-id }
            (merge template-data { is-active: false })
        )
        
        (ok true)
    )
)

(define-public (update-minimum-score-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (asserts! (<= new-threshold u100) ERR_INSUFFICIENT_SCORE)
        (var-set minimum-score-threshold new-threshold)
        (ok true)
    )
)

(define-public (update-renewal-grace-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set renewal-grace-period new-period)
        (ok true)
    )
)

(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)


;; title: certification-issuer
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

