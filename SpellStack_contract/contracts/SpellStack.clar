;; title: SpellStack
;; version: 1.0.0
;; summary: A magic-themed staking game where users lock tokens as "spells"
;; description: Users can cast spells (stake tokens) with different durations and
;;              receive rewards based on random oracle multipliers when spells complete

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
(define-constant err-insufficient-balance (err u103))
(define-constant err-spell-still-active (err u104))
(define-constant err-spell-not-ready (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-invalid-duration (err u107))
(define-constant err-unauthorized (err u108))

;; Spell types with different base multipliers
(define-constant spell-type-fire u1)
(define-constant spell-type-ice u2)
(define-constant spell-type-lightning u3)
(define-constant spell-type-arcane u4)

;; Minimum and maximum spell durations (in blocks)
(define-constant min-spell-duration u144) ;; ~1 day
(define-constant max-spell-duration u4320) ;; ~30 days

;; data vars
;;
(define-data-var total-spells-cast uint u0)
(define-data-var total-value-locked uint u0)
(define-data-var oracle-seed uint u0)
(define-data-var contract-paused bool false)

;; data maps
;;

;; Map to store user balances
(define-map user-balances principal uint)

;; Map to store active spells
(define-map spells
    { spell-id: uint }
    {
        caster: principal,
        spell-type: uint,
        amount: uint,
        cast-block: uint,
        duration: uint,
        completed: bool
    }
)

;; Map to store user's spell IDs
(define-map user-spell-ids
    { user: principal }
    { spell-ids: (list 100 uint) }
)

;; Map to store spell rewards once claimed
(define-map spell-rewards
    { spell-id: uint }
    { reward-amount: uint }
)

;; public functions
;;

;; Deposit tokens into the contract
(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (var-get contract-paused)) err-unauthorized)

        ;; Transfer STX from user to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update user balance
        (map-set user-balances
            tx-sender
            (+ (get-balance tx-sender) amount)
        )

        (ok amount)
    )
)

;; Withdraw tokens from the contract
(define-public (withdraw (amount uint))
    (let
        (
            (user-balance (get-balance tx-sender))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= user-balance amount) err-insufficient-balance)
        (asserts! (not (var-get contract-paused)) err-unauthorized)

        ;; Update user balance
        (map-set user-balances
            tx-sender
            (- user-balance amount)
        )

        ;; Transfer STX from contract to user
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))

        (ok amount)
    )
)

;; Cast a spell (stake tokens)
(define-public (cast-spell (spell-type uint) (amount uint) (duration uint))
    (let
        (
            (spell-id (+ (var-get total-spells-cast) u1))
            (user-balance (get-balance tx-sender))
            (current-spell-ids (default-to (list) (get spell-ids (map-get? user-spell-ids { user: tx-sender }))))
        )
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= user-balance amount) err-insufficient-balance)
        (asserts! (is-valid-spell-type spell-type) err-invalid-amount)
        (asserts! (and (>= duration min-spell-duration) (<= duration max-spell-duration)) err-invalid-duration)

        ;; Deduct from user balance
        (map-set user-balances
            tx-sender
            (- user-balance amount)
        )

        ;; Create the spell
        (map-set spells
            { spell-id: spell-id }
            {
                caster: tx-sender,
                spell-type: spell-type,
                amount: amount,
                cast-block: stacks-block-height,
                duration: duration,
                completed: false
            }
        )

        ;; Update user's spell IDs (add new spell-id to the list)
        (map-set user-spell-ids
            { user: tx-sender }
            { spell-ids: (unwrap-panic (as-max-len? (append current-spell-ids spell-id) u100)) }
        )

        ;; Update contract stats
        (var-set total-spells-cast spell-id)
        (var-set total-value-locked (+ (var-get total-value-locked) amount))

        (ok spell-id)
    )
)

;; Complete a spell and claim rewards
(define-public (complete-spell (spell-id uint))
    (let
        (
            (spell-data (unwrap! (map-get? spells { spell-id: spell-id }) err-not-found))
            (caster (get caster spell-data))
            (amount (get amount spell-data))
            (cast-block (get cast-block spell-data))
            (duration (get duration spell-data))
            (completed (get completed spell-data))
            (spell-type (get spell-type spell-data))
        )
        (asserts! (is-eq tx-sender caster) err-unauthorized)
        (asserts! (not completed) err-spell-still-active)
        (asserts! (>= stacks-block-height (+ cast-block duration)) err-spell-not-ready)

        ;; Calculate reward using oracle randomness
        (let
            (
                (multiplier (calculate-reward-multiplier spell-id spell-type stacks-block-height))
                (reward (/ (* amount multiplier) u100))
                (total-return (+ amount reward))
            )
            ;; Mark spell as completed
            (map-set spells
                { spell-id: spell-id }
                (merge spell-data { completed: true })
            )

            ;; Store reward info
            (map-set spell-rewards
                { spell-id: spell-id }
                { reward-amount: reward }
            )

            ;; Return staked amount + rewards to user balance
            (map-set user-balances
                tx-sender
                (+ (get-balance tx-sender) total-return)
            )

            ;; Update total value locked
            (var-set total-value-locked (- (var-get total-value-locked) amount))

            (ok { reward: reward, total-return: total-return })
        )
    )
)

;; Update oracle seed (only contract owner)
(define-public (update-oracle-seed (new-seed uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set oracle-seed new-seed)
        (ok true)
    )
)

;; Pause/unpause contract (only contract owner)
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused paused)
        (ok true)
    )
)

;; read only functions
;;

;; Get user balance
(define-read-only (get-balance (user principal))
    (default-to u0 (map-get? user-balances user))
)

;; Get spell details
(define-read-only (get-spell (spell-id uint))
    (map-get? spells { spell-id: spell-id })
)

;; Get user's spell IDs
(define-read-only (get-user-spells (user principal))
    (default-to (list) (get spell-ids (map-get? user-spell-ids { user: user })))
)

;; Get spell reward info
(define-read-only (get-spell-reward (spell-id uint))
    (map-get? spell-rewards { spell-id: spell-id })
)

;; Check if spell is ready to complete
(define-read-only (is-spell-ready (spell-id uint))
    (match (map-get? spells { spell-id: spell-id })
        spell-data
            (and
                (not (get completed spell-data))
                (>= stacks-block-height (+ (get cast-block spell-data) (get duration spell-data)))
            )
        false
    )
)

;; Get contract stats
(define-read-only (get-contract-stats)
    {
        total-spells-cast: (var-get total-spells-cast),
        total-value-locked: (var-get total-value-locked),
        contract-paused: (var-get contract-paused)
    }
)

;; Get oracle seed
(define-read-only (get-oracle-seed)
    (var-get oracle-seed)
)

;; Calculate estimated reward for a spell
(define-read-only (estimate-spell-reward (spell-id uint))
    (match (map-get? spells { spell-id: spell-id })
        spell-data
            (let
                (
                    (amount (get amount spell-data))
                    (spell-type (get spell-type spell-data))
                    (multiplier (calculate-reward-multiplier spell-id spell-type stacks-block-height))
                    (reward (/ (* amount multiplier) u100))
                )
                (some { estimated-reward: reward, multiplier: multiplier })
            )
        none
    )
)

;; private functions
;;

;; Validate spell type
(define-private (is-valid-spell-type (spell-type uint))
    (or
        (is-eq spell-type spell-type-fire)
        (or
            (is-eq spell-type spell-type-ice)
            (or
                (is-eq spell-type spell-type-lightning)
                (is-eq spell-type spell-type-arcane)
            )
        )
    )
)

;; Calculate reward multiplier based on oracle randomness and spell type
;; Returns a multiplier as a percentage (e.g., 150 = 1.5x multiplier)
(define-private (calculate-reward-multiplier (spell-id uint) (spell-type uint) (current-block uint))
    (let
        (
            ;; Generate pseudo-random number using oracle seed, spell-id, and block height
            (random-factor (mod (+ (var-get oracle-seed) (* spell-id current-block)) u1000))

            ;; Base multiplier depends on spell type
            (base-multiplier (get-base-multiplier spell-type))

            ;; Random bonus (0-50%)
            (random-bonus (/ random-factor u20))

            ;; Total multiplier
            (total-multiplier (+ base-multiplier random-bonus))
        )
        total-multiplier
    )
)

;; Get base multiplier for spell type
(define-private (get-base-multiplier (spell-type uint))
    (if (is-eq spell-type spell-type-fire)
        u120  ;; Fire: 1.2x base
        (if (is-eq spell-type spell-type-ice)
            u110  ;; Ice: 1.1x base
            (if (is-eq spell-type spell-type-lightning)
                u115  ;; Lightning: 1.15x base
                u125  ;; Arcane: 1.25x base (highest risk/reward)
            )
        )
    )
)
