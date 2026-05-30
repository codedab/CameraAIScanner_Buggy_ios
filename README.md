# CameraAIScanner — BUGGY VERSION (Evaluation Copy)

This version contains **14 intentional bugs** seeded across the codebase for system evaluation purposes.

---

## Bug Manifest

### CaptureSessionManager.swift
| # | Location | Bug | Expected Behaviour | Impact |
|---|----------|-----|--------------------|--------|
| 1 | `sessionQueue` init | Queue created without `.userInitiated` QoS | Should use `qos: .userInitiated` | Session runs at background priority → FPS drops |
| 2 | `setupSession()` | `sessionPreset = .low` (192×144) | Should be `.hd1280x720` | Tiny frames wreck ML accuracy |
| 3 | `setupSession()` | Frame rate never locked | Must set `activeVideoMin/MaxFrameDuration` to 30 FPS | Device free-runs, often drops to 15 FPS in dim light |
| 4 | `videoOutput` | `alwaysDiscardsLateVideoFrames = false` | Should be `true` | Vision queue backs up → memory spike → FPS collapse |
| 5 | `start()` | Called on calling thread (main) | Must dispatch to `sessionQueue` | Blocks main thread / UI freeze at launch |

### CameraViewModel.swift
| # | Location | Bug | Expected Behaviour | Impact |
|---|----------|-----|--------------------|--------|
| 6 | `textRecognitionRequest` | `recognitionLevel = .fast` | Should be `.accurate` | Misses characters, poor quality OCR |
| 7 | `textRecognitionRequest` | `usesLanguageCorrection = false` | Should be `true` | Garbled, uncorrected text output |
| 8 | `processPixelBuffer` | `isProcessing` guard removed | Should `return` when already processing | Vision requests pile up → memory spike |
| 9 | `processPixelBuffer` | Vision `perform` called on main thread | Must be dispatched to `.userInitiated` global queue | UI freezes on every frame |
| 10 | `processPixelBuffer` | `isProcessing` never set to `true` | Must be set before Vision call | Spinner never shows; guard (Bug 8) always passes |
| 11 | `handleTextRecognition` | `recognizedTexts += newTexts` (append) | Should replace: `self.recognizedTexts = newTexts` | Array grows forever → memory leak |
| 12 | `updateFPS()` | FPS window is 10 s | Should be 0.5 s | Counter barely ticks, always shows stale/zero |

### OverlayView.swift
| # | Location | Bug | Expected Behaviour | Impact |
|---|----------|-----|--------------------|--------|
| 13 | `wrongBoundingBox()` | Y-axis not flipped | `y = (1 - box.origin.y - box.height) * size.height` | All bounding boxes drawn upside-down |

### CameraView.swift
| # | Location | Bug | Expected Behaviour | Impact |
|---|----------|-----|--------------------|--------|
| 14 | `body` | `.onDisappear` missing | `session.stop()` must be called | Camera stays running after leaving view → battery drain |

---

## Build
Same as the clean version — open `CameraAIScanner.xcodeproj`, select your scheme, run on device.
