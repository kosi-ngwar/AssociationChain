;; title: AssociationChain
;; version: 1.0.0
;; summary: HOA management framework with transparent decision-making
;; description: A decentralized smart contract for managing Homeowners Association (HOA) operations,
;;              including membership, proposals, voting, and fee management with full transparency.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-proposal-active (err u108))
(define-constant err-invalid-duration (err u109))

;; Voting duration in blocks (approximately 7 days with 10-minute blocks)
(define-constant default-voting-duration u1008)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var total-members uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var monthly-fee uint u1000000) ;; 1 STX in microSTX

;; data maps

;; Member information
(define-map members
    principal
    {
        joined-at: uint,
        fees-paid: uint,
        is-active: bool,
        property-id: (string-ascii 50)
    }
)

;; Proposal information
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-utf8 100),
        description: (string-utf8 500),
        created-at: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        status: (string-ascii 20)
    }
)

;; Track votes per proposal per member
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, voted-at: uint }
)

;; Fee payment tracking
(define-map fee-payments
    { member: principal, payment-id: uint }
    { amount: uint, paid-at: uint }
)

(define-map member-payment-counter principal uint)

;; private functions

(define-private (is-member (account principal))
    (match (map-get? members account)
        member (get is-active member)
        false
    )
)

(define-private (is-proposal-active-at-block (proposal-id uint) (current-block uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (< current-block (get end-block proposal))
            (not (get executed proposal))
        )
        false
    )
)

;; public functions

;; Add a new member to the HOA
(define-public (add-member (new-member principal) (property-id (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-member new-member)) err-already-member)
        (map-set members new-member {
            joined-at: stacks-block-height,
            fees-paid: u0,
            is-active: true,
            property-id: property-id
        })
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

;; Remove a member from the HOA
(define-public (remove-member (member principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-member member) err-not-member)
        (map-set members member
            (merge (unwrap-panic (map-get? members member))
                { is-active: false }
            )
        )
        (var-set total-members (- (var-get total-members) u1))
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-utf8 100))
    (description (string-utf8 500))
    (voting-duration uint)
)
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (end-block (+ stacks-block-height voting-duration))
        )
        (asserts! (is-member tx-sender) err-not-member)
        (asserts! (> voting-duration u0) err-invalid-duration)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            created-at: stacks-block-height,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            executed: false,
            status: "active"
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (voter-key { proposal-id: proposal-id, voter: tx-sender })
        )
        (asserts! (is-member tx-sender) err-not-member)
        (asserts! (is-proposal-active-at-block proposal-id stacks-block-height) err-voting-closed)
        (asserts! (is-none (map-get? votes voter-key)) err-already-voted)

        ;; Record the vote
        (map-set votes voter-key { vote: vote-for, voted-at: stacks-block-height })

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
                votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1))
            })
        )
        (ok true)
    )
)

;; Close a proposal and determine outcome
(define-public (close-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-active)
        (asserts! (not (get executed proposal)) err-proposal-not-found)

        (map-set proposals proposal-id
            (merge proposal {
                executed: true,
                status: (if (> (get votes-for proposal) (get votes-against proposal))
                    "approved"
                    "rejected"
                )
            })
        )
        (ok (> (get votes-for proposal) (get votes-against proposal)))
    )
)

;; Pay monthly HOA fee
(define-public (pay-fee (amount uint))
    (let
        (
            (member-info (unwrap! (map-get? members tx-sender) err-not-member))
            (payment-count (default-to u0 (map-get? member-payment-counter tx-sender)))
            (payment-id (+ payment-count u1))
        )
        (asserts! (is-member tx-sender) err-not-member)
        (asserts! (>= amount (var-get monthly-fee)) err-invalid-amount)

        ;; Transfer STX to contract treasury
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update member's fee payment record
        (map-set members tx-sender
            (merge member-info {
                fees-paid: (+ (get fees-paid member-info) amount)
            })
        )

        ;; Record payment
        (map-set fee-payments
            { member: tx-sender, payment-id: payment-id }
            { amount: amount, paid-at: stacks-block-height }
        )
        (map-set member-payment-counter tx-sender payment-id)

        ;; Update treasury
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok true)
    )
)

;; Update monthly fee (owner only)
(define-public (set-monthly-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-fee u0) err-invalid-amount)
        (var-set monthly-fee new-fee)
        (ok true)
    )
)

;; Withdraw from treasury (owner only, for approved expenses)
(define-public (withdraw-from-treasury (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= amount (var-get treasury-balance)) err-insufficient-funds)

        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        (var-set treasury-balance (- (var-get treasury-balance) amount))
        (ok true)
    )
)

;; read only functions

;; Get member information
(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get payment details
(define-read-only (get-payment (member principal) (payment-id uint))
    (map-get? fee-payments { member: member, payment-id: payment-id })
)

;; Get total number of members
(define-read-only (get-total-members)
    (ok (var-get total-members))
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Get current monthly fee
(define-read-only (get-monthly-fee)
    (ok (var-get monthly-fee))
)

;; Check if address is a member
(define-read-only (check-membership (account principal))
    (ok (is-member account))
)

;; Check if proposal is active
(define-read-only (check-proposal-active (proposal-id uint))
    (ok (is-proposal-active-at-block proposal-id stacks-block-height))
)

;; Get member payment count
(define-read-only (get-member-payment-count (member principal))
    (ok (default-to u0 (map-get? member-payment-counter member)))
)
