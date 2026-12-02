import CoreLocation
import XCTest
import RoutePreviewKit

final class MapCoordinateTransformTests: XCTestCase {
    func testMainlandCoordinateUsesGCJ02Offset() {
        let wgs84 = CLLocationCoordinate2D(latitude: 39.908823, longitude: 116.397470)
        let mapCoordinate = MapCoordinateTransform.coordinateForMap(wgs84)

        XCTAssertEqual(mapCoordinate.latitude, 39.910226, accuracy: 0.00001)
        XCTAssertEqual(mapCoordinate.longitude, 116.403714, accuracy: 0.00001)
        XCTAssertGreaterThan(abs(mapCoordinate.latitude - wgs84.latitude), 0.001)
        XCTAssertGreaterThan(abs(mapCoordinate.longitude - wgs84.longitude), 0.001)
    }

    func testInverseMapCoordinateReturnsWGS84() {
        let originals = [
            CLLocationCoordinate2D(latitude: 31.230416, longitude: 121.473701),
            CLLocationCoordinate2D(latitude: 22.5431, longitude: 114.0579)
        ]

        for original in originals {
            let mapCoordinate = MapCoordinateTransform.coordinateForMap(original)
            let restored = MapCoordinateTransform.coordinateFromMap(mapCoordinate)

            XCTAssertGreaterThan(abs(mapCoordinate.longitude - original.longitude), 0.001)
            XCTAssertEqual(restored.latitude, original.latitude, accuracy: 0.000001)
            XCTAssertEqual(restored.longitude, original.longitude, accuracy: 0.000001)
        }
    }

    func testCoordinatesOutsideMainlandChinaRemainUnchanged() {
        let coordinates = [
            CLLocationCoordinate2D(latitude: 37.3349, longitude: -122.0090),
            CLLocationCoordinate2D(latitude: 22.3193, longitude: 114.1694),
            CLLocationCoordinate2D(latitude: 22.1987, longitude: 113.5439),
            CLLocationCoordinate2D(latitude: 25.0330, longitude: 121.5654),
            CLLocationCoordinate2D(latitude: 47.9184, longitude: 106.9177)
        ]

        for coordinate in coordinates {
            let transformed = MapCoordinateTransform.coordinateForMap(coordinate)
            XCTAssertEqual(transformed.latitude, coordinate.latitude, accuracy: 0)
            XCTAssertEqual(transformed.longitude, coordinate.longitude, accuracy: 0)
            let restored = MapCoordinateTransform.coordinateFromMap(coordinate)
            XCTAssertEqual(restored.latitude, coordinate.latitude, accuracy: 0)
            XCTAssertEqual(restored.longitude, coordinate.longitude, accuracy: 0)
        }
    }
}
