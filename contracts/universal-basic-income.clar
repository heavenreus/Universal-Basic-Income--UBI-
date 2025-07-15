(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-payment-not-due (err u105))
(define-constant err-contract-paused (err u106))
(define-constant err-max-recipients-reached (err u107))

(define-data-var contract-paused bool false)
(define-data-var payment-amount uint u1000000)
(define-data-var payment-interval uint u2016)
(define-data-var max-recipients uint u10000)
(define-data-var total-recipients uint u0)
(define-data-var last-global-payment uint u0)

(define-map recipients 
  principal 
  {
    registered-at: uint,
    last-payment: uint,
    total-received: uint,
    active: bool
  })

(define-map payment-history
  {recipient: principal, payment-id: uint}
  {
    amount: uint,
    timestamp: uint,
    stacks-block-height: uint
  })

(define-data-var next-payment-id uint u1)

(define-fungible-token ubi-token)

(define-read-only (get-contract-info)
  {
    owner: contract-owner,
    paused: (var-get contract-paused),
    payment-amount: (var-get payment-amount),
    payment-interval: (var-get payment-interval),
    max-recipients: (var-get max-recipients),
    total-recipients: (var-get total-recipients),
    last-global-payment: (var-get last-global-payment),
    current-block: stacks-block-height
  })

(define-read-only (get-recipient-info (recipient principal))
  (map-get? recipients recipient))

(define-read-only (get-payment-history (recipient principal) (payment-id uint))
  (map-get? payment-history {recipient: recipient, payment-id: payment-id}))

(define-read-only (is-payment-due (recipient principal))
  (match (map-get? recipients recipient)
    recipient-data
    (let ((last-payment (get last-payment recipient-data))
          (current-block stacks-block-height)
          (interval (var-get payment-interval)))
      (>= (- current-block last-payment) interval))
    false))

(define-read-only (get-next-payment-block (recipient principal))
  (match (map-get? recipients recipient)
    recipient-data
    (let ((last-payment (get last-payment recipient-data))
          (interval (var-get payment-interval)))
      (some (+ last-payment interval)))
    none))

(define-read-only (calculate-total-supply)
  (let ((recipients-count (var-get total-recipients))
        (payment-amt (var-get payment-amount)))
    (* recipients-count payment-amt)))

(define-public (register-recipient)
  (let ((sender tx-sender)
        (current-recipients (var-get total-recipients))
        (max-allowed (var-get max-recipients)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? recipients sender)) err-already-registered)
    (asserts! (< current-recipients max-allowed) err-max-recipients-reached)
    
    (map-set recipients sender {
      registered-at: stacks-block-height,
      last-payment: u0,
      total-received: u0,
      active: true
    })
    
    (var-set total-recipients (+ current-recipients u1))
    (ok true)))

(define-public (claim-payment)
  (let ((sender tx-sender)
        (payment-amt (var-get payment-amount))
        (payment-id (var-get next-payment-id)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> payment-amt u0) err-invalid-amount)
    
    (match (map-get? recipients sender)
      recipient-data
      (let ((is-active (get active recipient-data))
            (last-payment (get last-payment recipient-data))
            (total-received (get total-received recipient-data)))
        (asserts! is-active err-not-registered)
        (asserts! (is-payment-due sender) err-payment-not-due)
        
        (try! (ft-mint? ubi-token payment-amt sender))
        
        (map-set recipients sender {
          registered-at: (get registered-at recipient-data),
          last-payment: stacks-block-height,
          total-received: (+ total-received payment-amt),
          active: true
        })
        
        (map-set payment-history {recipient: sender, payment-id: payment-id} {
          amount: payment-amt,
          timestamp: stacks-block-height,
          stacks-block-height: stacks-block-height
        })
        
        (var-set next-payment-id (+ payment-id u1))
        (var-set last-global-payment stacks-block-height)
        (ok payment-amt))
      err-not-registered)))

(define-public (batch-distribute (recipients-list (list 100 principal)))
  (let ((payment-amt (var-get payment-amount)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> payment-amt u0) err-invalid-amount)
    
    (fold distribute-to-recipient recipients-list (ok u0))))

(define-private (distribute-to-recipient (recipient principal) (previous-result (response uint uint)))
  (match previous-result
    success-value
    (match (map-get? recipients recipient)
      recipient-data
      (let ((is-active (get active recipient-data))
            (payment-amt (var-get payment-amount))
            (payment-id (var-get next-payment-id))
            (total-received (get total-received recipient-data)))
        (if (and is-active (is-payment-due recipient))
          (begin
            (try! (ft-mint? ubi-token payment-amt recipient))
            
            (map-set recipients recipient {
              registered-at: (get registered-at recipient-data),
              last-payment: stacks-block-height,
              total-received: (+ total-received payment-amt),
              active: true
            })
            
            (map-set payment-history {recipient: recipient, payment-id: payment-id} {
              amount: payment-amt,
              timestamp: stacks-block-height,
              stacks-block-height: stacks-block-height
            })
            
            (var-set next-payment-id (+ payment-id u1))
            (ok (+ success-value payment-amt)))
          (ok success-value)))
      (ok success-value))
    error-value
    (err error-value)))

(define-public (deactivate-recipient (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (match (map-get? recipients recipient)
      recipient-data
      (begin
        (map-set recipients recipient {
          registered-at: (get registered-at recipient-data),
          last-payment: (get last-payment recipient-data),
          total-received: (get total-received recipient-data),
          active: false
        })
        (ok true))
      err-not-registered)))

(define-public (reactivate-recipient (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (match (map-get? recipients recipient)
      recipient-data
      (begin
        (map-set recipients recipient {
          registered-at: (get registered-at recipient-data),
          last-payment: (get last-payment recipient-data),
          total-received: (get total-received recipient-data),
          active: true
        })
        (ok true))
      err-not-registered)))

(define-public (set-payment-amount (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-amount u0) err-invalid-amount)
    (var-set payment-amount new-amount)
    (ok true)))

(define-public (set-payment-interval (new-interval uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-interval u0) err-invalid-amount)
    (var-set payment-interval new-interval)
    (ok true)))

(define-public (set-max-recipients (new-max uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-max u0) err-invalid-amount)
    (var-set max-recipients new-max)
    (ok true)))

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)))

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)))

(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-mint? ubi-token amount recipient))
    (ok true)))

(define-read-only (get-balance (account principal))
  (ft-get-balance ubi-token account))

(define-read-only (get-total-supply)
  (ft-get-supply ubi-token))

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) err-owner-only)
    (ft-transfer? ubi-token amount sender recipient)))
