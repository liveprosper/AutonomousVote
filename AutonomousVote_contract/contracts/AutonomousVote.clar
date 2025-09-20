
;; title: AutonomousVote
;; version: 1.0.0
;; summary: A transparent decision-making system for decentralized organization governance
;; description: This contract enables decentralized organizations to create proposals,
;; vote on them, and execute decisions transparently on the Stacks blockchain.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-voting-ended (err u104))
(define-constant err-voting-active (err u105))
(define-constant err-invalid-threshold (err u106))
(define-constant err-proposal-executed (err u107))

;; data vars
(define-data-var next-proposal-id uint u1)
(define-data-var min-voting-period uint u1440) ;; ~24 hours in blocks
(define-data-var voting-threshold uint u50) ;; 50% threshold for proposal passage

;; data maps
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    active: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, block-height: uint }
)

(define-map member-weights
  { member: principal }
  { weight: uint }
)

;; public functions

;; Initialize a member with voting weight
(define-public (add-member (member principal) (weight uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> weight u0) err-invalid-threshold)
    (ok (map-set member-weights { member: member } { weight: weight }))
  )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (voting-duration uint))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (member-weight (get-member-weight tx-sender))
    )
    (asserts! (> member-weight u0) err-unauthorized)
    (asserts! (>= voting-duration (var-get min-voting-period)) err-invalid-threshold)

    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        start-block: block-height,
        end-block: (+ block-height voting-duration),
        executed: false,
        active: true
      }
    )

    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (member-weight (get-member-weight tx-sender))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (> member-weight u0) err-unauthorized)
    (asserts! (get active proposal) err-voting-ended)
    (asserts! (<= block-height (get end-block proposal)) err-voting-ended)
    (asserts! (is-none existing-vote) err-already-voted)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, block-height: block-height }
    )

    ;; Update vote counts
    (if vote-for
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-for: (+ (get votes-for proposal) member-weight) })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-against: (+ (get votes-against proposal) member-weight) })
      )
    )

    (ok true)
  )
)

;; Execute a proposal if it has passed
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (threshold (var-get voting-threshold))
    )
    (asserts! (get active proposal) err-voting-ended)
    (asserts! (> block-height (get end-block proposal)) err-voting-active)
    (asserts! (not (get executed proposal)) err-proposal-executed)

    ;; Check if proposal passed (more than threshold% voted for)
    (if (and
          (> total-votes u0)
          (>= (* (get votes-for proposal) u100) (* total-votes threshold))
        )
      (begin
        ;; Mark as executed
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { executed: true, active: false })
        )
        (ok true)
      )
      (begin
        ;; Mark as inactive (failed)
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { active: false })
        )
        (ok false)
      )
    )
  )
)

;; Update voting threshold (owner only)
(define-public (set-voting-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> new-threshold u0) (<= new-threshold u100)) err-invalid-threshold)
    (ok (var-set voting-threshold new-threshold))
  )
)

;; Update minimum voting period (owner only)
(define-public (set-min-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-threshold)
    (ok (var-set min-voting-period new-period))
  )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote details for a specific voter and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get member voting weight
(define-read-only (get-member-weight (member principal))
  (default-to u0 (get weight (map-get? member-weights { member: member })))
)

;; Get current voting threshold
(define-read-only (get-voting-threshold)
  (var-get voting-threshold)
)

;; Get minimum voting period
(define-read-only (get-min-voting-period)
  (var-get min-voting-period)
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Check if proposal has passed
(define-read-only (has-proposal-passed (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let
      (
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        (threshold (var-get voting-threshold))
      )
      (if (> total-votes u0)
        (>= (* (get votes-for proposal) u100) (* total-votes threshold))
        false
      )
    )
    false
  )
)

;; Check if voting is still active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (and
      (get active proposal)
      (<= block-height (get end-block proposal))
    )
    false
  )
)

;; private functions
;;

