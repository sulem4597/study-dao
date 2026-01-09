;; StudyDAO - Tokenized Study Groups Smart Contract
;; Rewards consistent learning participation with tokens

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-member (err u103))
(define-constant err-already-member (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-group-full (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-unauthorized (err u108))
(define-constant err-session-not-found (err u109))
(define-constant err-milestone-completed (err u110))

;; Data Variables
(define-data-var group-counter uint u0)
(define-data-var session-counter uint u0)
(define-data-var milestone-counter uint u0)
(define-data-var base-reward-amount uint u100)
(define-data-var milestone-bonus uint u500)
(define-data-var contract-initialized bool false)

;; Data Maps

;; Study Group Structure
(define-map study-groups
  { group-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    creator: principal,
    created-at: uint,
    member-count: uint,
    max-members: uint,
    session-count: uint,
    reward-per-session: uint,
    min-sessions-required: uint,
    is-active: bool
  }
)

;; Member Information
(define-map group-members
  { group-id: uint, member: principal }
  {
    joined-at: uint,
    total-sessions: uint,
    total-tokens-earned: uint,
    last-session-at: uint,
    is-active: bool
  }
)

;; Token Balances
(define-map token-balances
  { owner: principal }
  { balance: uint }
)

;; Pending Rewards
(define-map pending-rewards
  { group-id: uint, member: principal }
  { amount: uint }
)

;; Study Sessions
(define-map study-sessions
  { session-id: uint }
  {
    group-id: uint,
    session-date: uint,
    participants: (list 50 principal),
    completed: bool
  }
)

;; Milestones
(define-map milestones
  { milestone-id: uint }
  {
    group-id: uint,
    member: principal,
    milestone-type: (string-ascii 50),
    description: (string-ascii 200),
    achieved-at: uint,
    reward-amount: uint,
    claimed: bool
  }
)

;; Group creator mapping
(define-map group-creators
  { group-id: uint }
  { creator: principal }
)

;; Private Functions

(define-private (increment-group-counter)
  (let ((current (var-get group-counter)))
    (var-set group-counter (+ current u1))
    current
  )
)

(define-private (increment-session-counter)
  (let ((current (var-get session-counter)))
    (var-set session-counter (+ current u1))
    current
  )
)

(define-private (increment-milestone-counter)
  (let ((current (var-get milestone-counter)))
    (var-set milestone-counter (+ current u1))
    current
  )
)

(define-private (get-balance-or-default (owner principal))
  (default-to { balance: u0 } (map-get? token-balances { owner: owner }))
)

(define-private (add-tokens (recipient principal) (amount uint))
  (let (
    (current-balance (get balance (get-balance-or-default recipient)))
    (new-balance (+ current-balance amount))
  )
    (map-set token-balances { owner: recipient } { balance: new-balance })
    new-balance
  )
)

;; Public Functions

;; Initialize Contract
(define-public (initialize-contract (base-reward uint) (milestone-reward uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-exists)
    (var-set base-reward-amount base-reward)
    (var-set milestone-bonus milestone-reward)
    (var-set contract-initialized true)
    (ok true)
  )
)

;; Create Study Group
(define-public (create-study-group 
  (name (string-ascii 50))
  (description (string-ascii 200))
  (max-members uint)
  (reward-per-session uint)
  (min-sessions uint)
)
  (let (
    (group-id (increment-group-counter))
  )
    (asserts! (> max-members u0) err-invalid-amount)
    (asserts! (> reward-per-session u0) err-invalid-amount)
    (map-set study-groups
      { group-id: group-id }
      {
        name: name,
        description: description,
        creator: tx-sender,
        created-at: stacks-block-height,
        member-count: u0,
        max-members: max-members,
        session-count: u0,
        reward-per-session: reward-per-session,
        min-sessions-required: min-sessions,
        is-active: true
      }
    )
    (map-set group-creators { group-id: group-id } { creator: tx-sender })
    (ok group-id)
  )
)

;; Join Study Group
(define-public (join-study-group (group-id uint))
  (let (
    (group (unwrap! (map-get? study-groups { group-id: group-id }) err-not-found))
    (member-exists (map-get? group-members { group-id: group-id, member: tx-sender }))
  )
    (asserts! (is-none member-exists) err-already-member)
    (asserts! (get is-active group) err-not-found)
    (asserts! (< (get member-count group) (get max-members group)) err-group-full)
    (map-set group-members
      { group-id: group-id, member: tx-sender }
      {
        joined-at: stacks-block-height,
        total-sessions: u0,
        total-tokens-earned: u0,
        last-session-at: u0,
        is-active: true
      }
    )
    (map-set study-groups
      { group-id: group-id }
      (merge group { member-count: (+ (get member-count group) u1) })
    )
    (ok true)
  )
)

;; Leave Study Group
(define-public (leave-study-group (group-id uint))
  (let (
    (group (unwrap! (map-get? study-groups { group-id: group-id }) err-not-found))
    (member-info (unwrap! (map-get? group-members { group-id: group-id, member: tx-sender }) err-not-member))
  )
    (asserts! (get is-active member-info) err-not-member)
    (map-set group-members
      { group-id: group-id, member: tx-sender }
      (merge member-info { is-active: false })
    )
    (map-set study-groups
      { group-id: group-id }
      (merge group { member-count: (- (get member-count group) u1) })
    )
    (ok true)
  )
)

;; Record Participation
(define-public (record-participation (group-id uint))
  (let (
    (group (unwrap! (map-get? study-groups { group-id: group-id }) err-not-found))
    (member-info (unwrap! (map-get? group-members { group-id: group-id, member: tx-sender }) err-not-member))
    (reward-amount (get reward-per-session group))
    (new-session-count (+ (get total-sessions member-info) u1))
  )
    (asserts! (get is-active group) err-not-found)
    (asserts! (get is-active member-info) err-not-member)
    (map-set group-members
      { group-id: group-id, member: tx-sender }
      (merge member-info {
        total-sessions: new-session-count,
        last-session-at: stacks-block-height
      })
    )
    (map-set study-groups
      { group-id: group-id }
      (merge group { session-count: (+ (get session-count group) u1) })
    )
    (let (
      (current-pending (default-to { amount: u0 } (map-get? pending-rewards { group-id: group-id, member: tx-sender })))
    )
      (map-set pending-rewards
        { group-id: group-id, member: tx-sender }
        { amount: (+ (get amount current-pending) reward-amount) }
      )
    )
    (ok new-session-count)
  )
)

;; Complete Milestone
(define-public (complete-milestone 
  (group-id uint)
  (milestone-type (string-ascii 50))
  (description (string-ascii 200))
)
  (let (
    (group (unwrap! (map-get? study-groups { group-id: group-id }) err-not-found))
    (member-info (unwrap! (map-get? group-members { group-id: group-id, member: tx-sender }) err-not-member))
    (milestone-id (increment-milestone-counter))
    (bonus-amount (var-get milestone-bonus))
  )
    (asserts! (get is-active member-info) err-not-member)
    (map-set milestones
      { milestone-id: milestone-id }
      {
        group-id: group-id,
        member: tx-sender,
        milestone-type: milestone-type,
        description: description,
        achieved-at: stacks-block-height,
        reward-amount: bonus-amount,
        claimed: false
      }
    )
    (let (
      (current-pending (default-to { amount: u0 } (map-get? pending-rewards { group-id: group-id, member: tx-sender })))
    )
      (map-set pending-rewards
        { group-id: group-id, member: tx-sender }
        { amount: (+ (get amount current-pending) bonus-amount) }
      )
    )
    (ok milestone-id)
  )
)

;; Claim Rewards
(define-public (claim-rewards (group-id uint))
  (let (
    (member-info (unwrap! (map-get? group-members { group-id: group-id, member: tx-sender }) err-not-member))
    (pending (unwrap! (map-get? pending-rewards { group-id: group-id, member: tx-sender }) err-not-found))
    (reward-amount (get amount pending))
  )
    (asserts! (> reward-amount u0) err-insufficient-balance)
    (add-tokens tx-sender reward-amount)
    (map-set group-members
      { group-id: group-id, member: tx-sender }
      (merge member-info { total-tokens-earned: (+ (get total-tokens-earned member-info) reward-amount) })
    )
    (map-set pending-rewards
      { group-id: group-id, member: tx-sender }
      { amount: u0 }
    )
    (ok reward-amount)
  )
)

;; Update Group Settings (Creator Only)
(define-public (update-group-settings 
  (group-id uint)
  (new-reward uint)
  (new-min-sessions uint)
  (is-active bool)
)
  (let (
    (group (unwrap! (map-get? study-groups { group-id: group-id }) err-not-found))
    (creator-data (unwrap! (map-get? group-creators { group-id: group-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator creator-data)) err-unauthorized)
    (map-set study-groups
      { group-id: group-id }
      (merge group {
        reward-per-session: new-reward,
        min-sessions-required: new-min-sessions,
        is-active: is-active
      })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get Group Info
(define-read-only (get-group-info (group-id uint))
  (ok (unwrap! (map-get? study-groups { group-id: group-id }) err-not-found))
)

;; Get Member Stats
(define-read-only (get-member-stats (group-id uint) (member principal))
  (ok (unwrap! (map-get? group-members { group-id: group-id, member: member }) err-not-member))
)

;; Get Token Balance
(define-read-only (get-token-balance (owner principal))
  (ok (get balance (get-balance-or-default owner)))
)

;; Get Pending Rewards
(define-read-only (get-pending-rewards (group-id uint) (member principal))
  (ok (default-to { amount: u0 } (map-get? pending-rewards { group-id: group-id, member: member })))
)

;; Get Milestone Info
(define-read-only (get-milestone-info (milestone-id uint))
  (ok (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
)

;; Get Total Groups
(define-read-only (get-total-groups)
  (ok (var-get group-counter))
)

;; Get Total Sessions
(define-read-only (get-total-sessions)
  (ok (var-get session-counter))
)

;; Get Contract Config
(define-read-only (get-contract-config)
  (ok {
    base-reward: (var-get base-reward-amount),
    milestone-bonus: (var-get milestone-bonus),
    initialized: (var-get contract-initialized)
  })
)

;; Check if Member
(define-read-only (is-group-member (group-id uint) (member principal))
  (match (map-get? group-members { group-id: group-id, member: member })
    member-data (ok (get is-active member-data))
    (ok false)
  )
)

;; Check if Group Creator
(define-read-only (is-group-creator (group-id uint) (user principal))
  (match (map-get? group-creators { group-id: group-id })
    creator-data (ok (is-eq user (get creator creator-data)))
    (ok false)
  )
)

;; title: study-dao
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

