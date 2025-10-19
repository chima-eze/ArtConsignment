;; title: ArtConsignment
;; version: 1.0.0
;; summary: Multi-signature wallet for art sales requiring artist, gallery, and buyer approval
;; description: A smart contract for managing art consignments with three-party approval (artist, gallery, buyer)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-approved (err u104))
(define-constant err-not-approved (err u105))
(define-constant err-invalid-price (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-already-sold (err u108))
(define-constant err-not-sold (err u109))
(define-constant err-invalid-commission (err u110))

;; data vars
(define-data-var consignment-nonce uint u0)

;; data maps
(define-map consignments
  uint
  {
    artist: principal,
    gallery: principal,
    buyer: (optional principal),
    artwork-title: (string-ascii 100),
    price: uint,
    gallery-commission-percent: uint,
    artist-approved: bool,
    gallery-approved: bool,
    buyer-approved: bool,
    funds-held: uint,
    is-sold: bool,
    is-completed: bool
  }
)

;; Track consignments by artist
(define-map artist-consignments
  principal
  (list 100 uint)
)

;; Track consignments by gallery
(define-map gallery-consignments
  principal
  (list 100 uint)
)

;; private functions

;; Add consignment ID to artist's list
(define-private (add-to-artist-list (artist principal) (consignment-id uint))
  (let
    (
      (current-list (default-to (list) (map-get? artist-consignments artist)))
    )
    (map-set artist-consignments artist (unwrap-panic (as-max-len? (append current-list consignment-id) u100)))
  )
)

;; Add consignment ID to gallery's list
(define-private (add-to-gallery-list (gallery principal) (consignment-id uint))
  (let
    (
      (current-list (default-to (list) (map-get? gallery-consignments gallery)))
    )
    (map-set gallery-consignments gallery (unwrap-panic (as-max-len? (append current-list consignment-id) u100)))
  )
)

;; Calculate gallery commission
(define-private (calculate-commission (price uint) (commission-percent uint))
  (/ (* price commission-percent) u100)
)

;; Calculate artist payment
(define-private (calculate-artist-payment (price uint) (commission-percent uint))
  (- price (calculate-commission price commission-percent))
)

;; public functions

;; Create a new art consignment
(define-public (create-consignment
  (gallery principal)
  (artwork-title (string-ascii 100))
  (price uint)
  (gallery-commission-percent uint))
  (let
    (
      (consignment-id (var-get consignment-nonce))
    )
    ;; Validations
    (asserts! (> price u0) err-invalid-price)
    (asserts! (<= gallery-commission-percent u100) err-invalid-commission)

    ;; Create consignment
    (map-set consignments consignment-id {
      artist: tx-sender,
      gallery: gallery,
      buyer: none,
      artwork-title: artwork-title,
      price: price,
      gallery-commission-percent: gallery-commission-percent,
      artist-approved: true,  ;; Artist auto-approves on creation
      gallery-approved: false,
      buyer-approved: false,
      funds-held: u0,
      is-sold: false,
      is-completed: false
    })

    ;; Update tracking lists
    (add-to-artist-list tx-sender consignment-id)
    (add-to-gallery-list gallery consignment-id)

    ;; Increment nonce
    (var-set consignment-nonce (+ consignment-id u1))

    (ok consignment-id)
  )
)

;; Gallery approves the consignment
(define-public (gallery-approve (consignment-id uint))
  (let
    (
      (consignment (unwrap! (map-get? consignments consignment-id) err-not-found))
    )
    ;; Validations
    (asserts! (is-eq tx-sender (get gallery consignment)) err-unauthorized)
    (asserts! (not (get gallery-approved consignment)) err-already-approved)
    (asserts! (not (get is-sold consignment)) err-already-sold)

    ;; Update consignment
    (map-set consignments consignment-id
      (merge consignment { gallery-approved: true })
    )

    (ok true)
  )
)

;; Buyer initiates purchase by sending funds to escrow
(define-public (purchase-artwork (consignment-id uint))
  (let
    (
      (consignment (unwrap! (map-get? consignments consignment-id) err-not-found))
      (price (get price consignment))
    )
    ;; Validations
    (asserts! (get gallery-approved consignment) err-not-approved)
    (asserts! (not (get is-sold consignment)) err-already-sold)
    (asserts! (is-none (get buyer consignment)) err-already-sold)

    ;; Transfer funds to contract (escrow)
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))

    ;; Update consignment
    (map-set consignments consignment-id
      (merge consignment {
        buyer: (some tx-sender),
        buyer-approved: true,
        funds-held: price,
        is-sold: true
      })
    )

    (ok true)
  )
)

;; Artist confirms sale and triggers fund distribution
(define-public (artist-confirm-sale (consignment-id uint))
  (let
    (
      (consignment (unwrap! (map-get? consignments consignment-id) err-not-found))
      (price (get price consignment))
      (commission-percent (get gallery-commission-percent consignment))
      (gallery-payment (calculate-commission price commission-percent))
      (artist-payment (calculate-artist-payment price commission-percent))
    )
    ;; Validations
    (asserts! (is-eq tx-sender (get artist consignment)) err-unauthorized)
    (asserts! (get is-sold consignment) err-not-sold)
    (asserts! (not (get is-completed consignment)) err-already-sold)
    (asserts! (get artist-approved consignment) err-not-approved)
    (asserts! (get gallery-approved consignment) err-not-approved)
    (asserts! (get buyer-approved consignment) err-not-approved)

    ;; Distribute funds from escrow
    (try! (as-contract (stx-transfer? artist-payment tx-sender (get artist consignment))))
    (try! (as-contract (stx-transfer? gallery-payment tx-sender (get gallery consignment))))

    ;; Mark as completed
    (map-set consignments consignment-id
      (merge consignment { is-completed: true })
    )

    (ok true)
  )
)

;; Buyer can cancel before artist confirms (refund)
(define-public (cancel-purchase (consignment-id uint))
  (let
    (
      (consignment (unwrap! (map-get? consignments consignment-id) err-not-found))
      (buyer-principal (unwrap! (get buyer consignment) err-unauthorized))
      (refund-amount (get funds-held consignment))
    )
    ;; Validations
    (asserts! (is-eq tx-sender buyer-principal) err-unauthorized)
    (asserts! (get is-sold consignment) err-not-sold)
    (asserts! (not (get is-completed consignment)) err-already-sold)

    ;; Refund buyer
    (try! (as-contract (stx-transfer? refund-amount tx-sender buyer-principal)))

    ;; Reset consignment state
    (map-set consignments consignment-id
      (merge consignment {
        buyer: none,
        buyer-approved: false,
        funds-held: u0,
        is-sold: false
      })
    )

    (ok true)
  )
)

;; Update consignment price (only by artist before sale)
(define-public (update-price (consignment-id uint) (new-price uint))
  (let
    (
      (consignment (unwrap! (map-get? consignments consignment-id) err-not-found))
    )
    ;; Validations
    (asserts! (is-eq tx-sender (get artist consignment)) err-unauthorized)
    (asserts! (not (get is-sold consignment)) err-already-sold)
    (asserts! (> new-price u0) err-invalid-price)

    ;; Update price
    (map-set consignments consignment-id
      (merge consignment { price: new-price })
    )

    (ok true)
  )
)

;; read only functions

;; Get consignment details
(define-read-only (get-consignment (consignment-id uint))
  (map-get? consignments consignment-id)
)

;; Get consignments by artist
(define-read-only (get-artist-consignments (artist principal))
  (default-to (list) (map-get? artist-consignments artist))
)

;; Get consignments by gallery
(define-read-only (get-gallery-consignments (gallery principal))
  (default-to (list) (map-get? gallery-consignments gallery))
)

;; Get current consignment nonce (total count)
(define-read-only (get-consignment-count)
  (var-get consignment-nonce)
)

;; Check if all parties have approved
(define-read-only (is-fully-approved (consignment-id uint))
  (match (map-get? consignments consignment-id)
    consignment (and
      (get artist-approved consignment)
      (get gallery-approved consignment)
      (get buyer-approved consignment)
    )
    false
  )
)

;; Calculate projected payments
(define-read-only (get-payment-breakdown (consignment-id uint))
  (match (map-get? consignments consignment-id)
    consignment
      (let
        (
          (price (get price consignment))
          (commission-percent (get gallery-commission-percent consignment))
        )
        (ok {
          total-price: price,
          gallery-commission: (calculate-commission price commission-percent),
          artist-payment: (calculate-artist-payment price commission-percent)
        })
      )
    err-not-found
  )
)
