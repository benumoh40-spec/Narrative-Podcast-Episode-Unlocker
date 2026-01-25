
(define-non-fungible-token podcast-episode uint)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-episode-locked (err u105))
(define-constant err-invalid-milestone (err u106))
(define-constant err-referral-not-found (err u107))
(define-constant err-bundle-not-found (err u108))
(define-constant err-invalid-bundle (err u109))
(define-constant err-bundle-already-purchased (err u110))
(define-constant err-invalid-rating (err u112))
(define-constant err-invalid-tip (err u113))
(define-constant err-self-tip (err u114))

(define-data-var next-episode-id uint u1)
(define-data-var total-episodes uint u0)
(define-data-var referral-bonus-percentage uint u10)
(define-data-var base-unlock-fee uint u1000000)
(define-data-var next-bundle-id uint u1)
(define-data-var total-bundles uint u0)
(define-data-var min-tip-amount uint u100000)

(define-map episodes uint {
  title: (string-ascii 100),
  description: (string-ascii 500),
  unlock-milestone: uint,
  unlock-fee: uint,
  total-unlocked: uint,
  creator: principal,
  created-at: uint,
  is-active: bool
})

(define-map user-milestones principal {
  total-episodes-unlocked: uint,
  total-referrals: uint,
  total-rewards-earned: uint,
  last-activity: uint,
  streak-days: uint
})

(define-map episode-ownership {episode-id: uint, owner: principal} bool)

(define-map referral-codes (string-ascii 20) principal)
(define-map user-referral-code principal (string-ascii 20))
(define-map referrals {referrer: principal, referred: principal} uint)

(define-map milestone-rewards uint uint)

(define-map episode-ratings {episode-id: uint, user: principal} uint)

(define-map episode-rating-stats uint {
  total-score: uint,
  rating-count: uint
})

(define-map episode-bundles uint {
  title: (string-ascii 100),
  description: (string-ascii 300),
  episode-ids: (list 10 uint),
  bundle-price: uint,
  discount-percentage: uint,
  creator: principal,
  created-at: uint,
  total-purchased: uint,
  is-active: bool
})

(define-map bundle-ownership {bundle-id: uint, owner: principal} bool)

(define-map episode-tips uint {
  total-tips: uint,
  tip-count: uint
})

(define-map user-tips-given principal {
  total-amount: uint,
  tip-count: uint
})

(define-map creator-tips-received principal {
  total-amount: uint,
  tip-count: uint
})

(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (calculate-milestone-bonus (user-milestone uint))
  (if (>= user-milestone u50)
    u500000
    (if (>= user-milestone u25)
      u250000
      (if (>= user-milestone u10)
        u100000
        (if (>= user-milestone u5)
          u50000
          u0
        )
      )
    )
  )
)

(define-private (get-user-milestone (user principal))
  (default-to 
    {total-episodes-unlocked: u0, total-referrals: u0, total-rewards-earned: u0, last-activity: u0, streak-days: u0}
    (map-get? user-milestones user)
  )
)

(define-private (update-user-milestone (user principal) (episodes-unlocked uint))
  (let (
    (current-milestone (get-user-milestone user))
    (new-total (+ (get total-episodes-unlocked current-milestone) episodes-unlocked))
    (current-block stacks-block-height)
  )
    (map-set user-milestones user {
      total-episodes-unlocked: new-total,
      total-referrals: (get total-referrals current-milestone),
      total-rewards-earned: (get total-rewards-earned current-milestone),
      last-activity: current-block,
      streak-days: (get streak-days current-milestone)
    })
    new-total
  )
)

(define-private (process-referral-bonus (referrer principal) (amount uint))
  (let (
    (bonus (/ (* amount (var-get referral-bonus-percentage)) u100))
    (current-milestone (get-user-milestone referrer))
  )
    (if (> bonus u0)
      (begin
        (unwrap-panic (stx-transfer? bonus tx-sender referrer))
        (map-set user-milestones referrer {
          total-episodes-unlocked: (get total-episodes-unlocked current-milestone),
          total-referrals: (+ (get total-referrals current-milestone) u1),
          total-rewards-earned: (+ (get total-rewards-earned current-milestone) bonus),
          last-activity: (get last-activity current-milestone),
          streak-days: (get streak-days current-milestone)
        })
        true
      )
      false
    )
  )
)

(define-public (create-episode (title (string-ascii 100)) (description (string-ascii 500)) (unlock-milestone uint) (unlock-fee uint))
  (let (
    (episode-id (var-get next-episode-id))
    (current-block stacks-block-height)
  )
    (asserts! (is-owner) err-owner-only)
    (asserts! (> unlock-milestone u0) err-invalid-milestone)
    
    (map-set episodes episode-id {
      title: title,
      description: description,
      unlock-milestone: unlock-milestone,
      unlock-fee: unlock-fee,
      total-unlocked: u0,
      creator: tx-sender,
      created-at: current-block,
      is-active: true
    })
    
    (var-set next-episode-id (+ episode-id u1))
    (var-set total-episodes (+ (var-get total-episodes) u1))
    
    (ok episode-id)
  )
)

(define-public (unlock-episode (episode-id uint) (referral-code (optional (string-ascii 20))))
  (let (
    (episode (unwrap! (map-get? episodes episode-id) err-not-found))
    (user-milestone (get-user-milestone tx-sender))
    (required-milestone (get unlock-milestone episode))
    (unlock-fee (get unlock-fee episode))
    (current-episodes (get total-episodes-unlocked user-milestone))
  )
    (asserts! (get is-active episode) err-episode-locked)
    (asserts! (>= current-episodes required-milestone) err-insufficient-balance)
    (asserts! (is-none (map-get? episode-ownership {episode-id: episode-id, owner: tx-sender})) err-already-exists)
    
    (try! (stx-transfer? unlock-fee tx-sender (get creator episode)))
    
    (try! (nft-mint? podcast-episode episode-id tx-sender))
    (map-set episode-ownership {episode-id: episode-id, owner: tx-sender} true)
    
    (map-set episodes episode-id 
      (merge episode {total-unlocked: (+ (get total-unlocked episode) u1)})
    )
    
    (update-user-milestone tx-sender u1)
    
    (match referral-code
      code (match (map-get? referral-codes code)
        referrer (process-referral-bonus referrer unlock-fee)
        false
      )
      false
    )
    
    (ok episode-id)
  )
)

(define-public (rate-episode (episode-id uint) (score uint))
  (let (
    (episode (unwrap! (map-get? episodes episode-id) err-not-found))
    (ownership (default-to false (map-get? episode-ownership {episode-id: episode-id, owner: tx-sender})))
    (stats (default-to {total-score: u0, rating-count: u0} (map-get? episode-rating-stats episode-id)))
    (previous-rating (map-get? episode-ratings {episode-id: episode-id, user: tx-sender}))
  )
    (asserts! ownership err-unauthorized)
    (asserts! (and (>= score u1) (<= score u5)) err-invalid-rating)
    (let (
      (updated-total (match previous-rating
        old-rating (- (+ (get total-score stats) score) old-rating)
        (+ (get total-score stats) score)
      ))
      (updated-count (match previous-rating
        old-rating (get rating-count stats)
        (+ (get rating-count stats) u1)
      ))
    )
      (map-set episode-ratings {episode-id: episode-id, user: tx-sender} score)
      (map-set episode-rating-stats episode-id {total-score: updated-total, rating-count: updated-count})
      (ok {total-score: updated-total, rating-count: updated-count})
    )
  )
)

(define-public (create-referral-code (code (string-ascii 20)))
  (begin
    (asserts! (is-none (map-get? referral-codes code)) err-already-exists)
    (asserts! (is-none (map-get? user-referral-code tx-sender)) err-already-exists)
    
    (map-set referral-codes code tx-sender)
    (map-set user-referral-code tx-sender code)
    
    (ok code)
  )
)

(define-public (set-episode-status (episode-id uint) (is-active bool))
  (let (
    (episode (unwrap! (map-get? episodes episode-id) err-not-found))
  )
    (asserts! (is-owner) err-owner-only)
    
    (map-set episodes episode-id 
      (merge episode {is-active: is-active})
    )
    
    (ok true)
  )
)

(define-public (set-referral-bonus (percentage uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (<= percentage u50) (err u111))
    
    (var-set referral-bonus-percentage percentage)
    (ok percentage)
  )
)

(define-public (set-base-unlock-fee (fee uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    
    (var-set base-unlock-fee fee)
    (ok fee)
  )
)

(define-read-only (get-episode (episode-id uint))
  (map-get? episodes episode-id)
)

(define-read-only (get-episode-rating (episode-id uint))
  (match (map-get? episode-rating-stats episode-id)
    stats (ok {average: (/ (get total-score stats) (get rating-count stats)), count: (get rating-count stats)})
    (ok {average: u0, count: u0})
  )
)

(define-read-only (get-user-stats (user principal))
  (get-user-milestone user)
)

(define-read-only (get-episode-ownership (episode-id uint) (user principal))
  (default-to false (map-get? episode-ownership {episode-id: episode-id, owner: user}))
)

(define-read-only (get-referral-owner (code (string-ascii 20)))
  (map-get? referral-codes code)
)

(define-read-only (get-user-referral-code (user principal))
  (map-get? user-referral-code user)
)

(define-read-only (get-total-episodes)
  (var-get total-episodes)
)

(define-read-only (get-next-episode-id)
  (var-get next-episode-id)
)

(define-read-only (get-referral-bonus-percentage)
  (var-get referral-bonus-percentage)
)

(define-read-only (get-base-unlock-fee)
  (var-get base-unlock-fee)
)

(define-read-only (get-episode-bundle (bundle-id uint))
  (map-get? episode-bundles bundle-id)
)

(define-read-only (get-bundle-ownership (bundle-id uint) (user principal))
  (default-to false (map-get? bundle-ownership {bundle-id: bundle-id, owner: user}))
)

(define-read-only (get-total-bundles)
  (var-get total-bundles)
)

(define-read-only (get-next-bundle-id)
  (var-get next-bundle-id)
)

(define-read-only (calculate-bundle-savings (bundle-id uint))
  (let (
    (bundle (unwrap! (map-get? episode-bundles bundle-id) err-bundle-not-found))
    (episode-ids (get episode-ids bundle))
    (total-individual-price (calculate-bundle-total-price episode-ids))
    (bundle-price (get bundle-price bundle))
  )
    (ok (- total-individual-price bundle-price))
  )
)

(define-read-only (calculate-unlock-cost (user principal) (episode-id uint))
  (let (
    (episode (unwrap! (map-get? episodes episode-id) err-not-found))
    (user-milestone (get-user-milestone user))
    (milestone-bonus (calculate-milestone-bonus (get total-episodes-unlocked user-milestone)))
    (base-fee (get unlock-fee episode))
  )
    (ok (if (> base-fee milestone-bonus) (- base-fee milestone-bonus) u0))
  )
)

(define-read-only (get-last-token-id)
  (- (var-get next-episode-id) u1)
)

(define-read-only (get-token-uri (token-id uint))
  (ok none)
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? podcast-episode token-id))
)

(define-public (create-episode-bundle (title (string-ascii 100)) (description (string-ascii 300)) (episode-ids (list 10 uint)) (discount-percentage uint))
  (let (
    (bundle-id (var-get next-bundle-id))
    (current-block stacks-block-height)
    (total-price (calculate-bundle-total-price episode-ids))
    (discounted-price (- total-price (/ (* total-price discount-percentage) u100)))
  )
    (asserts! (is-owner) err-owner-only)
    (asserts! (> (len episode-ids) u1) err-invalid-bundle)
    (asserts! (<= discount-percentage u50) err-invalid-bundle)
    (asserts! (validate-episode-ids episode-ids) err-invalid-bundle)
    
    (map-set episode-bundles bundle-id {
      title: title,
      description: description,
      episode-ids: episode-ids,
      bundle-price: discounted-price,
      discount-percentage: discount-percentage,
      creator: tx-sender,
      created-at: current-block,
      total-purchased: u0,
      is-active: true
    })
    
    (var-set next-bundle-id (+ bundle-id u1))
    (var-set total-bundles (+ (var-get total-bundles) u1))
    
    (ok bundle-id)
  )
)

(define-public (purchase-episode-bundle (bundle-id uint) (referral-code (optional (string-ascii 20))))
  (let (
    (bundle (unwrap! (map-get? episode-bundles bundle-id) err-bundle-not-found))
    (bundle-price (get bundle-price bundle))
    (episode-ids (get episode-ids bundle))
    (user-milestone (get-user-milestone tx-sender))
    (episodes-count (len episode-ids))
  )
    (asserts! (get is-active bundle) err-bundle-not-found)
    (asserts! (is-none (map-get? bundle-ownership {bundle-id: bundle-id, owner: tx-sender})) err-bundle-already-purchased)
    
    (try! (stx-transfer? bundle-price tx-sender (get creator bundle)))
    
    (try! (purchase-bundle-episodes episode-ids))
    
    (map-set bundle-ownership {bundle-id: bundle-id, owner: tx-sender} true)
    
    (map-set episode-bundles bundle-id 
      (merge bundle {total-purchased: (+ (get total-purchased bundle) u1)})
    )
    
    (update-user-milestone tx-sender episodes-count)
    
    (match referral-code
      code (match (map-get? referral-codes code)
        referrer (process-referral-bonus referrer bundle-price)
        false
      )
      false
    )
    
    (ok bundle-id)
  )
)

(define-public (set-bundle-status (bundle-id uint) (is-active bool))
  (let (
    (bundle (unwrap! (map-get? episode-bundles bundle-id) err-bundle-not-found))
  )
    (asserts! (is-owner) err-owner-only)
    
    (map-set episode-bundles bundle-id 
      (merge bundle {is-active: is-active})
    )
    
    (ok true)
  )
)

(define-private (calculate-bundle-total-price (episode-ids (list 10 uint)))
  (fold calculate-episode-price episode-ids u0)
)

(define-private (calculate-episode-price (episode-id uint) (total uint))
  (match (map-get? episodes episode-id)
    episode (+ total (get unlock-fee episode))
    total
  )
)

(define-private (validate-episode-ids (episode-ids (list 10 uint)))
  (fold validate-single-episode episode-ids true)
)

(define-private (validate-single-episode (episode-id uint) (valid bool))
  (and valid (is-some (map-get? episodes episode-id)))
)

(define-private (purchase-bundle-episodes (episode-ids (list 10 uint)))
  (fold mint-bundle-episode episode-ids (ok true))
)

(define-private (mint-bundle-episode (episode-id uint) (result (response bool uint)))
  (match result
    success (begin
      (try! (nft-mint? podcast-episode episode-id tx-sender))
      (map-set episode-ownership {episode-id: episode-id, owner: tx-sender} true)
      (match (map-get? episodes episode-id)
        episode (map-set episodes episode-id 
          (merge episode {total-unlocked: (+ (get total-unlocked episode) u1)})
        )
        false
      )
      (ok true)
    )
    error (err error)
  )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (or (is-eq tx-sender sender) (is-eq contract-caller sender)) err-unauthorized)
    (nft-transfer? podcast-episode token-id sender recipient)
  )
)

(define-public (tip-episode (episode-id uint) (amount uint))
  (let (
    (episode (unwrap! (map-get? episodes episode-id) err-not-found))
    (creator (get creator episode))
    (current-tips (default-to {total-tips: u0, tip-count: u0} (map-get? episode-tips episode-id)))
    (user-tip-stats (default-to {total-amount: u0, tip-count: u0} (map-get? user-tips-given tx-sender)))
    (creator-tip-stats (default-to {total-amount: u0, tip-count: u0} (map-get? creator-tips-received creator)))
  )
    (asserts! (get is-active episode) err-episode-locked)
    (asserts! (>= amount (var-get min-tip-amount)) err-invalid-tip)
    (asserts! (not (is-eq tx-sender creator)) err-self-tip)
    
    (try! (stx-transfer? amount tx-sender creator))
    
    (map-set episode-tips episode-id {
      total-tips: (+ (get total-tips current-tips) amount),
      tip-count: (+ (get tip-count current-tips) u1)
    })
    
    (map-set user-tips-given tx-sender {
      total-amount: (+ (get total-amount user-tip-stats) amount),
      tip-count: (+ (get tip-count user-tip-stats) u1)
    })
    
    (map-set creator-tips-received creator {
      total-amount: (+ (get total-amount creator-tip-stats) amount),
      tip-count: (+ (get tip-count creator-tip-stats) u1)
    })
    
    (ok {episode-id: episode-id, amount: amount, creator: creator})
  )
)

(define-public (set-min-tip-amount (amount uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set min-tip-amount amount)
    (ok amount)
  )
)

(define-read-only (get-episode-tips (episode-id uint))
  (default-to {total-tips: u0, tip-count: u0} (map-get? episode-tips episode-id))
)

(define-read-only (get-user-tips-given (user principal))
  (default-to {total-amount: u0, tip-count: u0} (map-get? user-tips-given user))
)

(define-read-only (get-creator-tips-received (creator principal))
  (default-to {total-amount: u0, tip-count: u0} (map-get? creator-tips-received creator))
)

(define-read-only (get-min-tip-amount)
  (var-get min-tip-amount)
)
