;; pitch-detection-algorithm
;; A smart contract for precise instrument tuning through audio analysis

;; Data Structures
(define-map pitch-data
    {note: (string-ascii 3)}  ;; e.g., "A4", "C#3"
    {
        frequency: uint,      ;; in Hz * 100 (for 2 decimal precision)
        tolerance: uint       ;; acceptable deviation in cents
    }
)

(define-map pitch-analysis-results
    {session-id: uint}
    {
        detected-frequency: uint,    ;; measured frequency * 100
        target-note: (string-ascii 3),
        deviation: uint,             ;; deviation in cents
        timestamp: uint
    })

(define-data-var analysis-counter uint u0)

;; Constants
(define-constant ERR-INVALID-FREQUENCY (err u100))
(define-constant ERR-INVALID-NOTE (err u101))
(define-constant ERR-ANALYSIS-NOT-FOUND (err u102))
(define-constant ERR-INVALID-SESSION (err u103))

;; Reference pitch data
(define-data-var concert-pitch-a4 uint u44000) ;; 440.00 Hz
(define-data-var default-tolerance uint u5) ;; 5 cents

;; Administrative Functions
(define-public (set-concert-pitch (new-pitch uint))
    (begin
        (asserts! (> new-pitch u40000) ERR-INVALID-FREQUENCY) ;; Must be > 400 Hz
        (asserts! (< new-pitch u45000) ERR-INVALID-FREQUENCY) ;; Must be < 450 Hz
        (var-set concert-pitch-a4 new-pitch)
        (ok true)
    )
)

(define-public (set-note-data (note (string-ascii 3)) (freq uint) (tol uint))
    (begin
        (asserts! (is-valid-note note) ERR-INVALID-NOTE)
        (asserts! (and (>= freq u2000) (<= freq u800000)) ERR-INVALID-FREQUENCY)
        (map-set pitch-data {note: note} {frequency: freq, tolerance: tol})
        (ok true)
    )
)

;; Core Analysis Functions
(define-public (analyze-pitch (frequency uint) (note (string-ascii 3)))
    (let
        (
            (current-counter (var-get analysis-counter))
            (target-data (unwrap! (map-get? pitch-data {note: note}) ERR-INVALID-NOTE))
            (deviation-cents (calculate-cents-deviation frequency (get frequency target-data)))
        )
        (begin
            (map-set pitch-analysis-results
                {session-id: current-counter}
                {
                    detected-frequency: frequency,
                    target-note: note,
                    deviation: deviation-cents,
                    timestamp: burn-block-height
                }
            )
            (var-set analysis-counter (+ current-counter u1))
            (ok deviation-cents)
        )
    )
)

(define-public (get-analysis-result (session-id uint))
    (match (map-get? pitch-analysis-results {session-id: session-id})
        result (ok result)
        ERR-ANALYSIS-NOT-FOUND
    )
)

;; Utility Functions
(define-private (calculate-cents-deviation (detected uint) (target uint))
    (if (>= detected target)
        (- detected target)
        (- target detected)
    )
)

(define-private (is-valid-note (note (string-ascii 3)))
    (let
        (
            (valid-notes (list "A0" "A#0" "B0" "C1" "C#1" "D1" "D#1" "E1" "F1" "F#1" "G1" "G#1"
                              "A1" "A#1" "B1" "C2" "C#2" "D2" "D#2" "E2" "F2" "F#2" "G2" "G#2"
                              "A2" "A#2" "B2" "C3" "C#3" "D3" "D#3" "E3" "F3" "F#3" "G3" "G#3"
                              "A3" "A#3" "B3" "C4" "C#4" "D4" "D#4" "E4" "F4" "F#4" "G4" "G#4"
                              "A4" "A#4" "B4" "C5" "C#5" "D5" "D#5" "E5" "F5" "F#5" "G5" "G#5"
                              "A5" "A#5" "B5" "C6" "C#6" "D6" "D#6" "E6" "F6" "F#6" "G6" "G#6"
                              "A6" "A#6" "B6" "C7" "C#7" "D7" "D#7" "E7" "F7" "F#7" "G7" "G#7"
                              "A7" "A#7" "B7" "C8"))
        )
        (is-some (index-of valid-notes note))
    )
)

;; Initialization
(map-set pitch-data {note: "A4"} {frequency: u44000, tolerance: u5})  ;; 440.00 Hz
(map-set pitch-data {note: "A3"} {frequency: u22000, tolerance: u5})  ;; 220.00 Hz
(map-set pitch-data {note: "C4"} {frequency: u26163, tolerance: u5})  ;; 261.63 Hz
(map-set pitch-data {note: "E4"} {frequency: u32963, tolerance: u5})  ;; 329.63 Hz

