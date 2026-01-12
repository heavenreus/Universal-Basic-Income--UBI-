(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-payment-not-due (err u105))
(define-constant err-contract-paused (err u106))
(define-constant err-max-recipients-reached (err u107))
(define-constant err-no-stake-found (err u108))
(define-constant err-insufficient-stake (err u109))
(define-constant err-stake-not-mature (err u110))
(define-constant err-invalid-referral-code (err u111))
(define-constant err-self-referral (err u112))
(define-constant err-referral-limit-reached (err u113))
(define-constant err-referrer-not-active (err u114))
(define-constant err-goal-not-found (err u115))
(define-constant err-goal-locked (err u116))
(define-constant err-goal-already-exists (err u117))
(define-constant err-invalid-goal-id (err u118))

(define-data-var contract-paused bool false)
(define-data-var payment-amount uint u1000000)
(define-data-var payment-interval uint u2016)
(define-data-var max-recipients uint u10000)
(define-data-var total-recipients uint u0)
(define-data-var last-global-payment uint u0)
(define-data-var stake-yield-rate uint u500)
(define-data-var min-stake-duration uint u1008)
(define-data-var total-staked uint u0)
(define-data-var referral-bonus uint u100000)
(define-data-var max-referrals-per-user uint u10)
(define-data-var total-referrals uint u0)
(define-data-var next-goal-id uint u1)
(define-data-var total-savings-locked uint u0)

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

(define-map stakes
  principal
  {
    amount: uint,
    start-block: uint,
    last-claim: uint,
    total-yield: uint
  })

(define-map referrals
  principal
  {
    referrer: principal,
    referral-count: uint,
    total-bonus-earned: uint,
    referred-at: uint
  })

(define-map referral-stats
  principal
  {
    total-referred: uint,
    total-bonus-earned: uint,
    active-referrals: uint
  })

(define-map savings-goals
  {owner: principal, goal-id: uint}
  {
    target-amount: uint,
    current-amount: uint,
    unlock-block: uint,
    created-at: uint,
    completed: bool,
    name: (string-ascii 50)
  })

(define-map user-goal-count
  principal
  uint)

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

(define-read-only (get-stake-info (staker principal))
  (map-get? stakes staker))

(define-read-only (calculate-yield (staker principal))
  (match (map-get? stakes staker)
    stake-data
    (let ((staked-amount (get amount stake-data))
          (start-block (get start-block stake-data))
          (last-claim (get last-claim stake-data))
          (current-block stacks-block-height)
          (yield-rate (var-get stake-yield-rate))
          (blocks-since-claim (- current-block last-claim)))
      (if (> blocks-since-claim u0)
        (/ (* staked-amount yield-rate blocks-since-claim) u10000000)
        u0))
    u0))

(define-read-only (get-staking-stats)
  {
    total-staked: (var-get total-staked),
    yield-rate: (var-get stake-yield-rate),
    min-duration: (var-get min-stake-duration)
  })

(define-read-only (get-referral-info (user principal))
  (map-get? referrals user))

(define-read-only (get-referral-stats (referrer principal))
  (map-get? referral-stats referrer))

(define-read-only (get-referral-config)
  {
    referral-bonus: (var-get referral-bonus),
    max-referrals: (var-get max-referrals-per-user),
    total-referrals: (var-get total-referrals)
  })

(define-read-only (can-refer (referrer principal))
  (match (map-get? referral-stats referrer)
    stats
    (< (get total-referred stats) (var-get max-referrals-per-user))
    true))

(define-read-only (get-savings-goal (owner principal) (goal-id uint))
  (map-get? savings-goals {owner: owner, goal-id: goal-id}))

(define-read-only (get-user-goal-count (user principal))
  (default-to u0 (map-get? user-goal-count user)))

(define-read-only (is-goal-unlocked (owner principal) (goal-id uint))
  (match (map-get? savings-goals {owner: owner, goal-id: goal-id})
    goal-data
    (>= stacks-block-height (get unlock-block goal-data))
    false))

(define-read-only (get-goal-progress (owner principal) (goal-id uint))
  (match (map-get? savings-goals {owner: owner, goal-id: goal-id})
    goal-data
    (let ((current (get current-amount goal-data))
          (target (get target-amount goal-data)))
      (if (> target u0)
        (/ (* current u10000) target)
        u0))
    u0))

(define-read-only (get-savings-stats)
  {
    total-locked: (var-get total-savings-locked),
    next-goal-id: (var-get next-goal-id)
  })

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

(define-public (register-with-referral (referrer principal))
  (let ((sender tx-sender)
        (current-recipients (var-get total-recipients))
        (max-allowed (var-get max-recipients))
        (bonus-amount (var-get referral-bonus))
        (current-block stacks-block-height)
        (total-refs (var-get total-referrals)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? recipients sender)) err-already-registered)
    (asserts! (< current-recipients max-allowed) err-max-recipients-reached)
    (asserts! (not (is-eq sender referrer)) err-self-referral)
    
    (match (map-get? recipients referrer)
      referrer-data
      (let ((is-active (get active referrer-data)))
        (asserts! is-active err-referrer-not-active)
        (asserts! (can-refer referrer) err-referral-limit-reached)
        
        (map-set recipients sender {
          registered-at: current-block,
          last-payment: u0,
          total-received: u0,
          active: true
        })
        
        (map-set referrals sender {
          referrer: referrer,
          referral-count: u0,
          total-bonus-earned: u0,
          referred-at: current-block
        })
        
        (match (map-get? referral-stats referrer)
          existing-stats
          (map-set referral-stats referrer {
            total-referred: (+ (get total-referred existing-stats) u1),
            total-bonus-earned: (get total-bonus-earned existing-stats),
            active-referrals: (+ (get active-referrals existing-stats) u1)
          })
          (map-set referral-stats referrer {
            total-referred: u1,
            total-bonus-earned: u0,
            active-referrals: u1
          }))
        
        (try! (ft-mint? ubi-token bonus-amount referrer))
        (try! (ft-mint? ubi-token bonus-amount sender))
        
        (match (map-get? referral-stats referrer)
          stats
          (map-set referral-stats referrer {
            total-referred: (get total-referred stats),
            total-bonus-earned: (+ (get total-bonus-earned stats) bonus-amount),
            active-referrals: (get active-referrals stats)
          })
          true)
        
        (var-set total-recipients (+ current-recipients u1))
        (var-set total-referrals (+ total-refs u1))
        (ok true))
      err-invalid-referral-code)))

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

(define-public (stake-tokens (amount uint))
  (let ((sender tx-sender)
        (current-balance (ft-get-balance ubi-token sender))
        (current-block stacks-block-height)
        (current-total-staked (var-get total-staked)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-funds)
    
    (match (map-get? stakes sender)
      existing-stake
      (let ((current-amount (get amount existing-stake))
            (start-block (get start-block existing-stake))
            (last-claim (get last-claim existing-stake))
            (total-yield (get total-yield existing-stake)))
        (try! (ft-burn? ubi-token amount sender))
        (map-set stakes sender {
          amount: (+ current-amount amount),
          start-block: start-block,
          last-claim: last-claim,
          total-yield: total-yield
        })
        (var-set total-staked (+ current-total-staked amount))
        (ok true))
      (begin
        (try! (ft-burn? ubi-token amount sender))
        (map-set stakes sender {
          amount: amount,
          start-block: current-block,
          last-claim: current-block,
          total-yield: u0
        })
        (var-set total-staked (+ current-total-staked amount))
        (ok true)))))

(define-public (claim-staking-yield)
  (let ((sender tx-sender)
        (current-block stacks-block-height))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    
    (match (map-get? stakes sender)
      stake-data
      (let ((yield-amount (calculate-yield sender))
            (staked-amount (get amount stake-data))
            (start-block (get start-block stake-data))
            (total-yield (get total-yield stake-data)))
        (asserts! (> yield-amount u0) err-invalid-amount)
        
        (try! (ft-mint? ubi-token yield-amount sender))
        (map-set stakes sender {
          amount: staked-amount,
          start-block: start-block,
          last-claim: current-block,
          total-yield: (+ total-yield yield-amount)
        })
        (ok yield-amount))
      err-no-stake-found)))

(define-public (unstake-tokens (amount uint))
  (let ((sender tx-sender)
        (current-block stacks-block-height)
        (min-duration (var-get min-stake-duration))
        (current-total-staked (var-get total-staked)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    
    (match (map-get? stakes sender)
      stake-data
      (let ((staked-amount (get amount stake-data))
            (start-block (get start-block stake-data))
            (last-claim (get last-claim stake-data))
            (total-yield (get total-yield stake-data))
            (blocks-staked (- current-block start-block)))
        (asserts! (>= staked-amount amount) err-insufficient-stake)
        (asserts! (>= blocks-staked min-duration) err-stake-not-mature)
        
        (let ((yield-amount (calculate-yield sender)))
          (if (> yield-amount u0)
            (try! (ft-mint? ubi-token yield-amount sender))
            true)
          
          (try! (ft-mint? ubi-token amount sender))
          
          (if (is-eq staked-amount amount)
            (map-delete stakes sender)
            (map-set stakes sender {
              amount: (- staked-amount amount),
              start-block: start-block,
              last-claim: current-block,
              total-yield: (+ total-yield yield-amount)
            }))
          
          (var-set total-staked (- current-total-staked amount))
          (ok (+ amount yield-amount))))
      err-no-stake-found)))

(define-public (set-stake-yield-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-amount)
    (var-set stake-yield-rate new-rate)
    (ok true)))

(define-public (set-min-stake-duration (new-duration uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-duration u0) err-invalid-amount)
    (var-set min-stake-duration new-duration)
    (ok true)))

(define-public (set-referral-bonus (new-bonus uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-bonus u0) err-invalid-amount)
    (var-set referral-bonus new-bonus)
    (ok true)))

(define-public (set-max-referrals (new-max uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-max u0) err-invalid-amount)
    (var-set max-referrals-per-user new-max)
    (ok true)))

(define-public (create-savings-goal (target-amount uint) (unlock-duration uint) (goal-name (string-ascii 50)))
  (let ((sender tx-sender)
        (current-block stacks-block-height)
        (user-goals (get-user-goal-count sender))
        (goal-id (+ user-goals u1))
        (current-total-locked (var-get total-savings-locked)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> target-amount u0) err-invalid-amount)
    (asserts! (is-some (map-get? recipients sender)) err-not-registered)
    
    (map-set savings-goals {owner: sender, goal-id: goal-id} {
      target-amount: target-amount,
      current-amount: u0,
      unlock-block: (+ current-block unlock-duration),
      created-at: current-block,
      completed: false,
      name: goal-name
    })
    
    (map-set user-goal-count sender goal-id)
    (ok goal-id)))

(define-public (deposit-to-goal (goal-id uint) (amount uint))
  (let ((sender tx-sender)
        (current-balance (ft-get-balance ubi-token sender))
        (current-total-locked (var-get total-savings-locked)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-funds)
    
    (match (map-get? savings-goals {owner: sender, goal-id: goal-id})
      goal-data
      (let ((new-amount (+ (get current-amount goal-data) amount))
            (target (get target-amount goal-data))
            (is-completed (>= new-amount target)))
        (try! (ft-burn? ubi-token amount sender))
        
        (map-set savings-goals {owner: sender, goal-id: goal-id} {
          target-amount: (get target-amount goal-data),
          current-amount: new-amount,
          unlock-block: (get unlock-block goal-data),
          created-at: (get created-at goal-data),
          completed: is-completed,
          name: (get name goal-data)
        })
        
        (var-set total-savings-locked (+ current-total-locked amount))
        (ok new-amount))
      err-goal-not-found)))

(define-public (withdraw-from-goal (goal-id uint) (amount uint))
  (let ((sender tx-sender)
        (current-block stacks-block-height)
        (current-total-locked (var-get total-savings-locked)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    
    (match (map-get? savings-goals {owner: sender, goal-id: goal-id})
      goal-data
      (let ((current-amount (get current-amount goal-data))
            (unlock-block (get unlock-block goal-data)))
        (asserts! (>= current-amount amount) err-insufficient-funds)
        (asserts! (>= current-block unlock-block) err-goal-locked)
        
        (try! (ft-mint? ubi-token amount sender))
        
        (if (is-eq current-amount amount)
          (map-delete savings-goals {owner: sender, goal-id: goal-id})
          (map-set savings-goals {owner: sender, goal-id: goal-id} {
            target-amount: (get target-amount goal-data),
            current-amount: (- current-amount amount),
            unlock-block: unlock-block,
            created-at: (get created-at goal-data),
            completed: (get completed goal-data),
            name: (get name goal-data)
          }))
        
        (var-set total-savings-locked (- current-total-locked amount))
        (ok amount))
      err-goal-not-found)))

(define-public (delete-goal (goal-id uint))
  (let ((sender tx-sender)
        (current-total-locked (var-get total-savings-locked)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    
    (match (map-get? savings-goals {owner: sender, goal-id: goal-id})
      goal-data
      (let ((current-amount (get current-amount goal-data))
            (unlock-block (get unlock-block goal-data))
            (current-block stacks-block-height))
        (asserts! (>= current-block unlock-block) err-goal-locked)
        
        (if (> current-amount u0)
          (try! (ft-mint? ubi-token current-amount sender))
          true)
        
        (map-delete savings-goals {owner: sender, goal-id: goal-id})
        (var-set total-savings-locked (- current-total-locked current-amount))
        (ok true))
      err-goal-not-found)))

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) err-owner-only)
    (ft-transfer? ubi-token amount sender recipient)))

(define-constant err-not-operator (err u119))

(define-map operators
  principal
  bool)

(define-read-only (is-operator (who principal))
  (default-to false (map-get? operators who)))

(define-public (grant-operator (who principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set operators who true)
    (ok true)))

(define-public (revoke-operator (who principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete operators who)
    (ok true)))

(define-public (op-pause-contract)
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) (is-operator tx-sender)) err-not-operator)
    (var-set contract-paused true)
    (ok true)))

(define-public (op-unpause-contract)
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) (is-operator tx-sender)) err-not-operator)
    (var-set contract-paused false)
    (ok true)))

(define-public (op-set-payment-amount (new-amount uint))
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) (is-operator tx-sender)) err-not-operator)
    (asserts! (> new-amount u0) err-invalid-amount)
    (var-set payment-amount new-amount)
    (ok true)))

(define-public (op-set-payment-interval (new-interval uint))
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) (is-operator tx-sender)) err-not-operator)
    (asserts! (> new-interval u0) err-invalid-amount)
    (var-set payment-interval new-interval)
    (ok true)))

(define-public (op-set-max-recipients (new-max uint))
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) (is-operator tx-sender)) err-not-operator)
    (asserts! (> new-max u0) err-invalid-amount)
    (var-set max-recipients new-max)
    (ok true)))

(define-read-only (get-user-dashboard (user principal))
  (let (
    (recipient-data (map-get? recipients user))
    (stake-data (map-get? stakes user))
    (ref-stats (map-get? referral-stats user))
    (goal-count (get-user-goal-count user))
    (balance (ft-get-balance ubi-token user))
    (is-due (is-payment-due user))
    (next-block (get-next-payment-block user))
  )
  (match recipient-data
    data
    {
      registered: true,
      active: (get active data),
      last-payment: (get last-payment data),
      total-received: (get total-received data),
      is-due: is-due,
      next-block: next-block,
      balance: balance,
      stake: stake-data,
      yield-preview: (calculate-yield user),
      referrals: ref-stats,
      goals: goal-count
    }
    {
      registered: false,
      active: false,
      last-payment: u0,
      total-received: u0,
      is-due: false,
      next-block: none,
      balance: balance,
      stake: stake-data,
      yield-preview: (calculate-yield user),
      referrals: ref-stats,
      goals: goal-count
    })))
