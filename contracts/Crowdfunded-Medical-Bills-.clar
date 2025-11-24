(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-campaign-inactive (err u105))
(define-constant err-campaign-ended (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-campaign-active (err u108))

(define-data-var campaign-counter uint u0)

(define-data-var fee-bps uint u0)
(define-data-var fee-recipient principal contract-owner)

(define-map campaigns
    uint
    {
        patient: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        target-amount: uint,
        current-amount: uint,
        end-block: uint,
        active: bool,
        verified: bool,
        withdrawn: bool,
    }
)

(define-map contributions
    {
        campaign-id: uint,
        contributor: principal,
    }
    {
        amount: uint,
        block-height: uint,
    }
)

(define-map contributor-totals
    {
        campaign-id: uint,
        contributor: principal,
    }
    uint
)

(define-map campaign-contributors
    uint
    (list 200 principal)
)

(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-read-only (get-campaign (campaign-id uint))
    (map-get? campaigns campaign-id)
)

(define-read-only (get-contribution
        (campaign-id uint)
        (contributor principal)
    )
    (map-get? contributions {
        campaign-id: campaign-id,
        contributor: contributor,
    })
)

(define-read-only (get-contributor-total
        (campaign-id uint)
        (contributor principal)
    )
    (default-to u0
        (map-get? contributor-totals {
            campaign-id: campaign-id,
            contributor: contributor,
        })
    )
)

(define-read-only (get-campaign-contributors (campaign-id uint))
    (default-to (list) (map-get? campaign-contributors campaign-id))
)

(define-read-only (get-campaign-count)
    (var-get campaign-counter)
)

(define-read-only (is-campaign-active (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign (and
            (get active campaign)
            (< stacks-block-height (get end-block campaign))
        )
        false
    )
)

(define-read-only (get-campaign-progress (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign
        {
            current-amount: (get current-amount campaign),
            target-amount: (get target-amount campaign),
            percentage: (if (> (get target-amount campaign) u0)
                (/ (* (get current-amount campaign) u100)
                    (get target-amount campaign)
                )
                u0
            ),
            time-remaining: (if (> (get end-block campaign) stacks-block-height)
                (- (get end-block campaign) stacks-block-height)
                u0
            ),
        }
        {
            current-amount: u0,
            target-amount: u0,
            percentage: u0,
            time-remaining: u0,
        }
    )
)

(define-public (create-campaign
        (title (string-ascii 100))
        (description (string-ascii 500))
        (target-amount uint)
        (duration-blocks uint)
    )
    (let (
            (campaign-id (+ (var-get campaign-counter) u1))
            (end-block (+ stacks-block-height duration-blocks))
        )
        (asserts! (> target-amount u0) err-invalid-amount)
        (asserts! (> duration-blocks u0) err-invalid-amount)
        (map-set campaigns campaign-id {
            patient: tx-sender,
            title: title,
            description: description,
            target-amount: target-amount,
            current-amount: u0,
            end-block: end-block,
            active: true,
            verified: false,
            withdrawn: false,
        })
        (var-set campaign-counter campaign-id)
        (ok campaign-id)
    )
)

(define-public (contribute
        (campaign-id uint)
        (amount uint)
    )
    (let (
            (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
            (current-total (get-contributor-total campaign-id tx-sender))
            (contributors (get-campaign-contributors campaign-id))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (is-campaign-active campaign-id) err-campaign-inactive)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set campaigns campaign-id
            (merge campaign { current-amount: (+ (get current-amount campaign) amount) })
        )
        (map-set contributions {
            campaign-id: campaign-id,
            contributor: tx-sender,
        } {
            amount: amount,
            block-height: stacks-block-height,
        })
        (map-set contributor-totals {
            campaign-id: campaign-id,
            contributor: tx-sender,
        }
            (+ current-total amount)
        )
        (if (is-none (index-of contributors tx-sender))
            (map-set campaign-contributors campaign-id
                (unwrap! (as-max-len? (append contributors tx-sender) u200)
                    err-invalid-amount
                ))
            true
        )
        (ok amount)
    )
)

(define-public (withdraw-funds (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) err-not-found)))
        (asserts! (is-eq tx-sender (get patient campaign)) err-unauthorized)
        (asserts! (not (get withdrawn campaign)) err-unauthorized)
        (asserts!
            (or
                (>= stacks-block-height (get end-block campaign))
                (>= (get current-amount campaign) (get target-amount campaign))
            )
            err-campaign-active
        )
        (let (
                (withdrawal-amount (get current-amount campaign))
                (bps (var-get fee-bps))
                (recipient (var-get fee-recipient))
                (fee (/ (* withdrawal-amount bps) u10000))
                (net (- withdrawal-amount fee))
            )
            (asserts! (> withdrawal-amount u0) err-insufficient-funds)
            (if (> fee u0)
                (try! (as-contract (stx-transfer? fee tx-sender recipient)))
                true
            )
            (try! (as-contract (stx-transfer? net tx-sender (get patient campaign))))
            (map-set campaigns campaign-id (merge campaign { withdrawn: true }))
            (ok withdrawal-amount)
        )
    )
)

(define-public (refund (campaign-id uint))
    (let (
            (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
            (contribution (unwrap!
                (map-get? contributions {
                    campaign-id: campaign-id,
                    contributor: tx-sender,
                })
                err-not-found
            ))
        )
        (asserts! (>= stacks-block-height (get end-block campaign))
            err-campaign-active
        )
        (asserts! (< (get current-amount campaign) (get target-amount campaign))
            err-unauthorized
        )
        (asserts! (not (get withdrawn campaign)) err-unauthorized)
        (let ((refund-amount (get amount contribution)))
            (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))
            (map-delete contributions {
                campaign-id: campaign-id,
                contributor: tx-sender,
            })
            (map-set contributor-totals {
                campaign-id: campaign-id,
                contributor: tx-sender,
            }
                u0
            )
            (map-set campaigns campaign-id
                (merge campaign { current-amount: (- (get current-amount campaign) refund-amount) })
            )
            (ok refund-amount)
        )
    )
)

(define-public (verify-campaign (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) err-not-found)))
        (asserts! (is-contract-owner) err-owner-only)
        (map-set campaigns campaign-id (merge campaign { verified: true }))
        (ok true)
    )
)

(define-public (deactivate-campaign (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) err-not-found)))
        (asserts!
            (or
                (is-contract-owner)
                (is-eq tx-sender (get patient campaign))
            )
            err-unauthorized
        )
        (map-set campaigns campaign-id (merge campaign { active: false }))
        (ok true)
    )
)

(define-public (extend-campaign
        (campaign-id uint)
        (additional-blocks uint)
    )
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) err-not-found)))
        (asserts! (is-eq tx-sender (get patient campaign)) err-unauthorized)
        (asserts! (is-campaign-active campaign-id) err-campaign-inactive)
        (asserts! (> additional-blocks u0) err-invalid-amount)
        (map-set campaigns campaign-id
            (merge campaign { end-block: (+ (get end-block campaign) additional-blocks) })
        )
        (ok (+ (get end-block campaign) additional-blocks))
    )
)

(define-read-only (get-total-raised)
    (fold + (map get-campaign-amount (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10)) u0)
)

(define-read-only (get-fee)
    {
        bps: (var-get fee-bps),
        recipient: (var-get fee-recipient),
    }
)

(define-public (set-fee
        (bps uint)
        (recipient principal)
    )
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (<= bps u10000) err-invalid-amount)
        (var-set fee-bps bps)
        (var-set fee-recipient recipient)
        (ok true)
    )
)

(define-private (get-campaign-amount (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign (get current-amount campaign)
        u0
    )
)

(define-map donor-aliases
    { owner: principal }
    { alias: (string-ascii 64) }
)

(define-read-only (get-donor-alias (owner principal))
    (map-get? donor-aliases { owner: owner })
)

(define-public (set-donor-alias (alias (string-ascii 64)))
    (begin
        (map-set donor-aliases { owner: tx-sender } { alias: alias })
        (ok true)
    )
)

(define-public (clear-donor-alias)
    (begin
        (map-delete donor-aliases { owner: tx-sender })
        (ok true)
    )
)
