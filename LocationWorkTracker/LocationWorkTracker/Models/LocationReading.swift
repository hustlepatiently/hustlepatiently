import Foundation
import SwiftData

@Model
final class LocationReading {
    var id: UUID
    var timestamp: Date
    var latitude: Double
    var longitude: Double
    var administrativeArea: String?
    var country: String?
    var isoCountryCode: String?
    var locality: String?
    var accuracy: Double
    var source: ReadingSource
    var slotType: SlotType

    enum ReadingSource: String, Codable {
        case backgroundTask
        case foregroundManual
    }

    enum SlotType: String, Codable {
        case morning
        case evening
    }

    init(
        timestamp: Date,
        latitude: Double,
        longitude: Double,
        administrativeArea: String?,
        country: String?,
        isoCountryCode: String?,
        locality: String?,
        accuracy: Double,
        source: ReadingSource,
        slotType: SlotType
    ) {
        self.id = UUID()
        self.timestamp = timestamp
        self.latitude = latitude
        self.longitude = longitude
        self.administrativeArea = administrativeArea
        self.country = country
        self.isoCountryCode = isoCountryCode
        self.locality = locality
        self.accuracy = accuracy
        self.source = source
        self.slotType = slotType
    }

    var displayLocation: String {
        if let state = administrativeArea, let ctry = country {
            return "\(state), \(ctry)"
        }
        return administrativeArea ?? country ?? "Unknown"
    }
}
