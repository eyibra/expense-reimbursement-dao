;; Expense Reimbursement DAO Smart Contract
;; Handles expense submissions, approval workflows, and automated reimbursement processing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-expense-not-pending (err u105))
(define-constant err-insufficient-approvals (err u106))
(define-constant err-contract-paused (err u107))
(define-constant err-invalid-category (err u108))
(define-constant err-voting-closed (err u109))
(define-constant err-already-processed (err u110))
(define-constant err-insufficient-balance (err u111))
(define-constant err-approver-exists (err u112))

;; Maximum values for validation
(define-constant max-expense-amount u1000000000000) ;; 10,000 STX in micro-STX
(define-constant min-expense-amount u100000) ;; 0.1 STX minimum expense
(define-constant max-voting-period u144) ;; 1 day in blocks (10 min blocks)
(define-constant max-approvers u100)
(define-constant approval-threshold u60) ;; 60% approval required

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var next-expense-id uint u1)
(define-data-var total-approvers uint u0)
(define-data-var total-expenses uint u0)
(define-data-var total-reimbursed uint u0)
(define-data-var dao-treasury uint u0)

;; Data Maps
(define-map expenses
  { expense-id: uint }
  {
    submitter: principal,
    amount: uint,
    category: (string-ascii 50),
    description: (string-ascii 500),
    receipt-hash: (string-ascii 64),
    status: (string-ascii 20),
    submission-block: uint,
    voting-deadline: uint,
    approval-votes: uint,
    rejection-votes: uint,
    total-voting-weight: uint,
    processed-block: (optional uint)
  }
)

(define-map approvers
  { approver: principal }
  {
    active: bool,
    voting-weight: uint,
    total-votes-cast: uint,
    join-block: uint,
    role: (string-ascii 50)
  }
)

(define-map expense-votes
  { expense-id: uint, voter: principal }
  {
    vote: bool,
    voting-weight: uint,
    vote-block: uint,
    rationale: (string-ascii 200)
  }
)

(define-map expense-categories
  { category: (string-ascii 50) }
  {
    active: bool,
    min-approvals: uint,
    max-amount: uint,
    requires-urgent: bool,
    auto-approve-threshold: uint
  }
)

(define-map budget-limits
  { category: (string-ascii 50), period: uint }
  {
    allocated-amount: uint,
    spent-amount: uint,
    remaining-amount: uint
  }
)

(define-map dao-governance
  { proposal-type: (string-ascii 50) }
  {
    min-voting-weight: uint,
    approval-threshold: uint,
    voting-period: uint,
    enabled: bool
  }
)

;; Authorization Functions
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-approver (user principal))
  (match (map-get? approvers { approver: user })
    approver-data (get active approver-data)
    false
  )
)

(define-private (is-contract-active)
  (not (var-get contract-paused))
)

(define-private (get-approver-weight (approver principal))
  (match (map-get? approvers { approver: approver })
    approver-data (get voting-weight approver-data)
    u0
  )
)

;; Administrative Functions
(define-public (pause-contract)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (add-approver (approver principal) (voting-weight uint) (role (string-ascii 50)))
  (begin
    (asserts! (is-contract-active) err-contract-paused)
    (asserts! (is-owner) err-owner-only)
    (asserts! (> voting-weight u0) err-invalid-amount)
    (asserts! (< (var-get total-approvers) max-approvers) err-invalid-amount)
    (asserts! (is-none (map-get? approvers { approver: approver })) err-approver-exists)
    
    (map-set approvers
      { approver: approver }
      {
        active: true,
        voting-weight: voting-weight,
        total-votes-cast: u0,
        join-block: block-height,
        role: role
      }
    )
    (var-set total-approvers (+ (var-get total-approvers) u1))
    (ok true)
  )
)

(define-public (remove-approver (approver principal))
  (let
    (
      (approver-data (unwrap! (map-get? approvers { approver: approver }) err-not-found))
    )
    (begin
      (asserts! (is-contract-active) err-contract-paused)
      (asserts! (is-owner) err-owner-only)
      (asserts! (get active approver-data) err-not-found)
      
      (map-set approvers
        { approver: approver }
        (merge approver-data { active: false })
      )
      (var-set total-approvers (- (var-get total-approvers) u1))
      (ok true)
    )
  )
)

(define-public (set-expense-category (category (string-ascii 50)) (min-approvals uint) (max-amount uint) (requires-urgent bool))
  (begin
    (asserts! (is-contract-active) err-contract-paused)
    (asserts! (is-owner) err-owner-only)
    (asserts! (> min-approvals u0) err-invalid-amount)
    (asserts! (<= max-amount max-expense-amount) err-invalid-amount)
    
    (map-set expense-categories
      { category: category }
      {
        active: true,
        min-approvals: min-approvals,
        max-amount: max-amount,
        requires-urgent: requires-urgent,
        auto-approve-threshold: u0
      }
    )
    (ok true)
  )
)

;; Expense Submission Functions
(define-public (submit-expense (amount uint) (category (string-ascii 50)) (description (string-ascii 500)) (receipt-hash (string-ascii 64)))
  (let
    (
      (expense-id (var-get next-expense-id))
      (voting-deadline (+ block-height max-voting-period))
      (category-data (map-get? expense-categories { category: category }))
    )
    (begin
      (asserts! (is-contract-active) err-contract-paused)
      (asserts! (>= amount min-expense-amount) err-invalid-amount)
      (asserts! (<= amount max-expense-amount) err-invalid-amount)
      (asserts! (is-some category-data) err-invalid-category)
      
      ;; Create expense record
      (map-set expenses
        { expense-id: expense-id }
        {
          submitter: tx-sender,
          amount: amount,
          category: category,
          description: description,
          receipt-hash: receipt-hash,
          status: "pending",
          submission-block: block-height,
          voting-deadline: voting-deadline,
          approval-votes: u0,
          rejection-votes: u0,
          total-voting-weight: u0,
          processed-block: none
        }
      )
      
      ;; Update counters
      (var-set next-expense-id (+ expense-id u1))
      (var-set total-expenses (+ (var-get total-expenses) u1))
      
      (ok expense-id)
    )
  )
)

;; Voting Functions
(define-public (vote-on-expense (expense-id uint) (approve bool) (rationale (string-ascii 200)))
  (let
    (
      (expense-data (unwrap! (map-get? expenses { expense-id: expense-id }) err-not-found))
      (voter-weight (get-approver-weight tx-sender))
      (existing-vote (map-get? expense-votes { expense-id: expense-id, voter: tx-sender }))
    )
    (begin
      (asserts! (is-contract-active) err-contract-paused)
      (asserts! (is-approver tx-sender) err-unauthorized)
      (asserts! (> voter-weight u0) err-unauthorized)
      (asserts! (is-eq (get status expense-data) "pending") err-expense-not-pending)
      (asserts! (<= block-height (get voting-deadline expense-data)) err-voting-closed)
      (asserts! (is-none existing-vote) err-already-voted)
      
      ;; Record the vote
      (map-set expense-votes
        { expense-id: expense-id, voter: tx-sender }
        {
          vote: approve,
          voting-weight: voter-weight,
          vote-block: block-height,
          rationale: rationale
        }
      )
      
      ;; Update expense vote counts
      (map-set expenses
        { expense-id: expense-id }
        (merge expense-data {
          approval-votes: (if approve (+ (get approval-votes expense-data) voter-weight) (get approval-votes expense-data)),
          rejection-votes: (if approve (get rejection-votes expense-data) (+ (get rejection-votes expense-data) voter-weight)),
          total-voting-weight: (+ (get total-voting-weight expense-data) voter-weight)
        })
      )
      
      ;; Update approver vote count
      (let
        (
          (approver-data (unwrap-panic (map-get? approvers { approver: tx-sender })))
        )
        (map-set approvers
          { approver: tx-sender }
          (merge approver-data { total-votes-cast: (+ (get total-votes-cast approver-data) u1) })
        )
      )
      
      (ok true)
    )
  )
)

;; Reimbursement Processing Functions
(define-public (process-reimbursement (expense-id uint))
  (let
    (
      (expense-data (unwrap! (map-get? expenses { expense-id: expense-id }) err-not-found))
      (approval-percentage (if (> (get total-voting-weight expense-data) u0)
                             (/ (* (get approval-votes expense-data) u100) (get total-voting-weight expense-data))
                             u0))
    )
    (begin
      (asserts! (is-contract-active) err-contract-paused)
      (asserts! (or (is-owner) (is-approver tx-sender)) err-unauthorized)
      (asserts! (is-eq (get status expense-data) "pending") err-already-processed)
      (asserts! (or (> block-height (get voting-deadline expense-data)) (>= approval-percentage approval-threshold)) err-voting-closed)
      
      (if (>= approval-percentage approval-threshold)
        ;; Approve and reimburse
        (begin
          (try! (stx-transfer? (get amount expense-data) tx-sender (get submitter expense-data)))
          (map-set expenses
            { expense-id: expense-id }
            (merge expense-data {
              status: "approved",
              processed-block: (some block-height)
            })
          )
          (var-set total-reimbursed (+ (var-get total-reimbursed) (get amount expense-data)))
          (ok { status: "approved", amount: (get amount expense-data) })
        )
        ;; Reject
        (begin
          (map-set expenses
            { expense-id: expense-id }
            (merge expense-data {
              status: "rejected",
              processed-block: (some block-height)
            })
          )
          (ok { status: "rejected", amount: u0 })
        )
      )
    )
  )
)

(define-public (batch-process-expenses (expense-ids (list 20 uint)))
  (begin
    (asserts! (is-contract-active) err-contract-paused)
    (asserts! (or (is-owner) (is-approver tx-sender)) err-unauthorized)
    (ok (map process-single-expense expense-ids))
  )
)

(define-private (process-single-expense (expense-id uint))
  (process-reimbursement expense-id)
)

;; Treasury Management
(define-public (fund-treasury (amount uint))
  (begin
    (asserts! (is-contract-active) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set dao-treasury (+ (var-get dao-treasury) amount))
    (ok amount)
  )
)

(define-public (withdraw-treasury (amount uint) (recipient principal))
  (begin
    (asserts! (is-contract-active) err-contract-paused)
    (asserts! (is-owner) err-owner-only)
    (asserts! (<= amount (var-get dao-treasury)) err-insufficient-balance)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set dao-treasury (- (var-get dao-treasury) amount))
    (ok amount)
  )
)

;; Budget Management Functions
(define-public (set-budget-limit (category (string-ascii 50)) (period uint) (allocated-amount uint))
  (begin
    (asserts! (is-contract-active) err-contract-paused)
    (asserts! (is-owner) err-owner-only)
    (asserts! (> allocated-amount u0) err-invalid-amount)
    
    (map-set budget-limits
      { category: category, period: period }
      {
        allocated-amount: allocated-amount,
        spent-amount: u0,
        remaining-amount: allocated-amount
      }
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-expense-details (expense-id uint))
  (map-get? expenses { expense-id: expense-id })
)

(define-read-only (get-approver-info (approver principal))
  (map-get? approvers { approver: approver })
)

(define-read-only (get-expense-vote (expense-id uint) (voter principal))
  (map-get? expense-votes { expense-id: expense-id, voter: voter })
)

(define-read-only (get-category-config (category (string-ascii 50)))
  (map-get? expense-categories { category: category })
)

(define-read-only (get-budget-status (category (string-ascii 50)) (period uint))
  (map-get? budget-limits { category: category, period: period })
)

(define-read-only (get-dao-stats)
  {
    total-approvers: (var-get total-approvers),
    total-expenses: (var-get total-expenses),
    total-reimbursed: (var-get total-reimbursed),
    dao-treasury: (var-get dao-treasury),
    next-expense-id: (var-get next-expense-id),
    contract-paused: (var-get contract-paused)
  }
)

(define-read-only (get-expense-voting-status (expense-id uint))
  (match (map-get? expenses { expense-id: expense-id })
    expense-data (some {
      expense-id: expense-id,
      status: (get status expense-data),
      approval-votes: (get approval-votes expense-data),
      rejection-votes: (get rejection-votes expense-data),
      total-voting-weight: (get total-voting-weight expense-data),
      approval-percentage: (if (> (get total-voting-weight expense-data) u0)
                             (/ (* (get approval-votes expense-data) u100) (get total-voting-weight expense-data))
                             u0),
      voting-deadline: (get voting-deadline expense-data),
      blocks-remaining: (if (> (get voting-deadline expense-data) block-height)
                          (- (get voting-deadline expense-data) block-height)
                          u0)
    })
    none
  )
)

(define-read-only (is-expense-approved (expense-id uint))
  (match (map-get? expenses { expense-id: expense-id })
    expense-data (let
      (
        (approval-percentage (if (> (get total-voting-weight expense-data) u0)
                               (/ (* (get approval-votes expense-data) u100) (get total-voting-weight expense-data))
                               u0))
      )
      (>= approval-percentage approval-threshold)
    )
    false
  )
)


;; title: expense-approval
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

