import CoreMotion
import FitUpCore

/// Steps from the iPhone's own motion chip. No watch, HealthKit or paid Apple account needed.
enum StepCounter {
    enum Access { case unavailable, notAsked, blocked, on }

    static var access: Access {
        guard CMPedometer.isStepCountingAvailable() else { return .unavailable }
        return switch CMPedometer.authorizationStatus() {
        case .authorized: .on
        case .notDetermined: .notAsked
        default: .blocked
        }
    }

    /// Steps in a player day, which runs from 4 AM to 4 AM. Nil when they can't be read.
    static func steps(on day: DayKey, calendar: Calendar) async -> Int? {
        func start(_ day: DayKey) -> Date {
            calendar.date(bySettingHour: DayKey.rolloverHour, minute: 0, second: 0, of: day.date(calendar: calendar))!
        }
        let (from, to) = (start(day), min(.now, start(day.adding(1, calendar: calendar))))
        guard CMPedometer.isStepCountingAvailable(), from < to else { return nil }
        let pedometer = CMPedometer()
        return await withCheckedContinuation { done in
            pedometer.queryPedometerData(from: from, to: to) { @Sendable data, _ in
                done.resume(returning: data?.numberOfSteps.intValue)
            }
        }
    }
}
