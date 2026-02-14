import Foundation
import HealthKit
import SwiftUI // For @Observable
import HealthSyncConfig
import HealthSyncModels
import HealthSyncUtilities

@Observable
public class SyncManager {
    public var isSyncing = false
    public var lastSyncDate: Date?
    public var error: AppError?

    private let healthStore = HKHealthStore()

    public init() {}

    public func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            Logger.healthKit.error("HealthKit not available on this device")
            await MainActor.run {
                self.error = .healthKitDataUnavailable
            }
            return
        }

        let types = HealthDataTypes.observedTypes
        // In a real app, you would separate read/share permissions
        do {
            try await healthStore.requestAuthorization(toShare: [], read: types)
            Logger.healthKit.info("Authorization requested")
        } catch {
            Logger.healthKit.error("Authorization failed: \(error.localizedDescription)")
            await MainActor.run {
                self.error = .healthKitAuthorizationDenied
            }
        }
    }

    public func performSync() async {
        guard !isSyncing else { return }

        await MainActor.run {
            isSyncing = true
            error = nil
        }

        Logger.sync.info("Starting sync...")

        do {
            // Simulation of sync logic
            // 1. Fetch data from HealthKit
            // 2. Prepare payload
            // 3. Upload/Process

            // Simulating network delay
            try await Task.sleep(nanoseconds: 2 * 1_000_000_000)

            // Simulating a random error for demonstration
            // throw URLError(.notConnectedToInternet)

            await MainActor.run {
                lastSyncDate = Date()
                isSyncing = false
            }
            Logger.sync.info("Sync completed successfully.")

        } catch {
            Logger.sync.error("Sync failed: \(error.localizedDescription)")
            await MainActor.run {
                if let urlError = error as? URLError, urlError.code == .notConnectedToInternet {
                    self.error = .networkUnavailable
                } else {
                    self.error = .unknown(error)
                }
                isSyncing = false
            }
        }
    }
}
