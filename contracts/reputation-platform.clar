;; Healthcare Reputation Management Platform

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))

;; Data Variables
(define-data-var client-count uint u0)

;; Data Maps
(define-map clients
  { client-id: uint }
  {
    organization-name: (string-ascii 150),
    account-manager: principal,
    active: bool
  }
)

(define-map review-monitoring
  { client-id: uint, review-id: uint }
  {
    platform: (string-ascii 50),
    review-content: (string-ascii 400),
    rating: uint,
    monitoring-date: uint,
    flagged: bool
  }
)

(define-map response-coordination
  { client-id: uint, response-id: uint }
  {
    review-id: uint,
    response-text: (string-ascii 500),
    response-date: uint,
    responder: principal,
    approved: bool
  }
)

(define-map crisis-management
  { client-id: uint, crisis-id: uint }
  {
    crisis-type: (string-ascii 100),
    description: (string-ascii 500),
    severity-level: uint,
    action-plan: (string-ascii 400),
    resolved: bool,
    crisis-manager: principal
  }
)

(define-map reputation-building
  { client-id: uint, initiative-id: uint }
  {
    initiative-type: (string-ascii 100),
    description: (string-ascii 400),
    impact-score: uint,
    launch-date: uint,
    campaign-lead: principal
  }
)

;; Read-only functions
(define-read-only (get-client (client-id uint))
  (map-get? clients { client-id: client-id })
)

(define-read-only (get-review (client-id uint) (review-id uint))
  (map-get? review-monitoring { client-id: client-id, review-id: review-id })
)

(define-read-only (get-response (client-id uint) (response-id uint))
  (map-get? response-coordination { client-id: client-id, response-id: response-id })
)

(define-read-only (get-crisis (client-id uint) (crisis-id uint))
  (map-get? crisis-management { client-id: client-id, crisis-id: crisis-id })
)

(define-read-only (get-initiative (client-id uint) (initiative-id uint))
  (map-get? reputation-building { client-id: client-id, initiative-id: initiative-id })
)

(define-read-only (get-client-count)
  (ok (var-get client-count))
)

;; Public functions
(define-public (register-client (organization-name (string-ascii 150)))
  (let
    (
      (new-client-id (+ (var-get client-count) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set clients
      { client-id: new-client-id }
      {
        organization-name: organization-name,
        account-manager: tx-sender,
        active: true
      }
    )
    (var-set client-count new-client-id)
    (ok new-client-id)
  )
)

(define-public (monitor-review (client-id uint) (review-id uint) (platform (string-ascii 50)) (review-content (string-ascii 400)) (rating uint) (flagged bool))
  (let
    (
      (client (unwrap! (map-get? clients { client-id: client-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get account-manager client))) err-unauthorized)
    (ok (map-set review-monitoring
      { client-id: client-id, review-id: review-id }
      {
        platform: platform,
        review-content: review-content,
        rating: rating,
        monitoring-date: burn-block-height,
        flagged: flagged
      }
    ))
  )
)

(define-public (coordinate-response (client-id uint) (response-id uint) (review-id uint) (response-text (string-ascii 500)))
  (let
    (
      (client (unwrap! (map-get? clients { client-id: client-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get account-manager client))) err-unauthorized)
    (ok (map-set response-coordination
      { client-id: client-id, response-id: response-id }
      {
        review-id: review-id,
        response-text: response-text,
        response-date: burn-block-height,
        responder: tx-sender,
        approved: false
      }
    ))
  )
)

(define-public (approve-response (client-id uint) (response-id uint))
  (let
    (
      (client (unwrap! (map-get? clients { client-id: client-id }) err-not-found))
      (response (unwrap! (map-get? response-coordination { client-id: client-id, response-id: response-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get account-manager client))) err-unauthorized)
    (ok (map-set response-coordination
      { client-id: client-id, response-id: response-id }
      (merge response { approved: true })
    ))
  )
)

(define-public (initiate-crisis-management (client-id uint) (crisis-id uint) (crisis-type (string-ascii 100)) (description (string-ascii 500)) (severity-level uint) (action-plan (string-ascii 400)))
  (let
    (
      (client (unwrap! (map-get? clients { client-id: client-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get account-manager client))) err-unauthorized)
    (ok (map-set crisis-management
      { client-id: client-id, crisis-id: crisis-id }
      {
        crisis-type: crisis-type,
        description: description,
        severity-level: severity-level,
        action-plan: action-plan,
        resolved: false,
        crisis-manager: tx-sender
      }
    ))
  )
)

(define-public (resolve-crisis (client-id uint) (crisis-id uint))
  (let
    (
      (crisis (unwrap! (map-get? crisis-management { client-id: client-id, crisis-id: crisis-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get crisis-manager crisis))) err-unauthorized)
    (ok (map-set crisis-management
      { client-id: client-id, crisis-id: crisis-id }
      (merge crisis { resolved: true })
    ))
  )
)

(define-public (launch-reputation-initiative (client-id uint) (initiative-id uint) (initiative-type (string-ascii 100)) (description (string-ascii 400)) (impact-score uint))
  (let
    (
      (client (unwrap! (map-get? clients { client-id: client-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get account-manager client))) err-unauthorized)
    (ok (map-set reputation-building
      { client-id: client-id, initiative-id: initiative-id }
      {
        initiative-type: initiative-type,
        description: description,
        impact-score: impact-score,
        launch-date: burn-block-height,
        campaign-lead: tx-sender
      }
    ))
  )
)

