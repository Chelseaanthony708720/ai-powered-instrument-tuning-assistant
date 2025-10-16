;; tuning-profile-database
;; A smart contract for managing instrument tuning profiles and historical tuning systems

;; Data Structures
(define-map tuning-profiles
    {profile-id: uint}
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        base-note: (string-ascii 3),
        base-frequency: uint,          ;; in Hz * 100
        temperament-type: (string-ascii 32),
        created-by: principal,
        creation-time: uint,
        is-public: bool
    }
)

(define-map profile-notes
    {profile-id: uint, note: (string-ascii 3)}
    {
        frequency: uint,     ;; in Hz * 100
        ratio: uint,         ;; ratio * 10000 relative to base frequency
        cents: int           ;; cents deviation from equal temperament
    }
)

(define-map user-preferences
    {user: principal}
    {
        default-profile-id: uint,
        preferred-pitch: uint,     ;; preferred A4 in Hz * 100
        custom-settings: (optional (string-ascii 256))
    }
)

;; Data Variables
(define-data-var profile-counter uint u0)
(define-data-var admin principal tx-sender)

;; Constants
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-UNAUTHORIZED (err u202))
(define-constant ERR-INVALID-PROFILE (err u203))
(define-constant ERR-INVALID-NOTE (err u204))
(define-constant ERR-INVALID-FREQUENCY (err u205))

;; Profile Management Functions
(define-public (create-tuning-profile
    (name (string-ascii 64))
    (description (string-ascii 256))
    (base-note (string-ascii 3))
    (base-frequency uint)
    (temperament-type (string-ascii 32))
    (is-public bool))
    (let
        ((new-profile-id (var-get profile-counter)))
        (begin
            (asserts! (is-valid-frequency base-frequency) ERR-INVALID-FREQUENCY)
            (map-set tuning-profiles
                {profile-id: new-profile-id}
                {
                    name: name,
                    description: description,
                    base-note: base-note,
                    base-frequency: base-frequency,
                    temperament-type: temperament-type,
                    created-by: tx-sender,
                    creation-time: burn-block-height,
                    is-public: is-public
                }
            )
            (var-set profile-counter (+ new-profile-id u1))
            (ok new-profile-id)
        )
    )
)

(define-public (add-profile-note
    (profile-id uint)
    (note (string-ascii 3))
    (frequency uint)
    (ratio uint)
    (cents int))
    (let
        ((profile (unwrap! (map-get? tuning-profiles {profile-id: profile-id}) ERR-NOT-FOUND)))
        (begin
            (asserts! (or
                (is-eq tx-sender (get created-by profile))
                (is-eq tx-sender (var-get admin))
            ) ERR-UNAUTHORIZED)
            (map-set profile-notes
                {profile-id: profile-id, note: note}
                {frequency: frequency, ratio: ratio, cents: cents}
            )
            (ok true)
        )
    )
)

(define-public (update-profile-visibility (profile-id uint) (new-visibility bool))
    (let
        ((profile (unwrap! (map-get? tuning-profiles {profile-id: profile-id}) ERR-NOT-FOUND)))
        (begin
            (asserts! (is-eq tx-sender (get created-by profile)) ERR-UNAUTHORIZED)
            (map-set tuning-profiles
                {profile-id: profile-id}
                (merge profile {is-public: new-visibility})
            )
            (ok true)
        )
    )
)

;; User Preference Functions
(define-public (set-user-preferences
    (default-profile-id uint)
    (preferred-pitch uint)
    (custom-settings (optional (string-ascii 256))))
    (begin
        (asserts! (is-valid-frequency preferred-pitch) ERR-INVALID-FREQUENCY)
        (map-set user-preferences
            {user: tx-sender}
            {
                default-profile-id: default-profile-id,
                preferred-pitch: preferred-pitch,
                custom-settings: custom-settings
            }
        )
        (ok true)
    )
)

(define-read-only (get-user-preferences (user principal))
    (match (map-get? user-preferences {user: user})
        preferences (ok preferences)
        ERR-NOT-FOUND
    )
)

;; Profile Query Functions
(define-read-only (get-profile (profile-id uint))
    (match (map-get? tuning-profiles {profile-id: profile-id})
        profile (ok profile)
        ERR-NOT-FOUND
    )
)

(define-read-only (get-profile-note (profile-id uint) (note (string-ascii 3)))
    (match (map-get? profile-notes {profile-id: profile-id, note: note})
        note-data (ok note-data)
        ERR-NOT-FOUND
    )
)

;; Utility Functions
(define-private (is-valid-frequency (freq uint))
    (and (>= freq u1000) (<= freq u800000))  ;; 10 Hz to 8000 Hz
)

;; Administrative Functions
(define-public (set-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (var-set admin new-admin)
        (ok true)
    )
)

;; Initialize with Equal Temperament Profile
(map-set tuning-profiles
    {profile-id: u0}
    {
        name: "Equal Temperament",
        description: "12-tone equal temperament (12-TET)",
        base-note: "A4",
        base-frequency: u44000,
        temperament-type: "12-TET",
        created-by: (var-get admin),
        creation-time: burn-block-height,
        is-public: true
    }
)

;; Set initial profile counter
(var-set profile-counter u1)


;; title: tuning-profile-database
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

