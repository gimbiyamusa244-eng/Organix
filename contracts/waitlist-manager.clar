;; Organix Waitlist Manager Contract
;; Transparent organ donation waitlist management system

;; Error constants
(define-constant ERR-NOT-AUTHORIZED u100)
(define-constant ERR-PATIENT-NOT-FOUND u101)
(define-constant ERR-PATIENT-ALREADY-EXISTS u102)
(define-constant ERR-INVALID-PRIORITY u103)
(define-constant ERR-INVALID-BLOOD-TYPE u104)
(define-constant ERR-INVALID-ORGAN-TYPE u105)
(define-constant ERR-PATIENT-NOT-ACTIVE u106)
(define-constant ERR-INVALID-STATUS u107)
(define-constant ERR-MEDICAL-VERIFICATION-REQUIRED u108)
(define-constant ERR-HOSPITAL-NOT-REGISTERED u109)
(define-constant ERR-INSUFFICIENT-PRIORITY u110)

;; Blood type constants
(define-constant BLOOD-TYPE-O-POSITIVE u0)
(define-constant BLOOD-TYPE-O-NEGATIVE u1)
(define-constant BLOOD-TYPE-A-POSITIVE u2)
(define-constant BLOOD-TYPE-A-NEGATIVE u3)
(define-constant BLOOD-TYPE-B-POSITIVE u4)
(define-constant BLOOD-TYPE-B-NEGATIVE u5)
(define-constant BLOOD-TYPE-AB-POSITIVE u6)
(define-constant BLOOD-TYPE-AB-NEGATIVE u7)

;; Organ type constants
(define-constant ORGAN-HEART u0)
(define-constant ORGAN-KIDNEY u1)
(define-constant ORGAN-LIVER u2)
(define-constant ORGAN-LUNG u3)
(define-constant ORGAN-PANCREAS u4)
(define-constant ORGAN-CORNEA u5)
(define-constant ORGAN-BONE-MARROW u6)

;; Patient status constants
(define-constant STATUS-ACTIVE u0)
(define-constant STATUS-MATCHED u1)
(define-constant STATUS-TRANSPLANTED u2)
(define-constant STATUS-REMOVED u3)
(define-constant STATUS-SUSPENDED u4)

;; Priority levels (higher number = higher priority)
(define-constant PRIORITY-CRITICAL u4)  ;; Life-threatening, immediate need
(define-constant PRIORITY-URGENT u3)    ;; Urgent medical need
(define-constant PRIORITY-HIGH u2)      ;; High medical need
(define-constant PRIORITY-MODERATE u1)  ;; Moderate medical need
(define-constant PRIORITY-LOW u0)       ;; Stable condition

;; System constants
(define-constant MAX-WAITLIST-SIZE u10000)
(define-constant MIN-REGISTRATION-TIME u144) ;; ~24 hours in blocks

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var patient-counter uint u0)
(define-data-var total-patients uint u0)
(define-data-var total-active-patients uint u0)
(define-data-var total-successful-matches uint u0)
(define-data-var system-paused bool false)

;; Patient registration data
(define-map patients principal {
    patient-id: uint,
    name: (string-ascii 100),
    age: uint,
    blood-type: uint,
    organ-needed: uint,
    priority-score: uint,
    medical-urgency: uint,
    wait-time-days: uint,
    registered-at: uint,
    last-updated: uint,
    status: uint,
    hospital: principal,
    medical-notes: (string-ascii 500),
    is-verified: bool
})

;; Hospital/medical facility registration
(define-map hospitals principal {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    location: (string-ascii 100),
    is-authorized: bool,
    patients-registered: uint,
    successful-matches: uint,
    registered-at: uint
})

;; Waitlist by organ type (ordered by priority and wait time)
(define-map organ-waitlists uint (list 1000 principal))

;; Patient priority calculation factors
(define-map priority-factors principal {
    medical-urgency: uint,
    wait-time-factor: uint,
    compatibility-score: uint,
    geographical-factor: uint,
    total-score: uint
})

;; Medical verification records
(define-map medical-verifications principal {
    verifying-doctor: principal,
    verification-date: uint,
    medical-condition: (string-ascii 200),
    prognosis: (string-ascii 200),
    recommended-priority: uint,
    is-valid: bool
})

;; System statistics
(define-map system-stats uint {
    total-registrations: uint,
    active-patients: uint,
    successful-transplants: uint,
    average-wait-time: uint,
    system-efficiency: uint
})

;; Patient history for transparency
(define-map patient-history { patient: principal, update-id: uint } {
    update-type: (string-ascii 50),
    old-priority: uint,
    new-priority: uint,
    reason: (string-ascii 200),
    updated-by: principal,
    timestamp: uint
})

;; Update counter for patient history
(define-map history-counters principal uint)

;; Read-only functions
(define-read-only (get-patient-info (patient principal))
    (map-get? patients patient)
)

(define-read-only (get-hospital-info (hospital principal))
    (map-get? hospitals hospital)
)

(define-read-only (get-organ-waitlist (organ-type uint))
    (default-to (list) (map-get? organ-waitlists organ-type))
)

(define-read-only (get-patient-priority (patient principal))
    (map-get? priority-factors patient)
)

(define-read-only (get-waitlist-position (patient principal))
    (match (map-get? patients patient)
        patient-data
        (let 
            (
                (organ-type (get organ-needed patient-data))
                (waitlist (get-organ-waitlist organ-type))
            )
            (index-of? waitlist patient)
        )
        none
    )
)

(define-read-only (get-system-stats)
    {
        total-patients: (var-get total-patients),
        active-patients: (var-get total-active-patients),
        successful-matches: (var-get total-successful-matches),
        system-paused: (var-get system-paused),
        contract-owner: (var-get contract-owner)
    }
)

(define-read-only (calculate-priority-score (medical-urgency uint) (wait-time uint) (compatibility uint))
    (+ (* medical-urgency u40) (* wait-time u30) (* compatibility u30))
)

(define-read-only (is-blood-type-compatible (donor-type uint) (recipient-type uint))
    ;; Simplified compatibility check - in real implementation would be more complex
    (or 
        (is-eq donor-type recipient-type)
        (and (is-eq donor-type BLOOD-TYPE-O-NEGATIVE) true) ;; Universal donor
        (and (is-eq recipient-type BLOOD-TYPE-AB-POSITIVE) true) ;; Universal recipient
    )
)

;; Private helper functions
(define-private (add-to-waitlist (patient principal) (organ-type uint))
    (let 
        (
            (current-list (get-organ-waitlist organ-type))
        )
        (map-set organ-waitlists organ-type
            (unwrap! (as-max-len? (append current-list patient) u1000)
                (err ERR-INVALID-STATUS)
            )
        )
        (ok true)
    )
)

(define-private (remove-from-waitlist (patient principal) (organ-type uint))
    (let 
        (
            (current-list (get-organ-waitlist organ-type))
            (filtered-list (filter (lambda (p) (not (is-eq p patient))) current-list))
        )
        (map-set organ-waitlists organ-type filtered-list)
        (ok true)
    )
)

(define-private (update-patient-history (patient principal) (update-type (string-ascii 50)) (reason (string-ascii 200)))
    (let 
        (
            (update-id (+ (default-to u0 (map-get? history-counters patient)) u1))
            (patient-data (unwrap! (map-get? patients patient) (err ERR-PATIENT-NOT-FOUND)))
        )
        (map-set patient-history { patient: patient, update-id: update-id } {
            update-type: update-type,
            old-priority: (get priority-score patient-data),
            new-priority: (get priority-score patient-data),
            reason: reason,
            updated-by: tx-sender,
            timestamp: stacks-block-height
        })
        (map-set history-counters patient update-id)
        (ok true)
    )
)

;; Public functions

;; Register hospital/medical facility
(define-public (register-hospital (name (string-ascii 100)) (license-number (string-ascii 50)) (location (string-ascii 100)))
    (let 
        (
            (hospital tx-sender)
        )
        (asserts! (is-none (map-get? hospitals hospital)) (err ERR-PATIENT-ALREADY-EXISTS))
        (asserts! (not (var-get system-paused)) (err ERR-NOT-AUTHORIZED))
        
        (map-set hospitals hospital {
            name: name,
            license-number: license-number,
            location: location,
            is-authorized: true,
            patients-registered: u0,
            successful-matches: u0,
            registered-at: stacks-block-height
        })
        
        (ok hospital)
    )
)

;; Register patient on waitlist
(define-public (register-patient 
    (patient principal)
    (name (string-ascii 100))
    (age uint)
    (blood-type uint)
    (organ-needed uint)
    (medical-urgency uint)
    (medical-notes (string-ascii 500))
)
    (let 
        (
            (hospital tx-sender)
            (patient-id (+ (var-get patient-counter) u1))
            (priority-score (calculate-priority-score medical-urgency u0 u50)) ;; Base compatibility
        )
        ;; Validate inputs and authorization
        (asserts! (is-some (map-get? hospitals hospital)) (err ERR-HOSPITAL-NOT-REGISTERED))
        (asserts! (is-none (map-get? patients patient)) (err ERR-PATIENT-ALREADY-EXISTS))
        (asserts! (not (var-get system-paused)) (err ERR-NOT-AUTHORIZED))
        (asserts! (<= blood-type BLOOD-TYPE-AB-NEGATIVE) (err ERR-INVALID-BLOOD-TYPE))
        (asserts! (<= organ-needed ORGAN-BONE-MARROW) (err ERR-INVALID-ORGAN-TYPE))
        (asserts! (<= medical-urgency PRIORITY-CRITICAL) (err ERR-INVALID-PRIORITY))
        
        ;; Register patient
        (map-set patients patient {
            patient-id: patient-id,
            name: name,
            age: age,
            blood-type: blood-type,
            organ-needed: organ-needed,
            priority-score: priority-score,
            medical-urgency: medical-urgency,
            wait-time-days: u0,
            registered-at: stacks-block-height,
            last-updated: stacks-block-height,
            status: STATUS-ACTIVE,
            hospital: hospital,
            medical-notes: medical-notes,
            is-verified: false
        })
        
        ;; Add patient priority factors
        (map-set priority-factors patient {
            medical-urgency: medical-urgency,
            wait-time-factor: u0,
            compatibility-score: u50,
            geographical-factor: u50,
            total-score: priority-score
        })
        
        ;; Add to appropriate organ waitlist
        (try! (add-to-waitlist patient organ-needed))
        
        ;; Update counters
        (var-set patient-counter patient-id)
        (var-set total-patients (+ (var-get total-patients) u1))
        (var-set total-active-patients (+ (var-get total-active-patients) u1))
        
        ;; Update hospital stats
        (let 
            (
                (hospital-data (unwrap! (map-get? hospitals hospital) (err ERR-HOSPITAL-NOT-REGISTERED)))
            )
            (map-set hospitals hospital
                (merge hospital-data {
                    patients-registered: (+ (get patients-registered hospital-data) u1)
                })
            )
        )
        
        ;; Record in history
        (try! (update-patient-history patient "REGISTERED" "Patient registered on waitlist"))
        
        (ok patient-id)
    )
)

;; Update patient medical status and priority
(define-public (update-patient-priority 
    (patient principal)
    (new-medical-urgency uint)
    (medical-notes (string-ascii 500))
    (reason (string-ascii 200))
)
    (let 
        (
            (hospital tx-sender)
            (patient-data (unwrap! (map-get? patients patient) (err ERR-PATIENT-NOT-FOUND)))
            (old-priority (get priority-score patient-data))
            (wait-time-factor (/ (- stacks-block-height (get registered-at patient-data)) u144))
            (new-priority (calculate-priority-score new-medical-urgency wait-time-factor u50))
        )
        ;; Validate authorization and status
        (asserts! (is-eq hospital (get hospital patient-data)) (err ERR-NOT-AUTHORIZED))
        (asserts! (is-eq (get status patient-data) STATUS-ACTIVE) (err ERR-PATIENT-NOT-ACTIVE))
        (asserts! (<= new-medical-urgency PRIORITY-CRITICAL) (err ERR-INVALID-PRIORITY))
        
        ;; Update patient record
        (map-set patients patient
            (merge patient-data {
                priority-score: new-priority,
                medical-urgency: new-medical-urgency,
                wait-time-days: wait-time-factor,
                last-updated: stacks-block-height,
                medical-notes: medical-notes
            })
        )
        
        ;; Update priority factors
        (let 
            (
                (current-factors (unwrap! (map-get? priority-factors patient) (err ERR-PATIENT-NOT-FOUND)))
            )
            (map-set priority-factors patient
                (merge current-factors {
                    medical-urgency: new-medical-urgency,
                    wait-time-factor: wait-time-factor,
                    total-score: new-priority
                })
            )
        )
        
        ;; Record history with old and new priorities
        (let 
            (
                (update-id (+ (default-to u0 (map-get? history-counters patient)) u1))
            )
            (map-set patient-history { patient: patient, update-id: update-id } {
                update-type: "PRIORITY-UPDATE",
                old-priority: old-priority,
                new-priority: new-priority,
                reason: reason,
                updated-by: hospital,
                timestamp: stacks-block-height
            })
            (map-set history-counters patient update-id)
        )
        
        (ok new-priority)
    )
)

;; Remove patient from waitlist (transplant, recovery, death, etc.)
(define-public (remove-patient 
    (patient principal)
    (new-status uint)
    (reason (string-ascii 200))
)
    (let 
        (
            (hospital tx-sender)
            (patient-data (unwrap! (map-get? patients patient) (err ERR-PATIENT-NOT-FOUND)))
            (organ-type (get organ-needed patient-data))
        )
        ;; Validate authorization and new status
        (asserts! (is-eq hospital (get hospital patient-data)) (err ERR-NOT-AUTHORIZED))
        (asserts! (is-eq (get status patient-data) STATUS-ACTIVE) (err ERR-PATIENT-NOT-ACTIVE))
        (asserts! (>= new-status STATUS-MATCHED) (err ERR-INVALID-STATUS))
        (asserts! (<= new-status STATUS-SUSPENDED) (err ERR-INVALID-STATUS))
        
        ;; Update patient status
        (map-set patients patient
            (merge patient-data {
                status: new-status,
                last-updated: stacks-block-height
            })
        )
        
        ;; Remove from waitlist
        (try! (remove-from-waitlist patient organ-type))
        
        ;; Update active patient count
        (var-set total-active-patients (- (var-get total-active-patients) u1))
        
        ;; If successful transplant, update success stats
        (if (is-eq new-status STATUS-TRANSPLANTED)
            (begin
                (var-set total-successful-matches (+ (var-get total-successful-matches) u1))
                ;; Update hospital success stats
                (let 
                    (
                        (hospital-data (unwrap! (map-get? hospitals hospital) (err ERR-HOSPITAL-NOT-REGISTERED)))
                    )
                    (map-set hospitals hospital
                        (merge hospital-data {
                            successful-matches: (+ (get successful-matches hospital-data) u1)
                        })
                    )
                )
            )
            true
        )
        
        ;; Record in history
        (try! (update-patient-history patient "STATUS-CHANGE" reason))
        
        (ok true)
    )
)

;; Verify patient medical information
(define-public (verify-patient-medical 
    (patient principal)
    (medical-condition (string-ascii 200))
    (prognosis (string-ascii 200))
    (recommended-priority uint)
)
    (let 
        (
            (doctor tx-sender)
            (patient-data (unwrap! (map-get? patients patient) (err ERR-PATIENT-NOT-FOUND)))
        )
        ;; Validate doctor is from the patient's hospital
        (asserts! (is-eq doctor (get hospital patient-data)) (err ERR-NOT-AUTHORIZED))
        (asserts! (<= recommended-priority PRIORITY-CRITICAL) (err ERR-INVALID-PRIORITY))
        
        ;; Record medical verification
        (map-set medical-verifications patient {
            verifying-doctor: doctor,
            verification-date: stacks-block-height,
            medical-condition: medical-condition,
            prognosis: prognosis,
            recommended-priority: recommended-priority,
            is-valid: true
        })
        
        ;; Mark patient as medically verified
        (map-set patients patient
            (merge patient-data {
                is-verified: true,
                last-updated: stacks-block-height
            })
        )
        
        ;; Record in history
        (try! (update-patient-history patient "VERIFIED" "Medical information verified by doctor"))
        
        (ok true)
    )
)

;; Get patient history for transparency
(define-read-only (get-patient-history (patient principal) (update-id uint))
    (map-get? patient-history { patient: patient, update-id: update-id })
)

;; System administration functions
(define-public (pause-system (pause bool))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-NOT-AUTHORIZED))
        (var-set system-paused pause)
        (ok pause)
    )
)

(define-public (authorize-hospital (hospital principal) (authorized bool))
    (let 
        (
            (hospital-data (unwrap! (map-get? hospitals hospital) (err ERR-HOSPITAL-NOT-REGISTERED)))
        )
        (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-NOT-AUTHORIZED))
        
        (map-set hospitals hospital
            (merge hospital-data {
                is-authorized: authorized
            })
        )
        
        (ok authorized)
    )
)

