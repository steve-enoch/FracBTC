;; Title: FracBTC - Decentralized Real Estate Investment Protocol
;; Summary: Bitcoin-native fractional property ownership with automated yield distribution
;; Description: FracBTC enables trustless real estate tokenization on Bitcoin's Layer 2,
;;              allowing global investors to acquire fractional ownership stakes in verified
;;              properties. Built on Stacks, this protocol leverages Bitcoin's security for
;;              transparent rental income distribution, peer-to-peer token trading, and
;;              real-time property valuation - democratizing institutional-grade real estate
;;              investment with minimal barriers to entry.

;; CONSTANTS & ERROR CODES

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-PROPERTY-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-TOKENS (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-INVALID-PARAMETER (err u105))
(define-constant ERR-PROPERTY-NOT-ACTIVE (err u106))
(define-constant ERR-ALREADY-VERIFIED (err u107))
(define-constant ERR-NOT-VERIFIED (err u108))

;; DATA VARIABLES

(define-data-var total-properties uint u0)
(define-data-var platform-fee-percentage uint u200) ;; 2% platform fee
(define-data-var total-platform-fees uint u0)
(define-data-var contract-paused bool false)
(define-data-var distribution-counter uint u0)
(define-data-var trade-counter uint u0)

;; DATA MAPS

;; Core property registry
(define-map properties
    uint
    {
        owner: principal,
        title: (string-utf8 128),
        location: (string-utf8 256),
        property-value: uint,
        total-tokens: uint,
        available-tokens: uint,
        monthly-rent: uint,
        verified: bool,
        active: bool,
        created-at: uint,
    }
)

;; Property verification registry
(define-map authorized-verifiers principal bool)

;; Property performance metrics
(define-map property-stats
    uint
    {
        total-holders: uint,
        total-distributed: uint,
        last-distribution: uint,
        appreciation-rate: uint,
    }
)

;; Token ownership ledger
(define-map token-holdings
    {
        property-id: uint,
        holder: principal,
    }
    {
        tokens: uint,
        purchase-price: uint,
        acquired-at: uint,
    }
)

;; Rental income distribution records
(define-map rental-distributions
    {
        property-id: uint,
        distribution-id: uint,
    }
    {
        total-amount: uint,
        per-token-amount: uint,
        distribution-date: uint,
        claimed-amount: uint,
    }
)

;; Distribution claim tracking
(define-map distribution-claims
    {
        property-id: uint,
        distribution-id: uint,
        holder: principal,
    }
    {
        amount: uint,
        claimed-at: uint,
    }
)

;; Secondary market listings
(define-map token-listings
    {
        property-id: uint,
        seller: principal,
    }
    {
        tokens-for-sale: uint,
        price-per-token: uint,
        listed-at: uint,
        active: bool,
    }
)

;; Trade execution history
(define-map trade-history
    {
        property-id: uint,
        trade-id: uint,
    }
    {
        seller: principal,
        buyer: principal,
        tokens-traded: uint,
        price-per-token: uint,
        total-amount: uint,
        traded-at: uint,
    }
)

;; READ-ONLY FUNCTIONS

(define-read-only (get-property-details (property-id uint))
    (map-get? properties property-id)
)

(define-read-only (get-property-stats (property-id uint))
    (map-get? property-stats property-id)
)

(define-read-only (get-total-properties)
    (var-get total-properties)
)

(define-read-only (is-authorized-verifier (verifier principal))
    (default-to false (map-get? authorized-verifiers verifier))
)

(define-read-only (get-token-holdings (property-id uint) (holder principal))
    (map-get? token-holdings {
        property-id: property-id,
        holder: holder,
    })
)

(define-read-only (calculate-ownership-percentage (property-id uint) (holder principal))
    (let (
            (property (unwrap! (map-get? properties property-id) (err u0)))
            (holding (unwrap!
                (map-get? token-holdings {
                    property-id: property-id,
                    holder: holder,
                })
                (err u0)
            ))
        )
        (ok (/ (* (get tokens holding) u10000) (get total-tokens property)))
    )
)

(define-read-only (get-distribution-details (property-id uint) (distribution-id uint))
    (map-get? rental-distributions {
        property-id: property-id,
        distribution-id: distribution-id,
    })
)

(define-read-only (get-claim-details (property-id uint) (distribution-id uint) (holder principal))
    (map-get? distribution-claims {
        property-id: property-id,
        distribution-id: distribution-id,
        holder: holder,
    })
)

(define-read-only (calculate-claimable-income (property-id uint) (distribution-id uint) (holder principal))
    (let (
            (distribution (unwrap!
                (map-get? rental-distributions {
                    property-id: property-id,
                    distribution-id: distribution-id,
                })
                (err u0)
            ))
            (holding (unwrap!
                (map-get? token-holdings {
                    property-id: property-id,
                    holder: holder,
                })
                (err u0)
            ))
            (existing-claim (map-get? distribution-claims {
                property-id: property-id,
                distribution-id: distribution-id,
                holder: holder,
            }))
        )
        (if (is-some existing-claim)
            (ok u0)
            (ok (* (get tokens holding) (get per-token-amount distribution)))
        )
    )
)

(define-read-only (get-token-listing (property-id uint) (seller principal))
    (map-get? token-listings {
        property-id: property-id,
        seller: seller,
    })
)

(define-read-only (get-trade-history (property-id uint) (trade-id uint))
    (map-get? trade-history {
        property-id: property-id,
        trade-id: trade-id,
    })
)

(define-read-only (calculate-portfolio-value (holder principal))
    ;; Simplified implementation - would iterate through all holdings in production
    (ok u0)
)

;; PRIVATE FUNCTIONS

(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u10000)
)

;; PROPERTY MANAGEMENT FUNCTIONS

(define-public (create-property
        (title (string-utf8 128))
        (location (string-utf8 256))
        (property-value uint)
        (total-tokens uint)
        (monthly-rent uint)
    )
    (let ((property-id (+ (var-get total-properties) u1)))
        (begin
            (asserts! (not (var-get contract-paused)) ERR-INVALID-PARAMETER)
            (asserts! (> property-value u0) ERR-INVALID-PARAMETER)
            (asserts! (> total-tokens u0) ERR-INVALID-PARAMETER)
            (asserts! (<= total-tokens u10000) ERR-INVALID-PARAMETER)
            
            (map-set properties property-id {
                owner: tx-sender,
                title: title,
                location: location,
                property-value: property-value,
                total-tokens: total-tokens,
                available-tokens: total-tokens,
                monthly-rent: monthly-rent,
                verified: false,
                active: false,
                created-at: stacks-block-height,
            })
            
            (map-set property-stats property-id {
                total-holders: u0,
                total-distributed: u0,
                last-distribution: u0,
                appreciation-rate: u0,
            })
            
            (var-set total-properties property-id)
            (ok property-id)
        )
    )
)

(define-public (verify-property (property-id uint))
    (let ((property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND)))
        (begin
            (asserts! (is-authorized-verifier tx-sender) ERR-NOT-AUTHORIZED)
            (asserts! (not (get verified property)) ERR-ALREADY-VERIFIED)
            
            (map-set properties property-id
                (merge property {
                    verified: true,
                    active: true,
                })
            )
            (ok true)
        )
    )
)

(define-public (update-property-value (property-id uint) (new-value uint))
    (let ((property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND)))
        (begin
            (asserts! (is-authorized-verifier tx-sender) ERR-NOT-AUTHORIZED)
            (asserts! (> new-value u0) ERR-INVALID-PARAMETER)
            
            (let (
                    (old-value (get property-value property))
                    (appreciation-rate (if (> new-value old-value)
                        (/ (* (- new-value old-value) u10000) old-value)
                        u0
                    ))
                    (current-stats (unwrap! (map-get? property-stats property-id) ERR-PROPERTY-NOT-FOUND))
                )
                
                (map-set properties property-id
                    (merge property { property-value: new-value })
                )
                
                (map-set property-stats property-id
                    (merge current-stats { appreciation-rate: appreciation-rate })
                )
            )
            (ok true)
        )
    )
)

;; TOKEN PURCHASE FUNCTIONS

(define-public (purchase-tokens (property-id uint) (token-amount uint))
    (let (
            (property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
            (token-price (/ (get property-value property) (get total-tokens property)))
            (total-cost (* token-amount token-price))
            (platform-fee (calculate-platform-fee total-cost))
            (net-cost (+ total-cost platform-fee))
            (current-holding (default-to {
                tokens: u0,
                purchase-price: u0,
                acquired-at: u0,
            }
                (map-get? token-holdings {
                    property-id: property-id,
                    holder: tx-sender,
                })
            ))
            (current-stats (unwrap! (map-get? property-stats property-id) ERR-PROPERTY-NOT-FOUND))
        )
        (begin
            (asserts! (not (var-get contract-paused)) ERR-INVALID-PARAMETER)
            (asserts! (get verified property) ERR-NOT-VERIFIED)
            (asserts! (get active property) ERR-PROPERTY-NOT-ACTIVE)
            (asserts! (> token-amount u0) ERR-INVALID-PARAMETER)
            (asserts! (<= token-amount (get available-tokens property)) ERR-INSUFFICIENT-TOKENS)
            (asserts! (>= (stx-get-balance tx-sender) net-cost) ERR-INSUFFICIENT-FUNDS)
            
            ;; Transfer payment to property owner
            (unwrap! (stx-transfer? total-cost tx-sender (get owner property)) ERR-INSUFFICIENT-FUNDS)
            
            ;; Transfer platform fee
            (unwrap! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER) ERR-INSUFFICIENT-FUNDS)
            
            ;; Update property available tokens
            (map-set properties property-id
                (merge property { available-tokens: (- (get available-tokens property) token-amount) })
            )
            
            ;; Update token holdings
            (map-set token-holdings {
                property-id: property-id,
                holder: tx-sender,
            } {
                tokens: (+ (get tokens current-holding) token-amount),
                purchase-price: (+ (get purchase-price current-holding) total-cost),
                acquired-at: stacks-block-height,
            })
            
            ;; Update property statistics
            (map-set property-stats property-id
                (merge current-stats {
                    total-holders: (if (is-eq (get tokens current-holding) u0)
                        (+ (get total-holders current-stats) u1)
                        (get total-holders current-stats)
                    )
                })
            )
            
            ;; Update platform fees
            (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
            
            (ok true)
        )
    )
)

;; RENTAL INCOME DISTRIBUTION

(define-public (distribute-rental-income (property-id uint) (total-amount uint))
    (let (
            (property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
            (distribution-id (+ (var-get distribution-counter) u1))
            (per-token-amount (/ total-amount (get total-tokens property)))
            (current-stats (unwrap! (map-get? property-stats property-id) ERR-PROPERTY-NOT-FOUND))
        )
        (begin
            (asserts! (is-eq tx-sender (get owner property)) ERR-NOT-AUTHORIZED)
            (asserts! (get verified property) ERR-NOT-VERIFIED)
            (asserts! (> total-amount u0) ERR-INVALID-PARAMETER)
            (asserts! (>= (stx-get-balance tx-sender) total-amount) ERR-INSUFFICIENT-FUNDS)
            
            ;; Create distribution record
            (map-set rental-distributions {
                property-id: property-id,
                distribution-id: distribution-id,
            } {
                total-amount: total-amount,
                per-token-amount: per-token-amount,
                distribution-date: stacks-block-height,
                claimed-amount: u0,
            })
            
            ;; Update property statistics
            (map-set property-stats property-id
                (merge current-stats {
                    total-distributed: (+ (get total-distributed current-stats) total-amount),
                    last-distribution: stacks-block-height,
                })
            )
            
            (var-set distribution-counter distribution-id)
            (ok distribution-id)
        )
    )
)

(define-public (claim-rental-income (property-id uint) (distribution-id uint))
    (let (
            (property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
            (distribution (unwrap!
                (map-get? rental-distributions {
                    property-id: property-id,
                    distribution-id: distribution-id,
                })
                ERR-INVALID-PARAMETER
            ))
            (holding (unwrap!
                (map-get? token-holdings {
                    property-id: property-id,
                    holder: tx-sender,
                })
                ERR-INSUFFICIENT-TOKENS
            ))
            (claim-amount (* (get tokens holding) (get per-token-amount distribution)))
            (existing-claim (map-get? distribution-claims {
                property-id: property-id,
                distribution-id: distribution-id,
                holder: tx-sender,
            }))
        )
        (begin
            (asserts! (is-none existing-claim) ERR-INVALID-PARAMETER)
            (asserts! (> claim-amount u0) ERR-INSUFFICIENT-TOKENS)
            
            ;; Transfer rental income from property owner to token holder
            (unwrap! (stx-transfer? claim-amount (get owner property) tx-sender) ERR-INSUFFICIENT-FUNDS)
            
            ;; Record claim
            (map-set distribution-claims {
                property-id: property-id,
                distribution-id: distribution-id,
                holder: tx-sender,
            } {
                amount: claim-amount,
                claimed-at: stacks-block-height,
            })
            
            ;; Update distribution claimed amount
            (map-set rental-distributions {
                property-id: property-id,
                distribution-id: distribution-id,
            }
                (merge distribution { claimed-amount: (+ (get claimed-amount distribution) claim-amount) })
            )
            
            (ok claim-amount)
        )
    )
)

;; SECONDARY MARKET TRADING

(define-public (list-tokens-for-sale (property-id uint) (tokens-to-sell uint) (price-per-token uint))
    (let (
            (property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
            (holding (unwrap!
                (map-get? token-holdings {
                    property-id: property-id,
                    holder: tx-sender,
                })
                ERR-INSUFFICIENT-TOKENS
            ))
            (existing-listing (map-get? token-listings {
                property-id: property-id,
                seller: tx-sender,
            }))
        )
        (begin
            (asserts! (not (var-get contract-paused)) ERR-INVALID-PARAMETER)
            (asserts! (get verified property) ERR-NOT-VERIFIED)
            (asserts! (> tokens-to-sell u0) ERR-INVALID-PARAMETER)
            (asserts! (> price-per-token u0) ERR-INVALID-PARAMETER)
            (asserts! (<= tokens-to-sell (get tokens holding)) ERR-INSUFFICIENT-TOKENS)
            (asserts! (is-none existing-listing) ERR-INVALID-PARAMETER)
            
            (map-set token-listings {
                property-id: property-id,
                seller: tx-sender,
            } {
                tokens-for-sale: tokens-to-sell,
                price-per-token: price-per-token,
                listed-at: stacks-block-height,
                active: true,
            })
            
            (ok true)
        )
    )
)

(define-public (cancel-listing (property-id uint))
    (let ((listing (unwrap!
            (map-get? token-listings {
                property-id: property-id,
                seller: tx-sender,
            })
            ERR-INVALID-PARAMETER
        )))
        (begin
            (asserts! (get active listing) ERR-INVALID-PARAMETER)
            
            (map-set token-listings {
                property-id: property-id,
                seller: tx-sender,
            }
                (merge listing { active: false })
            )
            
            (ok true)
        )
    )
)

(define-public (buy-listed-tokens (property-id uint) (seller principal) (tokens-to-buy uint))
    (let (
            (property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
            (listing (unwrap!
                (map-get? token-listings {
                    property-id: property-id,
                    seller: seller,
                })
                ERR-INVALID-PARAMETER
            ))
            (seller-holding (unwrap!
                (map-get? token-holdings {
                    property-id: property-id,
                    holder: seller,
                })
                ERR-INSUFFICIENT-TOKENS
            ))
            (buyer-holding (default-to {
                tokens: u0,
                purchase-price: u0,
                acquired-at: u0,
            }
                (map-get? token-holdings {
                    property-id: property-id,
                    holder: tx-sender,
                })
            ))
            (total-cost (* tokens-to-buy (get price-per-token listing)))
            (platform-fee (calculate-platform-fee total-cost))
            (seller-amount (- total-cost platform-fee))
            (trade-id (+ (var-get trade-counter) u1))
        )
        (begin
            (asserts! (not (var-get contract-paused)) ERR-INVALID-PARAMETER)
            (asserts! (get active listing) ERR-INVALID-PARAMETER)
            (asserts! (> tokens-to-buy u0) ERR-INVALID-PARAMETER)
            (asserts! (<= tokens-to-buy (get tokens-for-sale listing)) ERR-INSUFFICIENT-TOKENS)
            (asserts! (>= (stx-get-balance tx-sender) total-cost) ERR-INSUFFICIENT-FUNDS)
            (asserts! (not (is-eq tx-sender seller)) ERR-INVALID-PARAMETER)
            
            ;; Transfer payment to seller
            (unwrap! (stx-transfer? seller-amount tx-sender seller) ERR-INSUFFICIENT-FUNDS)
            
            ;; Transfer platform fee
            (unwrap! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER) ERR-INSUFFICIENT-FUNDS)
            
            ;; Update seller's token holdings
            (map-set token-holdings {
                property-id: property-id,
                holder: seller,
            }
                (merge seller-holding { tokens: (- (get tokens seller-holding) tokens-to-buy) })
            )
            
            ;; Update buyer's token holdings
            (map-set token-holdings {
                property-id: property-id,
                holder: tx-sender,
            } {
                tokens: (+ (get tokens buyer-holding) tokens-to-buy),
                purchase-price: (+ (get purchase-price buyer-holding) total-cost),
                acquired-at: stacks-block-height,
            })
            
            ;; Update listing
            (if (is-eq tokens-to-buy (get tokens-for-sale listing))
                (map-set token-listings {
                    property-id: property-id,
                    seller: seller,
                }
                    (merge listing {
                        active: false,
                        tokens-for-sale: u0,
                    })
                )
                (map-set token-listings {
                    property-id: property-id,
                    seller: seller,
                }
                    (merge listing { tokens-for-sale: (- (get tokens-for-sale listing) tokens-to-buy) })
                )
            )
            
            ;; Record trade history
            (map-set trade-history {
                property-id: property-id,
                trade-id: trade-id,
            } {
                seller: seller,
                buyer: tx-sender,
                tokens-traded: tokens-to-buy,
                price-per-token: (get price-per-token listing),
                total-amount: total-cost,
                traded-at: stacks-block-height,
            })
            
            ;; Update property statistics if new holder
            (let ((current-stats (unwrap! (map-get? property-stats property-id) ERR-PROPERTY-NOT-FOUND)))
                (if (is-eq (get tokens buyer-holding) u0)
                    (map-set property-stats property-id
                        (merge current-stats { total-holders: (+ (get total-holders current-stats) u1) })
                    )
                    true
                )
            )
            
            ;; Update platform fees and trade counter
            (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
            (var-set trade-counter trade-id)
            
            (ok trade-id)
        )
    )
)

;; ADMINISTRATIVE FUNCTIONS

(define-public (add-authorized-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set authorized-verifiers verifier true)
        (ok true)
    )
)

(define-public (remove-authorized-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set authorized-verifiers verifier false)
        (ok true)
    )
)

(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (<= new-fee u1000) ERR-INVALID-PARAMETER)
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

(define-public (toggle-contract-pause)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok true)
    )
)

(define-public (withdraw-platform-fees)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (let ((fees (var-get total-platform-fees)))
            (var-set total-platform-fees u0)
            (stx-transfer? fees tx-sender CONTRACT-OWNER)
        )
    )
)

(define-public (emergency-delist (property-id uint) (seller principal))
    (let ((listing (unwrap!
            (map-get? token-listings {
                property-id: property-id,
                seller: seller,
            })
            ERR-INVALID-PARAMETER
        )))
        (begin
            (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
            
            (map-set token-listings {
                property-id: property-id,
                seller: seller,
            }
                (merge listing { active: false })
            )
            
            (ok true)
        )
    )
)