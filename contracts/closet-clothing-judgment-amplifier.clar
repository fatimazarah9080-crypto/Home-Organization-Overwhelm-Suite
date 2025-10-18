;; closet-clothing-judgment-amplifier
;; Catalogs every optimistic purchase that represents the person you thought you'd become
;; This contract tracks clothing items with brutal honesty about your fashion delusions

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_OWNER (err u100))
(define-constant ERR_ITEM_NOT_FOUND (err u101))
(define-constant ERR_INVALID_USAGE (err u102))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u103))
(define-constant ERR_ITEM_EXISTS (err u104))
(define-constant ERR_UNAUTHORIZED (err u105))

;; Judgment thresholds
(define-constant DELUSIONAL_THRESHOLD u10) ;; Items with 0-10% usage rate
(define-constant OPTIMISTIC_THRESHOLD u30) ;; Items with 11-30% usage rate
(define-constant REALISTIC_THRESHOLD u70)  ;; Items with 31-70% usage rate
(define-constant JUDGMENT_FEE u1000000)    ;; 1 STX fee for judgment requests

;; data vars
(define-data-var next-item-id uint u1)
(define-data-var total-items uint u0)
(define-data-var total-wasted-money uint u0)
(define-data-var judgment-count uint u0)

;; data maps
;; Main clothing item registry
(define-map clothing-items
  { item-id: uint }
  {
    name: (string-ascii 50),
    category: (string-ascii 20),
    purchase-price: uint,
    purchase-date: uint,
    expected-uses: uint,
    actual-uses: uint,
    owner: principal,
    aspirational-level: uint,  ;; 1-10 scale of how much this represents who you wanted to be
    reality-check-score: uint, ;; Calculated harsh reality score
    last-used: (optional uint),
    disposal-date: (optional uint)
  }
)

;; User statistics for devastating comparisons
(define-map user-stats
  { user: principal }
  {
    total-items: uint,
    total-spent: uint,
    total-wasted: uint,
    average-delusion-score: uint,
    items-never-worn: uint,
    most-delusional-purchase: uint,
    reality-check-count: uint
  }
)

;; Category-based shame tracking
(define-map category-shame
  { category: (string-ascii 20) }
  {
    total-items: uint,
    total-wasted: uint,
    average-usage-rate: uint,
    shame-factor: uint
  }
)

;; Judgment history for entertainment
(define-map judgment-history
  { judgment-id: uint }
  {
    user: principal,
    item-id: uint,
    judgment-type: (string-ascii 20),
    harsh-feedback: (string-ascii 200),
    timestamp: uint,
    severity: uint
  }
)

;; public functions

;; Add a clothing item with your delusional expectations
(define-public (add-clothing-item
  (name (string-ascii 50))
  (category (string-ascii 20))
  (purchase-price uint)
  (expected-uses uint)
  (aspirational-level uint)
)
  (let
    (
      (item-id (var-get next-item-id))
      (current-user tx-sender)
    )
    (asserts! (> expected-uses u0) (err u106))
    (asserts! (<= aspirational-level u10) (err u107))
    (asserts! (> purchase-price u0) (err u108))
    
    ;; Create the item
    (map-set clothing-items
      { item-id: item-id }
      {
        name: name,
        category: category,
        purchase-price: purchase-price,
        purchase-date: stacks-block-height,
        expected-uses: expected-uses,
        actual-uses: u0,
        owner: current-user,
        aspirational-level: aspirational-level,
        reality-check-score: u0,
        last-used: none,
        disposal-date: none
      }
    )
    
    ;; Update counters
    (var-set next-item-id (+ item-id u1))
    (var-set total-items (+ (var-get total-items) u1))
    
    ;; Update user stats
    (update-user-stats current-user purchase-price u1)
    
    (ok item-id)
  )
)

;; Record usage (when you actually wear the thing)
(define-public (record-usage (item-id uint))
  (let
    (
      (item-data (unwrap! (map-get? clothing-items { item-id: item-id }) ERR_ITEM_NOT_FOUND))
      (current-user tx-sender)
    )
    (asserts! (is-eq (get owner item-data) current-user) ERR_UNAUTHORIZED)
    
    (map-set clothing-items
      { item-id: item-id }
      (merge item-data {
        actual-uses: (+ (get actual-uses item-data) u1),
        last-used: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

;; Get brutal judgment on your purchase decisions
(define-public (request-judgment (item-id uint))
  (let
    (
      (item-data (unwrap! (map-get? clothing-items { item-id: item-id }) ERR_ITEM_NOT_FOUND))
      (current-user tx-sender)
      (judgment-id (var-get judgment-count))
    )
    (asserts! (is-eq (get owner item-data) current-user) ERR_UNAUTHORIZED)
    
    ;; Pay the judgment fee (facing reality costs money)
    (try! (stx-transfer? JUDGMENT_FEE tx-sender CONTRACT_OWNER))
    
    (let
      (
        (usage-rate (calculate-usage-rate item-data))
        (judgment-result (generate-harsh-judgment item-data usage-rate))
      )
      
      ;; Record the judgment
      (map-set judgment-history
        { judgment-id: judgment-id }
        {
          user: current-user,
          item-id: item-id,
          judgment-type: (get judgment-type judgment-result),
          harsh-feedback: (get feedback judgment-result),
          timestamp: stacks-block-height,
          severity: (get severity judgment-result)
        }
      )
      
      ;; Update reality check score
      (map-set clothing-items
        { item-id: item-id }
        (merge item-data {
          reality-check-score: (get severity judgment-result)
        })
      )
      
      (var-set judgment-count (+ judgment-id u1))
      (ok judgment-result)
    )
  )
)

;; Dispose of item (admit defeat)
(define-public (dispose-item (item-id uint) (disposal-reason (string-ascii 100)))
  (let
    (
      (item-data (unwrap! (map-get? clothing-items { item-id: item-id }) ERR_ITEM_NOT_FOUND))
      (current-user tx-sender)
    )
    (asserts! (is-eq (get owner item-data) current-user) ERR_UNAUTHORIZED)
    (asserts! (is-none (get disposal-date item-data)) (err u109))
    
    ;; Calculate wasted money
    (let
      (
        (usage-rate (calculate-usage-rate item-data))
        (wasted-amount (if (< usage-rate u20) (get purchase-price item-data) u0))
      )
      
      ;; Mark as disposed
      (map-set clothing-items
        { item-id: item-id }
        (merge item-data {
          disposal-date: (some stacks-block-height)
        })
      )
      
      ;; Update waste tracking
      (if (> wasted-amount u0)
        (var-set total-wasted-money (+ (var-get total-wasted-money) wasted-amount))
        true
      )
      
      (ok { wasted-amount: wasted-amount, disposal-confirmed: true })
    )
  )
)

;; read only functions

;; Get item details with calculated shame metrics
(define-read-only (get-item-with-shame (item-id uint))
  (match (map-get? clothing-items { item-id: item-id })
    item-data
    (let
      (
        (usage-rate (calculate-usage-rate item-data))
        (waste-score (calculate-waste-score item-data))
        (delusion-gap (calculate-delusion-gap item-data))
      )
      (ok {
        item: item-data,
        usage-rate: usage-rate,
        waste-score: waste-score,
        delusion-gap: delusion-gap,
        shame-level: (get-shame-level usage-rate)
      })
    )
    ERR_ITEM_NOT_FOUND
  )
)

;; Get user's devastating statistics
(define-read-only (get-user-shame-report (user principal))
  (let
    (
      (stats (default-to 
        { total-items: u0, total-spent: u0, total-wasted: u0, average-delusion-score: u0, 
          items-never-worn: u0, most-delusional-purchase: u0, reality-check-count: u0 }
        (map-get? user-stats { user: user })
      ))
    )
    (ok {
      user-stats: stats,
      waste-percentage: (if (> (get total-spent stats) u0)
        (/ (* (get total-wasted stats) u100) (get total-spent stats))
        u0
      ),
      delusion-level: (get average-delusion-score stats),
      reality-check: (generate-user-reality-check stats)
    })
  )
)

;; Get category shame statistics
(define-read-only (get-category-shame (category (string-ascii 20)))
  (map-get? category-shame { category: category })
)

;; Get judgment history
(define-read-only (get-judgment-history (judgment-id uint))
  (map-get? judgment-history { judgment-id: judgment-id })
)

;; private functions

;; Calculate usage rate percentage
(define-private (calculate-usage-rate (item-data { name: (string-ascii 50), category: (string-ascii 20), purchase-price: uint, purchase-date: uint, expected-uses: uint, actual-uses: uint, owner: principal, aspirational-level: uint, reality-check-score: uint, last-used: (optional uint), disposal-date: (optional uint) }))
  (if (> (get expected-uses item-data) u0)
    (/ (* (get actual-uses item-data) u100) (get expected-uses item-data))
    u0
  )
)

;; Calculate waste score
(define-private (calculate-waste-score (item-data { name: (string-ascii 50), category: (string-ascii 20), purchase-price: uint, purchase-date: uint, expected-uses: uint, actual-uses: uint, owner: principal, aspirational-level: uint, reality-check-score: uint, last-used: (optional uint), disposal-date: (optional uint) }))
  (let
    (
      (usage-rate (calculate-usage-rate item-data))
    )
    (if (< usage-rate u20)
      (get purchase-price item-data)
      u0
    )
  )
)

;; Calculate delusion gap
(define-private (calculate-delusion-gap (item-data { name: (string-ascii 50), category: (string-ascii 20), purchase-price: uint, purchase-date: uint, expected-uses: uint, actual-uses: uint, owner: principal, aspirational-level: uint, reality-check-score: uint, last-used: (optional uint), disposal-date: (optional uint) }))
  (* (get aspirational-level item-data) (- u100 (calculate-usage-rate item-data)))
)

;; Generate harsh judgment
(define-private (generate-harsh-judgment 
  (item-data { name: (string-ascii 50), category: (string-ascii 20), purchase-price: uint, purchase-date: uint, expected-uses: uint, actual-uses: uint, owner: principal, aspirational-level: uint, reality-check-score: uint, last-used: (optional uint), disposal-date: (optional uint) })
  (usage-rate uint)
)
  (if (<= usage-rate DELUSIONAL_THRESHOLD)
    { judgment-type: "DELUSIONAL", 
      feedback: "Pure fantasy. This item represents someone you'll never be.", 
      severity: u10 }
    (if (<= usage-rate OPTIMISTIC_THRESHOLD)
      { judgment-type: "OPTIMISTIC", 
        feedback: "Nice try. Your aspirational self is disappointed.", 
        severity: u7 }
      (if (<= usage-rate REALISTIC_THRESHOLD)
        { judgment-type: "ADEQUATE", 
          feedback: "Mediocre but acceptable. You're learning.", 
          severity: u4 }
        { judgment-type: "PRACTICAL", 
          feedback: "Surprisingly wise purchase. Character development.", 
          severity: u1 }
      )
    )
  )
)

;; Get shame level
(define-private (get-shame-level (usage-rate uint))
  (if (<= usage-rate u10)
    "MAXIMUM_SHAME"
    (if (<= usage-rate u30)
      "HIGH_SHAME"
      (if (<= usage-rate u60)
        "MODERATE_SHAME"
        "ACCEPTABLE"
      )
    )
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (spent uint) (items uint))
  (let
    (
      (current-stats (default-to 
        { total-items: u0, total-spent: u0, total-wasted: u0, average-delusion-score: u0, 
          items-never-worn: u0, most-delusional-purchase: u0, reality-check-count: u0 }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      {
        total-items: (+ (get total-items current-stats) items),
        total-spent: (+ (get total-spent current-stats) spent),
        total-wasted: (get total-wasted current-stats),
        average-delusion-score: (get average-delusion-score current-stats),
        items-never-worn: (get items-never-worn current-stats),
        most-delusional-purchase: (if (> spent (get most-delusional-purchase current-stats)) spent (get most-delusional-purchase current-stats)),
        reality-check-count: (get reality-check-count current-stats)
      }
    )
  )
)

;; Generate user reality check
(define-private (generate-user-reality-check (stats { total-items: uint, total-spent: uint, total-wasted: uint, average-delusion-score: uint, items-never-worn: uint, most-delusional-purchase: uint, reality-check-count: uint }))
  (if (> (get total-items stats) u20)
    "You have a serious problem. Seek help."
    (if (> (get total-wasted stats) u1000000)
      "Your closet is a monument to poor decisions."
      "Room for improvement, but not hopeless."
    )
  )
)

