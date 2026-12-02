import CoreGraphics
import CoreLocation
import Foundation

/// Converts WGS-84 coordinates to the GCJ-02 datum used by mainland Chinese
/// map data. Raw Core Location samples remain WGS-84 in storage and exports.
/// This conversion is applied only at map presentation boundaries.
public enum MapCoordinateTransform {
    public static func coordinateForMap(_ coordinate: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        guard CLLocationCoordinate2DIsValid(coordinate), isMainlandChina(coordinate) else {
            return coordinate
        }

        let (latitudeDelta, longitudeDelta) = delta(for: coordinate)
        return CLLocationCoordinate2D(
            latitude: coordinate.latitude + latitudeDelta,
            longitude: coordinate.longitude + longitudeDelta
        )
    }

    public static func coordinatesForMap(_ coordinates: [CLLocationCoordinate2D]) -> [CLLocationCoordinate2D] {
        coordinates.map(coordinateForMap)
    }

    /// Converts a coordinate received from a China-adjusted map camera back to
    /// the WGS-84 coordinate used by the editable model.
    public static func coordinateFromMap(_ coordinate: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        guard CLLocationCoordinate2DIsValid(coordinate),
              isMainlandChina(coordinate) else {
            return coordinate
        }

        var estimate = coordinate
        for _ in 0..<3 {
            let (latitudeDelta, longitudeDelta) = delta(for: estimate)
            estimate = CLLocationCoordinate2D(
                latitude: coordinate.latitude - latitudeDelta,
                longitude: coordinate.longitude - longitudeDelta
            )
        }
        return isMainlandChina(estimate) ? estimate : coordinate
    }

    // Uses the China polygons from Moves’ vendored public-domain Natural Earth
    // admin-0 dataset. A bounding box alone would also include nearby countries.
    private struct MainlandCoverage: @unchecked Sendable {
        // CGPath lacks a Sendable annotation. Store only an immutable copy.
        let path: CGPath
        let bounds: CGRect
    }

    private static let mainlandCoverage: MainlandCoverage? = {
        guard let url = Bundle.module.url(forResource: "MainlandChina", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rings = try? JSONDecoder().decode([[[Double]]].self, from: data) else { return nil }
        let outline = CGMutablePath()
        for ring in rings {
            outline.addLines(between: ring.map { CGPoint(x: $0[0], y: $0[1]) })
            outline.closeSubpath()
        }
        guard let path = outline.copy() else { return nil }
        return MainlandCoverage(path: path, bounds: path.boundingBoxOfPath)
    }()

    private static func isMainlandChina(_ coordinate: CLLocationCoordinate2D) -> Bool {
        guard (17...54).contains(coordinate.latitude),
              (73...135).contains(coordinate.longitude) else { return false }
        let point = CGPoint(x: coordinate.longitude, y: coordinate.latitude)
        guard let mainlandCoverage, mainlandCoverage.bounds.contains(point) else { return false }
        return mainlandCoverage.path.contains(point, using: .evenOdd)
    }

    private static func delta(for coordinate: CLLocationCoordinate2D) -> (Double, Double) {
        let latitude = coordinate.latitude
        let longitude = coordinate.longitude
        let x = longitude - 105.0
        let y = latitude - 35.0
        let latitudeTerm = transformLatitude(x: x, y: y)
        let longitudeTerm = transformLongitude(x: x, y: y)
        let radians = latitude * .pi / 180.0
        let magic = 1.0 - 0.00669342162296594323 * sin(radians) * sin(radians)
        let squareRootMagic = sqrt(magic)
        let latitudeDelta = (latitudeTerm * 180.0)
            / ((6_378_245.0 * (1.0 - 0.00669342162296594323))
                / (magic * squareRootMagic) * .pi)
        let longitudeDelta = (longitudeTerm * 180.0)
            / (6_378_245.0 / squareRootMagic * cos(radians) * .pi)
        return (latitudeDelta, longitudeDelta)
    }

    private static func transformLatitude(x: Double, y: Double) -> Double {
        var value = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y
            + 0.1 * x * y + 0.2 * sqrt(abs(x))
        value += (20.0 * sin(6.0 * x * .pi) + 20.0 * sin(2.0 * x * .pi)) * 2.0 / 3.0
        value += (20.0 * sin(y * .pi) + 40.0 * sin(y / 3.0 * .pi)) * 2.0 / 3.0
        value += (160.0 * sin(y / 12.0 * .pi) + 320.0 * sin(y * .pi / 30.0)) * 2.0 / 3.0
        return value
    }

    private static func transformLongitude(x: Double, y: Double) -> Double {
        var value = 300.0 + x + 2.0 * y + 0.1 * x * x
            + 0.1 * x * y + 0.1 * sqrt(abs(x))
        value += (20.0 * sin(6.0 * x * .pi) + 20.0 * sin(2.0 * x * .pi)) * 2.0 / 3.0
        value += (20.0 * sin(x * .pi) + 40.0 * sin(x / 3.0 * .pi)) * 2.0 / 3.0
        value += (150.0 * sin(x / 12.0 * .pi) + 300.0 * sin(x * .pi / 30.0)) * 2.0 / 3.0
        return value
    }
}
