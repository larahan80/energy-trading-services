;; Commodity Platform for Energy Trading Services
;; Manages market access, risk management, portfolio optimization, and settlement

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-value (err u103))
(define-constant err-insufficient-margin (err u104))

(define-data-var trade-nonce uint u0)

(define-map traders
  { trader: principal }
  {
    verified: bool,
    margin-balance: uint,
    risk-limit: uint,
    trades-executed: uint
  }
)

(define-map trades
  { trade-id: uint }
  {
    trader: principal,
    commodity-type: (string-ascii 20),
    quantity: uint,
    price: uint,
    trade-type: (string-ascii 10),
    status: (string-ascii 15),
    risk-score: uint,
    executed-at: uint
  }
)

(define-map portfolio-positions
  { trader: principal, commodity: (string-ascii 20) }
  {
    total-quantity: uint,
    average-price: uint,
    unrealized-pnl: int,
    last-updated: uint
  }
)

(define-map settlements
  { trade-id: uint }
  {
    settled: bool,
    settlement-price: uint,
    settlement-date: uint,
    pnl: int
  }
)

(define-public (register-trader (initial-margin uint))
  (ok (map-set traders
    { trader: tx-sender }
    {
      verified: false,
      margin-balance: initial-margin,
      risk-limit: u0,
      trades-executed: u0
    }
  ))
)

(define-public (verify-trader (trader principal) (risk-limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (trader-data (unwrap! (map-get? traders { trader: trader }) err-not-found))
      )
      (ok (map-set traders
        { trader: trader }
        (merge trader-data { verified: true, risk-limit: risk-limit })
      ))
    )
  )
)

(define-public (execute-trade
  (commodity-type (string-ascii 20))
  (quantity uint)
  (price uint)
  (trade-type (string-ascii 10))
  (risk-score uint))
  (let
    (
      (trade-id (var-get trade-nonce))
      (trader-data (unwrap! (map-get? traders { trader: tx-sender }) err-not-found))
      (margin-required (* quantity price))
    )
    (asserts! (get verified trader-data) err-unauthorized)
    (asserts! (>= (get margin-balance trader-data) margin-required) err-insufficient-margin)
    (asserts! (<= risk-score (get risk-limit trader-data)) err-invalid-value)
    (asserts! (> quantity u0) err-invalid-value)
    (asserts! (> price u0) err-invalid-value)
    (map-set trades
      { trade-id: trade-id }
      {
        trader: tx-sender,
        commodity-type: commodity-type,
        quantity: quantity,
        price: price,
        trade-type: trade-type,
        status: "pending",
        risk-score: risk-score,
        executed-at: stacks-block-height
      }
    )
    (map-set traders
      { trader: tx-sender }
      (merge trader-data { trades-executed: (+ (get trades-executed trader-data) u1) })
    )
    (var-set trade-nonce (+ trade-id u1))
    (ok trade-id)
  )
)

(define-public (update-portfolio-position
  (commodity (string-ascii 20))
  (quantity uint)
  (price uint)
  (pnl int))
  (let
    (
      (trader-data (unwrap! (map-get? traders { trader: tx-sender }) err-not-found))
      (current-position (default-to
        { total-quantity: u0, average-price: u0, unrealized-pnl: 0, last-updated: u0 }
        (map-get? portfolio-positions { trader: tx-sender, commodity: commodity })
      ))
    )
    (asserts! (get verified trader-data) err-unauthorized)
    (ok (map-set portfolio-positions
      { trader: tx-sender, commodity: commodity }
      {
        total-quantity: (+ (get total-quantity current-position) quantity),
        average-price: price,
        unrealized-pnl: (+ (get unrealized-pnl current-position) pnl),
        last-updated: stacks-block-height
      }
    ))
  )
)

(define-public (settle-trade (trade-id uint) (settlement-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (trade (unwrap! (map-get? trades { trade-id: trade-id }) err-not-found))
        (pnl (- (to-int settlement-price) (to-int (get price trade))))
      )
      (map-set settlements
        { trade-id: trade-id }
        {
          settled: true,
          settlement-price: settlement-price,
          settlement-date: stacks-block-height,
          pnl: pnl
        }
      )
      (ok (map-set trades
        { trade-id: trade-id }
        (merge trade { status: "settled" })
      ))
    )
  )
)

(define-public (add-margin (amount uint))
  (let
    (
      (trader-data (unwrap! (map-get? traders { trader: tx-sender }) err-not-found))
    )
    (ok (map-set traders
      { trader: tx-sender }
      (merge trader-data { margin-balance: (+ (get margin-balance trader-data) amount) })
    ))
  )
)

(define-read-only (get-trader-info (trader principal))
  (ok (map-get? traders { trader: trader }))
)

(define-read-only (get-trade (trade-id uint))
  (ok (map-get? trades { trade-id: trade-id }))
)

(define-read-only (get-portfolio-position (trader principal) (commodity (string-ascii 20)))
  (ok (map-get? portfolio-positions { trader: trader, commodity: commodity }))
)

(define-read-only (get-settlement (trade-id uint))
  (ok (map-get? settlements { trade-id: trade-id }))
)
