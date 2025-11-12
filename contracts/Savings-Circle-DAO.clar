(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-not-member (err u104))
(define-constant err-already-paid (err u105))
(define-constant err-round-not-active (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-circle-full (err u108))
(define-constant err-already-received (err u109))

(define-constant err-withdrawal-not-allowed (err u110))
(define-constant err-no-contributions (err u111))

(define-data-var emergency-penalty-percent uint u10)

(define-data-var next-circle-id uint u1)

(define-map circles
  { circle-id: uint }
  {
    name: (string-ascii 50),
    contribution-amount: uint,
    max-members: uint,
    current-members: uint,
    round-duration: uint,
    current-round: uint,
    total-rounds: uint,
    created-at: uint,
    active: bool
  }
)

(define-map circle-members
  { circle-id: uint, member: principal }
  {
    joined-at: uint,
    contributions-made: uint,
    has-received: bool,
    received-at: uint
  }
)

(define-map member-list
  { circle-id: uint, position: uint }
  { member: principal }
)

(define-map circle-balance
  { circle-id: uint }
  { balance: uint }
)

(define-map round-recipients
  { circle-id: uint, round: uint }
  { recipient: principal }
)

(define-public (create-circle (name (string-ascii 50)) (contribution-amount uint) (max-members uint) (round-duration uint))
  (let
    (
      (circle-id (var-get next-circle-id))
    )
    (asserts! (> contribution-amount u0) err-invalid-amount)
    (asserts! (and (>= max-members u2) (<= max-members u20)) err-invalid-amount)
    (asserts! (> round-duration u0) err-invalid-amount)
    
    (map-set circles
      { circle-id: circle-id }
      {
        name: name,
        contribution-amount: contribution-amount,
        max-members: max-members,
        current-members: u0,
        round-duration: round-duration,
        current-round: u1,
        total-rounds: max-members,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (map-set circle-balance { circle-id: circle-id } { balance: u0 })
    (var-set next-circle-id (+ circle-id u1))
    (ok circle-id)
  )
)

(define-public (join-circle (circle-id uint))
  (let
    (
      (circle (unwrap! (map-get? circles { circle-id: circle-id }) err-not-found))
      (current-members (get current-members circle))
    )
    (asserts! (get active circle) err-round-not-active)
    (asserts! (< current-members (get max-members circle)) err-circle-full)
    (asserts! (is-none (map-get? circle-members { circle-id: circle-id, member: tx-sender })) err-already-exists)
    
    (map-set circle-members
      { circle-id: circle-id, member: tx-sender }
      {
        joined-at: stacks-block-height,
        contributions-made: u0,
        has-received: false,
        received-at: u0
      }
    )
    
    (map-set member-list
      { circle-id: circle-id, position: current-members }
      { member: tx-sender }
    )
    
    (map-set circles
      { circle-id: circle-id }
      (merge circle { current-members: (+ current-members u1) })
    )
    
    (ok true)
  )
)

(define-public (contribute (circle-id uint))
  (let
    (
      (circle (unwrap! (map-get? circles { circle-id: circle-id }) err-not-found))
      (member-data (unwrap! (map-get? circle-members { circle-id: circle-id, member: tx-sender }) err-not-member))
      (circle-bal (unwrap! (map-get? circle-balance { circle-id: circle-id }) err-not-found))
      (contribution-amount (get contribution-amount circle))
    )
    (asserts! (get active circle) err-round-not-active)
    
    (try! (stx-transfer? contribution-amount tx-sender (as-contract tx-sender)))
    
    (map-set circle-members
      { circle-id: circle-id, member: tx-sender }
      (merge member-data { contributions-made: (+ (get contributions-made member-data) u1) })
    )
    
    (map-set circle-balance
      { circle-id: circle-id }
      { balance: (+ (get balance circle-bal) contribution-amount) }
    )
    
    (ok true)
  )
)

(define-public (distribute-round (circle-id uint) (recipient principal))
  (let
    (
      (circle (unwrap! (map-get? circles { circle-id: circle-id }) err-not-found))
      (member-data (unwrap! (map-get? circle-members { circle-id: circle-id, member: recipient }) err-not-member))
      (circle-bal (unwrap! (map-get? circle-balance { circle-id: circle-id }) err-not-found))
      (current-round (get current-round circle))
      (total-payout (* (get contribution-amount circle) (get current-members circle)))
    )
    (asserts! (get active circle) err-round-not-active)
    (asserts! (not (get has-received member-data)) err-already-received)
    (asserts! (>= (get balance circle-bal) total-payout) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? total-payout tx-sender recipient)))
    
    (map-set circle-members
      { circle-id: circle-id, member: recipient }
      (merge member-data { 
        has-received: true,
        received-at: stacks-block-height
      })
    )
    
    (map-set round-recipients
      { circle-id: circle-id, round: current-round }
      { recipient: recipient }
    )
    
    (map-set circle-balance
      { circle-id: circle-id }
      { balance: (- (get balance circle-bal) total-payout) }
    )
    
    (if (>= (+ current-round u1) (get total-rounds circle))
      (map-set circles
        { circle-id: circle-id }
        (merge circle { active: false })
      )
      (map-set circles
        { circle-id: circle-id }
        (merge circle { current-round: (+ current-round u1) })
      )
    )
    
    (ok true)
  )
)

(define-read-only (get-circle-info (circle-id uint))
  (map-get? circles { circle-id: circle-id })
)

(define-read-only (get-member-info (circle-id uint) (member principal))
  (map-get? circle-members { circle-id: circle-id, member: member })
)

(define-read-only (get-circle-balance (circle-id uint))
  (map-get? circle-balance { circle-id: circle-id })
)

(define-read-only (get-round-recipient (circle-id uint) (round uint))
  (map-get? round-recipients { circle-id: circle-id, round: round })
)

(define-read-only (is-member (circle-id uint) (member principal))
  (is-some (map-get? circle-members { circle-id: circle-id, member: member }))
)

(define-read-only (get-next-circle-id)
  (var-get next-circle-id)
)


(define-non-fungible-token membership-sbt uint)
(define-data-var next-sbt-id uint u1)

(define-map minted-sbt
  { circle-id: uint, member: principal }
  { token-id: uint, minted-at: uint }
)

(define-map token-metadata
  { token-id: uint }
  { circle-id: uint, member: principal }
)

(define-public (claim-membership-sbt (circle-id uint))
  (let
    (
      (circle (unwrap! (map-get? circles { circle-id: circle-id }) err-not-found))
      (member-data (unwrap! (map-get? circle-members { circle-id: circle-id, member: tx-sender }) err-not-member))
      (token-id (var-get next-sbt-id))
    )
    (asserts! (is-none (map-get? minted-sbt { circle-id: circle-id, member: tx-sender })) err-already-exists)
    
    (try! (nft-mint? membership-sbt token-id tx-sender))
    
    (map-set minted-sbt
      { circle-id: circle-id, member: tx-sender }
      { token-id: token-id, minted-at: stacks-block-height }
    )
    
    (map-set token-metadata
      { token-id: token-id }
      { circle-id: circle-id, member: tx-sender }
    )
    
    (var-set next-sbt-id (+ token-id u1))
    (ok token-id)
  )
)

(define-public (burn-membership-sbt (token-id uint))
  (let
    (
      (owner (unwrap! (nft-get-owner? membership-sbt token-id) err-not-found))
      (metadata (unwrap! (map-get? token-metadata { token-id: token-id }) err-not-found))
    )
    (asserts! (is-eq owner tx-sender) err-not-member)
    
    (try! (nft-burn? membership-sbt token-id tx-sender))
    
    (map-delete minted-sbt { circle-id: (get circle-id metadata), member: tx-sender })
    (map-delete token-metadata { token-id: token-id })
    
    (ok true)
  )
)

(define-read-only (get-member-sbt (circle-id uint) (member principal))
  (map-get? minted-sbt { circle-id: circle-id, member: member })
)

(define-read-only (get-sbt-metadata (token-id uint))
  (map-get? token-metadata { token-id: token-id })
)

(define-read-only (has-membership-badge (circle-id uint) (member principal))
  (is-some (map-get? minted-sbt { circle-id: circle-id, member: member }))
)

(define-read-only (get-next-sbt-id)
  (var-get next-sbt-id)
)

(define-map emergency-withdrawals
  { circle-id: uint, member: principal }
  { withdrawn-amount: uint, withdrawn-at: uint, penalty-paid: uint }
)

(define-public (emergency-withdraw (circle-id uint))
  (let
    (
      (circle (unwrap! (map-get? circles { circle-id: circle-id }) err-not-found))
      (member-data (unwrap! (map-get? circle-members { circle-id: circle-id, member: tx-sender }) err-not-member))
      (circle-bal (unwrap! (map-get? circle-balance { circle-id: circle-id }) err-not-found))
      (contributions-made (get contributions-made member-data))
      (contribution-amount (get contribution-amount circle))
      (total-contributed (* contributions-made contribution-amount))
      (penalty-rate (var-get emergency-penalty-percent))
      (penalty-amount (/ (* total-contributed penalty-rate) u100))
      (withdrawal-amount (- total-contributed penalty-amount))
    )
    (asserts! (> contributions-made u0) err-no-contributions)
    (asserts! (not (get has-received member-data)) err-withdrawal-not-allowed)
    (asserts! (is-none (map-get? emergency-withdrawals { circle-id: circle-id, member: tx-sender })) err-already-exists)
    (asserts! (>= (get balance circle-bal) total-contributed) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
    
    (map-set emergency-withdrawals
      { circle-id: circle-id, member: tx-sender }
      { 
        withdrawn-amount: withdrawal-amount,
        withdrawn-at: stacks-block-height,
        penalty-paid: penalty-amount
      }
    )
    
    (map-set circle-balance
      { circle-id: circle-id }
      { balance: (- (get balance circle-bal) withdrawal-amount) }
    )
    
    (map-set circle-members
      { circle-id: circle-id, member: tx-sender }
      (merge member-data { contributions-made: u0 })
    )
    
    (ok withdrawal-amount)
  )
)

(define-read-only (get-withdrawal-info (circle-id uint) (member principal))
  (map-get? emergency-withdrawals { circle-id: circle-id, member: member })
)

(define-read-only (calculate-withdrawal-amount (circle-id uint) (member principal))
  (let
    (
      (circle (unwrap! (map-get? circles { circle-id: circle-id }) err-not-found))
      (member-data (unwrap! (map-get? circle-members { circle-id: circle-id, member: member }) err-not-member))
      (contributions-made (get contributions-made member-data))
      (contribution-amount (get contribution-amount circle))
      (total-contributed (* contributions-made contribution-amount))
      (penalty-rate (var-get emergency-penalty-percent))
      (penalty-amount (/ (* total-contributed penalty-rate) u100))
    )
    (ok {
      total-contributed: total-contributed,
      penalty: penalty-amount,
      net-withdrawal: (- total-contributed penalty-amount)
    })
  )
)


(define-map member-reputation
  { member: principal }
  { 
    total-score: int,
    circles-participated: uint,
    contributions-count: uint,
    last-updated: uint
  }
)

(define-map reputation-history
  { member: principal, circle-id: uint }
  {
    score-change: int,
    final-score: int,
    reason: (string-ascii 30)
  }
)

(define-data-var reputation-contribution-reward int 5)
(define-data-var reputation-withdrawal-penalty int -25)
(define-data-var reputation-completion-bonus int 50)

(define-private (update-reputation (member principal) (score-delta int) (circle-id uint) (reason (string-ascii 30)))
  (let
    (
      (current-rep (default-to 
        { total-score: 0, circles-participated: u0, contributions-count: u0, last-updated: u0 }
        (map-get? member-reputation { member: member })
      ))
      (new-score (+ (get total-score current-rep) score-delta))
    )
    (map-set member-reputation
      { member: member }
      (merge current-rep { 
        total-score: new-score,
        last-updated: stacks-block-height
      })
    )
    (map-set reputation-history
      { member: member, circle-id: circle-id }
      { score-change: score-delta, final-score: new-score, reason: reason }
    )
    true
  )
)

(define-public (record-contribution-reputation (circle-id uint) (member principal))
  (begin
    (asserts! (is-member circle-id member) err-not-member)
    (update-reputation member (var-get reputation-contribution-reward) circle-id "contribution")
    (ok true)
  )
)

(define-public (record-withdrawal-reputation (circle-id uint) (member principal))
  (begin
    (asserts! (is-member circle-id member) err-not-member)
    (update-reputation member (var-get reputation-withdrawal-penalty) circle-id "emergency-withdrawal")
    (ok true)
  )
)

(define-public (record-circle-completion (circle-id uint) (member principal))
  (begin
    (asserts! (is-member circle-id member) err-not-member)
    (let
      (
        (current-rep (unwrap! (map-get? member-reputation { member: member }) err-not-found))
      )
      (update-reputation member (var-get reputation-completion-bonus) circle-id "circle-completed")
      (map-set member-reputation
        { member: member }
        (merge current-rep { circles-participated: (+ (get circles-participated current-rep) u1) })
      )
      (ok true)
    )
  )
)

(define-read-only (get-reputation (member principal))
  (ok (default-to 
    { total-score: 0, circles-participated: u0, contributions-count: u0, last-updated: u0 }
    (map-get? member-reputation { member: member })
  ))
)

(define-read-only (get-reputation-history (member principal) (circle-id uint))
  (map-get? reputation-history { member: member, circle-id: circle-id })
)

(define-read-only (is-trustworthy (member principal) (threshold int))
  (let
    (
      (rep (default-to 
        { total-score: 0, circles-participated: u0, contributions-count: u0, last-updated: u0 }
        (map-get? member-reputation { member: member })
      ))
    )
    (>= (get total-score rep) threshold)
  )
)