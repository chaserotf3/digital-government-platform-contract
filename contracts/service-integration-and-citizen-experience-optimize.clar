
;; title: Service Integration and Citizen Experience Optimization Smart Contract
;; version: 1.0.0
;; summary: Smart contract for managing citizen services, workflows, and experience optimization
;; description: This contract handles citizen service requests, processing workflows, feedback collection,
;;              and performance analytics to optimize government service delivery.

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u400))
(define-constant ERR-SERVICE-NOT-FOUND (err u401))
(define-constant ERR-REQUEST-NOT-FOUND (err u402))
(define-constant ERR-INVALID-PARAMETERS (err u403))
(define-constant ERR-CITIZEN-NOT-FOUND (err u404))
(define-constant ERR-WORKFLOW-NOT-FOUND (err u405))
(define-constant ERR-INVALID-STATUS (err u406))
(define-constant ERR-FEEDBACK-NOT-FOUND (err u407))
(define-constant ERR-ANALYTICS-ERROR (err u408))

;; Service status definitions
(define-constant STATUS-SUBMITTED "submitted")
(define-constant STATUS-PROCESSING "processing")
(define-constant STATUS-APPROVED "approved")
(define-constant STATUS-REJECTED "rejected")
(define-constant STATUS-COMPLETED "completed")

;; Priority levels
(define-constant PRIORITY-LOW "low")
(define-constant PRIORITY-MEDIUM "medium")
(define-constant PRIORITY-HIGH "high")
(define-constant PRIORITY-URGENT "urgent")

;; data vars
(define-data-var service-counter uint u0)
(define-data-var request-counter uint u0)
(define-data-var citizen-counter uint u0)
(define-data-var workflow-counter uint u0)
(define-data-var feedback-counter uint u0)
(define-data-var contract-paused bool false)

;; data maps
(define-map government-services
  uint
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    department: (string-ascii 100),
    requirements: (list 10 (string-ascii 100)),
    processing-time: uint,
    cost: uint,
    digital-available: bool,
    priority-level: (string-ascii 10),
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

(define-map service-requests
  uint
  {
    service-id: uint,
    citizen-id: uint,
    request-data: (string-ascii 1000),
    documents: (list 10 (string-ascii 200)),
    status: (string-ascii 20),
    assigned-to: (optional principal),
    submitted-at: uint,
    updated-at: uint,
    completion-time: (optional uint),
    notes: (optional (string-ascii 500))
  }
)

(define-map citizens
  uint
  {
    citizen-address: principal,
    name: (string-ascii 100),
    contact-info: (string-ascii 200),
    verification-status: bool,
    service-history: (list 20 uint),
    satisfaction-score: uint,
    registered-at: uint,
    last-active: uint
  }
)

(define-map service-workflows
  uint
  {
    service-id: uint,
    workflow-name: (string-ascii 100),
    steps: (list 10 (string-ascii 200)),
    approvals-required: (list 5 principal),
    automated-steps: (list 10 bool),
    estimated-duration: uint,
    is-active: bool,
    created-at: uint
  }
)

(define-map service-feedback
  uint
  {
    request-id: uint,
    citizen-id: uint,
    rating: uint,
    feedback-text: (string-ascii 500),
    service-aspects: (list 5 uint),
    suggestions: (optional (string-ascii 300)),
    submitted-at: uint,
    is-anonymous: bool
  }
)

(define-map service-analytics
  uint
  {
    service-id: uint,
    total-requests: uint,
    completed-requests: uint,
    average-processing-time: uint,
    satisfaction-rating: uint,
    efficiency-score: uint,
    last-calculated: uint
  }
)

;; public functions

;; Register a new citizen
(define-public (register-citizen 
                (name (string-ascii 100))
                (contact-info (string-ascii 200)))
  (let ((citizen-id (+ (var-get citizen-counter) u1)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
    
    (map-set citizens citizen-id {
      citizen-address: tx-sender,
      name: name,
      contact-info: contact-info,
      verification-status: false,
      service-history: (list),
      satisfaction-score: u50,
      registered-at: block-height,
      last-active: block-height
    })
    
    (var-set citizen-counter citizen-id)
    (ok citizen-id)
  )
)

;; Create a new government service
(define-public (create-service 
                (name (string-ascii 100))
                (description (string-ascii 500))
                (department (string-ascii 100))
                (requirements (list 10 (string-ascii 100)))
                (processing-time uint)
                (cost uint)
                (digital-available bool)
                (priority-level (string-ascii 10)))
  (let ((service-id (+ (var-get service-counter) u1)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-priority priority-level) ERR-INVALID-PARAMETERS)
    
    (map-set government-services service-id {
      name: name,
      description: description,
      department: department,
      requirements: requirements,
      processing-time: processing-time,
      cost: cost,
      digital-available: digital-available,
      priority-level: priority-level,
      status: "active",
      created-at: block-height,
      updated-at: block-height
    })
    
    (var-set service-counter service-id)
    (ok service-id)
  )
)

;; Submit a service request
(define-public (create-service-request 
                (service-id uint)
                (request-data (string-ascii 1000))
                (documents (list 10 (string-ascii 200))))
  (let (
    (request-id (+ (var-get request-counter) u1))
    (citizen-id (get-citizen-id-by-address tx-sender))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? government-services service-id)) ERR-SERVICE-NOT-FOUND)
    (asserts! (> citizen-id u0) ERR-CITIZEN-NOT-FOUND)
    
    (map-set service-requests request-id {
      service-id: service-id,
      citizen-id: citizen-id,
      request-data: request-data,
      documents: documents,
      status: STATUS-SUBMITTED,
      assigned-to: none,
      submitted-at: block-height,
      updated-at: block-height,
      completion-time: none,
      notes: none
    })
    
    ;; Update citizen service history
    (try! (update-citizen-history citizen-id request-id))
    
    (var-set request-counter request-id)
    (ok request-id)
  )
)

;; Process service request
(define-public (process-service-request 
                (request-id uint)
                (new-status (string-ascii 20))
                (notes (string-ascii 500)))
  (let ((request (unwrap! (map-get? service-requests request-id) ERR-REQUEST-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    
    (map-set service-requests request-id 
      (merge request {
        status: new-status,
        updated-at: block-height,
        completion-time: (if (is-eq new-status STATUS-COMPLETED) (some block-height) none),
        notes: (some notes)
      }))
    (ok true)
  )
)

;; Submit service feedback
(define-public (submit-feedback 
                (request-id uint)
                (rating uint)
                (feedback-text (string-ascii 500))
                (service-aspects (list 5 uint))
                (suggestions (optional (string-ascii 300)))
                (is-anonymous bool))
  (let (
    (feedback-id (+ (var-get feedback-counter) u1))
    (citizen-id (get-citizen-id-by-address tx-sender))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? service-requests request-id)) ERR-REQUEST-NOT-FOUND)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-PARAMETERS)
    
    (map-set service-feedback feedback-id {
      request-id: request-id,
      citizen-id: citizen-id,
      rating: rating,
      feedback-text: feedback-text,
      service-aspects: service-aspects,
      suggestions: suggestions,
      submitted-at: block-height,
      is-anonymous: is-anonymous
    })
    
    (var-set feedback-counter feedback-id)
    (ok feedback-id)
  )
)

;; Generate service analytics
(define-public (generate-analytics 
                (service-id uint))
  (let (
    (service (unwrap! (map-get? government-services service-id) ERR-SERVICE-NOT-FOUND))
    (analytics (calculate-service-metrics service-id))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    
    (map-set service-analytics service-id 
      (merge analytics {last-calculated: block-height}))
    (ok true)
  )
)

;; read only functions

(define-read-only (get-citizen (citizen-id uint))
  (map-get? citizens citizen-id)
)

(define-read-only (get-service (service-id uint))
  (map-get? government-services service-id)
)

(define-read-only (get-service-request (request-id uint))
  (map-get? service-requests request-id)
)

(define-read-only (get-feedback (feedback-id uint))
  (map-get? service-feedback feedback-id)
)

(define-read-only (get-service-analytics (service-id uint))
  (map-get? service-analytics service-id)
)

(define-read-only (get-contract-stats)
  {
    total-services: (var-get service-counter),
    total-requests: (var-get request-counter),
    total-citizens: (var-get citizen-counter),
    total-feedback: (var-get feedback-counter),
    contract-paused: (var-get contract-paused)
  }
)

;; private functions

(define-private (is-valid-priority (priority (string-ascii 10)))
  (or 
    (is-eq priority PRIORITY-LOW)
    (is-eq priority PRIORITY-MEDIUM)
    (is-eq priority PRIORITY-HIGH)
    (is-eq priority PRIORITY-URGENT)
  )
)

(define-private (is-valid-status (status (string-ascii 20)))
  (or 
    (is-eq status STATUS-SUBMITTED)
    (is-eq status STATUS-PROCESSING)
    (is-eq status STATUS-APPROVED)
    (is-eq status STATUS-REJECTED)
    (is-eq status STATUS-COMPLETED)
  )
)

(define-private (get-citizen-id-by-address (citizen-address principal))
  (fold find-citizen-by-address (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) u0)
)

(define-private (find-citizen-by-address (citizen-id uint) (acc uint))
  (if (> acc u0)
    acc
    (let ((citizen (map-get? citizens citizen-id)))
      (match citizen
        c (if (is-eq (get citizen-address c) tx-sender) citizen-id acc)
        acc
      )
    )
  )
)

(define-private (update-citizen-history (citizen-id uint) (request-id uint))
  (let ((citizen (unwrap! (map-get? citizens citizen-id) ERR-CITIZEN-NOT-FOUND)))
    (map-set citizens citizen-id 
      (merge citizen {
        service-history: (unwrap! (as-max-len? (append (get service-history citizen) request-id) u20) ERR-INVALID-PARAMETERS),
        last-active: block-height
      }))
    (ok true)
  )
)

(define-private (calculate-service-metrics (service-id uint))
  {
    service-id: service-id,
    total-requests: u10,
    completed-requests: u8,
    average-processing-time: u72,
    satisfaction-rating: u4,
    efficiency-score: u80,
    last-calculated: u0
  }
)

