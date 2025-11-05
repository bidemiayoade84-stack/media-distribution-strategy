;; Media Distribution Strategy Contract
;; Content platform for distribution planning and deal tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))

;; Data Variables
(define-data-var content-counter uint u0)
(define-data-var deal-counter uint u0)

;; Data Maps
(define-map content-catalog
    { content-id: uint }
    {
        owner: principal,
        consultant: principal,
        title: (string-ascii 100),
        content-type: (string-ascii 50),
        strategy-finalized: bool
    }
)

(define-map distribution-plans
    { content-id: uint }
    {
        target-platforms: (list 10 (string-ascii 50)),
        primary-territory: (string-ascii 50),
        release-strategy: (string-ascii 50),
        plan-approved: bool
    }
)

(define-map platform-deals
    { deal-id: uint }
    {
        content-id: uint,
        platform-name: (string-ascii 50),
        deal-type: (string-ascii 50),
        deal-value: uint,
        deal-closed: bool
    }
)

(define-map performance-metrics
    { content-id: uint, platform: (string-ascii 50) }
    {
        views: uint,
        revenue: uint,
        last-updated: uint
    }
)

;; Content Management
(define-public (register-content
    (owner principal)
    (title (string-ascii 100))
    (content-type (string-ascii 50)))
    (let
        (
            (content-id (+ (var-get content-counter) u1))
        )
        (map-set content-catalog
            { content-id: content-id }
            {
                owner: owner,
                consultant: tx-sender,
                title: title,
                content-type: content-type,
                strategy-finalized: false
            }
        )
        (var-set content-counter content-id)
        (ok content-id)
    )
)

;; Distribution Planning
(define-public (create-distribution-plan
    (content-id uint)
    (platforms (list 10 (string-ascii 50)))
    (territory (string-ascii 50))
    (strategy (string-ascii 50)))
    (let
        (
            (content (unwrap! (map-get? content-catalog { content-id: content-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get consultant content)) err-unauthorized)
        (map-set distribution-plans
            { content-id: content-id }
            {
                target-platforms: platforms,
                primary-territory: territory,
                release-strategy: strategy,
                plan-approved: false
            }
        )
        (ok true)
    )
)

(define-public (approve-distribution-plan (content-id uint))
    (let
        (
            (content (unwrap! (map-get? content-catalog { content-id: content-id }) err-not-found))
            (plan (unwrap! (map-get? distribution-plans { content-id: content-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner content)) err-unauthorized)
        (map-set distribution-plans
            { content-id: content-id }
            (merge plan { plan-approved: true })
        )
        (map-set content-catalog
            { content-id: content-id }
            (merge content { strategy-finalized: true })
        )
        (ok true)
    )
)

;; Deal Negotiation
(define-public (record-deal
    (content-id uint)
    (platform (string-ascii 50))
    (deal-type (string-ascii 50))
    (value uint))
    (let
        (
            (content (unwrap! (map-get? content-catalog { content-id: content-id }) err-not-found))
            (deal-id (+ (var-get deal-counter) u1))
        )
        (asserts! (is-eq tx-sender (get consultant content)) err-unauthorized)
        (map-set platform-deals
            { deal-id: deal-id }
            {
                content-id: content-id,
                platform-name: platform,
                deal-type: deal-type,
                deal-value: value,
                deal-closed: false
            }
        )
        (var-set deal-counter deal-id)
        (ok deal-id)
    )
)

(define-public (close-deal (deal-id uint))
    (let
        (
            (deal (unwrap! (map-get? platform-deals { deal-id: deal-id }) err-not-found))
            (content (unwrap! (map-get? content-catalog { content-id: (get content-id deal) }) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get consultant content))
            (is-eq tx-sender (get owner content))) err-unauthorized)
        (map-set platform-deals
            { deal-id: deal-id }
            (merge deal { deal-closed: true })
        )
        (ok true)
    )
)

;; Performance Tracking
(define-public (update-performance
    (content-id uint)
    (platform (string-ascii 50))
    (views uint)
    (revenue uint))
    (let
        (
            (content (unwrap! (map-get? content-catalog { content-id: content-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get consultant content)) err-unauthorized)
        (map-set performance-metrics
            { content-id: content-id, platform: platform }
            {
                views: views,
                revenue: revenue,
                last-updated: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-content (content-id uint))
    (ok (map-get? content-catalog { content-id: content-id }))
)

(define-read-only (get-distribution-plan (content-id uint))
    (ok (map-get? distribution-plans { content-id: content-id }))
)

(define-read-only (get-deal (deal-id uint))
    (ok (map-get? platform-deals { deal-id: deal-id }))
)

(define-read-only (get-performance (content-id uint) (platform (string-ascii 50)))
    (ok (map-get? performance-metrics { content-id: content-id, platform: platform }))
)

