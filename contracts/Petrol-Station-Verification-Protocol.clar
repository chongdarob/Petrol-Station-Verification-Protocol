(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_STATION_NOT_FOUND (err u101))
(define-constant ERR_PUMP_NOT_FOUND (err u102))
(define-constant ERR_INVALID_VOLUME (err u103))
(define-constant ERR_INVALID_PRICE (err u104))
(define-constant ERR_STATION_EXISTS (err u105))
(define-constant ERR_PUMP_EXISTS (err u106))
(define-constant ERR_INSUFFICIENT_SUBSIDY (err u107))
(define-constant ERR_FRAUD_DETECTED (err u108))
(define-constant ERR_STATION_SUSPENDED (err u109))

(define-data-var contract-owner principal tx-sender)
(define-data-var total-stations uint u0)
(define-data-var total-pumps uint u0)
(define-data-var total-transactions uint u0)
(define-data-var subsidy-pool uint u0)

(define-map stations
  { station-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    location: (string-ascii 100),
    license-number: (string-ascii 30),
    is-active: bool,
    registration-block: uint,
    total-volume-sold: uint,
    fraud-score: uint
  }
)

(define-map pumps
  { station-id: uint, pump-id: uint }
  {
    manufacturer: (string-ascii 30),
    model: (string-ascii 30),
    installation-date: uint,
    last-calibration: uint,
    is-operational: bool,
    total-dispensed: uint,
    maintenance-due: uint
  }
)

(define-map fuel-transactions
  { transaction-id: uint }
  {
    station-id: uint,
    pump-id: uint,
    customer: principal,
    fuel-type: (string-ascii 20),
    volume-liters: uint,
    price-per-liter: uint,
    total-amount: uint,
    subsidy-claimed: uint,
    timestamp: uint,
    stacks-block-height: uint,
    verification-hash: (buff 32)
  }
)

(define-map station-operators
  { operator: principal }
  { station-id: uint, permissions: uint }
)

(define-map daily-volumes
  { station-id: uint, date: uint }
  { total-volume: uint, transaction-count: uint }
)

(define-map subsidy-rates
  { fuel-type: (string-ascii 20) }
  { rate-per-liter: uint, max-daily-volume: uint }
)

(define-public (register-station (name (string-ascii 50)) (location (string-ascii 100)) (license-number (string-ascii 30)))
  (let
    (
      (station-id (+ (var-get total-stations) u1))
      (current-block u1)
    )
    (asserts! (is-none (map-get? stations { station-id: station-id })) ERR_STATION_EXISTS)
    (map-set stations
      { station-id: station-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        license-number: license-number,
        is-active: true,
        registration-block: current-block,
        total-volume-sold: u0,
        fraud-score: u0
      }
    )
    (map-set station-operators
      { operator: tx-sender }
      { station-id: station-id, permissions: u999 }
    )
    (var-set total-stations station-id)
    (ok station-id)
  )
)

(define-public (register-pump (station-id uint) (manufacturer (string-ascii 30)) (model (string-ascii 30)))
  (let
    (
      (station-data (unwrap! (map-get? stations { station-id: station-id }) ERR_STATION_NOT_FOUND))
      (pump-id (+ (var-get total-pumps) u1))
      (current-block u1)
    )
    (asserts! (is-eq (get owner station-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? pumps { station-id: station-id, pump-id: pump-id })) ERR_PUMP_EXISTS)
    (map-set pumps
      { station-id: station-id, pump-id: pump-id }
      {
        manufacturer: manufacturer,
        model: model,
        installation-date: current-block,
        last-calibration: current-block,
        is-operational: true,
        total-dispensed: u0,
        maintenance-due: (+ current-block u4320)
      }
    )
    (var-set total-pumps pump-id)
    (ok pump-id)
  )
)

(define-public (record-transaction 
  (station-id uint) 
  (pump-id uint) 
  (customer principal) 
  (fuel-type (string-ascii 20)) 
  (volume-liters uint) 
  (price-per-liter uint)
)
  (let
    (
      (station-data (unwrap! (map-get? stations { station-id: station-id }) ERR_STATION_NOT_FOUND))
      (pump-data (unwrap! (map-get? pumps { station-id: station-id, pump-id: pump-id }) ERR_PUMP_NOT_FOUND))
      (transaction-id (+ (var-get total-transactions) u1))
      (total-amount (* volume-liters price-per-liter))
      (current-block u1)
      (subsidy-rate (default-to { rate-per-liter: u0, max-daily-volume: u0 } 
                                 (map-get? subsidy-rates { fuel-type: fuel-type })))
      (subsidy-amount (* volume-liters (get rate-per-liter subsidy-rate)))
      (verification-hash (sha256 (concat
        (unwrap-panic (to-consensus-buff? station-id))
        (unwrap-panic (to-consensus-buff? volume-liters))
      )))
      (operator-data (unwrap! (map-get? station-operators { operator: tx-sender }) ERR_UNAUTHORIZED))
    )
    (asserts! (is-eq (get station-id operator-data) station-id) ERR_UNAUTHORIZED)
    (asserts! (get is-active station-data) ERR_STATION_SUSPENDED)
    (asserts! (get is-operational pump-data) ERR_PUMP_NOT_FOUND)
    (asserts! (> volume-liters u0) ERR_INVALID_VOLUME)
    (asserts! (> price-per-liter u0) ERR_INVALID_PRICE)
    (asserts! (<= subsidy-amount (var-get subsidy-pool)) ERR_INSUFFICIENT_SUBSIDY)
    
    (try! (perform-fraud-check station-id volume-liters))
    
    (map-set fuel-transactions
      { transaction-id: transaction-id }
      {
        station-id: station-id,
        pump-id: pump-id,
        customer: customer,
        fuel-type: fuel-type,
        volume-liters: volume-liters,
        price-per-liter: price-per-liter,
        total-amount: total-amount,
        subsidy-claimed: subsidy-amount,
        timestamp: current-block,
        stacks-block-height: current-block,
        verification-hash: verification-hash
      }
    )
    
    (map-set stations
      { station-id: station-id }
      (merge station-data { total-volume-sold: (+ (get total-volume-sold station-data) volume-liters) })
    )
    
    (map-set pumps
      { station-id: station-id, pump-id: pump-id }
      (merge pump-data { total-dispensed: (+ (get total-dispensed pump-data) volume-liters) })
    )
    
    (let
      (
        (today (/ current-block u144))
        (daily-data (default-to { total-volume: u0, transaction-count: u0 }
                                 (map-get? daily-volumes { station-id: station-id, date: today })))
      )
      (map-set daily-volumes
        { station-id: station-id, date: today }
        {
          total-volume: (+ (get total-volume daily-data) volume-liters),
          transaction-count: (+ (get transaction-count daily-data) u1)
        }
      )
    )
    
    (var-set total-transactions transaction-id)
    (var-set subsidy-pool (- (var-get subsidy-pool) subsidy-amount))
    (ok transaction-id)
  )
)

(define-private (perform-fraud-check (station-id uint) (volume-liters uint))
  (let
    (
      (station-data (unwrap! (map-get? stations { station-id: station-id }) ERR_STATION_NOT_FOUND))
      (current-fraud-score (get fraud-score station-data))
      (volume-threshold u10000)
      (fraud-increment (if (> volume-liters volume-threshold) u10 u0))
      (new-fraud-score (+ current-fraud-score fraud-increment))
    )
    (if (> new-fraud-score u100)
        (begin
          (map-set stations
            { station-id: station-id }
            (merge station-data { fraud-score: new-fraud-score, is-active: false })
          )
          ERR_FRAUD_DETECTED
        )
        (begin
          (map-set stations
            { station-id: station-id }
            (merge station-data { fraud-score: new-fraud-score })
          )
          (ok true)
        )
    )
  )
)

(define-public (set-subsidy-rate (fuel-type (string-ascii 20)) (rate-per-liter uint) (max-daily-volume uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (map-set subsidy-rates
      { fuel-type: fuel-type }
      { rate-per-liter: rate-per-liter, max-daily-volume: max-daily-volume }
    )
    (ok true)
  )
)

(define-public (add-subsidy-funds (amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (var-set subsidy-pool (+ (var-get subsidy-pool) amount))
    (ok (var-get subsidy-pool))
  )
)

(define-public (calibrate-pump (station-id uint) (pump-id uint))
  (let
    (
      (station-data (unwrap! (map-get? stations { station-id: station-id }) ERR_STATION_NOT_FOUND))
      (pump-data (unwrap! (map-get? pumps { station-id: station-id, pump-id: pump-id }) ERR_PUMP_NOT_FOUND))
      (current-block u1)
      (operator-data (unwrap! (map-get? station-operators { operator: tx-sender }) ERR_UNAUTHORIZED))
    )
    (asserts! (is-eq (get station-id operator-data) station-id) ERR_UNAUTHORIZED)
    (map-set pumps
      { station-id: station-id, pump-id: pump-id }
      (merge pump-data { 
        last-calibration: current-block,
        maintenance-due: (+ current-block u4320)
      })
    )
    (ok true)
  )
)

(define-public (suspend-station (station-id uint))
  (let
    (
      (station-data (unwrap! (map-get? stations { station-id: station-id }) ERR_STATION_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (map-set stations
      { station-id: station-id }
      (merge station-data { is-active: false })
    )
    (ok true)
  )
)

(define-public (reactivate-station (station-id uint))
  (let
    (
      (station-data (unwrap! (map-get? stations { station-id: station-id }) ERR_STATION_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (map-set stations
      { station-id: station-id }
      (merge station-data { is-active: true, fraud-score: u0 })
    )
    (ok true)
  )
)

(define-read-only (get-station-info (station-id uint))
  (map-get? stations { station-id: station-id })
)

(define-read-only (get-pump-info (station-id uint) (pump-id uint))
  (map-get? pumps { station-id: station-id, pump-id: pump-id })
)

(define-read-only (get-transaction-info (transaction-id uint))
  (map-get? fuel-transactions { transaction-id: transaction-id })
)

(define-read-only (get-daily-volume (station-id uint) (date uint))
  (map-get? daily-volumes { station-id: station-id, date: date })
)

(define-read-only (get-subsidy-rate (fuel-type (string-ascii 20)))
  (map-get? subsidy-rates { fuel-type: fuel-type })
)

(define-read-only (get-contract-stats)
  {
    total-stations: (var-get total-stations),
    total-pumps: (var-get total-pumps),
    total-transactions: (var-get total-transactions),
    subsidy-pool: (var-get subsidy-pool)
  }
)

(define-read-only (verify-transaction-hash (transaction-id uint) (expected-hash (buff 32)))
  (let
    (
      (transaction-data (unwrap! (map-get? fuel-transactions { transaction-id: transaction-id }) (err u404)))
    )
    (ok (is-eq (get verification-hash transaction-data) expected-hash))
  )
)

(define-read-only (get-station-fraud-score (station-id uint))
  (match (map-get? stations { station-id: station-id })
    station-data (ok (get fraud-score station-data))
    (err u404)
  )
)
