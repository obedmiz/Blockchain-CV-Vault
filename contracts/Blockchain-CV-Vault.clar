(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-RECORD-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-INSTITUTION (err u104))
(define-constant ERR-SKILL-NOT-FOUND (err u105))
(define-constant ERR-ACCESS-DENIED (err u106))
(define-constant ERR-ACCESS-NOT-FOUND (err u107))
(define-constant ERR-ACCESS-EXPIRED (err u108))

(define-data-var contract-owner principal tx-sender)
(define-data-var next-record-id uint u1)
(define-data-var next-endorsement-id uint u1)
(define-data-var next-access-id uint u1)

(define-map authorized-institutions 
  principal 
  {
    name: (string-ascii 50),
    verified: bool,
    added-at: uint
  }
)

(define-map cv-records
  uint
  {
    student: principal,
    institution: principal,
    record-type: (string-ascii 20),
    title: (string-ascii 100),
    description: (string-ascii 500),
    issue-date: uint,
    expiry-date: (optional uint),
    verification-hash: (string-ascii 64),
    ipfs-hash: (optional (string-ascii 46)),
    created-at: uint,
    verified: bool
  }
)

(define-map student-records
  principal
  (list 50 uint)
)

(define-map institution-records
  principal
  (list 100 uint)
)

(define-map record-verifications
  uint
  {
    verifier: principal,
    verified-at: uint,
    status: (string-ascii 20)
  }
)

(define-map skill-endorsements
  uint
  {
    record-id: uint,
    endorser: principal,
    skill-name: (string-ascii 50),
    proficiency-level: (string-ascii 20),
    endorsed-at: uint,
    active: bool
  }
)

(define-map student-endorsements
  principal
  (list 100 uint)
)

(define-map access-grants
  uint
  {
    student: principal,
    viewer: principal,
    access-type: (string-ascii 20),
    granted-at: uint,
    expires-at: (optional uint),
    revoked: bool,
    last-accessed: (optional uint),
    access-count: uint
  }
)

(define-map student-access-grants
  principal
  (list 50 uint)
)

(define-map viewer-access-grants
  principal
  (list 50 uint)
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

(define-read-only (is-authorized-institution (institution principal))
  (match (map-get? authorized-institutions institution)
    inst-data (get verified inst-data)
    false
  )
)

(define-read-only (get-institution-info (institution principal))
  (map-get? authorized-institutions institution)
)

(define-read-only (get-cv-record (record-id uint))
  (map-get? cv-records record-id)
)

(define-read-only (get-student-records (student principal))
  (default-to (list) (map-get? student-records student))
)

(define-read-only (get-institution-records (institution principal))
  (default-to (list) (map-get? institution-records institution))
)

(define-read-only (get-record-verification (record-id uint))
  (map-get? record-verifications record-id)
)

(define-read-only (get-skill-endorsement (endorsement-id uint))
  (map-get? skill-endorsements endorsement-id)
)

(define-read-only (get-student-endorsements (student principal))
  (default-to (list) (map-get? student-endorsements student))
)

(define-read-only (verify-record-hash (record-id uint) (provided-hash (string-ascii 64)))
  (match (map-get? cv-records record-id)
    record-data (is-eq (get verification-hash record-data) provided-hash)
    false
  )
)

(define-read-only (get-total-student-records (student principal))
  (len (get-student-records student))
)



(define-public (add-authorized-institution 
  (institution principal) 
  (name (string-ascii 50))
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (ok (map-set authorized-institutions institution {
      name: name,
      verified: true,
      added-at: stacks-block-height
    }))
  )
)

(define-public (remove-authorized-institution (institution principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (ok (map-delete authorized-institutions institution))
  )
)

(define-public (add-cv-record
  (student principal)
  (record-type (string-ascii 20))
  (title (string-ascii 100))
  (description (string-ascii 500))
  (issue-date uint)
  (expiry-date (optional uint))
  (verification-hash (string-ascii 64))
  (ipfs-hash (optional (string-ascii 46)))
)
  (let ((record-id (var-get next-record-id)))
    (begin
      (asserts! (is-authorized-institution tx-sender) ERR-NOT-AUTHORIZED)
      (asserts! (> (len title) u0) ERR-INVALID-INPUT)
      (asserts! (> (len verification-hash) u0) ERR-INVALID-INPUT)
      (asserts! (> issue-date u0) ERR-INVALID-INPUT)
      
      (map-set cv-records record-id {
        student: student,
        institution: tx-sender,
        record-type: record-type,
        title: title,
        description: description,
        issue-date: issue-date,
        expiry-date: expiry-date,
        verification-hash: verification-hash,
        ipfs-hash: ipfs-hash,
        created-at: stacks-block-height,
        verified: true
      })
      
      (map-set student-records student 
        (unwrap! (as-max-len? 
          (append (get-student-records student) record-id) u50) 
          ERR-INVALID-INPUT
        )
      )
      
      (map-set institution-records tx-sender
        (unwrap! (as-max-len?
          (append (get-institution-records tx-sender) record-id) u100)
          ERR-INVALID-INPUT
        )
      )
      
      (var-set next-record-id (+ record-id u1))
      (print {event: "record-added", record-id: record-id, student: student, institution: tx-sender})
      (ok record-id)
    )
  )
)

(define-public (verify-record (record-id uint))
  (match (map-get? cv-records record-id)
    record-data
      (begin
        (map-set record-verifications record-id {
          verifier: tx-sender,
          verified-at: stacks-block-height,
          status: "verified"
        })
        (print {event: "record-verified", record-id: record-id, verifier: tx-sender})
        (ok true)
      )
    ERR-RECORD-NOT-FOUND
  )
)

(define-public (endorse-skill
  (record-id uint)
  (skill-name (string-ascii 50))
  (proficiency-level (string-ascii 20))
)
  (let ((endorsement-id (var-get next-endorsement-id)))
    (match (map-get? cv-records record-id)
      record-data
        (begin
          (asserts! (is-authorized-institution tx-sender) ERR-NOT-AUTHORIZED)
          (asserts! (> (len skill-name) u0) ERR-INVALID-INPUT)
          (asserts! (> (len proficiency-level) u0) ERR-INVALID-INPUT)
          
          (map-set skill-endorsements endorsement-id {
            record-id: record-id,
            endorser: tx-sender,
            skill-name: skill-name,
            proficiency-level: proficiency-level,
            endorsed-at: stacks-block-height,
            active: true
          })
          
          (map-set student-endorsements (get student record-data)
            (unwrap! (as-max-len?
              (append (get-student-endorsements (get student record-data)) endorsement-id) u100)
              ERR-INVALID-INPUT
            )
          )
          
          (var-set next-endorsement-id (+ endorsement-id u1))
          (print {event: "skill-endorsed", endorsement-id: endorsement-id, record-id: record-id, skill: skill-name})
          (ok endorsement-id)
        )
      ERR-RECORD-NOT-FOUND
    )
  )
)

(define-public (update-record-status 
  (record-id uint) 
  (new-status bool)
)
  (match (map-get? cv-records record-id)
    record-data
      (begin
        (asserts! (is-eq tx-sender (get institution record-data)) ERR-NOT-AUTHORIZED)
        (ok (map-set cv-records record-id 
          (merge record-data {verified: new-status})
        ))
      )
    ERR-RECORD-NOT-FOUND
  )
)

(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (ok (var-set contract-owner new-owner))
  )
)

(define-public (bulk-add-records 
  (records (list 10 {
    student: principal,
    record-type: (string-ascii 20),
    title: (string-ascii 100),
    description: (string-ascii 500),
    issue-date: uint,
    expiry-date: (optional uint),
    verification-hash: (string-ascii 64),
    ipfs-hash: (optional (string-ascii 46))
  }))
)
  (begin
    (asserts! (is-authorized-institution tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map add-single-record records))
  )
)

(define-private (add-single-record 
  (record {
    student: principal,
    record-type: (string-ascii 20),
    title: (string-ascii 100),
    description: (string-ascii 500),
    issue-date: uint,
    expiry-date: (optional uint),
    verification-hash: (string-ascii 64),
    ipfs-hash: (optional (string-ascii 46))
  })
)
  (unwrap! (add-cv-record
    (get student record)
    (get record-type record)
    (get title record)
    (get description record)
    (get issue-date record)
    (get expiry-date record)
    (get verification-hash record)
    (get ipfs-hash record)
  ) u0)
)

(define-read-only (is-record-expired (record-id uint))
  (match (map-get? cv-records record-id)
    record-data
      (match (get expiry-date record-data)
        expiry (> stacks-block-height expiry)
        false
      )
    false
  )
)

(define-read-only (get-valid-student-records (student principal))
  (filter is-valid-record-id (get-student-records student))
)

(define-private (is-valid-record-id (record-id uint))
  (match (map-get? cv-records record-id)
    record-data 
      (and 
        (get verified record-data)
        (not (is-record-expired record-id))
      )
    false
  )
)

(define-public (revoke-record (record-id uint))
  (match (map-get? cv-records record-id)
    record-data
      (begin
        (asserts! (is-eq tx-sender (get institution record-data)) ERR-NOT-AUTHORIZED)
        (ok (map-set cv-records record-id 
          (merge record-data {verified: false})
        ))
      )
    ERR-RECORD-NOT-FOUND
  )
)

(define-read-only (get-record-count-by-institution (institution principal))
  (len (get-institution-records institution))
)

(define-read-only (get-student-record-summary (student principal))
  (let ((record-ids (get-student-records student)))
    {
      total: (len record-ids),
      valid: (len (get-valid-student-records student)),
      record-ids: record-ids
    }
  )
)

(define-public (batch-verify-records (record-ids (list 10 uint)))
  (begin
    (ok (map verify-single-record record-ids))
  )
)

(define-private (verify-single-record (record-id uint))
  (match (map-get? cv-records record-id)
    record-data
      (begin
        (map-set record-verifications record-id {
          verifier: tx-sender,
          verified-at: stacks-block-height,
          status: "batch-verified"
        })
        true
      )
    false
  )
)

(define-public (revoke-skill-endorsement (endorsement-id uint))
  (match (map-get? skill-endorsements endorsement-id)
    endorsement-data
      (begin
        (asserts! (is-eq tx-sender (get endorser endorsement-data)) ERR-NOT-AUTHORIZED)
        (ok (map-set skill-endorsements endorsement-id
          (merge endorsement-data {active: false})
        ))
      )
    ERR-SKILL-NOT-FOUND
  )
)

(define-read-only (get-active-student-endorsements (student principal))
  (filter is-active-endorsement (get-student-endorsements student))
)

(define-private (is-active-endorsement (endorsement-id uint))
  (match (map-get? skill-endorsements endorsement-id)
    endorsement-data (get active endorsement-data)
    false
  )
)

(define-public (grant-access
  (viewer principal)
  (access-type (string-ascii 20))
  (duration-blocks (optional uint))
)
  (let ((access-id (var-get next-access-id)))
    (begin
      (asserts! (not (is-eq tx-sender viewer)) ERR-INVALID-INPUT)
      (asserts! (> (len access-type) u0) ERR-INVALID-INPUT)
      
      (map-set access-grants access-id {
        student: tx-sender,
        viewer: viewer,
        access-type: access-type,
        granted-at: stacks-block-height,
        expires-at: (match duration-blocks
          blocks (some (+ stacks-block-height blocks))
          none
        ),
        revoked: false,
        last-accessed: none,
        access-count: u0
      })
      
      (map-set student-access-grants tx-sender
        (unwrap! (as-max-len?
          (append (default-to (list) (map-get? student-access-grants tx-sender)) access-id) u50)
          ERR-INVALID-INPUT
        )
      )
      
      (map-set viewer-access-grants viewer
        (unwrap! (as-max-len?
          (append (default-to (list) (map-get? viewer-access-grants viewer)) access-id) u50)
          ERR-INVALID-INPUT
        )
      )
      
      (var-set next-access-id (+ access-id u1))
      (print {event: "access-granted", access-id: access-id, student: tx-sender, viewer: viewer})
      (ok access-id)
    )
  )
)

(define-public (revoke-access (access-id uint))
  (match (map-get? access-grants access-id)
    access-data
      (begin
        (asserts! (is-eq tx-sender (get student access-data)) ERR-NOT-AUTHORIZED)
        (ok (map-set access-grants access-id
          (merge access-data {revoked: true})
        ))
      )
    ERR-ACCESS-NOT-FOUND
  )
)

(define-public (record-access (access-id uint))
  (match (map-get? access-grants access-id)
    access-data
      (begin
        (asserts! (is-eq tx-sender (get viewer access-data)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get revoked access-data)) ERR-ACCESS-DENIED)
        (asserts! (not (is-access-expired access-id)) ERR-ACCESS-EXPIRED)
        
        (ok (map-set access-grants access-id
          (merge access-data {
            last-accessed: (some stacks-block-height),
            access-count: (+ (get access-count access-data) u1)
          })
        ))
      )
    ERR-ACCESS-NOT-FOUND
  )
)

(define-read-only (check-access (student principal) (viewer principal))
  (let ((access-ids (default-to (list) (map-get? student-access-grants student))))
    (ok (get has-access (fold check-viewer-access access-ids {viewer: viewer, has-access: false})))
  )
)

(define-private (check-viewer-access (access-id uint) (state {viewer: principal, has-access: bool}))
  (if (get has-access state)
    state
    (match (map-get? access-grants access-id)
      access-data
        (if (and
              (is-eq (get viewer access-data) (get viewer state))
              (not (get revoked access-data))
              (not (is-access-expired access-id)))
          {viewer: (get viewer state), has-access: true}
          state
        )
      state
    )
  )
)

(define-read-only (is-access-expired (access-id uint))
  (match (map-get? access-grants access-id)
    access-data
      (match (get expires-at access-data)
        expiry (>= stacks-block-height expiry)
        false
      )
    true
  )
)

(define-read-only (get-access-grant (access-id uint))
  (map-get? access-grants access-id)
)

(define-read-only (get-student-access-grants (student principal))
  (default-to (list) (map-get? student-access-grants student))
)

(define-read-only (get-viewer-access-grants (viewer principal))
  (default-to (list) (map-get? viewer-access-grants viewer))
)

(define-read-only (get-active-access-grants (student principal))
  (filter is-active-access (get-student-access-grants student))
)

(define-private (is-active-access (access-id uint))
  (match (map-get? access-grants access-id)
    access-data
      (and
        (not (get revoked access-data))
        (not (is-access-expired access-id))
      )
    false
  )
)

(define-read-only (get-student-records-with-access (student principal))
  (let ((has-access (unwrap! (check-access student tx-sender) (err ERR-ACCESS-DENIED))))
    (asserts! has-access (err ERR-ACCESS-DENIED))
    (ok (get-student-records student))
  )
)

(define-read-only (get-access-statistics (student principal))
  (let ((access-ids (get-student-access-grants student)))
    (ok {
      total-grants: (len access-ids),
      active-grants: (len (get-active-access-grants student)),
      total-accesses: (fold count-accesses access-ids u0)
    })
  )
)

(define-private (count-accesses (access-id uint) (total uint))
  (match (map-get? access-grants access-id)
    access-data (+ total (get access-count access-data))
    total
  )
)
