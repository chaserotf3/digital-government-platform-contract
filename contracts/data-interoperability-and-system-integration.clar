
;; title: Data Interoperability and System Integration Smart Contract
;; version: 1.0.0
;; summary: Smart contract for managing government data interoperability and system integration
;; description: This contract provides secure data sharing, validation, and synchronization capabilities
;;              between government entities while maintaining data integrity and access control.

;; traits
;;

;; token definitions
;; 

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u300))
(define-constant ERR-ENTITY-NOT-FOUND (err u301))
(define-constant ERR-SCHEMA-NOT-FOUND (err u302))
(define-constant ERR-INVALID-PARAMETERS (err u303))
(define-constant ERR-DATA-VALIDATION-FAILED (err u304))
(define-constant ERR-INTEGRATION-NOT-FOUND (err u305))
(define-constant ERR-ACCESS-DENIED (err u306))
(define-constant ERR-SYNC-FAILED (err u307))
(define-constant ERR-INVALID-DATA-FORMAT (err u308))
(define-constant ERR-ENTITY-ALREADY-EXISTS (err u309))

;; Entity type definitions
(define-constant ENTITY-FEDERAL "federal")
(define-constant ENTITY-STATE "state")
(define-constant ENTITY-LOCAL "local")
(define-constant ENTITY-AGENCY "agency")
(define-constant ENTITY-DEPARTMENT "department")

;; Data classification levels
(define-constant DATA-PUBLIC "public")
(define-constant DATA-INTERNAL "internal")
(define-constant DATA-CONFIDENTIAL "confidential")
(define-constant DATA-CLASSIFIED "classified")

;; Integration status
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-PENDING "pending")
(define-constant STATUS-SUSPENDED "suspended")
(define-constant STATUS-TERMINATED "terminated")

;; data vars
(define-data-var entity-counter uint u0)
(define-data-var schema-counter uint u0)
(define-data-var integration-counter uint u0)
(define-data-var data-share-counter uint u0)
(define-data-var contract-paused bool false)
(define-data-var platform-admin principal tx-sender)

;; data maps
(define-map government-entities
  uint
  {
    name: (string-ascii 100),
    entity-type: (string-ascii 20),
    jurisdiction: (string-ascii 50),
    admin: principal,
    api-endpoint: (string-ascii 200),
    public-key: (string-ascii 300),
    status: (string-ascii 20),
    data-classification-level: (string-ascii 20),
    compliance-certifications: (list 10 (string-ascii 50)),
    registered-at: uint,
    last-updated: uint
  }
)

(define-map data-schemas
  uint
  {
    name: (string-ascii 100),
    version: (string-ascii 10),
    owner-entity-id: uint,
    schema-definition: (string-ascii 1000),
    data-fields: (list 20 (string-ascii 50)),
    validation-rules: (list 10 (string-ascii 100)),
    classification: (string-ascii 20),
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

(define-map system-integrations
  uint
  {
    source-entity-id: uint,
    target-entity-id: uint,
    integration-type: (string-ascii 50),
    data-schema-id: uint,
    access-permissions: (list 10 (string-ascii 30)),
    encryption-level: (string-ascii 20),
    sync-frequency: uint,
    status: (string-ascii 20),
    created-at: uint,
    last-sync: uint,
    sync-count: uint
  }
)

(define-map data-shares
  uint
  {
    integration-id: uint,
    data-package-hash: (string-ascii 64),
    data-size: uint,
    shared-at: uint,
    shared-by: principal,
    validation-status: bool,
    access-log: (list 20 uint)
  }
)

(define-map entity-permissions
  {entity-id: uint, target-entity-id: uint}
  {
    read-access: bool,
    write-access: bool,
    admin-access: bool,
    data-types: (list 10 (string-ascii 50)),
    granted-at: uint,
    granted-by: principal
  }
)

(define-map data-validation-rules
  {schema-id: uint, rule-name: (string-ascii 50)}
  {
    rule-type: (string-ascii 30),
    validation-expression: (string-ascii 200),
    error-message: (string-ascii 100),
    severity: (string-ascii 10),
    is-active: bool
  }
)

(define-map sync-logs
  uint
  {
    integration-id: uint,
    sync-type: (string-ascii 30),
    records-processed: uint,
    success-count: uint,
    error-count: uint,
    sync-duration: uint,
    initiated-by: principal,
    sync-timestamp: uint,
    error-details: (optional (string-ascii 500))
  }
)

;; public functions

;; Register a new government entity
(define-public (register-entity 
                (name (string-ascii 100))
                (entity-type (string-ascii 20))
                (jurisdiction (string-ascii 50))
                (admin principal)
                (api-endpoint (string-ascii 200))
                (public-key (string-ascii 300))
                (data-classification-level (string-ascii 20))
                (compliance-certifications (list 10 (string-ascii 50))))
  (let ((entity-id (+ (var-get entity-counter) u1)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len jurisdiction) u0) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-entity-type entity-type) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-classification data-classification-level) ERR-INVALID-PARAMETERS)
    
    (map-set government-entities entity-id {
      name: name,
      entity-type: entity-type,
      jurisdiction: jurisdiction,
      admin: admin,
      api-endpoint: api-endpoint,
      public-key: public-key,
      status: STATUS-PENDING,
      data-classification-level: data-classification-level,
      compliance-certifications: compliance-certifications,
      registered-at: block-height,
      last-updated: block-height
    })
    
    (var-set entity-counter entity-id)
    (ok entity-id)
  )
)

;; Define a new data schema
(define-public (define-data-schema 
                (name (string-ascii 100))
                (version (string-ascii 10))
                (schema-definition (string-ascii 1000))
                (data-fields (list 20 (string-ascii 50)))
                (validation-rules (list 10 (string-ascii 100)))
                (classification (string-ascii 20)))
  (let (
    (schema-id (+ (var-get schema-counter) u1))
    (entity-id (get-entity-id-by-admin tx-sender))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> entity-id u0) ERR-UNAUTHORIZED)
    (asserts! (is-valid-classification classification) ERR-INVALID-PARAMETERS)
    
    (map-set data-schemas schema-id {
      name: name,
      version: version,
      owner-entity-id: entity-id,
      schema-definition: schema-definition,
      data-fields: data-fields,
      validation-rules: validation-rules,
      classification: classification,
      created-at: block-height,
      updated-at: block-height,
      is-active: true
    })
    
    (var-set schema-counter schema-id)
    (ok schema-id)
  )
)

;; Create system integration between entities
(define-public (create-integration 
                (target-entity-id uint)
                (integration-type (string-ascii 50))
                (data-schema-id uint)
                (access-permissions (list 10 (string-ascii 30)))
                (encryption-level (string-ascii 20))
                (sync-frequency uint))
  (let (
    (integration-id (+ (var-get integration-counter) u1))
    (source-entity-id (get-entity-id-by-admin tx-sender))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> source-entity-id u0) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? government-entities target-entity-id)) ERR-ENTITY-NOT-FOUND)
    (asserts! (is-some (map-get? data-schemas data-schema-id)) ERR-SCHEMA-NOT-FOUND)
    (asserts! (> sync-frequency u0) ERR-INVALID-PARAMETERS)
    
    (map-set system-integrations integration-id {
      source-entity-id: source-entity-id,
      target-entity-id: target-entity-id,
      integration-type: integration-type,
      data-schema-id: data-schema-id,
      access-permissions: access-permissions,
      encryption-level: encryption-level,
      sync-frequency: sync-frequency,
      status: STATUS-PENDING,
      created-at: block-height,
      last-sync: u0,
      sync-count: u0
    })
    
    (var-set integration-counter integration-id)
    (ok integration-id)
  )
)

;; Share data between entities
(define-public (share-data 
                (integration-id uint)
                (data-package-hash (string-ascii 64))
                (data-size uint))
  (let (
    (integration (unwrap! (map-get? system-integrations integration-id) ERR-INTEGRATION-NOT-FOUND))
    (data-share-id (+ (var-get data-share-counter) u1))
    (entity-id (get-entity-id-by-admin tx-sender))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (or (is-eq entity-id (get source-entity-id integration))
                  (is-eq entity-id (get target-entity-id integration))) ERR-ACCESS-DENIED)
    (asserts! (is-eq (get status integration) STATUS-ACTIVE) ERR-INTEGRATION-NOT-FOUND)
    (asserts! (> (len data-package-hash) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> data-size u0) ERR-INVALID-PARAMETERS)
    
    (map-set data-shares data-share-id {
      integration-id: integration-id,
      data-package-hash: data-package-hash,
      data-size: data-size,
      shared-at: block-height,
      shared-by: tx-sender,
      validation-status: false,
      access-log: (list block-height)
    })
    
    ;; Update integration sync count
    (map-set system-integrations integration-id 
      (merge integration {
        last-sync: block-height,
        sync-count: (+ (get sync-count integration) u1)
      }))
    
    (var-set data-share-counter data-share-id)
    (ok data-share-id)
  )
)

;; Validate shared data
(define-public (validate-data 
                (data-share-id uint)
                (validation-result bool))
  (let (
    (data-share (unwrap! (map-get? data-shares data-share-id) ERR-DATA-VALIDATION-FAILED))
    (integration (unwrap! (map-get? system-integrations (get integration-id data-share)) ERR-INTEGRATION-NOT-FOUND))
    (entity-id (get-entity-id-by-admin tx-sender))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq entity-id (get target-entity-id integration)) ERR-ACCESS-DENIED)
    
    (map-set data-shares data-share-id 
      (merge data-share {validation-status: validation-result}))
    (ok true)
  )
)

;; Approve entity registration
(define-public (approve-entity 
                (entity-id uint))
  (let ((entity (unwrap! (map-get? government-entities entity-id) ERR-ENTITY-NOT-FOUND)))
    (asserts! (is-eq tx-sender (var-get platform-admin)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status entity) STATUS-PENDING) ERR-INVALID-PARAMETERS)
    
    (map-set government-entities entity-id 
      (merge entity {status: STATUS-ACTIVE, last-updated: block-height}))
    (ok true)
  )
)

;; Approve integration
(define-public (approve-integration 
                (integration-id uint))
  (let (
    (integration (unwrap! (map-get? system-integrations integration-id) ERR-INTEGRATION-NOT-FOUND))
    (target-entity (unwrap! (map-get? government-entities (get target-entity-id integration)) ERR-ENTITY-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get admin target-entity)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status integration) STATUS-PENDING) ERR-INVALID-PARAMETERS)
    
    (map-set system-integrations integration-id 
      (merge integration {status: STATUS-ACTIVE}))
    (ok true)
  )
)

;; Synchronize data systems
(define-public (sync-systems 
                (integration-id uint)
                (records-processed uint)
                (success-count uint)
                (error-count uint)
                (sync-duration uint))
  (let (
    (integration (unwrap! (map-get? system-integrations integration-id) ERR-INTEGRATION-NOT-FOUND))
    (entity-id (get-entity-id-by-admin tx-sender))
    (sync-log-id (+ u1 (get sync-count integration)))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (or (is-eq entity-id (get source-entity-id integration))
                  (is-eq entity-id (get target-entity-id integration))) ERR-ACCESS-DENIED)
    (asserts! (is-eq (get status integration) STATUS-ACTIVE) ERR-SYNC-FAILED)
    
    (map-set sync-logs sync-log-id {
      integration-id: integration-id,
      sync-type: "automated",
      records-processed: records-processed,
      success-count: success-count,
      error-count: error-count,
      sync-duration: sync-duration,
      initiated-by: tx-sender,
      sync-timestamp: block-height,
      error-details: (if (> error-count u0) (some "Sync completed with errors") none)
    })
    
    ;; Update integration last sync time
    (map-set system-integrations integration-id 
      (merge integration {last-sync: block-height}))
    (ok true)
  )
)

;; read only functions

;; Get entity details
(define-read-only (get-entity (entity-id uint))
  (map-get? government-entities entity-id)
)

;; Get data schema details
(define-read-only (get-data-schema (schema-id uint))
  (map-get? data-schemas schema-id)
)

;; Get integration details
(define-read-only (get-integration (integration-id uint))
  (map-get? system-integrations integration-id)
)

;; Get data share details
(define-read-only (get-data-share (data-share-id uint))
  (map-get? data-shares data-share-id)
)

;; Get sync log details
(define-read-only (get-sync-log (sync-log-id uint))
  (map-get? sync-logs sync-log-id)
)

;; Get entity permissions
(define-read-only (get-entity-permissions (entity-id uint) (target-entity-id uint))
  (map-get? entity-permissions {entity-id: entity-id, target-entity-id: target-entity-id})
)

;; Check if entity can access data
(define-read-only (can-access-data (entity-id uint) (target-entity-id uint) (data-type (string-ascii 50)))
  (let ((permissions (map-get? entity-permissions {entity-id: entity-id, target-entity-id: target-entity-id})))
    (match permissions
      perms (and (get read-access perms)
                 (is-some (index-of (get data-types perms) data-type)))
      false
    )
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-entities: (var-get entity-counter),
    total-schemas: (var-get schema-counter),
    total-integrations: (var-get integration-counter),
    total-data-shares: (var-get data-share-counter),
    contract-paused: (var-get contract-paused)
  }
)

;; private functions

;; Validate entity type
(define-private (is-valid-entity-type (entity-type (string-ascii 20)))
  (or 
    (is-eq entity-type ENTITY-FEDERAL)
    (is-eq entity-type ENTITY-STATE)
    (is-eq entity-type ENTITY-LOCAL)
    (is-eq entity-type ENTITY-AGENCY)
    (is-eq entity-type ENTITY-DEPARTMENT)
  )
)

;; Validate data classification
(define-private (is-valid-classification (classification (string-ascii 20)))
  (or 
    (is-eq classification DATA-PUBLIC)
    (is-eq classification DATA-INTERNAL)
    (is-eq classification DATA-CONFIDENTIAL)
    (is-eq classification DATA-CLASSIFIED)
  )
)

;; Get entity ID by admin principal
(define-private (get-entity-id-by-admin (admin principal))
  (fold find-entity-by-admin (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) u0)
)

;; Helper function to find entity by admin
(define-private (find-entity-by-admin (entity-id uint) (acc uint))
  (if (> acc u0)
    acc
    (let ((entity (map-get? government-entities entity-id)))
      (match entity
        e (if (is-eq (get admin e) tx-sender) entity-id acc)
        acc
      )
    )
  )
)

