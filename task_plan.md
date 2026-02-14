# HealthSync Implementation Plan

## Project Goal
Build a robust, background-enabled iOS application to silently synchronize HealthKit data to a remote server using a "Store-and-Forward" architecture.

## Architecture Overview
- **Pattern**: Event-Driven + Local Cache Forwarding
- **Core Strategy**: `HKObserverQuery` triggers background wakes -> Data queried & saved to disk -> `URLSession` background task uploads file.
- **Constraints**: 30s background execution limit, strict memory limits (50MB), encrypted HealthKit data when locked.

## Phase 1: Core Architecture (Foundation)
- [ ] **Scaffold Core Managers**: Create `HealthSyncCoordinator`, `HealthKitManager`, `LocalCacheManager`, `BackgroundSessionManager`.
- [ ] **Implement Local Cache**:
    - [ ] JSON serialization of `HKSample`.
    - [ ] Atomic file writes with `.completeUntilFirstUserAuthentication` protection.
    - [ ] File queue management (stage, pending, cleanup).
- [ ] **Implement HealthKit Logic**:
    - [ ] Permission request flow.
    - [ ] `HKObserverQuery` setup for background delivery.
    - [ ] `HKAnchoredObjectQuery` for differential updates.
    - [ ] Anchor persistence via `UserDefaults`.
- [ ] **Implement Background Uploads**:
    - [ ] `URLSession` background configuration.
    - [ ] Handling `urlSessionDidFinishEvents`.

## Phase 2: User Experience (UX)
- [ ] **Onboarding Flow**:
    - [ ] Welcome screen explaining "Silent Sync".
    - [ ] Privacy & Trust screen before system permission prompt.
    - [ ] "Don't Force Quit" education.
- [ ] **Dashboard**:
    - [ ] Sync status indicator (Running/Waiting/Error).
    - [ ] Daily stats summary (e.g., "Uploaded 500 samples today").
    - [ ] Activity Log (recent sync attempts).
- [ ] **Widget**:
    - [ ] Medium widget showing status & last sync time.
    - [ ] App Group setup for data sharing between App and Widget.

## Phase 3: Robustness & Reliability
- [ ] **Background Task Scheduler**:
    - [ ] Implement `BGAppRefreshTask` (fallback).
    - [ ] Implement `BGProcessingTask` (nightly heavy sync).
    - [ ] Handle expiration handlers (clean shutdown).
- [ ] **Memory Safety**:
    - [ ] Implement batching for `HKAnchoredObjectQuery` to prevent OOM.
- [ ] **Error Handling**:
    - [ ] Network retry logic (via file retention).
    - [ ] Locked device handling (graceful failure).
- [ ] **Logging**:
    - [ ] Persistent file-based logs for debugging background issues.

## Risks & Mitigations
- **System Throttling**: Educate users that sync is "near real-time", not instant.
- **Force Quit**: Detect if user killed app and warn them on next launch.
- **Data Privacy**: Ensure all temp files are destroyed after upload.
