;; Public Complaint Registry Smart Contract
;; A blockchain-based system for citizens to submit verified complaints to government agencies

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-COMPLAINT-NOT-FOUND (err u101))
(define-constant ERR-AGENCY-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-ALREADY-CLAIMED (err u104))
(define-constant ERR-NOT-CLAIMED (err u105))
(define-constant ERR-INVALID-CATEGORY (err u106))
(define-constant ERR-INVALID-SEVERITY (err u107))
(define-constant ERR-AGENCY-ALREADY-REGISTERED (err u108))
(define-constant ERR-AGENCY-NOT-ACTIVE (err u109))
(define-constant ERR-COMPLAINT-ALREADY-RESOLVED (err u110))
(define-constant ERR-EMPTY-DESCRIPTION (err u111))
(define-constant ERR-EMPTY-LOCATION (err u112))

;; Status codes
(define-constant STATUS-SUBMITTED u0)
(define-constant STATUS-ACKNOWLEDGED u1)
(define-constant STATUS-UNDER-INVESTIGATION u2)
(define-constant STATUS-ACTION-TAKEN u3)
(define-constant STATUS-RESOLVED u4)
(define-constant STATUS-CLOSED u5)

;; Category codes
(define-constant CATEGORY-INFRASTRUCTURE u1)
(define-constant CATEGORY-SERVICES u2)
(define-constant CATEGORY-SAFETY u3)
(define-constant CATEGORY-ENVIRONMENT u4)
(define-constant CATEGORY-ADMINISTRATION u5)

;; Severity levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

;; Data Variables
(define-data-var complaint-counter uint u0)
(define-data-var agency-counter uint u0)
(define-data-var total-complaints uint u0)
(define-data-var total-resolved uint u0)
(define-data-var total-agencies uint u0)

;; Data Maps

;; Complaint storage
(define-map complaints
  uint
  {
    submitter: principal,
    category: uint,
    location: (string-ascii 100),
    description: (string-utf8 500),
    evidence-hash: (string-ascii 64),
    severity: uint,
    status: uint,
    submission-time: uint,
    assigned-agency: (optional principal),
    acknowledgment-time: (optional uint),
    resolution-time: (optional uint),
    resolution-notes: (optional (string-utf8 500)),
    last-updated: uint
  }
)

;; Agency registry
(define-map agencies
  principal
  {
    name: (string-ascii 100),
    agency-type: (string-ascii 50),
    registration-time: uint,
    is-active: bool,
    complaints-handled: uint,
    complaints-resolved: uint
  }
)

;; Location index for searching complaints by location
(define-map location-complaints
  (string-ascii 100)
  (list 100 uint)
)

;; Category index for statistics
(define-map category-complaints
  uint
  (list 200 uint)
)

;; Status tracking
(define-map status-complaints
  uint
  (list 200 uint)
)

;; Citizen complaint history
(define-map citizen-complaints
  principal
  (list 50 uint)
)

;; Agency complaint assignments
(define-map agency-assigned-complaints
  principal
  (list 100 uint)
)

;; Private Functions

(define-private (is-valid-category (category uint))
  (and (>= category u1) (<= category u5))
)

(define-private (is-valid-severity (severity uint))
  (and (>= severity u1) (<= severity u4))
)

(define-private (is-valid-status (status uint))
  (and (>= status u0) (<= status u5))
)

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-registered-agency (agency principal))
  (is-some (map-get? agencies agency))
)

(define-private (is-active-agency (agency principal))
  (match (map-get? agencies agency)
    agency-data (get is-active agency-data)
    false
  )
)

(define-private (add-to-location-index (location (string-ascii 100)) (complaint-id uint))
  (let
    (
      (existing-list (default-to (list) (map-get? location-complaints location)))
    )
    (map-set location-complaints location (unwrap-panic (as-max-len? (append existing-list complaint-id) u100)))
  )
)

(define-private (add-to-category-index (category uint) (complaint-id uint))
  (let
    (
      (existing-list (default-to (list) (map-get? category-complaints category)))
    )
    (map-set category-complaints category (unwrap-panic (as-max-len? (append existing-list complaint-id) u200)))
  )
)

(define-private (add-to-status-index (status uint) (complaint-id uint))
  (let
    (
      (existing-list (default-to (list) (map-get? status-complaints status)))
    )
    (map-set status-complaints status (unwrap-panic (as-max-len? (append existing-list complaint-id) u200)))
  )
)

(define-private (add-to-citizen-history (citizen principal) (complaint-id uint))
  (let
    (
      (existing-list (default-to (list) (map-get? citizen-complaints citizen)))
    )
    (map-set citizen-complaints citizen (unwrap-panic (as-max-len? (append existing-list complaint-id) u50)))
  )
)

(define-private (add-to-agency-assignments (agency principal) (complaint-id uint))
  (let
    (
      (existing-list (default-to (list) (map-get? agency-assigned-complaints agency)))
    )
    (map-set agency-assigned-complaints agency (unwrap-panic (as-max-len? (append existing-list complaint-id) u100)))
  )
)

;; Public Functions

;; Register a new government agency (only contract owner)
(define-public (register-agency (name (string-ascii 100)) (agency-type (string-ascii 50)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-registered-agency tx-sender)) ERR-AGENCY-ALREADY-REGISTERED)
    (map-set agencies tx-sender {
      name: name,
      agency-type: agency-type,
      registration-time: stacks-block-height,
      is-active: true,
      complaints-handled: u0,
      complaints-resolved: u0
    })
    (var-set total-agencies (+ (var-get total-agencies) u1))
    (ok true)
  )
)

;; Deactivate an agency (only contract owner)
(define-public (deactivate-agency (agency principal))
  (let
    (
      (agency-data (unwrap! (map-get? agencies agency) ERR-AGENCY-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set agencies agency (merge agency-data { is-active: false }))
    (ok true)
  )
)

;; Reactivate an agency (only contract owner)
(define-public (reactivate-agency (agency principal))
  (let
    (
      (agency-data (unwrap! (map-get? agencies agency) ERR-AGENCY-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set agencies agency (merge agency-data { is-active: true }))
    (ok true)
  )
)

;; Submit a new complaint (any citizen)
(define-public (submit-complaint 
  (category uint) 
  (location (string-ascii 100)) 
  (description (string-utf8 500))
  (evidence-hash (string-ascii 64))
  (severity uint))
  (let
    (
      (new-complaint-id (+ (var-get complaint-counter) u1))
    )
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (is-valid-severity severity) ERR-INVALID-SEVERITY)
    (asserts! (> (len description) u0) ERR-EMPTY-DESCRIPTION)
    (asserts! (> (len location) u0) ERR-EMPTY-LOCATION)
    
    (map-set complaints new-complaint-id {
      submitter: tx-sender,
      category: category,
      location: location,
      description: description,
      evidence-hash: evidence-hash,
      severity: severity,
      status: STATUS-SUBMITTED,
      submission-time: stacks-block-height,
      assigned-agency: none,
      acknowledgment-time: none,
      resolution-time: none,
      resolution-notes: none,
      last-updated: stacks-block-height
    })
    
    (add-to-location-index location new-complaint-id)
    (add-to-category-index category new-complaint-id)
    (add-to-status-index STATUS-SUBMITTED new-complaint-id)
    (add-to-citizen-history tx-sender new-complaint-id)
    
    (var-set complaint-counter new-complaint-id)
    (var-set total-complaints (+ (var-get total-complaints) u1))
    
    (ok new-complaint-id)
  )
)

;; Claim a complaint (registered agencies only)
(define-public (claim-complaint (complaint-id uint))
  (let
    (
      (complaint (unwrap! (map-get? complaints complaint-id) ERR-COMPLAINT-NOT-FOUND))
      (agency-data (unwrap! (map-get? agencies tx-sender) ERR-AGENCY-NOT-FOUND))
    )
    (asserts! (is-active-agency tx-sender) ERR-AGENCY-NOT-ACTIVE)
    (asserts! (is-none (get assigned-agency complaint)) ERR-ALREADY-CLAIMED)
    (asserts! (is-eq (get status complaint) STATUS-SUBMITTED) ERR-INVALID-STATUS)
    
    (map-set complaints complaint-id (merge complaint {
      assigned-agency: (some tx-sender),
      status: STATUS-ACKNOWLEDGED,
      acknowledgment-time: (some stacks-block-height),
      last-updated: stacks-block-height
    }))
    
    (map-set agencies tx-sender (merge agency-data {
      complaints-handled: (+ (get complaints-handled agency-data) u1)
    }))
    
    (add-to-agency-assignments tx-sender complaint-id)
    (add-to-status-index STATUS-ACKNOWLEDGED complaint-id)
    
    (ok true)
  )
)

;; Update complaint status (assigned agency only)
(define-public (update-complaint-status (complaint-id uint) (new-status uint))
  (let
    (
      (complaint (unwrap! (map-get? complaints complaint-id) ERR-COMPLAINT-NOT-FOUND))
      (assigned-agency (unwrap! (get assigned-agency complaint) ERR-NOT-CLAIMED))
    )
    (asserts! (is-eq tx-sender assigned-agency) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    (asserts! (< (get status complaint) STATUS-RESOLVED) ERR-COMPLAINT-ALREADY-RESOLVED)
    
    (map-set complaints complaint-id (merge complaint {
      status: new-status,
      last-updated: stacks-block-height
    }))
    
    (add-to-status-index new-status complaint-id)
    
    (ok true)
  )
)

;; Resolve a complaint with notes (assigned agency only)
(define-public (resolve-complaint (complaint-id uint) (resolution-notes (string-utf8 500)))
  (let
    (
      (complaint (unwrap! (map-get? complaints complaint-id) ERR-COMPLAINT-NOT-FOUND))
      (assigned-agency (unwrap! (get assigned-agency complaint) ERR-NOT-CLAIMED))
      (agency-data (unwrap! (map-get? agencies tx-sender) ERR-AGENCY-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender assigned-agency) ERR-NOT-AUTHORIZED)
    (asserts! (< (get status complaint) STATUS-RESOLVED) ERR-COMPLAINT-ALREADY-RESOLVED)
    
    (map-set complaints complaint-id (merge complaint {
      status: STATUS-RESOLVED,
      resolution-time: (some stacks-block-height),
      resolution-notes: (some resolution-notes),
      last-updated: stacks-block-height
    }))
    
    (map-set agencies tx-sender (merge agency-data {
      complaints-resolved: (+ (get complaints-resolved agency-data) u1)
    }))
    
    (var-set total-resolved (+ (var-get total-resolved) u1))
    (add-to-status-index STATUS-RESOLVED complaint-id)
    
    (ok true)
  )
)

;; Close a complaint (assigned agency only)
(define-public (close-complaint (complaint-id uint))
  (let
    (
      (complaint (unwrap! (map-get? complaints complaint-id) ERR-COMPLAINT-NOT-FOUND))
      (assigned-agency (unwrap! (get assigned-agency complaint) ERR-NOT-CLAIMED))
    )
    (asserts! (is-eq tx-sender assigned-agency) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status complaint) STATUS-RESOLVED) ERR-INVALID-STATUS)
    
    (map-set complaints complaint-id (merge complaint {
      status: STATUS-CLOSED,
      last-updated: stacks-block-height
    }))
    
    (add-to-status-index STATUS-CLOSED complaint-id)
    
    (ok true)
  )
)

;; Read-only Functions

;; Get complaint details
(define-read-only (get-complaint (complaint-id uint))
  (map-get? complaints complaint-id)
)

;; Get agency details
(define-read-only (get-agency (agency principal))
  (map-get? agencies agency)
)

;; Get complaints by location
(define-read-only (get-complaints-by-location (location (string-ascii 100)))
  (default-to (list) (map-get? location-complaints location))
)

;; Get complaints by category
(define-read-only (get-complaints-by-category (category uint))
  (default-to (list) (map-get? category-complaints category))
)

;; Get complaints by status
(define-read-only (get-complaints-by-status (status uint))
  (default-to (list) (map-get? status-complaints status))
)

;; Get citizen complaint history
(define-read-only (get-citizen-complaints (citizen principal))
  (default-to (list) (map-get? citizen-complaints citizen))
)

;; Get agency assigned complaints
(define-read-only (get-agency-complaints (agency principal))
  (default-to (list) (map-get? agency-assigned-complaints agency))
)

;; Get total complaints count
(define-read-only (get-total-complaints)
  (var-get total-complaints)
)

;; Get total resolved complaints
(define-read-only (get-total-resolved)
  (var-get total-resolved)
)

;; Get total agencies
(define-read-only (get-total-agencies)
  (var-get total-agencies)
)

;; Get current complaint counter
(define-read-only (get-complaint-counter)
  (var-get complaint-counter)
)

;; Check if principal is contract owner
(define-read-only (get-contract-owner)
  CONTRACT-OWNER
)

;; Get complaint status name
(define-read-only (get-status-name (status uint))
  (if (is-eq status STATUS-SUBMITTED)
    (some "Submitted")
    (if (is-eq status STATUS-ACKNOWLEDGED)
      (some "Acknowledged")
      (if (is-eq status STATUS-UNDER-INVESTIGATION)
        (some "Under Investigation")
        (if (is-eq status STATUS-ACTION-TAKEN)
          (some "Action Taken")
          (if (is-eq status STATUS-RESOLVED)
            (some "Resolved")
            (if (is-eq status STATUS-CLOSED)
              (some "Closed")
              none
            )
          )
        )
      )
    )
  )
)

;; Get category name
(define-read-only (get-category-name (category uint))
  (if (is-eq category CATEGORY-INFRASTRUCTURE)
    (some "Infrastructure")
    (if (is-eq category CATEGORY-SERVICES)
      (some "Services")
      (if (is-eq category CATEGORY-SAFETY)
        (some "Safety")
        (if (is-eq category CATEGORY-ENVIRONMENT)
          (some "Environment")
          (if (is-eq category CATEGORY-ADMINISTRATION)
            (some "Administration")
            none
          )
        )
      )
    )
  )
)

;; Get severity name
(define-read-only (get-severity-name (severity uint))
  (if (is-eq severity SEVERITY-LOW)
    (some "Low")
    (if (is-eq severity SEVERITY-MEDIUM)
      (some "Medium")
      (if (is-eq severity SEVERITY-HIGH)
        (some "High")
        (if (is-eq severity SEVERITY-CRITICAL)
          (some "Critical")
          none
        )
      )
    )
  )
)

;; title: complaint-registry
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

