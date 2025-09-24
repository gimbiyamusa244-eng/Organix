;; Organix Organ Registry Contract
;; Transparent organ availability and allocation management system

;; Error constants
(define-constant ERR-NOT-AUTHORIZED u200)
(define-constant ERR-ORGAN-NOT-FOUND u201)
(define-constant ERR-ORGAN-ALREADY-EXISTS u202)
(define-constant ERR-INVALID-ORGAN-TYPE u203)
(define-constant ERR-INVALID-BLOOD-TYPE u204)
(define-constant ERR-ORGAN-EXPIRED u205)
(define-constant ERR-ORGAN-ALLOCATED u206)
(define-constant ERR-INVALID-STATUS u207)
(define-constant ERR-HOSPITAL-NOT-AUTHORIZED u208)
(define-constant ERR-ALLOCATION-NOT-FOUND u209)
(define-constant ERR-INCOMPATIBLE-MATCH u210)

;; Organ status constants
(define-constant ORGAN-STATUS-AVAILABLE u0)
(define-constant ORGAN-STATUS-RESERVED u1)
(define-constant ORGAN-STATUS-ALLOCATED u2)
(define-constant ORGAN-STATUS-TRANSPLANTED u3)
(define-constant ORGAN-STATUS-EXPIRED u4)
(define-constant ORGAN-STATUS-REJECTED u5)

;; Allocation status constants
(define-constant ALLOCATION-PENDING u0)
(define-constant ALLOCATION-ACCEPTED u1)
(define-constant ALLOCATION-REJECTED u2)
(define-constant ALLOCATION-COMPLETED u3)
(define-constant ALLOCATION-EXPIRED u4)

;; Organ type constants (same as waitlist manager)
(define-constant ORGAN-HEART u0)
(define-constant ORGAN-KIDNEY u1)
(define-constant ORGAN-LIVER u2)
(define-constant ORGAN-LUNG u3)
(define-constant ORGAN-PANCREAS u4)
(define-constant ORGAN-CORNEA u5)
(define-constant ORGAN-BONE-MARROW u6)

;; Blood type constants (same as waitlist manager)
(define-constant BLOOD-TYPE-O-POSITIVE u0)
(define-constant BLOOD-TYPE-O-NEGATIVE u1)
(define-constant BLOOD-TYPE-A-POSITIVE u2)
(define-constant BLOOD-TYPE-A-NEGATIVE u3)
(define-constant BLOOD-TYPE-B-POSITIVE u4)
(define-constant BLOOD-TYPE-B-NEGATIVE u5)
(define-constant BLOOD-TYPE-AB-POSITIVE u6)
(define-constant BLOOD-TYPE-AB-NEGATIVE u7)

;; System constants
(define-constant MAX-VIABILITY-HOURS u48)  ;; 48 hours max viability
(define-constant ALLOCATION-TIMEOUT u144)  ;; 24 hours to respond
(define-constant BLOCKS-PER-HOUR u6)       ;; Approximate blocks per hour

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var organ-counter uint u0)
(define-data-var allocation-counter uint u0)
(define-data-var total-organs-registered uint u0)
(define-data-var total-successful-allocations uint u0)
(define-data-var total-expired-organs uint u0)

;; Organ registration and tracking
(define-map organs uint {
    organ-type: uint,
    blood-type: uint,
    donor-age: uint,
    donor-hospital: principal,
    procurement-time: uint,
    viability-expires: uint,
    status: uint,
    size-weight: uint,
    medical-notes: (string-ascii 500),
    procurement-team: principal,
    transport-conditions: (string-ascii 200),
    quality-score: uint,
    is-viable: bool
})

;; Organ allocation records
(define-map allocations uint {
    organ-id: uint,
    recipient: principal,
    recipient-hospital: principal,
    allocated-at: uint,
    expires-at: uint,
    status: uint,
    priority-score: uint,
    compatibility-score: uint,
    transport-time: uint,
    allocation-reason: (string-ascii 300)
})

;; Organ procurement organizations
(define-map procurement-orgs principal {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    location: (string-ascii 100),
    is-authorized: bool,
    organs-procured: uint,
    successful-allocations: uint,
    quality-rating: uint
})

;; Organ matching criteria and scores
(define-map matching-criteria { organ-id: uint, recipient: principal } {
    blood-compatibility: bool,
    size-compatibility: bool,
    distance-score: uint,
    urgency-score: uint,
    wait-time-score: uint,
    total-match-score: uint
})

;; Transport and logistics tracking
(define-map transport-logs uint {
    organ-id: uint,
    departure-time: uint,
    estimated-arrival: uint,
    transport-method: (string-ascii 100),
    temperature-conditions: (string-ascii 100),
    handling-team: principal,
    current-location: (string-ascii 100)
})

;; Allocation history for transparency
(define-map allocation-history { allocation-id: uint, update-id: uint } {
    update-type: (string-ascii 50),
    previous-status: uint,
    new-status: uint,
    reason: (string-ascii 200),
    updated-by: principal,
    timestamp: uint
})

;; Organ quality assessment
(define-map quality-assessments uint {
    assessing-doctor: principal,
    assessment-date: uint,
    viability-score: uint,
    condition-notes: (string-ascii 300),
    recommended-use: (string-ascii 200),
    preservation-method: (string-ascii 100)
})

;; Read-only functions
(define-read-only (get-organ-info (organ-id uint))
    (map-get? organs organ-id)
)

(define-read-only (get-allocation-info (allocation-id uint))
    (map-get? allocations allocation-id)
)

(define-read-only (get-procurement-org (org principal))
    (map-get? procurement-orgs org)
)

(define-read-only (get-transport-info (organ-id uint))
    (map-get? transport-logs organ-id)
)

(define-read-only (get-quality-assessment (organ-id uint))
    (map-get? quality-assessments organ-id)
)

(define-read-only (is-organ-viable (organ-id uint))
    (match (map-get? organs organ-id)
        organ-data
        (and 
            (get is-viable organ-data)
            (< stacks-block-height (get viability-expires organ-data))
            (is-eq (get status organ-data) ORGAN-STATUS-AVAILABLE)
        )
        false
    )
)

(define-read-only (calculate-compatibility-score (organ-id uint) (recipient principal))
    ;; This would integrate with waitlist manager in a real implementation
    ;; For now, return a simplified compatibility score
    (let 
        (
            (organ-data (unwrap! (map-get? organs organ-id) (err ERR-ORGAN-NOT-FOUND)))
        )
        (ok u75) ;; Simplified compatibility score
    )
)

(define-read-only (get-available-organs-by-type (organ-type uint))
    ;; In a real implementation, this would return a filtered list of available organs
    ;; For now, return basic info
    (ok { 
        organ-type: organ-type,
        available-count: u0,
        average-wait-time: u0
    })
)

(define-read-only (get-system-stats)
    {
        total-organs: (var-get total-organs-registered),
        successful-allocations: (var-get total-successful-allocations),
        expired-organs: (var-get total-expired-organs),
        allocation-counter: (var-get allocation-counter),
        contract-owner: (var-get contract-owner)
    }
)

;; Private helper functions
(define-private (calculate-viability-expiry (organ-type uint) (procurement-time uint))
    ;; Different organs have different viability windows
    (let 
        (
            (hours-viable (cond 
                ((is-eq organ-type ORGAN-HEART) u4)      ;; 4-6 hours
                ((is-eq organ-type ORGAN-LIVER) u12)     ;; 12-18 hours
                ((is-eq organ-type ORGAN-KIDNEY) u24)    ;; 24-48 hours
                ((is-eq organ-type ORGAN-LUNG) u6)       ;; 6-8 hours
                ((is-eq organ-type ORGAN-PANCREAS) u12)  ;; 12-20 hours
                ((is-eq organ-type ORGAN-CORNEA) u336)   ;; 14 days
                u24 ;; Default 24 hours
            ))
        )
        (+ procurement-time (* hours-viable BLOCKS-PER-HOUR))
    )
)

(define-private (is-blood-type-compatible (donor-type uint) (recipient-type uint))
    ;; Simplified compatibility - in reality much more complex
    (or 
        (is-eq donor-type recipient-type)
        (is-eq donor-type BLOOD-TYPE-O-NEGATIVE) ;; Universal donor
        (is-eq recipient-type BLOOD-TYPE-AB-POSITIVE) ;; Universal recipient
    )
)

;; Public functions

;; Register procurement organization
(define-public (register-procurement-org 
    (name (string-ascii 100))
    (license-number (string-ascii 50))
    (location (string-ascii 100))
)
    (let 
        (
            (org tx-sender)
        )
        (asserts! (is-none (map-get? procurement-orgs org)) (err ERR-ORGAN-ALREADY-EXISTS))
        
        (map-set procurement-orgs org {
            name: name,
            license-number: license-number,
            location: location,
            is-authorized: true,
            organs-procured: u0,
            successful-allocations: u0,
            quality-rating: u100
        })
        
        (ok org)
    )
)

;; Register new organ for donation
(define-public (register-organ 
    (organ-type uint)
    (blood-type uint)
    (donor-age uint)
    (donor-hospital principal)
    (size-weight uint)
    (medical-notes (string-ascii 500))
    (transport-conditions (string-ascii 200))
    (quality-score uint)
)
    (let 
        (
            (organ-id (+ (var-get organ-counter) u1))
            (procurement-org tx-sender)
            (viability-expires (calculate-viability-expiry organ-type stacks-block-height))
        )
        ;; Validate inputs and authorization
        (asserts! (is-some (map-get? procurement-orgs procurement-org)) (err ERR-HOSPITAL-NOT-AUTHORIZED))
        (asserts! (<= organ-type ORGAN-BONE-MARROW) (err ERR-INVALID-ORGAN-TYPE))
        (asserts! (<= blood-type BLOOD-TYPE-AB-NEGATIVE) (err ERR-INVALID-BLOOD-TYPE))
        (asserts! (> quality-score u0) (err ERR-INVALID-STATUS))
        (asserts! (<= quality-score u100) (err ERR-INVALID-STATUS))
        
        ;; Register organ
        (map-set organs organ-id {
            organ-type: organ-type,
            blood-type: blood-type,
            donor-age: donor-age,
            donor-hospital: donor-hospital,
            procurement-time: stacks-block-height,
            viability-expires: viability-expires,
            status: ORGAN-STATUS-AVAILABLE,
            size-weight: size-weight,
            medical-notes: medical-notes,
            procurement-team: procurement-org,
            transport-conditions: transport-conditions,
            quality-score: quality-score,
            is-viable: true
        })
        
        ;; Update counters and stats
        (var-set organ-counter organ-id)
        (var-set total-organs-registered (+ (var-get total-organs-registered) u1))
        
        ;; Update procurement org stats
        (let 
            (
                (org-data (unwrap! (map-get? procurement-orgs procurement-org) (err ERR-HOSPITAL-NOT-AUTHORIZED)))
            )
            (map-set procurement-orgs procurement-org
                (merge org-data {
                    organs-procured: (+ (get organs-procured org-data) u1)
                })
            )
        )
        
        (ok organ-id)
    )
)

;; Allocate organ to recipient
(define-public (allocate-organ 
    (organ-id uint)
    (recipient principal)
    (recipient-hospital principal)
    (priority-score uint)
    (allocation-reason (string-ascii 300))
)
    (let 
        (
            (allocation-id (+ (var-get allocation-counter) u1))
            (organ-data (unwrap! (map-get? organs organ-id) (err ERR-ORGAN-NOT-FOUND)))
            (procurement-org tx-sender)
            (expires-at (+ stacks-block-height ALLOCATION-TIMEOUT))
        )
        ;; Validate allocation conditions
        (asserts! (is-eq procurement-org (get procurement-team organ-data)) (err ERR-NOT-AUTHORIZED))
        (asserts! (is-organ-viable organ-id) (err ERR-ORGAN-EXPIRED))
        (asserts! (is-eq (get status organ-data) ORGAN-STATUS-AVAILABLE) (err ERR-ORGAN-ALLOCATED))
        
        ;; Check basic compatibility
        (asserts! (is-blood-type-compatible 
            (get blood-type organ-data) 
            u0 ;; Simplified - would get recipient blood type from waitlist
        ) (err ERR-INCOMPATIBLE-MATCH))
        
        ;; Update organ status to reserved
        (map-set organs organ-id
            (merge organ-data {
                status: ORGAN-STATUS-RESERVED
            })
        )
        
        ;; Create allocation record
        (map-set allocations allocation-id {
            organ-id: organ-id,
            recipient: recipient,
            recipient-hospital: recipient-hospital,
            allocated-at: stacks-block-height,
            expires-at: expires-at,
            status: ALLOCATION-PENDING,
            priority-score: priority-score,
            compatibility-score: u75, ;; Simplified compatibility
            transport-time: u0,
            allocation-reason: allocation-reason
        })
        
        ;; Update allocation counter
        (var-set allocation-counter allocation-id)
        
        (ok allocation-id)
    )
)

;; Accept or reject allocation
(define-public (respond-to-allocation 
    (allocation-id uint)
    (accept bool)
    (response-reason (string-ascii 200))
)
    (let 
        (
            (allocation-data (unwrap! (map-get? allocations allocation-id) (err ERR-ALLOCATION-NOT-FOUND)))
            (recipient-hospital tx-sender)
            (organ-id (get organ-id allocation-data))
            (organ-data (unwrap! (map-get? organs organ-id) (err ERR-ORGAN-NOT-FOUND)))
        )
        ;; Validate authorization and timing
        (asserts! (is-eq recipient-hospital (get recipient-hospital allocation-data)) (err ERR-NOT-AUTHORIZED))
        (asserts! (is-eq (get status allocation-data) ALLOCATION-PENDING) (err ERR-INVALID-STATUS))
        (asserts! (< stacks-block-height (get expires-at allocation-data)) (err ERR-ALLOCATION-NOT-FOUND))
        
        (if accept
            ;; Accept allocation
            (begin
                (map-set allocations allocation-id
                    (merge allocation-data {
                        status: ALLOCATION-ACCEPTED
                    })
                )
                (map-set organs organ-id
                    (merge organ-data {
                        status: ORGAN-STATUS-ALLOCATED
                    })
                )
                (ok "ACCEPTED")
            )
            ;; Reject allocation
            (begin
                (map-set allocations allocation-id
                    (merge allocation-data {
                        status: ALLOCATION-REJECTED
                    })
                )
                (map-set organs organ-id
                    (merge organ-data {
                        status: ORGAN-STATUS-AVAILABLE
                    })
                )
                (ok "REJECTED")
            )
        )
    )
)

;; Complete successful transplant
(define-public (complete-transplant 
    (allocation-id uint)
    (transplant-notes (string-ascii 300))
)
    (let 
        (
            (allocation-data (unwrap! (map-get? allocations allocation-id) (err ERR-ALLOCATION-NOT-FOUND)))
            (recipient-hospital tx-sender)
            (organ-id (get organ-id allocation-data))
            (organ-data (unwrap! (map-get? organs organ-id) (err ERR-ORGAN-NOT-FOUND)))
        )
        ;; Validate authorization and status
        (asserts! (is-eq recipient-hospital (get recipient-hospital allocation-data)) (err ERR-NOT-AUTHORIZED))
        (asserts! (is-eq (get status allocation-data) ALLOCATION-ACCEPTED) (err ERR-INVALID-STATUS))
        
        ;; Mark transplant as completed
        (map-set allocations allocation-id
            (merge allocation-data {
                status: ALLOCATION-COMPLETED
            })
        )
        
        (map-set organs organ-id
            (merge organ-data {
                status: ORGAN-STATUS-TRANSPLANTED
            })
        )
        
        ;; Update success statistics
        (var-set total-successful-allocations (+ (var-get total-successful-allocations) u1))
        
        ;; Update procurement org success stats
        (let 
            (
                (org-data (unwrap! (map-get? procurement-orgs (get procurement-team organ-data)) (err ERR-HOSPITAL-NOT-AUTHORIZED)))
            )
            (map-set procurement-orgs (get procurement-team organ-data)
                (merge org-data {
                    successful-allocations: (+ (get successful-allocations org-data) u1)
                })
            )
        )
        
        (ok true)
    )
)

;; Update organ status (for expired organs, quality issues, etc.)
(define-public (update-organ-status 
    (organ-id uint)
    (new-status uint)
    (reason (string-ascii 200))
)
    (let 
        (
            (organ-data (unwrap! (map-get? organs organ-id) (err ERR-ORGAN-NOT-FOUND)))
            (procurement-org tx-sender)
        )
        ;; Validate authorization
        (asserts! (is-eq procurement-org (get procurement-team organ-data)) (err ERR-NOT-AUTHORIZED))
        (asserts! (<= new-status ORGAN-STATUS-REJECTED) (err ERR-INVALID-STATUS))
        
        ;; Update organ status
        (map-set organs organ-id
            (merge organ-data {
                status: new-status,
                is-viable: (not (is-eq new-status ORGAN-STATUS-EXPIRED))
            })
        )
        
        ;; Track expired organs
        (if (is-eq new-status ORGAN-STATUS-EXPIRED)
            (var-set total-expired-organs (+ (var-get total-expired-organs) u1))
            true
        )
        
        (ok true)
    )
)

;; Record organ quality assessment
(define-public (assess-organ-quality 
    (organ-id uint)
    (viability-score uint)
    (condition-notes (string-ascii 300))
    (recommended-use (string-ascii 200))
    (preservation-method (string-ascii 100))
)
    (let 
        (
            (organ-data (unwrap! (map-get? organs organ-id) (err ERR-ORGAN-NOT-FOUND)))
            (doctor tx-sender)
        )
        ;; Validate that doctor is from authorized organization
        (asserts! (or 
            (is-eq doctor (get procurement-team organ-data))
            (is-eq doctor (get donor-hospital organ-data))
        ) (err ERR-NOT-AUTHORIZED))
        
        (asserts! (<= viability-score u100) (err ERR-INVALID-STATUS))
        
        ;; Record quality assessment
        (map-set quality-assessments organ-id {
            assessing-doctor: doctor,
            assessment-date: stacks-block-height,
            viability-score: viability-score,
            condition-notes: condition-notes,
            recommended-use: recommended-use,
            preservation-method: preservation-method
        })
        
        ;; Update organ quality score
        (map-set organs organ-id
            (merge organ-data {
                quality-score: viability-score,
                is-viable: (> viability-score u50) ;; Minimum viable threshold
            })
        )
        
        (ok true)
    )
)

;; Track organ transport
(define-public (update-transport-status 
    (organ-id uint)
    (transport-method (string-ascii 100))
    (temperature-conditions (string-ascii 100))
    (current-location (string-ascii 100))
    (estimated-arrival uint)
)
    (let 
        (
            (organ-data (unwrap! (map-get? organs organ-id) (err ERR-ORGAN-NOT-FOUND)))
            (transport-team tx-sender)
        )
        ;; Validate authorization (simplified - in reality would check transport team credentials)
        (asserts! (or 
            (is-eq transport-team (get procurement-team organ-data))
            (is-eq transport-team (get donor-hospital organ-data))
        ) (err ERR-NOT-AUTHORIZED))
        
        ;; Update transport log
        (map-set transport-logs organ-id {
            organ-id: organ-id,
            departure-time: stacks-block-height,
            estimated-arrival: estimated-arrival,
            transport-method: transport-method,
            temperature-conditions: temperature-conditions,
            handling-team: transport-team,
            current-location: current-location
        })
        
        (ok true)
    )
)

;; Get allocation history for transparency
(define-read-only (get-allocation-history (allocation-id uint) (update-id uint))
    (map-get? allocation-history { allocation-id: allocation-id, update-id: update-id })
)

;; System administration functions
(define-public (authorize-procurement-org (org principal) (authorized bool))
    (let 
        (
            (org-data (unwrap! (map-get? procurement-orgs org) (err ERR-HOSPITAL-NOT-AUTHORIZED)))
        )
        (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-NOT-AUTHORIZED))
        
        (map-set procurement-orgs org
            (merge org-data {
                is-authorized: authorized
            })
        )
        
        (ok authorized)
    )
)

