;; title: ice_cream_truck_route_registry
;; version: 1.0.0
;; summary: Smart contract for Ice Cream Truck Route Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-ROUTE u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-ROUTE-TAKEN u403)

(define-data-var total-routes uint u0)
(define-data-var route-counter uint u0)

(define-map routes
  {route-id: uint}
  {truck-owner: principal, route-name: (string-ascii 100), neighborhood: (string-ascii 50), schedule-days: (string-ascii 50), status: (string-ascii 20), created-at: uint, last-updated: uint}
)

(define-map route-licenses
  {neighborhood: (string-ascii 50)}
  {route-id: uint, active: bool}
)

(define-map truck-routes
  {truck-owner: principal}
  {route-ids: (list 10 uint)}
)

(define-read-only (get-route (route-id uint))
  (map-get? routes {route-id: route-id})
)

(define-read-only (get-neighborhood-route (neighborhood (string-ascii 50)))
  (map-get? route-licenses {neighborhood: neighborhood})
)

(define-read-only (get-truck-routes (owner principal))
  (map-get? truck-routes {truck-owner: owner})
)

(define-public (register-route
  (route-name (string-ascii 100))
  (neighborhood (string-ascii 50))
  (schedule-days (string-ascii 50))
)
  (let
    (
      (route-id (+ (var-get route-counter) u1))
      (existing-route (map-get? route-licenses {neighborhood: neighborhood}))
    )
    (asserts! (is-none existing-route) (err ERR-ROUTE-TAKEN))
    (map-set routes
      {route-id: route-id}
      {truck-owner: tx-sender, route-name: route-name, neighborhood: neighborhood, schedule-days: schedule-days, status: "active", created-at: burn-block-height, last-updated: burn-block-height}
    )
    (map-set route-licenses
      {neighborhood: neighborhood}
      {route-id: route-id, active: true}
    )
    (var-set route-counter route-id)
    (var-set total-routes (+ (var-get total-routes) u1))
    (ok route-id)
  )
)

(define-public (update-route-status
  (route-id uint)
  (new-status (string-ascii 20))
)
  (let
    (
      (route (map-get? routes {route-id: route-id}))
    )
    (asserts! (is-some route) (err ERR-NOT-FOUND))
    (asserts! (is-eq (get truck-owner (unwrap-panic route)) tx-sender) (err ERR-UNAUTHORIZED))
    (map-set routes
      {route-id: route-id}
      (merge
        (unwrap-panic route)
        {status: new-status, last-updated: burn-block-height}
      )
    )
    (ok true)
  )
)

(define-public (deregister-route (route-id uint))
  (let
    (
      (route (map-get? routes {route-id: route-id}))
    )
    (asserts! (is-some route) (err ERR-NOT-FOUND))
    (asserts! (is-eq (get truck-owner (unwrap-panic route)) tx-sender) (err ERR-UNAUTHORIZED))
    (map-set routes
      {route-id: route-id}
      (merge (unwrap-panic route) {status: "inactive"})
    )
    (ok true)
  )
)

(define-public (transfer-route (route-id uint) (new-owner principal))
  (let
    (
      (route (map-get? routes {route-id: route-id}))
    )
    (asserts! (is-some route) (err ERR-NOT-FOUND))
    (asserts! (is-eq (get truck-owner (unwrap-panic route)) tx-sender) (err ERR-UNAUTHORIZED))
    (map-set routes
      {route-id: route-id}
      (merge (unwrap-panic route) {truck-owner: new-owner})
    )
    (ok true)
  )
)
