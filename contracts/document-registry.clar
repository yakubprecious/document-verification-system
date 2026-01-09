;; Document Verification System
;; A smart contract for verifying lost or misplaced official documents

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-document-exists (err u102))
(define-constant err-document-not-found (err u103))
(define-constant err-invalid-expiration (err u104))
(define-constant err-document-revoked (err u105))
(define-constant err-not-issuer (err u106))
(define-constant err-invalid-document-type (err u107))
(define-constant err-empty-field (err u108))
(define-constant err-issuer-not-found (err u109))
(define-constant err-issuer-already-exists (err u110))

;; Document type constants
(define-constant doc-type-id-card u1)
(define-constant doc-type-passport u2)
(define-constant doc-type-drivers-license u3)
(define-constant doc-type-birth-certificate u4)
(define-constant doc-type-diploma u5)
(define-constant doc-type-professional-license u6)
(define-constant doc-type-insurance-policy u7)
(define-constant doc-type-property-deed u8)
(define-constant doc-type-other u9)

;; Data Variables
(define-data-var total-documents uint u0)
(define-data-var total-issuers uint u0)
(define-data-var total-verifications uint u0)

;; Data Maps

;; Authorized issuers registry
(define-map authorized-issuers
  principal
  {
    active: bool,
    name: (string-ascii 100),
    registration-height: uint,
    documents-issued: uint
  }
)

;; Document registry - stores all document records
(define-map documents
  (string-ascii 64) ;; document-id (unique identifier like serial number or hash)
  {
    document-type: uint,
    holder-name: (string-utf8 200),
    holder-id: (string-ascii 64),
    issuer: principal,
    issue-date: uint,
    expiration-date: uint,
    revoked: bool,
    revocation-date: (optional uint),
    revocation-reason: (optional (string-utf8 200)),
    additional-info: (string-utf8 500),
    registration-height: uint
  }
)

;; Document holder index - allows lookup by holder
(define-map holder-documents
  { holder-id: (string-ascii 64), document-id: (string-ascii 64) }
  bool
)

;; Issuer document index - tracks documents by issuer
(define-map issuer-document-index
  { issuer: principal, document-id: (string-ascii 64) }
  bool
)

;; Verification log - tracks verification attempts
(define-map verification-log
  uint ;; verification-id
  {
    document-id: (string-ascii 64),
    verifier: principal,
    timestamp: uint,
    result: bool
  }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if caller is authorized issuer
(define-private (is-authorized-issuer (issuer principal))
  (match (map-get? authorized-issuers issuer)
    issuer-data (get active issuer-data)
    false
  )
)

;; Validate document type
(define-private (is-valid-document-type (doc-type uint))
  (and (>= doc-type u1) (<= doc-type u9))
)

;; Check if document is expired
(define-private (is-document-expired (expiration-date uint))
  (< expiration-date stacks-block-height)
)

;; Check if string is empty
(define-private (is-string-empty (str (string-ascii 64)))
  (is-eq (len str) u0)
)

;; Increment total documents counter
(define-private (increment-total-documents)
  (var-set total-documents (+ (var-get total-documents) u1))
)

;; Increment verification counter
(define-private (increment-verifications)
  (var-set total-verifications (+ (var-get total-verifications) u1))
)

;; Increment issuer document count
(define-private (increment-issuer-documents (issuer principal))
  (match (map-get? authorized-issuers issuer)
    issuer-data
    (map-set authorized-issuers issuer
      (merge issuer-data { documents-issued: (+ (get documents-issued issuer-data) u1) })
    )
    false
  )
)

;; Public Functions - Issuer Management

;; Add a new authorized issuer
(define-public (add-issuer (issuer principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? authorized-issuers issuer)) err-issuer-already-exists)
    (asserts! (> (len name) u0) err-empty-field)
    (map-set authorized-issuers issuer
      {
        active: true,
        name: name,
        registration-height: stacks-block-height,
        documents-issued: u0
      }
    )
    (var-set total-issuers (+ (var-get total-issuers) u1))
    (ok true)
  )
)

;; Revoke issuer authorization
(define-public (revoke-issuer (issuer principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (match (map-get? authorized-issuers issuer)
      issuer-data
      (begin
        (map-set authorized-issuers issuer (merge issuer-data { active: false }))
        (ok true)
      )
      err-issuer-not-found
    )
  )
)

;; Reactivate a revoked issuer
(define-public (reactivate-issuer (issuer principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (match (map-get? authorized-issuers issuer)
      issuer-data
      (begin
        (map-set authorized-issuers issuer (merge issuer-data { active: true }))
        (ok true)
      )
      err-issuer-not-found
    )
  )
)

;; Public Functions - Document Management

;; Register a new document
(define-public (register-document
  (document-id (string-ascii 64))
  (document-type uint)
  (holder-name (string-utf8 200))
  (holder-id (string-ascii 64))
  (issue-date uint)
  (expiration-date uint)
  (additional-info (string-utf8 500))
  )
  (begin
    (asserts! (is-authorized-issuer tx-sender) err-not-authorized)
    (asserts! (is-none (map-get? documents document-id)) err-document-exists)
    (asserts! (is-valid-document-type document-type) err-invalid-document-type)
    (asserts! (> (len document-id) u0) err-empty-field)
    (asserts! (> (len holder-name) u0) err-empty-field)
    (asserts! (> (len holder-id) u0) err-empty-field)
    (asserts! (>= expiration-date issue-date) err-invalid-expiration)
    
    (map-set documents document-id
      {
        document-type: document-type,
        holder-name: holder-name,
        holder-id: holder-id,
        issuer: tx-sender,
        issue-date: issue-date,
        expiration-date: expiration-date,
        revoked: false,
        revocation-date: none,
        revocation-reason: none,
        additional-info: additional-info,
        registration-height: stacks-block-height
      }
    )
    
    (map-set holder-documents { holder-id: holder-id, document-id: document-id } true)
    (map-set issuer-document-index { issuer: tx-sender, document-id: document-id } true)
    
    (increment-total-documents)
    (increment-issuer-documents tx-sender)
    (ok true)
  )
)

;; Update document expiration date
(define-public (update-expiration (document-id (string-ascii 64)) (new-expiration uint))
  (match (map-get? documents document-id)
    document
    (begin
      (asserts! (is-eq (get issuer document) tx-sender) err-not-issuer)
      (asserts! (not (get revoked document)) err-document-revoked)
      (asserts! (>= new-expiration (get issue-date document)) err-invalid-expiration)
      
      (map-set documents document-id
        (merge document { expiration-date: new-expiration })
      )
      (ok true)
    )
    err-document-not-found
  )
)

;; Revoke a document
(define-public (revoke-document (document-id (string-ascii 64)) (reason (string-utf8 200)))
  (match (map-get? documents document-id)
    document
    (begin
      (asserts! (is-eq (get issuer document) tx-sender) err-not-issuer)
      (asserts! (not (get revoked document)) err-document-revoked)
      
      (map-set documents document-id
        (merge document {
          revoked: true,
          revocation-date: (some stacks-block-height),
          revocation-reason: (some reason)
        })
      )
      (ok true)
    )
    err-document-not-found
  )
)

;; Read-only Functions - Verification

;; Verify document authenticity and status
(define-read-only (verify-document (document-id (string-ascii 64)))
  (match (map-get? documents document-id)
    document
    (ok {
      exists: true,
      valid: (and (not (get revoked document)) (not (is-document-expired (get expiration-date document)))),
      revoked: (get revoked document),
      expired: (is-document-expired (get expiration-date document)),
      document-type: (get document-type document),
      issuer: (get issuer document)
    })
    (ok {
      exists: false,
      valid: false,
      revoked: false,
      expired: false,
      document-type: u0,
      issuer: contract-owner
    })
  )
)

;; Get complete document details
(define-read-only (get-document-details (document-id (string-ascii 64)))
  (map-get? documents document-id)
)

;; Get document by holder ID
(define-read-only (check-holder-document (holder-id (string-ascii 64)) (document-id (string-ascii 64)))
  (map-get? holder-documents { holder-id: holder-id, document-id: document-id })
)

;; Check if issuer is authorized
(define-read-only (check-issuer-status (issuer principal))
  (map-get? authorized-issuers issuer)
)

;; Get issuer information
(define-read-only (get-issuer-info (issuer principal))
  (map-get? authorized-issuers issuer)
)

;; Get total registered documents
(define-read-only (get-total-documents)
  (ok (var-get total-documents))
)

;; Get total authorized issuers
(define-read-only (get-total-issuers)
  (ok (var-get total-issuers))
)

;; Get total verifications performed
(define-read-only (get-total-verifications)
  (ok (var-get total-verifications))
)

;; Check if document is expired
(define-read-only (check-document-expiration (document-id (string-ascii 64)))
  (match (map-get? documents document-id)
    document
    (ok (is-document-expired (get expiration-date document)))
    err-document-not-found
  )
)

;; Get document status summary
(define-read-only (get-document-status (document-id (string-ascii 64)))
  (match (map-get? documents document-id)
    document
    (ok {
      document-id: document-id,
      holder-name: (get holder-name document),
      document-type: (get document-type document),
      issuer: (get issuer document),
      issue-date: (get issue-date document),
      expiration-date: (get expiration-date document),
      is-valid: (and (not (get revoked document)) (not (is-document-expired (get expiration-date document)))),
      revoked: (get revoked document),
      expired: (is-document-expired (get expiration-date document))
    })
    err-document-not-found
  )
)

;; Verify document belongs to specific holder
(define-read-only (verify-document-holder (document-id (string-ascii 64)) (holder-id (string-ascii 64)))
  (match (map-get? documents document-id)
    document
    (ok (is-eq (get holder-id document) holder-id))
    err-document-not-found
  )
)

;; Check if issuer issued specific document
(define-read-only (verify-issuer-document (issuer principal) (document-id (string-ascii 64)))
  (default-to false (map-get? issuer-document-index { issuer: issuer, document-id: document-id }))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-documents: (var-get total-documents),
    total-issuers: (var-get total-issuers),
    total-verifications: (var-get total-verifications),
    contract-owner: contract-owner
  })
)

;; title: document-registry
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

