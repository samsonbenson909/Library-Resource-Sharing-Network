;; Digital Rights Management Contract
;; Manages digital content licensing and access control

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-LICENSE-NOT-FOUND (err u501))
(define-constant ERR-ACCESS-DENIED (err u502))
(define-constant ERR-LICENSE-EXPIRED (err u503))
(define-constant ERR-CONCURRENT-LIMIT-EXCEEDED (err u504))
(define-constant ERR-INVALID-INPUT (err u505))

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var next-license-id uint u1)
(define-data-var next-access-id uint u1)

;; License types
(define-constant LICENSE-TYPE-SINGLE-USER u1)
(define-constant LICENSE-TYPE-MULTI-USER u2)
(define-constant LICENSE-TYPE-INSTITUTIONAL u3)
(define-constant LICENSE-TYPE-CONSORTIUM u4)

;; Access types
(define-constant ACCESS-TYPE-READ u1)
(define-constant ACCESS-TYPE-DOWNLOAD u2)
(define-constant ACCESS-TYPE-PRINT u3)
(define-constant ACCESS-TYPE-SHARE u4)

;; Data maps
(define-map digital-licenses
  { license-id: uint }
  {
    resource-id: uint,
    license-holder: principal,
    license-type: uint,
    start-date: uint,
    end-date: uint,
    max-concurrent-users: uint,
    allowed-access-types: uint,
    cost-per-access: uint,
    active: bool,
    created-at: uint
  }
)

(define-map access-sessions
  { access-id: uint }
  {
    license-id: uint,
    user-library: principal,
    patron-id: (string-ascii 50),
    access-type: uint,
    start-time: uint,
    end-time: (optional uint),
    ip-address: (string-ascii 45),
    user-agent: (string-ascii 200),
    active: bool
  }
)

(define-map license-usage
  { license-id: uint }
  {
    total-accesses: uint,
    current-concurrent-users: uint,
    total-cost-incurred: uint,
    last-access: uint,
    peak-concurrent-users: uint
  }
)

(define-map consortium-members
  { license-id: uint, member-library: principal }
  {
    joined-date: uint,
    access-quota: uint,
    used-quota: uint,
    cost-share-percentage: uint,
    active: bool
  }
)

(define-map digital-content
  { resource-id: uint }
  {
    content-hash: (string-ascii 64),
    file-size: uint,
    format: (string-ascii 20),
    drm-protected: bool,
    access-url: (string-ascii 200),
    backup-url: (string-ascii 200),
    checksum: (string-ascii 64)
  }
)

;; Authorization functions
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (is-license-holder (license-id uint))
  (match (map-get? digital-licenses { license-id: license-id })
    license (is-eq tx-sender (get license-holder license))
    false
  )
)

(define-private (has-access-rights (license-id uint))
  (let
    (
      (license (map-get? digital-licenses { license-id: license-id }))
      (consortium-member (map-get? consortium-members
        { license-id: license-id, member-library: tx-sender }))
    )
    (or
      (match license
        lic (is-eq tx-sender (get license-holder lic))
        false
      )
      (match consortium-member
        member (get active member)
        false
      )
    )
  )
)

;; Public functions

;; Create a new digital license
(define-public (create-digital-license
  (resource-id uint)
  (license-type uint)
  (start-date uint)
  (end-date uint)
  (max-concurrent-users uint)
  (allowed-access-types uint)
  (cost-per-access uint))
  (let
    (
      (license-id (var-get next-license-id))
    )
    (asserts! (> resource-id u0) ERR-INVALID-INPUT)
    (asserts! (and (>= license-type u1) (<= license-type u4)) ERR-INVALID-INPUT)
    (asserts! (> end-date start-date) ERR-INVALID-INPUT)
    (asserts! (> max-concurrent-users u0) ERR-INVALID-INPUT)

    (map-set digital-licenses
      { license-id: license-id }
      {
        resource-id: resource-id,
        license-holder: tx-sender,
        license-type: license-type,
        start-date: start-date,
        end-date: end-date,
        max-concurrent-users: max-concurrent-users,
        allowed-access-types: allowed-access-types,
        cost-per-access: cost-per-access,
        active: true,
        created-at: block-height
      }
    )

    ;; Initialize usage tracking
    (map-set license-usage
      { license-id: license-id }
      {
        total-accesses: u0,
        current-concurrent-users: u0,
        total-cost-incurred: u0,
        last-access: u0,
        peak-concurrent-users: u0
      }
    )

    (var-set next-license-id (+ license-id u1))
    (ok license-id)
  )
)

;; Request access to digital content
(define-public (request-access
  (license-id uint)
  (patron-id (string-ascii 50))
  (access-type uint)
  (ip-address (string-ascii 45))
  (user-agent (string-ascii 200)))
  (let
    (
      (license (unwrap! (map-get? digital-licenses { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
      (usage (unwrap! (map-get? license-usage { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
      (access-id (var-get next-access-id))
    )
    (asserts! (has-access-rights license-id) ERR-ACCESS-DENIED)
    (asserts! (get active license) ERR-ACCESS-DENIED)
    (asserts! (>= block-height (get start-date license)) ERR-ACCESS-DENIED)
    (asserts! (<= block-height (get end-date license)) ERR-LICENSE-EXPIRED)
    (asserts! (< (get current-concurrent-users usage) (get max-concurrent-users license)) ERR-CONCURRENT-LIMIT-EXCEEDED)
    (asserts! (> (len patron-id) u0) ERR-INVALID-INPUT)

    ;; Create access session
    (map-set access-sessions
      { access-id: access-id }
      {
        license-id: license-id,
        user-library: tx-sender,
        patron-id: patron-id,
        access-type: access-type,
        start-time: block-height,
        end-time: none,
        ip-address: ip-address,
        user-agent: user-agent,
        active: true
      }
    )

    ;; Update usage statistics
    (map-set license-usage
      { license-id: license-id }
      (merge usage {
        total-accesses: (+ (get total-accesses usage) u1),
        current-concurrent-users: (+ (get current-concurrent-users usage) u1),
        total-cost-incurred: (+ (get total-cost-incurred usage) (get cost-per-access license)),
        last-access: block-height,
        peak-concurrent-users: (if (> (+ (get current-concurrent-users usage) u1) (get peak-concurrent-users usage))
          (+ (get current-concurrent-users usage) u1)
          (get peak-concurrent-users usage)
        )
      })
    )

    (var-set next-access-id (+ access-id u1))
    (ok access-id)
  )
)

;; End access session
(define-public (end-access-session (access-id uint))
  (let
    (
      (session (unwrap! (map-get? access-sessions { access-id: access-id }) ERR-ACCESS-DENIED))
      (usage (unwrap! (map-get? license-usage { license-id: (get license-id session) }) ERR-LICENSE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get user-library session)) ERR-NOT-AUTHORIZED)
    (asserts! (get active session) ERR-ACCESS-DENIED)

    ;; End session
    (map-set access-sessions
      { access-id: access-id }
      (merge session {
        end-time: (some block-height),
        active: false
      })
    )

    ;; Update concurrent user count
    (map-set license-usage
      { license-id: (get license-id session) }
      (merge usage {
        current-concurrent-users: (- (get current-concurrent-users usage) u1)
      })
    )

    (ok true)
  )
)

;; Add consortium member
(define-public (add-consortium-member
  (license-id uint)
  (member-library principal)
  (access-quota uint)
  (cost-share-percentage uint))
  (let
    (
      (license (unwrap! (map-get? digital-licenses { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
    )
    (asserts! (is-license-holder license-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get license-type license) LICENSE-TYPE-CONSORTIUM) ERR-ACCESS-DENIED)
    (asserts! (> access-quota u0) ERR-INVALID-INPUT)
    (asserts! (<= cost-share-percentage u100) ERR-INVALID-INPUT)

    (ok (map-set consortium-members
      { license-id: license-id, member-library: member-library }
      {
        joined-date: block-height,
        access-quota: access-quota,
        used-quota: u0,
        cost-share-percentage: cost-share-percentage,
        active: true
      }
    ))
  )
)

;; Store digital content metadata
(define-public (store-content-metadata
  (resource-id uint)
  (content-hash (string-ascii 64))
  (file-size uint)
  (format (string-ascii 20))
  (drm-protected bool)
  (access-url (string-ascii 200))
  (backup-url (string-ascii 200))
  (checksum (string-ascii 64)))
  (begin
    (asserts! (> resource-id u0) ERR-INVALID-INPUT)
    (asserts! (> (len content-hash) u0) ERR-INVALID-INPUT)
    (asserts! (> file-size u0) ERR-INVALID-INPUT)

    (ok (map-set digital-content
      { resource-id: resource-id }
      {
        content-hash: content-hash,
        file-size: file-size,
        format: format,
        drm-protected: drm-protected,
        access-url: access-url,
        backup-url: backup-url,
        checksum: checksum
      }
    ))
  )
)

;; Read-only functions

;; Get digital license
(define-read-only (get-digital-license (license-id uint))
  (map-get? digital-licenses { license-id: license-id })
)

;; Get access session
(define-read-only (get-access-session (access-id uint))
  (map-get? access-sessions { access-id: access-id })
)

;; Get license usage statistics
(define-read-only (get-license-usage (license-id uint))
  (map-get? license-usage { license-id: license-id })
)

;; Get consortium member info
(define-read-only (get-consortium-member (license-id uint) (member-library principal))
  (map-get? consortium-members { license-id: license-id, member-library: member-library })
)

;; Get digital content metadata
(define-read-only (get-content-metadata (resource-id uint))
  (map-get? digital-content { resource-id: resource-id })
)

;; Check if license is valid and active
(define-read-only (is-license-valid (license-id uint))
  (match (map-get? digital-licenses { license-id: license-id })
    license (and
      (get active license)
      (>= block-height (get start-date license))
      (<= block-height (get end-date license))
    )
    false
  )
)

;; Get current concurrent users
(define-read-only (get-concurrent-users (license-id uint))
  (match (map-get? license-usage { license-id: license-id })
    usage (get current-concurrent-users usage)
    u0
  )
)
