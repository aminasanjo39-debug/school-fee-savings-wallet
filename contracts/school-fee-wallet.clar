;; School Fee Savings Wallet Smart Contract
;; A secure platform for parents to save cryptocurrency for their children's education with interest rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-locked (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-invalid-unlock-date (err u106))
(define-constant err-account-exists (err u107))
(define-constant err-contract-paused (err u108))
(define-constant err-invalid-period (err u109))
(define-constant err-transfer-failed (err u110))
(define-constant err-invalid-rate (err u111))

;; Data Variables
(define-data-var annual-interest-rate uint u500) ;; 5.00% (basis points)
(define-data-var minimum-lock-blocks uint u4320) ;; ~30 days in blocks
(define-data-var contract-paused bool false)
(define-data-var total-accounts uint u0)
(define-data-var total-locked-amount uint u0)
(define-data-var platform-fee-rate uint u100) ;; 1.00% (basis points)
(define-data-var collected-fees uint u0)

;; Data Maps
(define-map savings-accounts
  { parent: principal, account-id: uint }
  {
    student-name: (string-ascii 50),
    principal-amount: uint,
    creation-block: uint,
    unlock-block: uint,
    last-interest-claim: uint,
    total-interest-earned: uint,
    is-active: bool
  }
)

(define-map parent-account-count
  { parent: principal }
  { count: uint }
)

(define-map account-deposits
  { parent: principal, account-id: uint }
  { deposit-count: uint, total-deposited: uint }
)

;; Private Functions

(define-private (calculate-blocks-elapsed (start-block uint) (end-block uint))
  (if (> end-block start-block)
    (- end-block start-block)
    u0
  )
)

(define-private (calculate-interest-amount (principal-amt uint) (blocks-locked uint))
  (let
    (
      (rate (var-get annual-interest-rate))
      (blocks-per-year u52560) ;; Approximate blocks per year (365 days)
      (interest-calculation (/ (* (* principal-amt rate) blocks-locked) (* blocks-per-year u10000)))
    )
    interest-calculation
  )
)

(define-private (calculate-platform-fee (amount uint))
  (let
    (
      (fee-rate (var-get platform-fee-rate))
      (fee-amount (/ (* amount fee-rate) u10000))
    )
    fee-amount
  )
)

(define-private (get-account-count (parent principal))
  (default-to 
    { count: u0 }
    (map-get? parent-account-count { parent: parent })
  )
)

(define-private (increment-account-count (parent principal))
  (let
    (
      (current-count (get count (get-account-count parent)))
      (new-count (+ current-count u1))
    )
    (map-set parent-account-count
      { parent: parent }
      { count: new-count }
    )
    new-count
  )
)

(define-private (update-total-locked (amount uint) (is-addition bool))
  (let
    (
      (current-total (var-get total-locked-amount))
    )
    (if is-addition
      (var-set total-locked-amount (+ current-total amount))
      (var-set total-locked-amount (- current-total amount))
    )
    true
  )
)

;; Read-Only Functions

(define-read-only (get-account-details (parent principal) (account-id uint))
  (ok (map-get? savings-accounts { parent: parent, account-id: account-id }))
)

(define-read-only (get-account-balance (parent principal) (account-id uint))
  (match (map-get? savings-accounts { parent: parent, account-id: account-id })
    account (ok (get principal-amount account))
    err-not-found
  )
)

(define-read-only (get-interest-earned (parent principal) (account-id uint))
  (match (map-get? savings-accounts { parent: parent, account-id: account-id })
    account
      (ok (get total-interest-earned account))
    err-not-found
  )
)

(define-read-only (calculate-estimated-interest (principal-amt uint) (lock-duration-blocks uint))
  (ok (calculate-interest-amount principal-amt lock-duration-blocks))
)

(define-read-only (get-total-locked-funds)
  (ok (var-get total-locked-amount))
)

(define-read-only (get-total-accounts)
  (ok (var-get total-accounts))
)

(define-read-only (get-parent-account-count (parent principal))
  (ok (get count (get-account-count parent)))
)

(define-read-only (get-current-interest-rate)
  (ok (var-get annual-interest-rate))
)

(define-read-only (get-minimum-lock-period)
  (ok (var-get minimum-lock-blocks))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-collected-fees)
  (ok (var-get collected-fees))
)

(define-read-only (get-unlock-block (parent principal) (account-id uint))
  (match (map-get? savings-accounts { parent: parent, account-id: account-id })
    account
      (ok (get unlock-block account))
    err-not-found
  )
)

(define-read-only (get-account-deposit-stats (parent principal) (account-id uint))
  (ok (map-get? account-deposits { parent: parent, account-id: account-id }))
)

;; Public Functions

(define-public (create-savings-account (student-name (string-ascii 50)) (unlock-block uint) (initial-deposit uint))
  (let
    (
      (parent tx-sender)
      (account-id (increment-account-count parent))
      (min-lock (var-get minimum-lock-blocks))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> initial-deposit u0) err-invalid-amount)
    (asserts! (> unlock-block min-lock) err-invalid-period)
    
    (match (stx-transfer? initial-deposit parent (as-contract tx-sender))
      success
        (begin
          (map-set savings-accounts
            { parent: parent, account-id: account-id }
            {
              student-name: student-name,
              principal-amount: initial-deposit,
              creation-block: burn-block-height,
              unlock-block: unlock-block,
              last-interest-claim: burn-block-height,
              total-interest-earned: u0,
              is-active: true
            }
          )
          (map-set account-deposits
            { parent: parent, account-id: account-id }
            { deposit-count: u1, total-deposited: initial-deposit }
          )
          (var-set total-accounts (+ (var-get total-accounts) u1))
          (update-total-locked initial-deposit true)
          (ok account-id)
        )
      error err-transfer-failed
    )
  )
)

(define-public (deposit-funds (account-id uint) (amount uint))
  (let
    (
      (parent tx-sender)
      (account (unwrap! (map-get? savings-accounts { parent: parent, account-id: account-id }) err-not-found))
      (current-principal (get principal-amount account))
      (new-principal (+ current-principal amount))
      (deposit-stats (default-to { deposit-count: u0, total-deposited: u0 } 
                      (map-get? account-deposits { parent: parent, account-id: account-id })))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active account) err-not-found)
    
    (match (stx-transfer? amount parent (as-contract tx-sender))
      success
        (begin
          (map-set savings-accounts
            { parent: parent, account-id: account-id }
            (merge account { principal-amount: new-principal })
          )
          (map-set account-deposits
            { parent: parent, account-id: account-id }
            {
              deposit-count: (+ (get deposit-count deposit-stats) u1),
              total-deposited: (+ (get total-deposited deposit-stats) amount)
            }
          )
          (update-total-locked amount true)
          (ok new-principal)
        )
      error err-transfer-failed
    )
  )
)

(define-public (withdraw-savings (account-id uint))
  (let
    (
      (parent tx-sender)
      (account (unwrap! (map-get? savings-accounts { parent: parent, account-id: account-id }) err-not-found))
      (unlock-block (get unlock-block account))
      (principal-amt (get principal-amount account))
      (blocks-locked (calculate-blocks-elapsed (get last-interest-claim account) burn-block-height))
      (new-interest (calculate-interest-amount principal-amt blocks-locked))
      (total-interest (+ (get total-interest-earned account) new-interest))
      (total-withdrawal (+ principal-amt total-interest))
      (platform-fee (calculate-platform-fee total-withdrawal))
      (net-withdrawal (- total-withdrawal platform-fee))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active account) err-not-found)
    (asserts! (>= burn-block-height unlock-block) err-locked)
    (asserts! (> principal-amt u0) err-insufficient-balance)
    
    (match (as-contract (stx-transfer? net-withdrawal tx-sender parent))
      success
        (begin
          (map-set savings-accounts
            { parent: parent, account-id: account-id }
            (merge account 
              {
                principal-amount: u0,
                last-interest-claim: burn-block-height,
                total-interest-earned: u0,
                is-active: false
              }
            )
          )
          (var-set collected-fees (+ (var-get collected-fees) platform-fee))
          (update-total-locked principal-amt false)
          (ok net-withdrawal)
        )
      error err-transfer-failed
    )
  )
)

(define-public (claim-interest (account-id uint))
  (let
    (
      (parent tx-sender)
      (account (unwrap! (map-get? savings-accounts { parent: parent, account-id: account-id }) err-not-found))
      (blocks-since-claim (calculate-blocks-elapsed (get last-interest-claim account) burn-block-height))
      (new-interest (calculate-interest-amount (get principal-amount account) blocks-since-claim))
      (accumulated-interest (+ (get total-interest-earned account) new-interest))
      (platform-fee (calculate-platform-fee accumulated-interest))
      (net-interest (- accumulated-interest platform-fee))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active account) err-not-found)
    (asserts! (> accumulated-interest u0) err-insufficient-balance)
    
    (match (as-contract (stx-transfer? net-interest tx-sender parent))
      success
        (begin
          (map-set savings-accounts
            { parent: parent, account-id: account-id }
            (merge account 
              {
                last-interest-claim: burn-block-height,
                total-interest-earned: u0
              }
            )
          )
          (var-set collected-fees (+ (var-get collected-fees) platform-fee))
          (ok net-interest)
        )
      error err-transfer-failed
    )
  )
)

(define-public (extend-lock-period (account-id uint) (new-unlock-block uint))
  (let
    (
      (parent tx-sender)
      (account (unwrap! (map-get? savings-accounts { parent: parent, account-id: account-id }) err-not-found))
      (current-unlock (get unlock-block account))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active account) err-not-found)
    (asserts! (> new-unlock-block current-unlock) err-invalid-unlock-date)
    (asserts! (> new-unlock-block burn-block-height) err-invalid-unlock-date)
    
    (map-set savings-accounts
      { parent: parent, account-id: account-id }
      (merge account { unlock-block: new-unlock-block })
    )
    (ok new-unlock-block)
  )
)

(define-public (emergency-withdraw (account-id uint))
  (let
    (
      (parent tx-sender)
      (account (unwrap! (map-get? savings-accounts { parent: parent, account-id: account-id }) err-not-found))
      (principal-amt (get principal-amount account))
      (emergency-penalty (/ principal-amt u10)) ;; 10% penalty
      (net-withdrawal (- principal-amt emergency-penalty))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active account) err-not-found)
    (asserts! (> principal-amt u0) err-insufficient-balance)
    (asserts! (< burn-block-height (get unlock-block account)) err-locked)
    
    (match (as-contract (stx-transfer? net-withdrawal tx-sender parent))
      success
        (begin
          (map-set savings-accounts
            { parent: parent, account-id: account-id }
            (merge account 
              {
                principal-amount: u0,
                is-active: false
              }
            )
          )
          (var-set collected-fees (+ (var-get collected-fees) emergency-penalty))
          (update-total-locked principal-amt false)
          (ok net-withdrawal)
        )
      error err-transfer-failed
    )
  )
)

;; Administrative Functions

(define-public (set-interest-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rate u2000) err-invalid-rate) ;; Max 20% annual rate
    (var-set annual-interest-rate new-rate)
    (ok new-rate)
  )
)

(define-public (set-minimum-lock-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-period)
    (var-set minimum-lock-blocks new-period)
    (ok new-period)
  )
)

(define-public (set-platform-fee-rate (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-rate u500) err-invalid-rate) ;; Max 5% fee
    (var-set platform-fee-rate new-fee-rate)
    (ok new-fee-rate)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (collect-fees)
  (let
    (
      (fees (var-get collected-fees))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> fees u0) err-insufficient-balance)
    
    (match (as-contract (stx-transfer? fees tx-sender contract-owner))
      success
        (begin
          (var-set collected-fees u0)
          (ok fees)
        )
      error err-transfer-failed
    )
  )
)

;; title: school-fee-wallet
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

