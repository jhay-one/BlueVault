;; title: BlueVault
;; version: 1.0.0
;; summary: Blue economy derivatives for maritime trade, aquaculture, and ocean resource exposure
;; description: A decentralized platform for trading derivatives based on blue economy assets
;; including maritime trade indices, aquaculture production, and ocean resource commodities

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-derivative-expired (err u105))
(define-constant err-derivative-not-mature (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-invalid-parameters (err u108))

;; Derivative types
(define-constant DERIVATIVE-TYPE-MARITIME u1)
(define-constant DERIVATIVE-TYPE-AQUACULTURE u2)
(define-constant DERIVATIVE-TYPE-OCEAN-RESOURCE u3)

;; data vars
;;
(define-data-var derivative-nonce uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (basis points)

;; data maps
;;

;; Derivative contract structure
(define-map derivatives
    { derivative-id: uint }
    {
        creator: principal,
        derivative-type: uint,
        underlying-asset: (string-ascii 50),
        strike-price: uint,
        notional-amount: uint,
        creation-block: uint,
        maturity-block: uint,
        is-settled: bool,
        settlement-price: uint
    }
)

;; User positions in derivatives
(define-map positions
    { derivative-id: uint, user: principal }
    {
        position-size: uint,
        entry-price: uint,
        is-long: bool
    }
)

;; User collateral balances
(define-map collateral-balances
    { user: principal }
    { balance: uint }
)

;; Asset price oracle (simplified - in production would integrate with external oracle)
(define-map asset-prices
    { asset-name: (string-ascii 50) }
    {
        price: uint,
        last-update-block: uint
    }
)

;; public functions
;;

;; Deposit collateral to the vault
(define-public (deposit-collateral (amount uint))
    (let
        (
            (current-balance (default-to u0 (get balance (map-get? collateral-balances { user: tx-sender }))))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set collateral-balances
            { user: tx-sender }
            { balance: (+ current-balance amount) }
        )
        (ok amount)
    )
)

;; Withdraw collateral from the vault
(define-public (withdraw-collateral (amount uint))
    (let
        (
            (current-balance (default-to u0 (get balance (map-get? collateral-balances { user: tx-sender }))))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-balance amount) err-insufficient-balance)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set collateral-balances
            { user: tx-sender }
            { balance: (- current-balance amount) }
        )
        (ok amount)
    )
)

;; Create a new derivative contract
(define-public (create-derivative
    (derivative-type uint)
    (underlying-asset (string-ascii 50))
    (strike-price uint)
    (notional-amount uint)
    (maturity-blocks uint))
    (let
        (
            (derivative-id (var-get derivative-nonce))
        )
        (asserts! (or (is-eq derivative-type DERIVATIVE-TYPE-MARITIME)
                     (or (is-eq derivative-type DERIVATIVE-TYPE-AQUACULTURE)
                         (is-eq derivative-type DERIVATIVE-TYPE-OCEAN-RESOURCE)))
                 err-invalid-parameters)
        (asserts! (> strike-price u0) err-invalid-parameters)
        (asserts! (> notional-amount u0) err-invalid-parameters)
        (asserts! (> maturity-blocks u0) err-invalid-parameters)

        (map-set derivatives
            { derivative-id: derivative-id }
            {
                creator: tx-sender,
                derivative-type: derivative-type,
                underlying-asset: underlying-asset,
                strike-price: strike-price,
                notional-amount: notional-amount,
                creation-block: stacks-block-height,
                maturity-block: (+ stacks-block-height maturity-blocks),
                is-settled: false,
                settlement-price: u0
            }
        )
        (var-set derivative-nonce (+ derivative-id u1))
        (ok derivative-id)
    )
)

;; Open a position in a derivative
(define-public (open-position
    (derivative-id uint)
    (position-size uint)
    (is-long bool))
    (let
        (
            (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
            (user-balance (default-to u0 (get balance (map-get? collateral-balances { user: tx-sender }))))
            (required-collateral (/ (* position-size (get strike-price derivative)) u100))
        )
        (asserts! (> position-size u0) err-invalid-amount)
        (asserts! (not (get is-settled derivative)) err-derivative-expired)
        (asserts! (< stacks-block-height (get maturity-block derivative)) err-derivative-expired)
        (asserts! (>= user-balance required-collateral) err-insufficient-balance)

        (map-set positions
            { derivative-id: derivative-id, user: tx-sender }
            {
                position-size: position-size,
                entry-price: (get strike-price derivative),
                is-long: is-long
            }
        )
        (ok true)
    )
)

;; Close a position
(define-public (close-position (derivative-id uint))
    (let
        (
            (position (unwrap! (map-get? positions { derivative-id: derivative-id, user: tx-sender }) err-not-found))
            (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
        )
        (asserts! (not (get is-settled derivative)) err-derivative-expired)
        (map-delete positions { derivative-id: derivative-id, user: tx-sender })
        (ok true)
    )
)

;; Settle a derivative at maturity
(define-public (settle-derivative (derivative-id uint) (settlement-price uint))
    (let
        (
            (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (>= stacks-block-height (get maturity-block derivative)) err-derivative-not-mature)
        (asserts! (not (get is-settled derivative)) err-already-exists)
        (asserts! (> settlement-price u0) err-invalid-parameters)

        (map-set derivatives
            { derivative-id: derivative-id }
            (merge derivative { is-settled: true, settlement-price: settlement-price })
        )
        (ok true)
    )
)

;; Update asset price (oracle function - owner only)
(define-public (update-asset-price (asset-name (string-ascii 50)) (price uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> price u0) err-invalid-amount)
        (map-set asset-prices
            { asset-name: asset-name }
            {
                price: price,
                last-update-block: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Update platform fee (owner only)
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-parameters) ;; Max 10%
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

;; read only functions
;;

;; Get derivative details
(define-read-only (get-derivative (derivative-id uint))
    (map-get? derivatives { derivative-id: derivative-id })
)

;; Get user position
(define-read-only (get-position (derivative-id uint) (user principal))
    (map-get? positions { derivative-id: derivative-id, user: user })
)

;; Get user collateral balance
(define-read-only (get-collateral-balance (user principal))
    (default-to u0 (get balance (map-get? collateral-balances { user: user })))
)

;; Get asset price
(define-read-only (get-asset-price (asset-name (string-ascii 50)))
    (map-get? asset-prices { asset-name: asset-name })
)

;; Get current derivative nonce
(define-read-only (get-derivative-nonce)
    (ok (var-get derivative-nonce))
)

;; Get platform fee
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; Calculate position value
(define-read-only (calculate-position-pnl
    (derivative-id uint)
    (user principal)
    (current-price uint))
    (match (map-get? positions { derivative-id: derivative-id, user: user })
        position
            (let
                (
                    (entry-price (get entry-price position))
                    (position-size (get position-size position))
                    (is-long (get is-long position))
                    (price-diff (if is-long
                                   (if (> current-price entry-price)
                                       (- current-price entry-price)
                                       u0)
                                   (if (> entry-price current-price)
                                       (- entry-price current-price)
                                       u0)))
                )
                (ok (* position-size price-diff))
            )
        err-not-found
    )
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; private functions
;;
