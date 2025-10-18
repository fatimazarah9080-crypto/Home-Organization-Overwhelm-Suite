;; minimalism-inadequacy-comparison-tracker
;; Shows how much stuff you have versus those Instagram accounts with 3 perfectly placed items
;; This contract ruthlessly compares your possession count to minimalist influencer standards

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_OWNER (err u200))
(define-constant ERR_INVALID_CATEGORY (err u201))
(define-constant ERR_INVALID_COUNT (err u202))
(define-constant ERR_UNAUTHORIZED (err u203))
(define-constant ERR_COMPARISON_NOT_FOUND (err u204))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u205))

;; Minimalist benchmark standards (based on Instagram influencer perfection)
(define-constant EXTREME_MINIMALIST_THRESHOLD u10)  ;; 10 items total
(define-constant ASPIRATIONAL_MINIMALIST_THRESHOLD u50) ;; 50 items total
(define-constant WANNABE_MINIMALIST_THRESHOLD u100) ;; 100 items total
(define-constant REALITY_CHECK_FEE u500000) ;; 0.5 STX for brutal reality checks
(define-constant SHAME_MULTIPLIER u3)  ;; How much shame per excess item

;; Instagram influencer benchmarks
(define-constant PERFECT_WARDROBE_ITEMS u12) ;; "Capsule wardrobes" have 12 items
(define-constant PERFECT_KITCHEN_ITEMS u8)   ;; Minimalist kitchens have 8 essential items
(define-constant PERFECT_LIVING_ITEMS u3)    ;; Living rooms with 3 perfectly placed items
(define-constant PERFECT_BATHROOM_ITEMS u5)  ;; Bathroom essentials only
(define-constant PERFECT_BEDROOM_ITEMS u6)   ;; Peaceful bedroom minimums

;; data vars
(define-data-var total-users uint u0)
(define-data-var total-items-tracked uint u0)
(define-data-var global-shame-score uint u0)
(define-data-var comparison-count uint u0)

;; data maps
;; User possession inventory
(define-map user-inventory
  { user: principal }
  {
    wardrobe-items: uint,
    kitchen-items: uint,
    living-items: uint,
    bathroom-items: uint,
    bedroom-items: uint,
    miscellaneous-items: uint,
    total-items: uint,
    last-updated: uint,
    minimalist-score: uint,
    shame-level: uint
  }
)

;; Category-specific item tracking
(define-map category-items
  { user: principal, category: (string-ascii 20) }
  {
    item-count: uint,
    target-count: uint,
    excess-count: uint,
    adequacy-score: uint,
    last-audit: uint
  }
)

;; Comparison results for entertainment and self-flagellation
(define-map comparison-results
  { comparison-id: uint }
  {
    user: principal,
    influencer-benchmark: (string-ascii 30),
    user-total: uint,
    benchmark-total: uint,
    inadequacy-gap: uint,
    harsh-verdict: (string-ascii 200),
    shame-intensity: uint,
    timestamp: uint
  }
)

;; Progress tracking for long-term disappointment
(define-map progress-snapshots
  { user: principal, snapshot-id: uint }
  {
    total-items: uint,
    minimalist-score: uint,
    timestamp: uint,
    direction: (string-ascii 20), ;; "IMPROVING", "DECLINING", "STAGNANT"
    motivation-level: uint
  }
)

;; Influencer benchmark profiles
(define-map influencer-benchmarks
  { benchmark-name: (string-ascii 30) }
  {
    total-items: uint,
    wardrobe: uint,
    kitchen: uint,
    living: uint,
    bathroom: uint,
    bedroom: uint,
    perfectionism-factor: uint
  }
)

;; public functions

;; Initialize your shameful inventory
(define-public (initialize-inventory
  (wardrobe-items uint)
  (kitchen-items uint)
  (living-items uint)
  (bathroom-items uint)
  (bedroom-items uint)
  (miscellaneous-items uint)
)
  (let
    (
      (user tx-sender)
      (total-count (+ wardrobe-items (+ kitchen-items (+ living-items (+ bathroom-items (+ bedroom-items miscellaneous-items))))))
      (minimalist-score (calculate-minimalist-score total-count))
      (shame-level (calculate-shame-level total-count))
    )
    
    ;; Create inventory record
    (map-set user-inventory
      { user: user }
      {
        wardrobe-items: wardrobe-items,
        kitchen-items: kitchen-items,
        living-items: living-items,
        bathroom-items: bathroom-items,
        bedroom-items: bedroom-items,
        miscellaneous-items: miscellaneous-items,
        total-items: total-count,
        last-updated: stacks-block-height,
        minimalist-score: minimalist-score,
        shame-level: shame-level
      }
    )
    
    ;; Update global stats
    (var-set total-users (+ (var-get total-users) u1))
    (var-set total-items-tracked (+ (var-get total-items-tracked) total-count))
    (var-set global-shame-score (+ (var-get global-shame-score) shame-level))
    
    ;; Create category tracking
    (create-category-tracking user "wardrobe" wardrobe-items PERFECT_WARDROBE_ITEMS)
    (create-category-tracking user "kitchen" kitchen-items PERFECT_KITCHEN_ITEMS)
    (create-category-tracking user "living" living-items PERFECT_LIVING_ITEMS)
    (create-category-tracking user "bathroom" bathroom-items PERFECT_BATHROOM_ITEMS)
    (create-category-tracking user "bedroom" bedroom-items PERFECT_BEDROOM_ITEMS)
    
    (ok {
      total-items: total-count,
      minimalist-score: minimalist-score,
      shame-level: shame-level,
      reality-check: (generate-initial-reality-check total-count)
    })
  )
)

;; Update your inventory (usually gets worse)
(define-public (update-inventory
  (category (string-ascii 20))
  (new-count uint)
)
  (let
    (
      (user tx-sender)
      (current-inventory (unwrap! (map-get? user-inventory { user: user }) (err u206)))
    )
    
    (let
      (
        (updated-inventory (update-category-count current-inventory category new-count))
        (new-total (calculate-new-total updated-inventory))
        (new-minimalist-score (calculate-minimalist-score new-total))
        (new-shame-level (calculate-shame-level new-total))
      )
      
      ;; Update main inventory
      (map-set user-inventory
        { user: user }
        (merge updated-inventory {
          total-items: new-total,
          last-updated: stacks-block-height,
          minimalist-score: new-minimalist-score,
          shame-level: new-shame-level
        })
      )
      
      ;; Update category tracking
      (update-category-tracking user category new-count)
      
      (ok {
        new-total: new-total,
        change: (if (> new-total (get total-items current-inventory)) "WORSE" "BETTER"),
        shame-level: new-shame-level
      })
    )
  )
)

;; Get brutal comparison with influencer benchmarks
(define-public (compare-with-influencer (benchmark-name (string-ascii 30)))
  (let
    (
      (user tx-sender)
      (user-inv (unwrap! (map-get? user-inventory { user: user }) (err u207)))
      (benchmark (unwrap! (get-influencer-benchmark benchmark-name) (err u208)))
      (comparison-id (var-get comparison-count))
    )
    
    ;; Pay for the privilege of being judged
    (try! (stx-transfer? REALITY_CHECK_FEE tx-sender CONTRACT_OWNER))
    
    (let
      (
        (user-total (get total-items user-inv))
        (benchmark-total (get total-items benchmark))
        (inadequacy-gap (if (> user-total benchmark-total) (- user-total benchmark-total) u0))
        (shame-intensity (calculate-shame-intensity inadequacy-gap benchmark-total))
        (harsh-verdict (generate-harsh-verdict inadequacy-gap benchmark-name))
      )
      
      ;; Record the devastating comparison
      (map-set comparison-results
        { comparison-id: comparison-id }
        {
          user: user,
          influencer-benchmark: benchmark-name,
          user-total: user-total,
          benchmark-total: benchmark-total,
          inadequacy-gap: inadequacy-gap,
          harsh-verdict: harsh-verdict,
          shame-intensity: shame-intensity,
          timestamp: stacks-block-height
        }
      )
      
      (var-set comparison-count (+ comparison-id u1))
      
      (ok {
        verdict: harsh-verdict,
        your-items: user-total,
        their-items: benchmark-total,
        excess-shame: inadequacy-gap,
        intensity: shame-intensity
      })
    )
  )
)

;; Track your (lack of) progress
(define-public (take-progress-snapshot)
  (let
    (
      (user tx-sender)
      (current-inventory (unwrap! (map-get? user-inventory { user: user }) (err u209)))
      (snapshot-id (get-user-snapshot-count user))
    )
    
    (let
      (
        (direction (determine-progress-direction user (get total-items current-inventory)))
        (motivation-level (calculate-motivation-level (get total-items current-inventory)))
      )
      
      (map-set progress-snapshots
        { user: user, snapshot-id: snapshot-id }
        {
          total-items: (get total-items current-inventory),
          minimalist-score: (get minimalist-score current-inventory),
          timestamp: stacks-block-height,
          direction: direction,
          motivation-level: motivation-level
        }
      )
      
      (ok {
        snapshot-id: snapshot-id,
        direction: direction,
        motivation: motivation-level
      })
    )
  )
)

;; read only functions

;; Get your shameful inventory status
(define-read-only (get-user-shame-status (user principal))
  (match (map-get? user-inventory { user: user })
    inventory
    (let
      (
        (inadequacy-level (calculate-inadequacy-level (get total-items inventory)))
        (reality-check (generate-reality-check inventory))
      )
      (ok {
        inventory: inventory,
        inadequacy-level: inadequacy-level,
        reality-check: reality-check,
        global-position: (get-global-shame-ranking user)
      })
    )
    (err u210)
  )
)

;; Get category-specific shame
(define-read-only (get-category-inadequacy (user principal) (category (string-ascii 20)))
  (map-get? category-items { user: user, category: category })
)

;; Get comparison history for self-torture
(define-read-only (get-comparison-result (comparison-id uint))
  (map-get? comparison-results { comparison-id: comparison-id })
)

;; Get progress tracking (or lack thereof)
(define-read-only (get-progress-snapshot (user principal) (snapshot-id uint))
  (map-get? progress-snapshots { user: user, snapshot-id: snapshot-id })
)

;; Get influencer benchmark for comparison
(define-read-only (get-influencer-standard (benchmark-name (string-ascii 30)))
  (get-influencer-benchmark benchmark-name)
)

;; private functions

;; Calculate minimalist score (lower is "better")
(define-private (calculate-minimalist-score (total-items uint))
  (if (<= total-items EXTREME_MINIMALIST_THRESHOLD)
    u95  ;; Suspiciously minimalist
    (if (<= total-items ASPIRATIONAL_MINIMALIST_THRESHOLD)
      u70  ;; Decent attempt
      (if (<= total-items WANNABE_MINIMALIST_THRESHOLD)
        u40  ;; Trying but failing
        u10  ;; Hopeless accumulator
      )
    )
  )
)

;; Calculate shame level
(define-private (calculate-shame-level (total-items uint))
  (if (> total-items WANNABE_MINIMALIST_THRESHOLD)
    (* (- total-items WANNABE_MINIMALIST_THRESHOLD) SHAME_MULTIPLIER)
    u0
  )
)

;; Create category tracking
(define-private (create-category-tracking (user principal) (category (string-ascii 20)) (count uint) (target uint))
  (let
    (
      (excess (if (> count target) (- count target) u0))
      (adequacy-score (if (> target u0) (/ (* count u100) target) u100))
    )
    (map-set category-items
      { user: user, category: category }
      {
        item-count: count,
        target-count: target,
        excess-count: excess,
        adequacy-score: adequacy-score,
        last-audit: stacks-block-height
      }
    )
  )
)

;; Update category tracking
(define-private (update-category-tracking (user principal) (category (string-ascii 20)) (new-count uint))
  (let
    (
      (target (get-category-target category))
      (excess (if (> new-count target) (- new-count target) u0))
      (adequacy-score (if (> target u0) (/ (* new-count u100) target) u100))
    )
    (map-set category-items
      { user: user, category: category }
      {
        item-count: new-count,
        target-count: target,
        excess-count: excess,
        adequacy-score: adequacy-score,
        last-audit: stacks-block-height
      }
    )
  )
)

;; Get category target
(define-private (get-category-target (category (string-ascii 20)))
  (if (is-eq category "wardrobe") PERFECT_WARDROBE_ITEMS
    (if (is-eq category "kitchen") PERFECT_KITCHEN_ITEMS
      (if (is-eq category "living") PERFECT_LIVING_ITEMS
        (if (is-eq category "bathroom") PERFECT_BATHROOM_ITEMS
          (if (is-eq category "bedroom") PERFECT_BEDROOM_ITEMS
            u10  ;; default for miscellaneous
          )
        )
      )
    )
  )
)

;; Update category count in inventory
(define-private (update-category-count (inventory { wardrobe-items: uint, kitchen-items: uint, living-items: uint, bathroom-items: uint, bedroom-items: uint, miscellaneous-items: uint, total-items: uint, last-updated: uint, minimalist-score: uint, shame-level: uint }) (category (string-ascii 20)) (new-count uint))
  (if (is-eq category "wardrobe")
    (merge inventory { wardrobe-items: new-count })
    (if (is-eq category "kitchen")
      (merge inventory { kitchen-items: new-count })
      (if (is-eq category "living")
        (merge inventory { living-items: new-count })
        (if (is-eq category "bathroom")
          (merge inventory { bathroom-items: new-count })
          (if (is-eq category "bedroom")
            (merge inventory { bedroom-items: new-count })
            (merge inventory { miscellaneous-items: new-count })
          )
        )
      )
    )
  )
)

;; Calculate new total
(define-private (calculate-new-total (inventory { wardrobe-items: uint, kitchen-items: uint, living-items: uint, bathroom-items: uint, bedroom-items: uint, miscellaneous-items: uint, total-items: uint, last-updated: uint, minimalist-score: uint, shame-level: uint }))
  (+ (get wardrobe-items inventory)
     (+ (get kitchen-items inventory)
        (+ (get living-items inventory)
           (+ (get bathroom-items inventory)
              (+ (get bedroom-items inventory)
                 (get miscellaneous-items inventory))))))
)

;; Generate harsh verdict
(define-private (generate-harsh-verdict (inadequacy-gap uint) (benchmark-name (string-ascii 30)))
  (if (is-eq inadequacy-gap u0)
    "Congratulations, you've achieved influencer-level perfection. Suspicious."
    (if (<= inadequacy-gap u20)
      "Close to perfection, but still too much stuff. Try harder."
      (if (<= inadequacy-gap u50)
        "Moderately disappointing. You're not trying hard enough."
        "Completely hopeless. Your possessions own you, not the other way around."
      )
    )
  )
)

;; Calculate shame intensity
(define-private (calculate-shame-intensity (inadequacy-gap uint) (benchmark-total uint))
  (if (> benchmark-total u0)
    (/ (* inadequacy-gap u100) benchmark-total)
    u100
  )
)

;; Get influencer benchmark
(define-private (get-influencer-benchmark (benchmark-name (string-ascii 30)))
  (if (is-eq benchmark-name "EXTREME_MINIMALIST")
    (some { total-items: u10, wardrobe: u5, kitchen: u3, living: u1, bathroom: u2, bedroom: u2, perfectionism-factor: u10 })
    (if (is-eq benchmark-name "INSTAGRAM_PERFECT")
      (some { total-items: u34, wardrobe: PERFECT_WARDROBE_ITEMS, kitchen: PERFECT_KITCHEN_ITEMS, living: PERFECT_LIVING_ITEMS, bathroom: PERFECT_BATHROOM_ITEMS, bedroom: PERFECT_BEDROOM_ITEMS, perfectionism-factor: u8 })
      (if (is-eq benchmark-name "ASPIRATIONAL_MINIMALIST")
        (some { total-items: u50, wardrobe: u15, kitchen: u12, living: u8, bathroom: u7, bedroom: u8, perfectionism-factor: u6 })
        none
      )
    )
  )
)

;; Generate reality check
(define-private (generate-reality-check (inventory { wardrobe-items: uint, kitchen-items: uint, living-items: uint, bathroom-items: uint, bedroom-items: uint, miscellaneous-items: uint, total-items: uint, last-updated: uint, minimalist-score: uint, shame-level: uint }))
  (let
    (
      (total (get total-items inventory))
    )
    (if (> total u200)
      "You are a hoarder. Seek professional help immediately."
      (if (> total u100)
        "Your possessions have taken over your life. Time for drastic action."
        (if (> total u50)
          "Getting close to acceptable, but still room for improvement."
          "Admirably restrained. You might actually understand minimalism."
        )
      )
    )
  )
)

;; Calculate inadequacy level
(define-private (calculate-inadequacy-level (total-items uint))
  (if (> total-items u200) u10
    (if (> total-items u100) u7
      (if (> total-items u50) u4
        u1
      )
    )
  )
)

;; Get user snapshot count
(define-private (get-user-snapshot-count (user principal))
  ;; Simplified: return a default count since we don't have a counter map
  u1
)

;; Determine progress direction
(define-private (determine-progress-direction (user principal) (current-total uint))
  ;; Simplified: assume stagnant without historical data
  "STAGNANT"
)

;; Calculate motivation level
(define-private (calculate-motivation-level (total-items uint))
  (if (<= total-items u30) u9
    (if (<= total-items u60) u6
      (if (<= total-items u100) u3
        u1
      )
    )
  )
)

;; Generate initial reality check
(define-private (generate-initial-reality-check (total-items uint))
  (if (> total-items u150)
    "Welcome to your intervention. This is rock bottom."
    (if (> total-items u75)
      "Concerning levels of accumulation detected. Change required."
      "Acceptable starting point. Don't get worse."
    )
  )
)

;; Get global shame ranking (simplified)
(define-private (get-global-shame-ranking (user principal))
  ;; Simplified implementation
  u50
)

