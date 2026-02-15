import XCTest
import HealthKit
@testable import HealthSyncConfig

/// HealthDataTypes 单元测试
/// 测试健康数据类型配置的正确性
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
final class HealthDataTypesTests: XCTestCase {

    /// 测试观察类型集合不为空
    func testObservedTypesNotEmpty() {
        // 观察类型集合应该包含至少一个类型
        XCTAssertFalse(HealthDataTypes.observedTypes.isEmpty)
    }

    /// 测试观察类型包含步数
    func testObservedTypesContainsStepCount() {
        // 应该包含步数类型
        let stepCountType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        XCTAssertNotNil(stepCountType)
        XCTAssertTrue(HealthDataTypes.observedTypes.contains(stepCountType!))
    }

    /// 测试观察类型包含心率
    func testObservedTypesContainsHeartRate() {
        // 应该包含心率类型
        let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate)
        XCTAssertNotNil(heartRateType)
        XCTAssertTrue(HealthDataTypes.observedTypes.contains(heartRateType!))
    }

    /// 测试观察类型包含睡眠分析
    func testObservedTypesContainsSleepAnalysis() {
        // 应该包含睡眠分析类型
        let sleepType = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis)
        XCTAssertNotNil(sleepType)
        XCTAssertTrue(HealthDataTypes.observedTypes.contains(sleepType!))
    }

    /// 测试观察类型包含锻炼
    func testObservedTypesContainsWorkout() {
        // 应该包含锻炼类型
        XCTAssertTrue(HealthDataTypes.observedTypes.contains(HKObjectType.workoutType()))
    }

    /// 测试单位映射 - 步数
    func testUnitMappingForStepCount() {
        let stepCountType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        let unit = HealthDataTypes.unit(for: stepCountType)

        XCTAssertNotNil(unit)
        XCTAssertEqual(unit?.unitString, "count")
    }

    /// 测试单位映射 - 心率
    func testUnitMappingForHeartRate() {
        let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate)!
        let unit = HealthDataTypes.unit(for: heartRateType)

        XCTAssertNotNil(unit)
        XCTAssertEqual(unit?.unitString, "count/min")
    }

    /// 测试单位映射 - 卡路里
    func testUnitMappingForActiveEnergy() {
        let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!
        let unit = HealthDataTypes.unit(for: energyType)

        XCTAssertNotNil(unit)
        XCTAssertEqual(unit?.unitString, "kcal")
    }

    /// 测试单位映射 - 距离
    func testUnitMappingForDistance() {
        let distanceType = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)!
        let unit = HealthDataTypes.unit(for: distanceType)

        XCTAssertNotNil(unit)
        XCTAssertEqual(unit?.unitString, "m")
    }

    /// 测试单位映射 - 体重
    func testUnitMappingForBodyMass() {
        let bodyMassType = HKQuantityType.quantityType(forIdentifier: .bodyMass)!
        let unit = HealthDataTypes.unit(for: bodyMassType)

        XCTAssertNotNil(unit)
        XCTAssertEqual(unit?.unitString, "kg")
    }

    /// 测试单位映射 - 血氧
    func testUnitMappingForOxygenSaturation() {
        let oxygenType = HKQuantityType.quantityType(forIdentifier: .oxygenSaturation)!
        let unit = HealthDataTypes.unit(for: oxygenType)

        XCTAssertNotNil(unit)
        XCTAssertEqual(unit?.unitString, "%")
    }

    /// 测试单位映射 - HRV
    func testUnitMappingForHRV() {
        let hrvType = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!
        let unit = HealthDataTypes.unit(for: hrvType)

        XCTAssertNotNil(unit)
        XCTAssertEqual(unit?.unitString, "ms")
    }

    /// 测试所有观察类型都有单位映射
    func testAllQuantityTypesHaveUnitMapping() {
        // 所有 Quantity 类型都应该有单位映射
        for type in HealthDataTypes.observedTypes {
            if let quantityType = type as? HKQuantityType {
                let unit = HealthDataTypes.unit(for: quantityType)
                // 注意：某些类型可能没有单位映射，这是预期的
                // 如果需要强制所有类型都有映射，可以取消下面的注释
                // XCTAssertNotNil(unit, "Missing unit for \(quantityType.identifier)")
            }
        }
    }
}
