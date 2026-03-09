;; title: StoreChain Warehouse Manager
;; version: 1.0.0
;; summary: On-chain warehouse management system for tracking goods and ownership
;; description: A comprehensive smart contract for managing warehouse operations,
;;              including product registration, inventory tracking, ownership transfers,
;;              and warehouse access control.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INSUFFICIENT_QUANTITY (err u103))
(define-constant ERR_INVALID_INPUT (err u104))
(define-constant ERR_WAREHOUSE_FULL (err u105))
(define-constant ERR_WAREHOUSE_NOT_FOUND (err u106))
(define-constant ERR_NOT_WAREHOUSE_MANAGER (err u107))
(define-constant ERR_PRODUCT_NOT_IN_WAREHOUSE (err u108))

;; Data Variables
(define-data-var next-warehouse-id uint u1)
(define-data-var next-product-id uint u1)
(define-data-var next-transaction-id uint u1)
(define-data-var total-warehouses uint u0)
(define-data-var total-products uint u0)

;; Data Maps
;; Warehouse information
(define-map warehouses 
  { warehouse-id: uint } 
  { 
    name: (string-ascii 50),
    location: (string-ascii 100),
    capacity: uint,
    current-stock: uint,
    manager: principal,
    created-at: uint,
    is-active: bool
  }
)

;; Product definitions
(define-map products
  { product-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    category: (string-ascii 30),
    unit-price: uint,
    manufacturer: (string-ascii 50),
    created-by: principal,
    created-at: uint
  }
)

;; Inventory tracking - which products are in which warehouse
(define-map inventory
  { warehouse-id: uint, product-id: uint }
  {
    quantity: uint,
    owner: principal,
    last-updated: uint,
    minimum-stock: uint,
    reserved-quantity: uint
  }
)

;; Transaction history
(define-map transactions
  { transaction-id: uint }
  {
    transaction-type: (string-ascii 20),
    warehouse-id: uint,
    product-id: uint,
    quantity: uint,
    from-owner: (optional principal),
    to-owner: principal,
    timestamp: uint,
    notes: (string-ascii 100)
  }
)

;; Warehouse managers authorization
(define-map warehouse-managers
  { warehouse-id: uint, manager: principal }
  { authorized: bool, authorized-at: uint }
)

;; Product ownership tracking
(define-map product-owners
  { owner: principal, product-id: uint }
  { total-quantity: uint, warehouses: (list 10 uint) }
)

;; Public Functions

;; Create a new warehouse
(define-public (create-warehouse (name (string-ascii 50)) (location (string-ascii 100)) (capacity uint))
  (let (
    (warehouse-id (var-get next-warehouse-id))
    (current-block-height stacks-block-height)
  )
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len location) u0) ERR_INVALID_INPUT)
    (asserts! (> capacity u0) ERR_INVALID_INPUT)
    
    (map-set warehouses
      { warehouse-id: warehouse-id }
      {
        name: name,
        location: location,
        capacity: capacity,
        current-stock: u0,
        manager: tx-sender,
        created-at: current-block-height,
        is-active: true
      }
    )
    
    (map-set warehouse-managers
      { warehouse-id: warehouse-id, manager: tx-sender }
      { authorized: true, authorized-at: current-block-height }
    )
    
    (var-set next-warehouse-id (+ warehouse-id u1))
    (var-set total-warehouses (+ (var-get total-warehouses) u1))
    
    (ok warehouse-id)
  )
)

;; Register a new product
(define-public (register-product 
  (name (string-ascii 50)) 
  (description (string-ascii 200)) 
  (category (string-ascii 30)) 
  (unit-price uint) 
  (manufacturer (string-ascii 50))
  )
  (let (
    (product-id (var-get next-product-id))
    (current-block-height stacks-block-height)
  )
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len category) u0) ERR_INVALID_INPUT)
    (asserts! (> unit-price u0) ERR_INVALID_INPUT)
    
    (map-set products
      { product-id: product-id }
      {
        name: name,
        description: description,
        category: category,
        unit-price: unit-price,
        manufacturer: manufacturer,
        created-by: tx-sender,
        created-at: current-block-height
      }
    )
    
    (var-set next-product-id (+ product-id u1))
    (var-set total-products (+ (var-get total-products) u1))
    
    (ok product-id)
  )
)

;; Add inventory to warehouse
(define-public (add-inventory 
  (warehouse-id uint) 
  (product-id uint) 
  (quantity uint) 
  (minimum-stock uint)
  )
  (let (
    (warehouse (unwrap! (map-get? warehouses { warehouse-id: warehouse-id }) ERR_WAREHOUSE_NOT_FOUND))
    (product (unwrap! (map-get? products { product-id: product-id }) ERR_NOT_FOUND))
    (current-inventory (default-to 
      { quantity: u0, owner: tx-sender, last-updated: u0, minimum-stock: u0, reserved-quantity: u0 }
      (map-get? inventory { warehouse-id: warehouse-id, product-id: product-id })
    ))
    (new-quantity (+ (get quantity current-inventory) quantity))
    (new-total-stock (+ (get current-stock warehouse) quantity))
    (current-block-height stacks-block-height)
  )
    (asserts! (is-authorized-manager warehouse-id tx-sender) ERR_NOT_WAREHOUSE_MANAGER)
    (asserts! (> quantity u0) ERR_INVALID_INPUT)
    (asserts! (<= new-total-stock (get capacity warehouse)) ERR_WAREHOUSE_FULL)
    
    ;; Update inventory
    (map-set inventory
      { warehouse-id: warehouse-id, product-id: product-id }
      {
        quantity: new-quantity,
        owner: tx-sender,
        last-updated: current-block-height,
        minimum-stock: minimum-stock,
        reserved-quantity: (get reserved-quantity current-inventory)
      }
    )
    
    ;; Update warehouse stock
    (map-set warehouses
      { warehouse-id: warehouse-id }
      (merge warehouse { current-stock: new-total-stock })
    )
    
    ;; Record transaction
    (record-transaction "ADD" warehouse-id product-id quantity none tx-sender "Inventory added")
    
    (ok new-quantity)
  )
)

;; Transfer ownership of goods
(define-public (transfer-ownership 
  (warehouse-id uint) 
  (product-id uint) 
  (quantity uint) 
  (to-owner principal)
  )
  (let (
    (current-inventory (unwrap! (map-get? inventory { warehouse-id: warehouse-id, product-id: product-id }) ERR_PRODUCT_NOT_IN_WAREHOUSE))
    (available-quantity (- (get quantity current-inventory) (get reserved-quantity current-inventory)))
    (current-block-height stacks-block-height)
  )
    (asserts! (is-eq (get owner current-inventory) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (>= available-quantity quantity) ERR_INSUFFICIENT_QUANTITY)
    (asserts! (> quantity u0) ERR_INVALID_INPUT)
    
    ;; Update inventory ownership
    (map-set inventory
      { warehouse-id: warehouse-id, product-id: product-id }
      (merge current-inventory { 
        owner: to-owner,
        last-updated: current-block-height
      })
    )
    
    ;; Record transaction
    (record-transaction "TRANSFER" warehouse-id product-id quantity (some tx-sender) to-owner "Ownership transferred")
    
    (ok true)
  )
)

;; Remove inventory from warehouse
(define-public (remove-inventory 
  (warehouse-id uint) 
  (product-id uint) 
  (quantity uint) 
  (reason (string-ascii 100))
  )
  (let (
    (warehouse (unwrap! (map-get? warehouses { warehouse-id: warehouse-id }) ERR_WAREHOUSE_NOT_FOUND))
    (current-inventory (unwrap! (map-get? inventory { warehouse-id: warehouse-id, product-id: product-id }) ERR_PRODUCT_NOT_IN_WAREHOUSE))
    (available-quantity (- (get quantity current-inventory) (get reserved-quantity current-inventory)))
    (new-quantity (- (get quantity current-inventory) quantity))
    (new-total-stock (- (get current-stock warehouse) quantity))
    (current-block-height stacks-block-height)
  )
    (asserts! (or (is-authorized-manager warehouse-id tx-sender) (is-eq (get owner current-inventory) tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (>= available-quantity quantity) ERR_INSUFFICIENT_QUANTITY)
    (asserts! (> quantity u0) ERR_INVALID_INPUT)
    
    ;; Update inventory
    (map-set inventory
      { warehouse-id: warehouse-id, product-id: product-id }
      (merge current-inventory {
        quantity: new-quantity,
        last-updated: current-block-height
      })
    )
    
    ;; Update warehouse stock
    (map-set warehouses
      { warehouse-id: warehouse-id }
      (merge warehouse { current-stock: new-total-stock })
    )
    
    ;; Record transaction
    (record-transaction "REMOVE" warehouse-id product-id quantity (some (get owner current-inventory)) (get owner current-inventory) reason)
    
    (ok new-quantity)
  )
)

;; Reserve inventory for future transactions
(define-public (reserve-inventory 
  (warehouse-id uint) 
  (product-id uint) 
  (quantity uint)
  )
  (let (
    (current-inventory (unwrap! (map-get? inventory { warehouse-id: warehouse-id, product-id: product-id }) ERR_PRODUCT_NOT_IN_WAREHOUSE))
    (available-quantity (- (get quantity current-inventory) (get reserved-quantity current-inventory)))
    (new-reserved (+ (get reserved-quantity current-inventory) quantity))
    (current-block-height stacks-block-height)
  )
    (asserts! (is-eq (get owner current-inventory) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (>= available-quantity quantity) ERR_INSUFFICIENT_QUANTITY)
    (asserts! (> quantity u0) ERR_INVALID_INPUT)
    
    (map-set inventory
      { warehouse-id: warehouse-id, product-id: product-id }
      (merge current-inventory {
        reserved-quantity: new-reserved,
        last-updated: current-block-height
      })
    )
    
    (ok new-reserved)
  )
)

;; Authorize warehouse manager
(define-public (authorize-manager (warehouse-id uint) (manager principal))
  (let (
    (warehouse (unwrap! (map-get? warehouses { warehouse-id: warehouse-id }) ERR_WAREHOUSE_NOT_FOUND))
    (current-block-height stacks-block-height)
  )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-eq tx-sender (get manager warehouse))) ERR_UNAUTHORIZED)
    
    (map-set warehouse-managers
      { warehouse-id: warehouse-id, manager: manager }
      { authorized: true, authorized-at: current-block-height }
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get warehouse information
(define-read-only (get-warehouse (warehouse-id uint))
  (map-get? warehouses { warehouse-id: warehouse-id })
)

;; Get product information
(define-read-only (get-product (product-id uint))
  (map-get? products { product-id: product-id })
)

;; Get inventory information
(define-read-only (get-inventory (warehouse-id uint) (product-id uint))
  (map-get? inventory { warehouse-id: warehouse-id, product-id: product-id })
)

;; Get available quantity (total - reserved)
(define-read-only (get-available-quantity (warehouse-id uint) (product-id uint))
  (match (map-get? inventory { warehouse-id: warehouse-id, product-id: product-id })
    inventory-data (ok (- (get quantity inventory-data) (get reserved-quantity inventory-data)))
    ERR_PRODUCT_NOT_IN_WAREHOUSE
  )
)

;; Get transaction information
(define-read-only (get-transaction (transaction-id uint))
  (map-get? transactions { transaction-id: transaction-id })
)

;; Check if user is authorized manager
(define-read-only (is-authorized-manager (warehouse-id uint) (manager principal))
  (default-to false 
    (get authorized (map-get? warehouse-managers { warehouse-id: warehouse-id, manager: manager }))
  )
)

;; Get warehouse capacity utilization
(define-read-only (get-capacity-utilization (warehouse-id uint))
  (match (map-get? warehouses { warehouse-id: warehouse-id })
    warehouse-data (ok (/ (* (get current-stock warehouse-data) u100) (get capacity warehouse-data)))
    ERR_WAREHOUSE_NOT_FOUND
  )
)

;; Check if inventory is below minimum stock
(define-read-only (is-below-minimum-stock (warehouse-id uint) (product-id uint))
  (match (map-get? inventory { warehouse-id: warehouse-id, product-id: product-id })
    inventory-data (ok (< (get quantity inventory-data) (get minimum-stock inventory-data)))
    ERR_PRODUCT_NOT_IN_WAREHOUSE
  )
)

;; Get total warehouses
(define-read-only (get-total-warehouses)
  (ok (var-get total-warehouses))
)

;; Get total products
(define-read-only (get-total-products)
  (ok (var-get total-products))
)

;; Private functions

;; Record transaction in history
(define-private (record-transaction 
  (tx-type (string-ascii 20)) 
  (warehouse-id uint) 
  (product-id uint) 
  (quantity uint) 
  (from-owner (optional principal)) 
  (to-owner principal) 
  (notes (string-ascii 100))
  )
  (let (
    (transaction-id (var-get next-transaction-id))
    (current-block-height stacks-block-height)
  )
    (map-set transactions
      { transaction-id: transaction-id }
      {
        transaction-type: tx-type,
        warehouse-id: warehouse-id,
        product-id: product-id,
        quantity: quantity,
        from-owner: from-owner,
        to-owner: to-owner,
        timestamp: current-block-height,
        notes: notes
      }
    )
    (var-set next-transaction-id (+ transaction-id u1))
    transaction-id
  )
)
