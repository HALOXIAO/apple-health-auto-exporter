import HealthKit

/// HealthKit 数据类型配置
/// 注意：HealthKit 在 macOS 13.0+ 才可用，此模块主要用于 iOS/watchOS 平台
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
public enum HealthDataTypes {

    /// The set of HealthKit types the app observes and syncs.
    public static let observedTypes: Set<HKSampleType> = {
        var types: Set<HKSampleType> = []

        // Quantity Types
        let quantityIdentifiers: [HKQuantityTypeIdentifier] = [
            .stepCount,
            .activeEnergyBurned,
            .distanceWalkingRunning,
            .heartRate,
            .restingHeartRate,
            .walkingHeartRateAverage,
            .heartRateVariabilitySDNN,
            .oxygenSaturation,
            .bodyMass,
            .height,
            .bodyMassIndex
        ]

        for id in quantityIdentifiers {
            if let type = HKQuantityType.quantityType(forIdentifier: id) {
                types.insert(type)
            }
        }

        // Category Types
        if let sleepType = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) {
            types.insert(sleepType)
        }

        // Workout Type
        types.insert(HKObjectType.workoutType())

        return types
    }()

    /// Mapping for unit conversion
    /// Ensures consistent units before serialization
    public static func unit(for type: HKQuantityType) -> HKUnit? {
        let identifier = HKQuantityTypeIdentifier(rawValue: type.identifier)

        switch identifier {
        case .stepCount, .bodyMassIndex:
            return .count()
        case .activeEnergyBurned:
            return .kilocalorie()
        case .distanceWalkingRunning, .height:
            return .meter()
        case .heartRate, .restingHeartRate, .walkingHeartRateAverage:
            return HKUnit.count().unitDivided(by: .minute())
        case .heartRateVariabilitySDNN:
            return .secondUnit(with: .milli)
        case .oxygenSaturation:
            return .percent()
        case .bodyMass:
            return .gramUnit(with: .kilo)
        default:
            return nil
        }
    }
}
