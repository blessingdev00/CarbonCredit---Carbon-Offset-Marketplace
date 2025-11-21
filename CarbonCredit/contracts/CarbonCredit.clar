;; CarbonCredit - Carbon Offset Marketplace
;; Track, trade, and retire carbon credits with transparent verification

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-credits (err u103))
(define-constant err-already-retired (err u104))
(define-constant err-not-verified (err u105))
(define-constant err-invalid-amount (err u106))

(define-data-var next-credit-batch-id uint u1)
(define-data-var next-project-id uint u1)
(define-data-var next-certificate-id uint u1)
(define-data-var total-credits-minted uint u0)
(define-data-var total-credits-retired uint u0)
(define-data-var total-carbon-offset uint u0) ;; in kg CO2

(define-map carbon-projects
  uint
  {
    developer: principal,
    name: (string-ascii 128),
    location: (string-ascii 128),
    project-type: (string-ascii 64),
    verification-standard: (string-ascii 64),
    total-credits-issued: uint,
    verified: bool,
    active: bool,
    created-at: uint
  }
)

(define-map credit-batches
  uint
  {
    project-id: uint,
    owner: principal,
    total-credits: uint,
    available-credits: uint,
    vintage-year: uint,
    price-per-credit: uint,
    co2-per-credit: uint,
    verification-hash: (string-ascii 64),
    retired: bool,
    created-at: uint
  }
)

(define-map credit-holdings
  {holder: principal, batch-id: uint}
  uint
)

(define-map retirement-certificates
  uint
  {
    batch-id: uint,
    retiree: principal,
    credits-retired: uint,
    co2-offset: uint,
    reason: (string-ascii 256),
    retired-at: uint
  }
)

(define-map company-footprints
  principal
  {
    total-emissions: uint,
    total-offset: uint,
    certificates: (list 20 uint),
    last-updated: uint
  }
)

(define-public (register-project
    (name (string-ascii 128))
    (location (string-ascii 128))
    (project-type (string-ascii 64))
    (verification-standard (string-ascii 64)))
  (let ((project-id (var-get next-project-id)))
    (map-set carbon-projects project-id {
      developer: tx-sender,
      name: name,
      location: location,
      project-type: project-type,
      verification-standard: verification-standard,
      total-credits-issued: u0,
      verified: false,
      active: true,
      created-at: block-height
    })

    (var-set next-project-id (+ project-id u1))

    (print {event: "project-registered", project-id: project-id, developer: tx-sender})
    (ok project-id)
  )
)

(define-public (verify-project (project-id uint))
  (let ((project (unwrap! (map-get? carbon-projects project-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get verified project)) err-already-retired)

    (map-set carbon-projects project-id (merge project {verified: true}))

    (print {event: "project-verified", project-id: project-id})
    (ok true)
  )
)

(define-public (mint-credits
    (project-id uint)
    (total-credits uint)
    (vintage-year uint)
    (price-per-credit uint)
    (co2-per-credit uint)
    (verification-hash (string-ascii 64)))
  (let (
    (project (unwrap! (map-get? carbon-projects project-id) err-not-found))
    (batch-id (var-get next-credit-batch-id))
  )
    (asserts! (is-eq (get developer project) tx-sender) err-unauthorized)
    (asserts! (get verified project) err-not-verified)
    (asserts! (get active project) err-unauthorized)
    (asserts! (> total-credits u0) err-invalid-amount)

    (map-set credit-batches batch-id {
      project-id: project-id,
      owner: tx-sender,
      total-credits: total-credits,
      available-credits: total-credits,
      vintage-year: vintage-year,
      price-per-credit: price-per-credit,
      co2-per-credit: co2-per-credit,
      verification-hash: verification-hash,
      retired: false,
      created-at: block-height
    })

    (map-set credit-holdings {holder: tx-sender, batch-id: batch-id} total-credits)

    (map-set carbon-projects project-id
      (merge project {total-credits-issued: (+ (get total-credits-issued project) total-credits)}))

    (var-set next-credit-batch-id (+ batch-id u1))
    (var-set total-credits-minted (+ (var-get total-credits-minted) total-credits))

    (print {event: "credits-minted", batch-id: batch-id, amount: total-credits})
    (ok batch-id)
  )
)

(define-public (transfer-credits (batch-id uint) (recipient principal) (amount uint))
  (let (
    (batch (unwrap! (map-get? credit-batches batch-id) err-not-found))
    (sender-balance (default-to u0 (map-get? credit-holdings {holder: tx-sender, batch-id: batch-id})))
    (recipient-balance (default-to u0 (map-get? credit-holdings {holder: recipient, batch-id: batch-id})))
  )
    (asserts! (not (get retired batch)) err-already-retired)
    (asserts! (>= sender-balance amount) err-insufficient-credits)

    (map-set credit-holdings {holder: tx-sender, batch-id: batch-id}
      (- sender-balance amount))

    (map-set credit-holdings {holder: recipient, batch-id: batch-id}
      (+ recipient-balance amount))

    (print {event: "credits-transferred", batch-id: batch-id, from: tx-sender, to: recipient, amount: amount})
    (ok true)
  )
)

(define-public (retire-credits (batch-id uint) (amount uint) (reason (string-ascii 256)))
  (let (
    (batch (unwrap! (map-get? credit-batches batch-id) err-not-found))
    (holder-balance (default-to u0 (map-get? credit-holdings {holder: tx-sender, batch-id: batch-id})))
    (certificate-id (var-get next-certificate-id))
    (co2-offset (* amount (get co2-per-credit batch)))
  )
    (asserts! (not (get retired batch)) err-already-retired)
    (asserts! (>= holder-balance amount) err-insufficient-credits)

    (map-set credit-holdings {holder: tx-sender, batch-id: batch-id}
      (- holder-balance amount))

    (map-set retirement-certificates certificate-id {
      batch-id: batch-id,
      retiree: tx-sender,
      credits-retired: amount,
      co2-offset: co2-offset,
      reason: reason,
      retired-at: block-height
    })

    (var-set next-certificate-id (+ certificate-id u1))
    (var-set total-credits-retired (+ (var-get total-credits-retired) amount))
    (var-set total-carbon-offset (+ (var-get total-carbon-offset) co2-offset))

    (let ((footprint (default-to
          {total-emissions: u0, total-offset: u0, certificates: (list), last-updated: u0}
          (map-get? company-footprints tx-sender))))
      (map-set company-footprints tx-sender
        (merge footprint {
          total-offset: (+ (get total-offset footprint) co2-offset),
          certificates: (unwrap-panic (as-max-len? (append (get certificates footprint) certificate-id) u20)),
          last-updated: block-height
        }))
    )

    (print {event: "credits-retired", certificate-id: certificate-id, amount: amount, co2-offset: co2-offset})
    (ok certificate-id)
  )
)

(define-public (report-emissions (emissions-amount uint))
  (let ((footprint (default-to
        {total-emissions: u0, total-offset: u0, certificates: (list), last-updated: u0}
        (map-get? company-footprints tx-sender))))
    (map-set company-footprints tx-sender
      (merge footprint {
        total-emissions: (+ (get total-emissions footprint) emissions-amount),
        last-updated: block-height
      }))

    (print {event: "emissions-reported", company: tx-sender, amount: emissions-amount})
    (ok true)
  )
)

(define-public (update-credit-price (batch-id uint) (new-price uint))
  (let ((batch (unwrap! (map-get? credit-batches batch-id) err-not-found)))
    (asserts! (is-eq (get owner batch) tx-sender) err-unauthorized)
    (asserts! (not (get retired batch)) err-already-retired)

    (map-set credit-batches batch-id (merge batch {price-per-credit: new-price}))

    (print {event: "price-updated", batch-id: batch-id, new-price: new-price})
    (ok true)
  )
)

(define-read-only (get-project (project-id uint))
  (map-get? carbon-projects project-id)
)

(define-read-only (get-credit-batch (batch-id uint))
  (map-get? credit-batches batch-id)
)

(define-read-only (get-credit-balance (holder principal) (batch-id uint))
  (ok (default-to u0 (map-get? credit-holdings {holder: holder, batch-id: batch-id})))
)

(define-read-only (get-certificate (certificate-id uint))
  (map-get? retirement-certificates certificate-id)
)

(define-read-only (get-company-footprint (company principal))
  (map-get? company-footprints company)
)

(define-read-only (get-marketplace-stats)
  (ok {
    total-minted: (var-get total-credits-minted),
    total-retired: (var-get total-credits-retired),
    total-co2-offset: (var-get total-carbon-offset)
  })
)
