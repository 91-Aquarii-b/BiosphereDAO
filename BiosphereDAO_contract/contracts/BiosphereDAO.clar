;; title: BiosphereDAO
;; version: 1.0.0
;; summary: Ecological governance contract for preservation funding and natural initiative selection
;; description: This contract enables participatory voting on ecological initiatives using oracle-fed impact metrics

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-proposal-closed (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-oracle-not-authorized (err u108))
(define-constant err-invalid-impact-score (err u109))

;; Voting thresholds
(define-constant min-voting-period u1440) ;; ~10 days in blocks
(define-constant quorum-percentage u20) ;; 20% of total voting power
(define-constant approval-threshold u50) ;; 50% of votes cast

;; data vars
;;
(define-data-var total-proposals uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var total-voting-power uint u0)

;; data maps
;;

;; Ecological initiatives/proposals
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        funding-amount: uint,
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        impact-score: uint, ;; 0-100, set by oracle
        initiative-type: (string-ascii 50) ;; e.g., "reforestation", "ocean-cleanup", "wildlife-protection"
    }
)

;; Track voter participation
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote-weight: uint, supports: bool }
)

;; Voting power per participant
(define-map voting-power
    { participant: principal }
    { power: uint }
)

;; Authorized oracles for impact metrics
(define-map authorized-oracles
    { oracle: principal }
    { active: bool }
)

;; Impact metrics tracking
(define-map initiative-impact
    { proposal-id: uint }
    {
        carbon-offset: uint, ;; in kg CO2
        biodiversity-index: uint, ;; 0-100
        area-protected: uint, ;; in square meters
        species-protected: uint,
        verified: bool,
        last-updated: uint
    }
)

;; Funding allocations
(define-map funding-allocations
    { proposal-id: uint }
    {
        allocated: uint,
        disbursed: uint,
        recipient: principal
    }
)

;; public functions
;;

;; Initialize treasury with funds
(define-public (fund-treasury (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok true)
    )
)

;; Create a new ecological initiative proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (funding-amount uint)
    (initiative-type (string-ascii 50)))
    (let
        (
            (proposal-id (+ (var-get total-proposals) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height min-voting-period))
        )
        (asserts! (> funding-amount u0) err-invalid-amount)
        (asserts! (<= funding-amount (var-get treasury-balance)) err-insufficient-funds)

        (map-set proposals
            { proposal-id: proposal-id }
            {
                proposer: tx-sender,
                title: title,
                description: description,
                funding-amount: funding-amount,
                start-block: start-block,
                end-block: end-block,
                yes-votes: u0,
                no-votes: u0,
                executed: false,
                impact-score: u0,
                initiative-type: initiative-type
            }
        )

        (var-set total-proposals proposal-id)
        (ok proposal-id)
    )
)

;; Register voting power for participants
(define-public (register-voting-power (participant principal) (power uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> power u0) err-invalid-amount)

        (match (map-get? voting-power { participant: participant })
            existing-power
                (var-set total-voting-power
                    (+ (- (var-get total-voting-power) (get power existing-power)) power))
            (var-set total-voting-power (+ (var-get total-voting-power) power))
        )

        (map-set voting-power
            { participant: participant }
            { power: power }
        )
        (ok true)
    )
)

;; Cast vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (voter-power (unwrap! (map-get? voting-power { participant: tx-sender }) err-unauthorized))
            (vote-weight (get power voter-power))
        )
        ;; Check voting period is active
        (asserts! (>= stacks-block-height (get start-block proposal)) err-proposal-closed)
        (asserts! (< stacks-block-height (get end-block proposal)) err-proposal-closed)

        ;; Check hasn't already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
            err-already-voted)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote-weight: vote-weight, supports: support }
        )

        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                yes-votes: (if support
                    (+ (get yes-votes proposal) vote-weight)
                    (get yes-votes proposal)),
                no-votes: (if support
                    (get no-votes proposal)
                    (+ (get no-votes proposal) vote-weight))
            })
        )

        (ok true)
    )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        ;; Check voting period has ended
        (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-closed)

        ;; Check not already executed
        (asserts! (not (get executed proposal)) err-already-exists)

        ;; Check quorum and approval
        (asserts! (>= (+ (get yes-votes proposal) (get no-votes proposal))
            (/ (* (var-get total-voting-power) quorum-percentage) u100)) err-unauthorized)
        (asserts! (>= (* (get yes-votes proposal) u100)
            (* (+ (get yes-votes proposal) (get no-votes proposal)) approval-threshold))
            err-unauthorized)

        ;; Allocate funding
        (map-set funding-allocations
            { proposal-id: proposal-id }
            {
                allocated: (get funding-amount proposal),
                disbursed: u0,
                recipient: (get proposer proposal)
            }
        )

        ;; Mark as executed
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { executed: true })
        )

        (ok true)
    )
)

;; Disburse funds to approved proposal
(define-public (disburse-funds (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (allocation (unwrap! (map-get? funding-allocations { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (get executed proposal) err-unauthorized)
        (asserts! (is-eq (get disbursed allocation) u0) err-already-exists)
        (asserts! (>= (var-get treasury-balance) (get allocated allocation)) err-insufficient-funds)

        ;; Transfer funds
        (try! (as-contract (stx-transfer?
            (get allocated allocation)
            tx-sender
            (get recipient allocation))))

        ;; Update treasury balance
        (var-set treasury-balance (- (var-get treasury-balance) (get allocated allocation)))

        ;; Update allocation
        (map-set funding-allocations
            { proposal-id: proposal-id }
            (merge allocation { disbursed: (get allocated allocation) })
        )

        (ok true)
    )
)

;; Oracle functions for impact metrics
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles
            { oracle: oracle }
            { active: true }
        )
        (ok true)
    )
)

(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles
            { oracle: oracle }
            { active: false }
        )
        (ok true)
    )
)

;; Update impact score for a proposal
(define-public (update-impact-score (proposal-id uint) (score uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (oracle-status (unwrap! (map-get? authorized-oracles { oracle: tx-sender })
                err-oracle-not-authorized))
        )
        (asserts! (get active oracle-status) err-oracle-not-authorized)
        (asserts! (<= score u100) err-invalid-impact-score)

        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { impact-score: score })
        )
        (ok true)
    )
)

;; Submit detailed impact metrics
(define-public (submit-impact-metrics
    (proposal-id uint)
    (carbon-offset uint)
    (biodiversity-index uint)
    (area-protected uint)
    (species-protected uint))
    (let
        (
            (oracle-status (unwrap! (map-get? authorized-oracles { oracle: tx-sender })
                err-oracle-not-authorized))
        )
        (asserts! (get active oracle-status) err-oracle-not-authorized)
        (asserts! (<= biodiversity-index u100) err-invalid-impact-score)
        (asserts! (is-some (map-get? proposals { proposal-id: proposal-id })) err-not-found)

        (map-set initiative-impact
            { proposal-id: proposal-id }
            {
                carbon-offset: carbon-offset,
                biodiversity-index: biodiversity-index,
                area-protected: area-protected,
                species-protected: species-protected,
                verified: true,
                last-updated: stacks-block-height
            }
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get voting power
(define-read-only (get-voting-power (participant principal))
    (map-get? voting-power { participant: participant })
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get impact metrics
(define-read-only (get-impact-metrics (proposal-id uint))
    (map-get? initiative-impact { proposal-id: proposal-id })
)

;; Get funding allocation
(define-read-only (get-funding-allocation (proposal-id uint))
    (map-get? funding-allocations { proposal-id: proposal-id })
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (match (map-get? authorized-oracles { oracle: oracle })
        status (get active status)
        false
    )
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Get total proposals
(define-read-only (get-total-proposals)
    (ok (var-get total-proposals))
)

;; Get total voting power
(define-read-only (get-total-voting-power)
    (ok (var-get total-voting-power))
)

;; Check if proposal passed
(define-read-only (proposal-passed (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal
            (let
                (
                    (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
                    (required-quorum (/ (* (var-get total-voting-power) quorum-percentage) u100))
                )
                (ok (and
                    (>= stacks-block-height (get end-block proposal))
                    (>= total-votes required-quorum)
                    (>= (* (get yes-votes proposal) u100)
                        (* total-votes approval-threshold))
                ))
            )
        err-not-found
    )
)

;; private functions
;;
