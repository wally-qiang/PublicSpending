
;; title: PublicSpending
;; version: 1.0.0
;; summary: Transparent voting system for municipal budget allocation and infrastructure investments
;; description: A smart contract that enables transparent municipal budget voting,
;;              proposal creation, and democratic fund allocation for public infrastructure

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u404))
(define-constant ERR_PROPOSAL_EXPIRED (err u405))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u406))
(define-constant ERR_ALREADY_VOTED (err u407))
(define-constant ERR_INSUFFICIENT_FUNDS (err u408))
(define-constant ERR_PROPOSAL_NOT_PASSED (err u409))
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED (err u410))
(define-constant ERR_INVALID_AMOUNT (err u411))

;; Voting period in blocks (approximately 1 week = 1008 blocks)
(define-constant VOTING_PERIOD u1008)
;; Minimum votes required for a proposal to pass
(define-constant MIN_VOTES_REQUIRED u10)
;; Minimum percentage of yes votes required (60%)
(define-constant MIN_APPROVAL_PERCENTAGE u60)

;; data vars
;;
(define-data-var next-proposal-id uint u1)
(define-data-var total-budget uint u0)
(define-data-var allocated-budget uint u0)

;; data maps
;;
;; Proposals map
(define-map proposals
  { proposal-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    proposer: principal,
    created-at: uint,
    voting-ends-at: uint,
    yes-votes: uint,
    no-votes: uint,
    status: (string-ascii 20), ;; "active", "passed", "rejected", "executed"
    category: (string-ascii 50) ;; "infrastructure", "education", "healthcare", etc.
  }
)

;; Track votes per user per proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool } ;; true = yes, false = no
)

;; Registered voters (municipal residents)
(define-map registered-voters
  { voter: principal }
  { registered: bool, registration-date: uint }
)

;; Municipal administrators
(define-map administrators
  { admin: principal }
  { authorized: bool }
)

;; public functions
;;

;; Initialize contract with initial budget
(define-public (initialize-budget (initial-budget uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set total-budget initial-budget)
    (ok true)
  )
)

;; Add administrator
(define-public (add-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-set administrators { admin: admin } { authorized: true })
    (ok true)
  )
)

;; Register as a voter (self-registration for municipal residents)
(define-public (register-as-voter)
  (begin
    (map-set registered-voters
      { voter: tx-sender }
      { registered: true, registration-date: block-height }
    )
    (ok true)
  )
)

;; Create a new budget proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (amount uint)
    (category (string-ascii 50))
  )
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (voting-ends-at (+ block-height VOTING_PERIOD))
    )
    (begin
      ;; Check if user is registered voter or administrator
      (asserts!
        (or
          (is-registered-voter tx-sender)
          (is-administrator tx-sender)
        )
        ERR_NOT_AUTHORIZED
      )

      ;; Check if amount is valid
      (asserts! (> amount u0) ERR_INVALID_AMOUNT)

      ;; Check if enough budget available
      (asserts!
        (<= (+ (var-get allocated-budget) amount) (var-get total-budget))
        ERR_INSUFFICIENT_FUNDS
      )

      ;; Create proposal
      (map-set proposals
        { proposal-id: proposal-id }
        {
          title: title,
          description: description,
          amount: amount,
          proposer: tx-sender,
          created-at: block-height,
          voting-ends-at: voting-ends-at,
          yes-votes: u0,
          no-votes: u0,
          status: "active",
          category: category
        }
      )

      ;; Increment proposal ID
      (var-set next-proposal-id (+ proposal-id u1))

      (ok proposal-id)
    )
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (current-yes-votes (get yes-votes proposal))
      (current-no-votes (get no-votes proposal))
    )
    (begin
      ;; Check if user is registered voter
      (asserts! (is-registered-voter tx-sender) ERR_NOT_AUTHORIZED)

      ;; Check if proposal is active
      (asserts! (is-eq (get status proposal) "active") ERR_PROPOSAL_NOT_ACTIVE)

      ;; Check if voting period is still active
      (asserts! (<= block-height (get voting-ends-at proposal)) ERR_PROPOSAL_EXPIRED)

      ;; Check if user hasn't voted already
      (asserts!
        (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
        ERR_ALREADY_VOTED
      )

      ;; Record the vote
      (map-set votes
        { proposal-id: proposal-id, voter: tx-sender }
        { vote: vote-yes }
      )

      ;; Update vote counts
      (if vote-yes
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { yes-votes: (+ current-yes-votes u1) })
        )
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { no-votes: (+ current-no-votes u1) })
        )
      )

      (ok true)
    )
  )
)

;; Finalize proposal (check if it passed after voting period)
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (yes-votes (get yes-votes proposal))
      (no-votes (get no-votes proposal))
      (total-votes (+ yes-votes no-votes))
      (approval-percentage (if (> total-votes u0) (/ (* yes-votes u100) total-votes) u0))
    )
    (begin
      ;; Check if proposal is active
      (asserts! (is-eq (get status proposal) "active") ERR_PROPOSAL_NOT_ACTIVE)

      ;; Check if voting period has ended
      (asserts! (> block-height (get voting-ends-at proposal)) ERR_PROPOSAL_EXPIRED)

      ;; Determine if proposal passed
      (if (and
            (>= total-votes MIN_VOTES_REQUIRED)
            (>= approval-percentage MIN_APPROVAL_PERCENTAGE)
          )
        ;; Proposal passed
        (begin
          (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: "passed" })
          )
          (ok "passed")
        )
        ;; Proposal rejected
        (begin
          (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: "rejected" })
          )
          (ok "rejected")
        )
      )
    )
  )
)

;; Execute a passed proposal (allocate funds)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (amount (get amount proposal))
    )
    (begin
      ;; Only administrators can execute proposals
      (asserts! (is-administrator tx-sender) ERR_NOT_AUTHORIZED)

      ;; Check if proposal has passed
      (asserts! (is-eq (get status proposal) "passed") ERR_PROPOSAL_NOT_PASSED)

      ;; Check if enough budget available
      (asserts!
        (<= (+ (var-get allocated-budget) amount) (var-get total-budget))
        ERR_INSUFFICIENT_FUNDS
      )

      ;; Update allocated budget
      (var-set allocated-budget (+ (var-get allocated-budget) amount))

      ;; Mark proposal as executed
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: "executed" })
      )

      (ok amount)
    )
  )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get user's vote on a proposal
(define-read-only (get-user-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if user is registered voter
(define-read-only (is-registered-voter (voter principal))
  (default-to false (get registered (map-get? registered-voters { voter: voter })))
)

;; Check if user is administrator
(define-read-only (is-administrator (admin principal))
  (default-to false (get authorized (map-get? administrators { admin: admin })))
)

;; Get current budget information
(define-read-only (get-budget-info)
  {
    total-budget: (var-get total-budget),
    allocated-budget: (var-get allocated-budget),
    available-budget: (- (var-get total-budget) (var-get allocated-budget))
  }
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Get proposal vote summary
(define-read-only (get-proposal-vote-summary (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let
      (
        (yes-votes (get yes-votes proposal))
        (no-votes (get no-votes proposal))
        (total-votes (+ yes-votes no-votes))
      )
      (some {
        yes-votes: yes-votes,
        no-votes: no-votes,
        total-votes: total-votes,
        approval-percentage: (if (> total-votes u0) (/ (* yes-votes u100) total-votes) u0),
        status: (get status proposal)
      })
    )
    none
  )
)

;; private functions
;;

