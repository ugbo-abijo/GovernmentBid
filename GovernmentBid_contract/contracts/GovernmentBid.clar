;; title: GovernmentBid
;; version: 1.0.0
;; summary: Multi-signature wallet for government contracts
;; description: A smart contract that manages government contract funds requiring approval from both the government agency and contractor

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CONTRACT-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-APPROVED (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-ALREADY-EXECUTED (err u104))
(define-constant ERR-NOT-APPROVED (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-CONTRACT-EXISTS (err u107))

;; Data variables
(define-data-var contract-nonce uint u0)

;; Data maps
;; Store contract details
(define-map contracts
  { contract-id: uint }
  {
    agency: principal,
    contractor: principal,
    amount: uint,
    description: (string-ascii 256),
    agency-approved: bool,
    contractor-approved: bool,
    executed: bool,
    created-at: uint
  }
)

;; Store contract balances
(define-map contract-balances
  { contract-id: uint }
  { balance: uint }
)

;; Public functions

;; Create a new government contract
(define-public (create-contract (agency principal) (contractor principal) (amount uint) (description (string-ascii 256)))
  (let
    (
      (contract-id (var-get contract-nonce))
    )
    ;; Validate inputs
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Create the contract
    (map-set contracts
      { contract-id: contract-id }
      {
        agency: agency,
        contractor: contractor,
        amount: amount,
        description: description,
        agency-approved: false,
        contractor-approved: false,
        executed: false,
        created-at: stacks-block-height
      }
    )

    ;; Initialize balance
    (map-set contract-balances
      { contract-id: contract-id }
      { balance: u0 }
    )

    ;; Increment nonce
    (var-set contract-nonce (+ contract-id u1))

    (ok contract-id)
  )
)

;; Fund a contract (anyone can fund)
(define-public (fund-contract (contract-id uint) (amount uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR-CONTRACT-NOT-FOUND))
      (current-balance (default-to { balance: u0 } (map-get? contract-balances { contract-id: contract-id })))
    )
    ;; Validate amount
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update balance
    (map-set contract-balances
      { contract-id: contract-id }
      { balance: (+ (get balance current-balance) amount) }
    )

    (ok true)
  )
)

;; Agency approves the contract
(define-public (agency-approve (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR-CONTRACT-NOT-FOUND))
    )
    ;; Verify caller is the agency
    (asserts! (is-eq tx-sender (get agency contract-data)) ERR-NOT-AUTHORIZED)

    ;; Verify not already approved
    (asserts! (not (get agency-approved contract-data)) ERR-ALREADY-APPROVED)

    ;; Verify not already executed
    (asserts! (not (get executed contract-data)) ERR-ALREADY-EXECUTED)

    ;; Update approval status
    (map-set contracts
      { contract-id: contract-id }
      (merge contract-data { agency-approved: true })
    )

    (ok true)
  )
)

;; Contractor approves the contract
(define-public (contractor-approve (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR-CONTRACT-NOT-FOUND))
    )
    ;; Verify caller is the contractor
    (asserts! (is-eq tx-sender (get contractor contract-data)) ERR-NOT-AUTHORIZED)

    ;; Verify not already approved
    (asserts! (not (get contractor-approved contract-data)) ERR-ALREADY-APPROVED)

    ;; Verify not already executed
    (asserts! (not (get executed contract-data)) ERR-ALREADY-EXECUTED)

    ;; Update approval status
    (map-set contracts
      { contract-id: contract-id }
      (merge contract-data { contractor-approved: true })
    )

    (ok true)
  )
)

;; Execute the contract and transfer funds (can be called by either party once both approved)
(define-public (execute-contract (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR-CONTRACT-NOT-FOUND))
      (balance-data (unwrap! (map-get? contract-balances { contract-id: contract-id }) ERR-CONTRACT-NOT-FOUND))
    )
    ;; Verify caller is either agency or contractor
    (asserts!
      (or
        (is-eq tx-sender (get agency contract-data))
        (is-eq tx-sender (get contractor contract-data))
      )
      ERR-NOT-AUTHORIZED
    )

    ;; Verify both parties have approved
    (asserts! (get agency-approved contract-data) ERR-NOT-APPROVED)
    (asserts! (get contractor-approved contract-data) ERR-NOT-APPROVED)

    ;; Verify not already executed
    (asserts! (not (get executed contract-data)) ERR-ALREADY-EXECUTED)

    ;; Verify sufficient balance
    (asserts! (>= (get balance balance-data) (get amount contract-data)) ERR-INSUFFICIENT-FUNDS)

    ;; Transfer funds to contractor
    (try! (as-contract (stx-transfer? (get amount contract-data) tx-sender (get contractor contract-data))))

    ;; Update balance
    (map-set contract-balances
      { contract-id: contract-id }
      { balance: (- (get balance balance-data) (get amount contract-data)) }
    )

    ;; Mark as executed
    (map-set contracts
      { contract-id: contract-id }
      (merge contract-data { executed: true })
    )

    (ok true)
  )
)

;; Read-only functions

;; Get contract details
(define-read-only (get-contract (contract-id uint))
  (map-get? contracts { contract-id: contract-id })
)

;; Get contract balance
(define-read-only (get-contract-balance (contract-id uint))
  (default-to { balance: u0 } (map-get? contract-balances { contract-id: contract-id }))
)

;; Get current contract nonce
(define-read-only (get-contract-nonce)
  (ok (var-get contract-nonce))
)

;; Check if contract is fully approved
(define-read-only (is-fully-approved (contract-id uint))
  (match (map-get? contracts { contract-id: contract-id })
    contract-data (ok (and (get agency-approved contract-data) (get contractor-approved contract-data)))
    ERR-CONTRACT-NOT-FOUND
  )
)

;; Check if contract is executed
(define-read-only (is-executed (contract-id uint))
  (match (map-get? contracts { contract-id: contract-id })
    contract-data (ok (get executed contract-data))
    ERR-CONTRACT-NOT-FOUND
  )
)
