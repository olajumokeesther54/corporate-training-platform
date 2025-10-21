;; Training Tracker Contract
;; Tracks employee training progress, skill development, and performance assessments

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_EMPLOYEE (err u101))
(define-constant ERR_COURSE_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_ENROLLED (err u103))
(define-constant ERR_NOT_ENROLLED (err u104))
(define-constant ERR_INVALID_PROGRESS (err u105))
(define-constant ERR_COURSE_COMPLETED (err u106))
(define-constant ERR_INVALID_SCORE (err u107))
(define-constant ERR_SKILL_NOT_FOUND (err u108))

;; Data Variables
(define-data-var contract-owner principal tx-sender)
(define-data-var course-counter uint u0)
(define-data-var enrollment-counter uint u0)
(define-data-var assessment-counter uint u0)

;; Data Maps
(define-map training-courses
    { course-id: uint }
    {
        course-name: (string-ascii 100),
        course-description: (string-ascii 500),
        skill-category: (string-ascii 50),
        difficulty-level: uint, ;; 1-5 scale
        duration-hours: uint,
        prerequisites: (list 10 uint), ;; Course IDs
        is-mandatory: bool,
        is-active: bool,
        created-by: principal,
        created-at: uint
    }
)

(define-map employee-profiles
    { employee-id: principal }
    {
        employee-name: (string-ascii 100),
        department: (string-ascii 50),
        position: (string-ascii 50),
        hire-date: uint,
        manager-id: (optional principal),
        skill-levels: (list 20 {skill: (string-ascii 50), level: uint}),
        total-training-hours: uint,
        compliance-status: (string-ascii 20), ;; "compliant", "non-compliant", "pending"
        last-updated: uint
    }
)

(define-map course-enrollments
    { enrollment-id: uint }
    {
        employee-id: principal,
        course-id: uint,
        enrollment-date: uint,
        start-date: (optional uint),
        completion-date: (optional uint),
        progress-percentage: uint, ;; 0-100
        status: (string-ascii 20), ;; "enrolled", "in-progress", "completed", "failed", "withdrawn"
        final-score: (optional uint),
        attempts: uint,
        enrolled-by: principal
    }
)

(define-map skill-assessments
    { assessment-id: uint }
    {
        employee-id: principal,
        skill-category: (string-ascii 50),
        assessment-type: (string-ascii 30), ;; "pre-training", "post-training", "periodic", "certification"
        score: uint, ;; 0-100
        max-score: uint,
        assessment-date: uint,
        assessor-id: principal,
        notes: (string-ascii 500),
        is-certified: bool
    }
)

(define-map training-history
    { employee-id: principal, sequence: uint }
    {
        enrollment-id: uint,
        course-id: uint,
        completion-date: uint,
        final-score: uint,
        training-hours: uint,
        skill-improvement: int ;; Can be negative if skill decreased
    }
)

(define-map employee-enrollments
    { employee-id: principal }
    { enrollment-ids: (list 100 uint), total-enrollments: uint }
)

;; Private Functions
(define-private (get-next-course-id)
    (begin
        (var-set course-counter (+ (var-get course-counter) u1))
        (var-get course-counter)
    )
)

(define-private (get-next-enrollment-id)
    (begin
        (var-set enrollment-counter (+ (var-get enrollment-counter) u1))
        (var-get enrollment-counter)
    )
)

(define-private (get-next-assessment-id)
    (begin
        (var-set assessment-counter (+ (var-get assessment-counter) u1))
        (var-get assessment-counter)
    )
)

(define-private (is-employee-enrolled (employee-id principal) (course-id uint))
    (let (
        (employee-enrollments-data (default-to {enrollment-ids: (list), total-enrollments: u0} (map-get? employee-enrollments {employee-id: employee-id})))
    )
        ;; This is a simplified check - in a real implementation, we'd check each enrollment
        false ;; Simplified for this demo
    )
)

(define-private (check-prerequisites (employee-id principal) (prerequisites (list 10 uint)))
    ;; Simplified prerequisite check
    true
)

(define-private (calculate-skill-level (assessment-scores (list 20 uint)))
    ;; Calculate average skill level from assessment scores
    (if (is-eq (len assessment-scores) u0)
        u0
        (/ (fold + assessment-scores u0) (len assessment-scores))
    )
)

(define-private (update-employee-skill-level (employee-id principal) (skill-category (string-ascii 50)) (new-level uint))
    (let (
        (profile-data (unwrap! (map-get? employee-profiles {employee-id: employee-id}) ERR_INVALID_EMPLOYEE))
        (current-skills (get skill-levels profile-data))
        ;; Simplified skill update - in real implementation, would find and update specific skill
        (updated-skills current-skills)
    )
        (map-set employee-profiles
            { employee-id: employee-id }
            (merge profile-data {
                skill-levels: updated-skills,
                last-updated: block-height
            })
        )
        (ok true)
    )
)

;; Public Functions
(define-public (create-course
    (course-name (string-ascii 100))
    (course-description (string-ascii 500))
    (skill-category (string-ascii 50))
    (difficulty-level uint)
    (duration-hours uint)
    (prerequisites (list 10 uint))
    (is-mandatory bool)
)
    (let (
        (course-id (get-next-course-id))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (asserts! (and (>= difficulty-level u1) (<= difficulty-level u5)) ERR_INVALID_PROGRESS)
        (asserts! (> duration-hours u0) ERR_INVALID_PROGRESS)
        
        (map-set training-courses
            { course-id: course-id }
            {
                course-name: course-name,
                course-description: course-description,
                skill-category: skill-category,
                difficulty-level: difficulty-level,
                duration-hours: duration-hours,
                prerequisites: prerequisites,
                is-mandatory: is-mandatory,
                is-active: true,
                created-by: tx-sender,
                created-at: block-height
            }
        )
        
        (ok course-id)
    )
)

(define-public (create-employee-profile
    (employee-id principal)
    (employee-name (string-ascii 100))
    (department (string-ascii 50))
    (position (string-ascii 50))
    (hire-date uint)
    (manager-id (optional principal))
)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        
        (map-set employee-profiles
            { employee-id: employee-id }
            {
                employee-name: employee-name,
                department: department,
                position: position,
                hire-date: hire-date,
                manager-id: manager-id,
                skill-levels: (list),
                total-training-hours: u0,
                compliance-status: "pending",
                last-updated: block-height
            }
        )
        
        (map-set employee-enrollments
            { employee-id: employee-id }
            { enrollment-ids: (list), total-enrollments: u0 }
        )
        
        (ok employee-id)
    )
)

(define-public (enroll-employee
    (employee-id principal)
    (course-id uint)
)
    (let (
        (enrollment-id (get-next-enrollment-id))
        (course-data (unwrap! (map-get? training-courses {course-id: course-id}) ERR_COURSE_NOT_FOUND))
        (employee-data (unwrap! (map-get? employee-profiles {employee-id: employee-id}) ERR_INVALID_EMPLOYEE))
        (current-enrollments (default-to {enrollment-ids: (list), total-enrollments: u0} (map-get? employee-enrollments {employee-id: employee-id})))
    )
        (asserts! (or (is-eq tx-sender (var-get contract-owner)) (is-eq tx-sender employee-id)) ERR_NOT_AUTHORIZED)
        (asserts! (get is-active course-data) ERR_COURSE_NOT_FOUND)
        (asserts! (not (is-employee-enrolled employee-id course-id)) ERR_ALREADY_ENROLLED)
        (asserts! (check-prerequisites employee-id (get prerequisites course-data)) ERR_NOT_AUTHORIZED)
        
        ;; Create enrollment record
        (map-set course-enrollments
            { enrollment-id: enrollment-id }
            {
                employee-id: employee-id,
                course-id: course-id,
                enrollment-date: block-height,
                start-date: none,
                completion-date: none,
                progress-percentage: u0,
                status: "enrolled",
                final-score: none,
                attempts: u1,
                enrolled-by: tx-sender
            }
        )
        
        ;; Update employee enrollment tracking
        (map-set employee-enrollments
            { employee-id: employee-id }
            {
                enrollment-ids: (unwrap! (as-max-len? (append (get enrollment-ids current-enrollments) enrollment-id) u100) ERR_INVALID_PROGRESS),
                total-enrollments: (+ (get total-enrollments current-enrollments) u1)
            }
        )
        
        (ok enrollment-id)
    )
)

(define-public (update-training-progress
    (enrollment-id uint)
    (progress-percentage uint)
    (current-score (optional uint))
)
    (let (
        (enrollment-data (unwrap! (map-get? course-enrollments {enrollment-id: enrollment-id}) ERR_NOT_ENROLLED))
    )
        (asserts! (or (is-eq tx-sender (var-get contract-owner)) (is-eq tx-sender (get employee-id enrollment-data))) ERR_NOT_AUTHORIZED)
        (asserts! (<= progress-percentage u100) ERR_INVALID_PROGRESS)
        (asserts! (not (is-eq (get status enrollment-data) "completed")) ERR_COURSE_COMPLETED)
        
        (map-set course-enrollments
            { enrollment-id: enrollment-id }
            (merge enrollment-data {
                progress-percentage: progress-percentage,
                start-date: (if (is-none (get start-date enrollment-data)) (some block-height) (get start-date enrollment-data)),
                status: (if (>= progress-percentage u100) "completed" "in-progress"),
                completion-date: (if (>= progress-percentage u100) (some block-height) none),
                final-score: current-score
            })
        )
        
        ;; If course is completed, update training hours and history
        (if (>= progress-percentage u100)
            (let (
                (course-data (unwrap! (map-get? training-courses {course-id: (get course-id enrollment-data)}) ERR_COURSE_NOT_FOUND))
                (employee-data (unwrap! (map-get? employee-profiles {employee-id: (get employee-id enrollment-data)}) ERR_INVALID_EMPLOYEE))
                (sequence (get total-enrollments (default-to {enrollment-ids: (list), total-enrollments: u0} (map-get? employee-enrollments {employee-id: (get employee-id enrollment-data)}))))
            )
                ;; Update employee training hours
                (map-set employee-profiles
                    { employee-id: (get employee-id enrollment-data) }
                    (merge employee-data {
                        total-training-hours: (+ (get total-training-hours employee-data) (get duration-hours course-data)),
                        last-updated: block-height
                    })
                )
                
                ;; Add to training history
                (map-set training-history
                    { employee-id: (get employee-id enrollment-data), sequence: sequence }
                    {
                        enrollment-id: enrollment-id,
                        course-id: (get course-id enrollment-data),
                        completion-date: block-height,
                        final-score: (default-to u0 current-score),
                        training-hours: (get duration-hours course-data),
                        skill-improvement: 0 ;; Would be calculated based on before/after assessments
                    }
                )
                
                (ok true)
            )
            (ok true)
        )
    )
)

(define-public (record-skill-assessment
    (employee-id principal)
    (skill-category (string-ascii 50))
    (assessment-type (string-ascii 30))
    (score uint)
    (max-score uint)
    (notes (string-ascii 500))
)
    (let (
        (assessment-id (get-next-assessment-id))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (asserts! (<= score max-score) ERR_INVALID_SCORE)
        (asserts! (is-some (map-get? employee-profiles {employee-id: employee-id})) ERR_INVALID_EMPLOYEE)
        
        (map-set skill-assessments
            { assessment-id: assessment-id }
            {
                employee-id: employee-id,
                skill-category: skill-category,
                assessment-type: assessment-type,
                score: score,
                max-score: max-score,
                assessment-date: block-height,
                assessor-id: tx-sender,
                notes: notes,
                is-certified: (>= (* score u100) (* max-score u70)) ;; 70% threshold for certification
            }
        )
        
        ;; Update employee skill level
        (let (
            (skill-level (/ (* score u5) max-score)) ;; Convert to 1-5 scale
        )
            (try! (update-employee-skill-level employee-id skill-category skill-level))
        )
        
        (ok assessment-id)
    )
)

;; Read-only functions
(define-read-only (get-course-details (course-id uint))
    (map-get? training-courses {course-id: course-id})
)

(define-read-only (get-employee-profile (employee-id principal))
    (map-get? employee-profiles {employee-id: employee-id})
)

(define-read-only (get-enrollment-details (enrollment-id uint))
    (map-get? course-enrollments {enrollment-id: enrollment-id})
)

(define-read-only (get-skill-assessment (assessment-id uint))
    (map-get? skill-assessments {assessment-id: assessment-id})
)

(define-read-only (get-employee-enrollments (employee-id principal))
    (map-get? employee-enrollments {employee-id: employee-id})
)

(define-read-only (get-training-history (employee-id principal) (sequence uint))
    (map-get? training-history {employee-id: employee-id, sequence: sequence})
)

(define-read-only (get-course-completion-rate (course-id uint))
    ;; Simplified - would calculate actual completion rate
    (ok u85) ;; 85% completion rate example
)

(define-read-only (get-employee-skill-level (employee-id principal) (skill-category (string-ascii 50)))
    (let (
        (profile-data (unwrap! (map-get? employee-profiles {employee-id: employee-id}) ERR_INVALID_EMPLOYEE))
        (skills (get skill-levels profile-data))
    )
        ;; Simplified - would search through skills list for specific skill
        (ok u3) ;; Return skill level 3 as example
    )
)

(define-read-only (is-employee-compliant (employee-id principal))
    (let (
        (profile-data (unwrap! (map-get? employee-profiles {employee-id: employee-id}) ERR_INVALID_EMPLOYEE))
    )
        (ok (is-eq (get compliance-status profile-data) "compliant"))
    )
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-course-count)
    (var-get course-counter)
)

(define-read-only (get-enrollment-count)
    (var-get enrollment-counter)
)

(define-read-only (get-assessment-count)
    (var-get assessment-counter)
)

;; Admin functions
(define-public (deactivate-course (course-id uint))
    (let (
        (course-data (unwrap! (map-get? training-courses {course-id: course-id}) ERR_COURSE_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        
        (map-set training-courses
            { course-id: course-id }
            (merge course-data { is-active: false })
        )
        
        (ok true)
    )
)

(define-public (update-compliance-status (employee-id principal) (status (string-ascii 20)))
    (let (
        (employee-data (unwrap! (map-get? employee-profiles {employee-id: employee-id}) ERR_INVALID_EMPLOYEE))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        
        (map-set employee-profiles
            { employee-id: employee-id }
            (merge employee-data {
                compliance-status: status,
                last-updated: block-height
            })
        )
        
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


;; title: training-tracker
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

