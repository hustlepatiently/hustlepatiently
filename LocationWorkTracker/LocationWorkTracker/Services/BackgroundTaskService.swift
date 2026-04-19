import BackgroundTasks
import SwiftData
import Foundation

final class BackgroundTaskService {
    static let shared = BackgroundTaskService()

    private let taskIdentifier = "com.locationworktracker.locationping"
    private var container: ModelContainer?

    private init() {}

    func setContainer(_ container: ModelContainer) {
        self.container = container
    }

    func registerHandlers() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: taskIdentifier,
            using: nil
        ) { [weak self] task in
            self?.handleLocationPingTask(task as! BGAppRefreshTask)
        }
    }

    func scheduleNextPing() {
        guard let container else { return }
        let context = ModelContext(container)
        let settings = fetchOrCreateSettings(context: context)
        let nextDate = settings.nextPingDate()

        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = nextDate

        try? BGTaskScheduler.shared.submit(request)

        settings.lastScheduledPingDate = nextDate
        try? context.save()
    }

    private func handleLocationPingTask(_ task: BGAppRefreshTask) {
        // Reschedule immediately so the chain survives a crash
        scheduleNextPing()

        guard let container else {
            task.setTaskCompleted(success: false)
            return
        }

        let taskItem = Task {
            do {
                let slotType = DayRecord.slotType()
                let reading = try await LocationService.shared.fetchAndCreateReading(
                    slotType: slotType,
                    source: .backgroundTask
                )
                let context = ModelContext(container)
                saveReading(reading, slotType: slotType, context: context)
                task.setTaskCompleted(success: true)
            } catch {
                task.setTaskCompleted(success: false)
            }
        }

        task.expirationHandler = {
            taskItem.cancel()
        }
    }

    private func saveReading(_ reading: LocationReading, slotType: LocationReading.SlotType, context: ModelContext) {
        let today = DayRecord.normalizedDate()
        let dayRecord = fetchOrCreateDayRecord(for: today, context: context)

        switch slotType {
        case .morning:
            // Only overwrite if new reading has better accuracy
            if let existing = dayRecord.amReading, existing.accuracy <= reading.accuracy {
                return
            }
            dayRecord.amReading = reading
        case .evening:
            if let existing = dayRecord.pmReading, existing.accuracy <= reading.accuracy {
                return
            }
            dayRecord.pmReading = reading
        }

        context.insert(reading)
        try? context.save()
    }

    private func fetchOrCreateDayRecord(for date: Date, context: ModelContext) -> DayRecord {
        let descriptor = FetchDescriptor<DayRecord>(
            predicate: #Predicate { $0.normalizedDate == date }
        )
        if let existing = try? context.fetch(descriptor).first {
            return existing
        }
        let record = DayRecord(normalizedDate: date)
        context.insert(record)
        return record
    }

    private func fetchOrCreateSettings(context: ModelContext) -> AppSettings {
        let descriptor = FetchDescriptor<AppSettings>()
        if let existing = try? context.fetch(descriptor).first {
            return existing
        }
        let settings = AppSettings()
        context.insert(settings)
        try? context.save()
        return settings
    }
}
