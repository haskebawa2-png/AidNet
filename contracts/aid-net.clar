;; AidNet - Digital Mutual Aid Smart Contract
;; A decentralized system for community-based emergency fund management
;; Enables crowd-sourced mutual aid through democratic governance

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-POOL-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-FUNDS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-MEMBER-NOT-FOUND (err u104))
(define-constant ERR-REQUEST-NOT-FOUND (err u105))
(define-constant ERR-VOTING-PERIOD-ACTIVE (err u106))
(define-constant ERR-VOTING-PERIOD-ENDED (err u107))
(define-constant ERR-ALREADY-VOTED (err u108))
(define-constant ERR-INSUFFICIENT-CONTRIBUTION (err u109))
(define-constant ERR-REQUEST-ALREADY-PROCESSED (err u110))
(define-constant ERR-POOL-ALREADY-EXISTS (err u111))
(define-constant ERR-MEMBER-ALREADY-EXISTS (err u112))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-VOTING-PERIOD u144) ;; ~24 hours in blocks
(define-constant MAX-VOTING-PERIOD u1008) ;; ~7 days in blocks
(define-constant MIN-CONTRIBUTION-AMOUNT u1000000) ;; 1 STX
(define-constant MAX-REQUEST-AMOUNT u100000000) ;; 100 STX
(define-constant VOTING-THRESHOLD u51) ;; 51% approval needed

;; ===========================================
;; DATA STRUCTURES
;; ===========================================

;; Mutual aid pool definition
(define-map mutual-aid-pools
  { pool-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    admin: principal,
    total-funds: uint,
    member-count: uint,
    min-contribution: uint,
    voting-period: uint,
    created-at: uint,
    active: bool
  }
)

;; Pool member information
(define-map pool-members
  { pool-id: (string-ascii 50), member: principal }
  {
    total-contributed: uint,
    join-date: uint,
    active: bool,
    reputation-score: uint
  }
)

;; Aid request structure
(define-map aid-requests
  { request-id: uint }
  {
    pool-id: (string-ascii 50),
    requester: principal,
    amount: uint,
    description: (string-ascii 500),
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    status: (string-ascii 20), ;; "pending", "approved", "rejected", "distributed"
    distributed: bool
  }
)

;; Track individual votes on requests
(define-map request-votes
  { request-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Pool contribution tracking
(define-map pool-contributions
  { pool-id: (string-ascii 50), contributor: principal, contribution-id: uint }
  { amount: uint, contributed-at: uint }
)

;; Global counters
(define-data-var next-request-id uint u1)
(define-data-var total-pools uint u0)
(define-data-var total-aid-distributed uint u0)

;; Pool statistics
(define-map pool-stats
  { pool-id: (string-ascii 50) }
  {
    total-requests: uint,
    approved-requests: uint,
    total-distributed: uint,
    success-rate: uint
  }
)

;; ===========================================
;; PRIVATE HELPER FUNCTIONS
;; ===========================================

;; Calculate percentage
(define-private (calculate-percentage (part uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* part u100) total)
  )
)

;; Validate pool exists and is active
(define-private (validate-active-pool (pool-id (string-ascii 50)))
  (match (map-get? mutual-aid-pools { pool-id: pool-id })
    pool (if (get active pool) (ok pool) ERR-POOL-NOT-FOUND)
    ERR-POOL-NOT-FOUND
  )
)

;; Validate member exists and is active in pool
(define-private (validate-pool-member (pool-id (string-ascii 50)) (member principal))
  (match (map-get? pool-members { pool-id: pool-id, member: member })
    member-data (if (get active member-data) (ok member-data) ERR-MEMBER-NOT-FOUND)
    ERR-MEMBER-NOT-FOUND
  )
)

;; Check if member has sufficient contribution history
(define-private (check-contribution-eligibility (pool-id (string-ascii 50)) (member principal) (min-contribution uint))
  (match (map-get? pool-members { pool-id: pool-id, member: member })
    member-data (if (>= (get total-contributed member-data) min-contribution)
                   (ok true)
                   ERR-INSUFFICIENT-CONTRIBUTION)
    ERR-MEMBER-NOT-FOUND
  )
)

;; Update pool statistics
(define-private (update-pool-stats (pool-id (string-ascii 50)) (approved bool) (amount uint))
  (let
    (
      (current-stats (default-to 
        { total-requests: u0, approved-requests: u0, total-distributed: u0, success-rate: u0 }
        (map-get? pool-stats { pool-id: pool-id })
      ))
      (new-total (+ (get total-requests current-stats) u1))
      (new-approved (if approved (+ (get approved-requests current-stats) u1) (get approved-requests current-stats)))
      (new-distributed (if approved (+ (get total-distributed current-stats) amount) (get total-distributed current-stats)))
      (new-success-rate (calculate-percentage new-approved new-total))
    )
    (map-set pool-stats 
      { pool-id: pool-id }
      {
        total-requests: new-total,
        approved-requests: new-approved,
        total-distributed: new-distributed,
        success-rate: new-success-rate
      }
    )
  )
)

;; ===========================================
;; POOL MANAGEMENT FUNCTIONS
;; ===========================================

;; Create a new mutual aid pool
(define-public (create-pool 
  (pool-id (string-ascii 50))
  (name (string-ascii 100))
  (description (string-ascii 500))
  (min-contribution uint)
  (voting-period uint)
 )
  (let
    (
      (pool-exists (is-some (map-get? mutual-aid-pools { pool-id: pool-id })))
    )
    (asserts! (not pool-exists) ERR-POOL-ALREADY-EXISTS)
    (asserts! (>= min-contribution MIN-CONTRIBUTION-AMOUNT) ERR-INVALID-AMOUNT)
    (asserts! (and (>= voting-period MIN-VOTING-PERIOD) (<= voting-period MAX-VOTING-PERIOD)) ERR-INVALID-AMOUNT)
    
    ;; Create the pool
    (map-set mutual-aid-pools
      { pool-id: pool-id }
      {
        name: name,
        description: description,
        admin: tx-sender,
        total-funds: u0,
        member-count: u0,
        min-contribution: min-contribution,
        voting-period: voting-period,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    ;; Initialize pool stats
    (map-set pool-stats
      { pool-id: pool-id }
      {
        total-requests: u0,
        approved-requests: u0,
        total-distributed: u0,
        success-rate: u0
      }
    )
    
    ;; Update global counter
    (var-set total-pools (+ (var-get total-pools) u1))
    (ok true)
  )
)

;; Join a mutual aid pool with initial contribution
(define-public (join-pool (pool-id (string-ascii 50)) (initial-contribution uint))
  (let
    (
      (pool (try! (validate-active-pool pool-id)))
      (member-exists (is-some (map-get? pool-members { pool-id: pool-id, member: tx-sender })))
    )
    (asserts! (not member-exists) ERR-MEMBER-ALREADY-EXISTS)
    (asserts! (>= initial-contribution (get min-contribution pool)) ERR-INSUFFICIENT-CONTRIBUTION)
    
    ;; Transfer initial contribution
    (try! (stx-transfer? initial-contribution tx-sender (as-contract tx-sender)))
    
    ;; Add member to pool
    (map-set pool-members
      { pool-id: pool-id, member: tx-sender }
      {
        total-contributed: initial-contribution,
        join-date: stacks-block-height,
        active: true,
        reputation-score: u100
      }
    )
    
    ;; Update pool totals
    (map-set mutual-aid-pools
      { pool-id: pool-id }
      (merge pool {
        total-funds: (+ (get total-funds pool) initial-contribution),
        member-count: (+ (get member-count pool) u1)
      })
    )
    
    (ok true)
  )
)

;; Make additional contribution to pool
(define-public (contribute-to-pool (pool-id (string-ascii 50)) (amount uint))
  (let
    (
      (pool (try! (validate-active-pool pool-id)))
      (member (try! (validate-pool-member pool-id tx-sender)))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer contribution
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update member contribution total
    (map-set pool-members
      { pool-id: pool-id, member: tx-sender }
      (merge member {
        total-contributed: (+ (get total-contributed member) amount)
      })
    )
    
    ;; Update pool total
    (map-set mutual-aid-pools
      { pool-id: pool-id }
      (merge pool {
        total-funds: (+ (get total-funds pool) amount)
      })
    )
    
    (ok true)
  )
)

;; ===========================================
;; AID REQUEST FUNCTIONS
;; ===========================================

;; Submit aid request
(define-public (submit-aid-request 
  (pool-id (string-ascii 50))
  (amount uint)
  (description (string-ascii 500))
 )
  (let
    (
      (pool (try! (validate-active-pool pool-id)))
      (member (try! (validate-pool-member pool-id tx-sender)))
      (request-id (var-get next-request-id))
      (voting-ends-at (+ stacks-block-height (get voting-period pool)))
    )
    (asserts! (and (> amount u0) (<= amount MAX-REQUEST-AMOUNT)) ERR-INVALID-AMOUNT)
    (asserts! (<= amount (get total-funds pool)) ERR-INSUFFICIENT-FUNDS)
    (try! (check-contribution-eligibility pool-id tx-sender (get min-contribution pool)))
    
    ;; Create aid request
    (map-set aid-requests
      { request-id: request-id }
      {
        pool-id: pool-id,
        requester: tx-sender,
        amount: amount,
        description: description,
        created-at: stacks-block-height,
        voting-ends-at: voting-ends-at,
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        status: "pending",
        distributed: false
      }
    )
    
    ;; Update global counter
    (var-set next-request-id (+ request-id u1))
    (ok request-id)
  )
)

;; Vote on aid request
(define-public (vote-on-request (request-id uint) (vote-for bool))
  (let
    (
      (request (unwrap! (map-get? aid-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
      (pool-id (get pool-id request))
      (member (try! (validate-pool-member pool-id tx-sender)))
      (already-voted (is-some (map-get? request-votes { request-id: request-id, voter: tx-sender })))
    )
    (asserts! (not already-voted) ERR-ALREADY-VOTED)
    (asserts! (is-eq (get status request) "pending") ERR-REQUEST-ALREADY-PROCESSED)
    (asserts! (<= stacks-block-height (get voting-ends-at request)) ERR-VOTING-PERIOD-ENDED)
    
    ;; Record vote
    (map-set request-votes
      { request-id: request-id, voter: tx-sender }
      { vote: vote-for, voted-at: stacks-block-height }
    )
    
    ;; Update request vote counts
    (map-set aid-requests
      { request-id: request-id }
      (merge request {
        votes-for: (if vote-for (+ (get votes-for request) u1) (get votes-for request)),
        votes-against: (if vote-for (get votes-against request) (+ (get votes-against request) u1)),
        total-voters: (+ (get total-voters request) u1)
      })
    )
    
    (ok true)
  )
)

;; Finalize aid request after voting period
(define-public (finalize-request (request-id uint))
  (let
    (
      (request (unwrap! (map-get? aid-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
      (pool-id (get pool-id request))
      (pool (try! (validate-active-pool pool-id)))
      (total-votes (get total-voters request))
      (approval-rate (if (> total-votes u0) 
                      (calculate-percentage (get votes-for request) total-votes)
                      u0))
      (approved (>= approval-rate VOTING-THRESHOLD))
      (new-status (if approved "approved" "rejected"))
    )
    (asserts! (is-eq (get status request) "pending") ERR-REQUEST-ALREADY-PROCESSED)
    (asserts! (> stacks-block-height (get voting-ends-at request)) ERR-VOTING-PERIOD-ACTIVE)
    
    ;; Update request status
    (map-set aid-requests
      { request-id: request-id }
      (merge request { status: new-status })
    )
    
    ;; Update pool statistics
    (update-pool-stats pool-id approved (get amount request))
    
    (if approved
      (ok "approved")
      (ok "rejected")
    )
  )
)

;; Distribute approved aid
(define-public (distribute-aid (request-id uint))
  (let
    (
      (request (unwrap! (map-get? aid-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
      (pool-id (get pool-id request))
      (pool (try! (validate-active-pool pool-id)))
      (amount (get amount request))
    )
    (asserts! (is-eq (get status request) "approved") ERR-NOT-AUTHORIZED)
    (asserts! (not (get distributed request)) ERR-REQUEST-ALREADY-PROCESSED)
    (asserts! (<= amount (get total-funds pool)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer funds to requester
    (try! (as-contract (stx-transfer? amount tx-sender (get requester request))))
    
    ;; Update request as distributed
    (map-set aid-requests
      { request-id: request-id }
      (merge request {
        status: "distributed",
        distributed: true
      })
    )
    
    ;; Update pool funds
    (map-set mutual-aid-pools
      { pool-id: pool-id }
      (merge pool {
        total-funds: (- (get total-funds pool) amount)
      })
    )
    
    ;; Update global distributed amount
    (var-set total-aid-distributed (+ (var-get total-aid-distributed) amount))
    
    (ok true)
  )
)

;; ===========================================
;; READ-ONLY FUNCTIONS
;; ===========================================

;; Get pool information
(define-read-only (get-pool-info (pool-id (string-ascii 50)))
  (map-get? mutual-aid-pools { pool-id: pool-id })
)

;; Get member information
(define-read-only (get-member-info (pool-id (string-ascii 50)) (member principal))
  (map-get? pool-members { pool-id: pool-id, member: member })
)

;; Get aid request details
(define-read-only (get-request-info (request-id uint))
  (map-get? aid-requests { request-id: request-id })
)

;; Get pool statistics
(define-read-only (get-pool-stats (pool-id (string-ascii 50)))
  (map-get? pool-stats { pool-id: pool-id })
)

;; Get voting information for a request
(define-read-only (get-vote-info (request-id uint) (voter principal))
  (map-get? request-votes { request-id: request-id, voter: voter })
)

;; Get global statistics
(define-read-only (get-global-stats)
  {
    total-pools: (var-get total-pools),
    next-request-id: (var-get next-request-id),
    total-aid-distributed: (var-get total-aid-distributed)
  }
)
