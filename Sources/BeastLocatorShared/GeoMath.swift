import Foundation
import CoreLocation

public enum GeoMath {
    public static func distanceMeters(from: DestinationCoordinate, to: DestinationCoordinate) -> CLLocationDistance {
        safeDistanceMeters(from: from, to: to) ?? .nan
    }

    public static func safeDistanceMeters(from: DestinationCoordinate, to: DestinationCoordinate) -> CLLocationDistance? {
        guard isFiniteCoordinate(from), isFiniteCoordinate(to) else { return nil }
        let distance = from.location.distance(from: to.location)
        guard distance.isFinite, distance >= 0 else { return nil }
        return distance
    }

    public static func bearingDegrees(from: DestinationCoordinate, to: DestinationCoordinate) -> Double {
        safeBearingDegrees(from: from, to: to) ?? .nan
    }

    public static func safeBearingDegrees(from: DestinationCoordinate, to: DestinationCoordinate) -> Double? {
        guard isFiniteCoordinate(from), isFiniteCoordinate(to) else { return nil }
        let lat1 = from.lat * .pi / 180
        let lon1 = from.lng * .pi / 180
        let lat2 = to.lat * .pi / 180
        let lon2 = to.lng * .pi / 180
        let dLon = lon2 - lon1
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let radians = atan2(y, x)
        let bearing = normalizeTo360(radians * 180 / .pi)
        return bearing.isFinite ? bearing : nil
    }

    public static func cardinalFromBearing(_ bearing: Double) -> String {
        let directions = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        guard bearing.isFinite else { return directions[0] }
        let index = Int(((bearing + 22.5).truncatingRemainder(dividingBy: 360)) / 45) % directions.count
        return directions[index]
    }

    public static func normalizeTo360(_ value: Double) -> Double {
        guard value.isFinite else { return .nan }
        let mod = value.truncatingRemainder(dividingBy: 360)
        return mod < 0 ? mod + 360 : mod
    }

    public static func normalizeSignedRotation(_ value: Double) -> Double {
        guard value.isFinite else { return .nan }
        var normalized = value.truncatingRemainder(dividingBy: 360)
        if normalized > 180 { normalized -= 360 }
        if normalized < -180 { normalized += 360 }
        if abs(normalized) < 0.5 { return 0 }
        return normalized
    }

    public static func offsetFromDestination(
        destination: DestinationCoordinate,
        distanceMeters: Double,
        bearingDegrees: Double
    ) -> DestinationCoordinate {
        guard isFiniteCoordinate(destination),
              distanceMeters.isFinite,
              bearingDegrees.isFinite else {
            return destination
        }
        let earthRadius = 6_371_000.0
        let angularDistance = distanceMeters / earthRadius
        let bearing = bearingDegrees * .pi / 180
        let lat1 = destination.lat * .pi / 180
        let lon1 = destination.lng * .pi / 180

        let lat2 = asin(
            sin(lat1) * cos(angularDistance) +
            cos(lat1) * sin(angularDistance) * cos(bearing)
        )
        let lon2 = lon1 + atan2(
            sin(bearing) * sin(angularDistance) * cos(lat1),
            cos(angularDistance) - sin(lat1) * sin(lat2)
        )

        return DestinationCoordinate(lat: lat2 * 180 / .pi, lng: lon2 * 180 / .pi)
    }

    public static func buildCalibratedOffsetFromDestination(
        destination: DestinationCoordinate,
        targetDistanceMeters: Double,
        bearingDegrees: Double
    ) -> DestinationCoordinate {
        guard targetDistanceMeters > 0 else { return destination }
        var estimatedMeters = targetDistanceMeters
        var candidate = offsetFromDestination(
            destination: destination,
            distanceMeters: estimatedMeters,
            bearingDegrees: bearingDegrees
        )
        for _ in 0..<5 {
            let actual = distanceMeters(from: candidate, to: destination)
            let error = targetDistanceMeters - actual
            if abs(error) < 1 {
                return candidate
            }
            let safeActual = max(actual, 1)
            estimatedMeters = max(estimatedMeters * (targetDistanceMeters / safeActual), 0)
            candidate = offsetFromDestination(
                destination: destination,
                distanceMeters: estimatedMeters,
                bearingDegrees: bearingDegrees
            )
        }
        return candidate
    }

    public static func formattedCoordinate(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        return String(format: "%.6f", locale: Locale(identifier: "en_US_POSIX"), value)
    }

    public static func formattedDistanceValue(_ distanceMeters: Double) -> String {
        guard distanceMeters.isFinite else { return "--" }
        if distanceMeters >= 1000 {
            return String(format: "%.2f km", locale: Locale(identifier: "en_US_POSIX"), distanceMeters / 1000)
        }
        return "\(Int(distanceMeters.rounded())) m"
    }

    public static func formattedWidgetDistanceValue(_ distanceMeters: Double) -> String {
        guard distanceMeters.isFinite else { return "--" }
        if distanceMeters >= 1000 {
            let kilometers = distanceMeters / 1000
            if kilometers >= 100 {
                return String(format: "%.0f km", locale: Locale(identifier: "en_US_POSIX"), kilometers)
            }
            return String(format: "%.1f km", locale: Locale(identifier: "en_US_POSIX"), kilometers)
        }
        return "\(Int(distanceMeters.rounded())) m"
    }

    private static func isFiniteCoordinate(_ coordinate: DestinationCoordinate) -> Bool {
        coordinate.lat.isFinite && coordinate.lng.isFinite
    }
}
