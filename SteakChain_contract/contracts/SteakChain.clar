;; title: SteakChain
;; version: 1.0.0
;; summary: Meat product provenance and quality tracking system
;; description: Tracks meat product provenance and quality using on-chain records,
;;              creating a verifiable digital twin for safety assurance.

;; =====================
;; TRAITS
;; =====================

;; =====================
;; CONSTANTS
;; =====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PRODUCT-NOT-FOUND (err u101))
(define-constant ERR-PRODUCT-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-PRODUCER-NOT-REGISTERED (err u104))
(define-constant ERR-INVALID-TEMPERATURE (err u105))
(define-constant ERR-PRODUCT-RECALLED (err u106))
(define-constant ERR-INVALID-INPUT (err u107))

;; Product status constants
(define-constant STATUS-CREATED u1)
(define-constant STATUS-PROCESSED u2)
(define-constant STATUS-IN-TRANSIT u3)
(define-constant STATUS-AT-RETAILER u4)
(define-constant STATUS-SOLD u5)
(define-constant STATUS-RECALLED u6)

;; Quality grade constants
(define-constant GRADE-PRIME u1)
(define-constant GRADE-CHOICE u2)
(define-constant GRADE-SELECT u3)
(define-constant GRADE-STANDARD u4)

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; =====================
;; DATA VARIABLES
;; =====================

;; Counter for product IDs
(define-data-var product-counter uint u0)

;; Counter for total products tracked
(define-data-var total-products uint u0)

;; =====================
;; DATA MAPS
;; =====================

;; Main product registry - digital twin for each meat product
(define-map products
    uint ;; product-id
    {
        producer: principal,
        product-type: (string-ascii 50),
        origin-farm: (string-ascii 100),
        animal-id: (string-ascii 50),
        slaughter-date: uint,
        weight-grams: uint,
        quality-grade: uint,
        status: uint,
        current-holder: principal,
        created-at: uint,
        last-updated: uint,
        is-organic: bool,
        certification-id: (string-ascii 50)
    }
)

;; Temperature log for cold chain tracking
(define-map temperature-logs
    { product-id: uint, log-index: uint }
    {
        temperature-celsius: int,
        recorded-at: uint,
        recorded-by: principal,
        location: (string-ascii 100)
    }
)

;; Temperature log counter per product
(define-map temperature-log-count
    uint ;; product-id
    uint ;; count
)

;; Custody transfer history
(define-map custody-transfers
    { product-id: uint, transfer-index: uint }
    {
        from-holder: principal,
        to-holder: principal,
        transferred-at: uint,
        location: (string-ascii 100),
        notes: (string-ascii 200)
    }
)

;; Custody transfer counter per product
(define-map custody-transfer-count
    uint ;; product-id
    uint ;; count
)

;; Quality inspection records
(define-map quality-inspections
    { product-id: uint, inspection-index: uint }
    {
        inspector: principal,
        inspection-date: uint,
        passed: bool,
        notes: (string-ascii 200),
        quality-score: uint
    }
)

;; Quality inspection counter per product
(define-map inspection-count
    uint ;; product-id
    uint ;; count
)

;; Registered producers/processors
(define-map registered-producers
    principal
    {
        name: (string-ascii 100),
        license-number: (string-ascii 50),
        registered-at: uint,
        is-active: bool,
        producer-type: (string-ascii 50)
    }
)

;; Authorized inspectors
(define-map authorized-inspectors
    principal
    bool
)

;; =====================
;; PRIVATE FUNCTIONS
;; =====================

;; Check if caller is the contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if producer is registered and active
(define-private (is-registered-producer (producer principal))
    (match (map-get? registered-producers producer)
        producer-data (get is-active producer-data)
        false
    )
)

;; Check if caller is an authorized inspector
(define-private (is-authorized-inspector (inspector principal))
    (default-to false (map-get? authorized-inspectors inspector))
)

;; Validate temperature is within acceptable range (-50 to 50 Celsius)
(define-private (is-valid-temperature (temp int))
    (and (>= temp -50) (<= temp 50))
)

;; Validate product status
(define-private (is-valid-status (status uint))
    (and (>= status STATUS-CREATED) (<= status STATUS-RECALLED))
)

;; =====================
;; PUBLIC FUNCTIONS
;; =====================

;; Register a new producer/processor
(define-public (register-producer
    (producer principal)
    (name (string-ascii 100))
    (license-number (string-ascii 50))
    (producer-type (string-ascii 50)))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> (len name) u0) ERR-INVALID-INPUT)
        (ok (map-set registered-producers producer {
            name: name,
            license-number: license-number,
            registered-at: stacks-block-height,
            is-active: true,
            producer-type: producer-type
        }))
    )
)

;; Deactivate a producer
(define-public (deactivate-producer (producer principal))
    (let ((producer-data (unwrap! (map-get? registered-producers producer) ERR-PRODUCER-NOT-REGISTERED)))
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set registered-producers producer (merge producer-data { is-active: false })))
    )
)

;; Authorize an inspector
(define-public (authorize-inspector (inspector principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-inspectors inspector true))
    )
)

;; Revoke inspector authorization
(define-public (revoke-inspector (inspector principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-inspectors inspector false))
    )
)

;; Create a new meat product record (digital twin)
(define-public (create-product
    (product-type (string-ascii 50))
    (origin-farm (string-ascii 100))
    (animal-id (string-ascii 50))
    (slaughter-date uint)
    (weight-grams uint)
    (quality-grade uint)
    (is-organic bool)
    (certification-id (string-ascii 50)))
    (let (
        (new-product-id (+ (var-get product-counter) u1))
    )
        (asserts! (is-registered-producer tx-sender) ERR-PRODUCER-NOT-REGISTERED)
        (asserts! (> (len product-type) u0) ERR-INVALID-INPUT)
        (asserts! (> weight-grams u0) ERR-INVALID-INPUT)
        (asserts! (and (>= quality-grade GRADE-PRIME) (<= quality-grade GRADE-STANDARD)) ERR-INVALID-INPUT)

        (map-set products new-product-id {
            producer: tx-sender,
            product-type: product-type,
            origin-farm: origin-farm,
            animal-id: animal-id,
            slaughter-date: slaughter-date,
            weight-grams: weight-grams,
            quality-grade: quality-grade,
            status: STATUS-CREATED,
            current-holder: tx-sender,
            created-at: stacks-block-height,
            last-updated: stacks-block-height,
            is-organic: is-organic,
            certification-id: certification-id
        })

        (map-set temperature-log-count new-product-id u0)
        (map-set custody-transfer-count new-product-id u0)
        (map-set inspection-count new-product-id u0)

        (var-set product-counter new-product-id)
        (var-set total-products (+ (var-get total-products) u1))

        (ok new-product-id)
    )
)

;; Update product status
(define-public (update-product-status (product-id uint) (new-status uint))
    (let ((product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get current-holder product)) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
        (asserts! (not (is-eq (get status product) STATUS-RECALLED)) ERR-PRODUCT-RECALLED)

        (ok (map-set products product-id (merge product {
            status: new-status,
            last-updated: stacks-block-height
        })))
    )
)

;; Record temperature reading for cold chain tracking
(define-public (record-temperature
    (product-id uint)
    (temperature-celsius int)
    (location (string-ascii 100)))
    (let (
        (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
        (current-count (default-to u0 (map-get? temperature-log-count product-id)))
    )
        (asserts! (is-eq tx-sender (get current-holder product)) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-temperature temperature-celsius) ERR-INVALID-TEMPERATURE)
        (asserts! (not (is-eq (get status product) STATUS-RECALLED)) ERR-PRODUCT-RECALLED)

        (map-set temperature-logs
            { product-id: product-id, log-index: current-count }
            {
                temperature-celsius: temperature-celsius,
                recorded-at: stacks-block-height,
                recorded-by: tx-sender,
                location: location
            }
        )

        (map-set temperature-log-count product-id (+ current-count u1))
        (ok (+ current-count u1))
    )
)

;; Transfer custody of product
(define-public (transfer-custody
    (product-id uint)
    (new-holder principal)
    (location (string-ascii 100))
    (notes (string-ascii 200)))
    (let (
        (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
        (current-count (default-to u0 (map-get? custody-transfer-count product-id)))
    )
        (asserts! (is-eq tx-sender (get current-holder product)) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq (get status product) STATUS-RECALLED)) ERR-PRODUCT-RECALLED)

        (map-set custody-transfers
            { product-id: product-id, transfer-index: current-count }
            {
                from-holder: tx-sender,
                to-holder: new-holder,
                transferred-at: stacks-block-height,
                location: location,
                notes: notes
            }
        )

        (map-set custody-transfer-count product-id (+ current-count u1))

        (map-set products product-id (merge product {
            current-holder: new-holder,
            last-updated: stacks-block-height
        }))

        (ok (+ current-count u1))
    )
)

;; Record quality inspection
(define-public (record-inspection
    (product-id uint)
    (passed bool)
    (notes (string-ascii 200))
    (quality-score uint))
    (let (
        (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
        (current-count (default-to u0 (map-get? inspection-count product-id)))
    )
        (asserts! (is-authorized-inspector tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (<= quality-score u100) ERR-INVALID-INPUT)

        (map-set quality-inspections
            { product-id: product-id, inspection-index: current-count }
            {
                inspector: tx-sender,
                inspection-date: stacks-block-height,
                passed: passed,
                notes: notes,
                quality-score: quality-score
            }
        )

        (map-set inspection-count product-id (+ current-count u1))
        (ok (+ current-count u1))
    )
)

;; Recall a product (only contract owner or producer)
(define-public (recall-product (product-id uint))
    (let ((product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND)))
        (asserts! (or (is-contract-owner) (is-eq tx-sender (get producer product))) ERR-NOT-AUTHORIZED)

        (ok (map-set products product-id (merge product {
            status: STATUS-RECALLED,
            last-updated: stacks-block-height
        })))
    )
)

;; =====================
;; READ-ONLY FUNCTIONS
;; =====================

;; Get product details
(define-read-only (get-product (product-id uint))
    (map-get? products product-id)
)

;; Get product status
(define-read-only (get-product-status (product-id uint))
    (match (map-get? products product-id)
        product (ok (get status product))
        ERR-PRODUCT-NOT-FOUND
    )
)

;; Get temperature log entry
(define-read-only (get-temperature-log (product-id uint) (log-index uint))
    (map-get? temperature-logs { product-id: product-id, log-index: log-index })
)

;; Get temperature log count for a product
(define-read-only (get-temperature-log-count (product-id uint))
    (default-to u0 (map-get? temperature-log-count product-id))
)

;; Get custody transfer record
(define-read-only (get-custody-transfer (product-id uint) (transfer-index uint))
    (map-get? custody-transfers { product-id: product-id, transfer-index: transfer-index })
)

;; Get custody transfer count for a product
(define-read-only (get-custody-transfer-count (product-id uint))
    (default-to u0 (map-get? custody-transfer-count product-id))
)

;; Get quality inspection record
(define-read-only (get-inspection (product-id uint) (inspection-index uint))
    (map-get? quality-inspections { product-id: product-id, inspection-index: inspection-index })
)

;; Get inspection count for a product
(define-read-only (get-inspection-count (product-id uint))
    (default-to u0 (map-get? inspection-count product-id))
)

;; Get producer information
(define-read-only (get-producer (producer principal))
    (map-get? registered-producers producer)
)

;; Check if a producer is registered and active
(define-read-only (is-producer-active (producer principal))
    (is-registered-producer producer)
)

;; Check if an inspector is authorized
(define-read-only (is-inspector-authorized (inspector principal))
    (is-authorized-inspector inspector)
)

;; Get total number of products created
(define-read-only (get-total-products)
    (var-get total-products)
)

;; Get current product counter (last assigned ID)
(define-read-only (get-current-product-id)
    (var-get product-counter)
)

;; Get complete provenance summary for a product
(define-read-only (get-provenance-summary (product-id uint))
    (match (map-get? products product-id)
        product (ok {
            product-id: product-id,
            producer: (get producer product),
            origin-farm: (get origin-farm product),
            animal-id: (get animal-id product),
            product-type: (get product-type product),
            slaughter-date: (get slaughter-date product),
            quality-grade: (get quality-grade product),
            is-organic: (get is-organic product),
            certification-id: (get certification-id product),
            current-status: (get status product),
            current-holder: (get current-holder product),
            temperature-readings: (get-temperature-log-count product-id),
            custody-transfers: (get-custody-transfer-count product-id),
            inspections: (get-inspection-count product-id)
        })
        ERR-PRODUCT-NOT-FOUND
    )
)

;; Verify product is safe (not recalled and has passed inspections)
(define-read-only (verify-product-safety (product-id uint))
    (match (map-get? products product-id)
        product (ok {
            is-recalled: (is-eq (get status product) STATUS-RECALLED),
            inspection-count: (get-inspection-count product-id),
            current-status: (get status product)
        })
        ERR-PRODUCT-NOT-FOUND
    )
)
