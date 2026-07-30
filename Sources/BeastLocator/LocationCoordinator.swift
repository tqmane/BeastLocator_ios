import Foundation
import CoreLocation
import CoreMotion
import BeastLocatorShared

@MainActor
protocol LocationCoordinatorDelegate: AnyObject {
    func locationCoordinator(_ coordinator: LocationCoordinator, didUpdateLocation location: CLLocation)
    func locationCoordinator(_ coordinator: LocationCoordinator, didUpdateHeading heading: Double)
    func locationCoordinatorDidChangeAuthorization(_ coordinator: LocationCoordinator)
    func locationCoordinator(_ coordinator: LocationCoordinator, didFail error: Error?)
    func locationCoordinatorDidEnterDestinationRegion(_ coordinator: LocationCoordinator)
    func locationCoordinatorDidExitDestinationRegion(_ coordinator: LocationCoordinator)
}

@MainActor
final class LocationCoordinator: NSObject, @preconcurrency CLLocationManagerDelegate {
    weak var delegate: LocationCoordinatorDelegate?

    private let manager = CLLocationManager()
    private let motionManager = CMMotionManager()
    private var currentCompassMode: CompassSensorMode = .rotationVector
    private var currentDestination: DestinationCoordinate?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
        manager.pausesLocationUpdatesAutomatically = false
    }

    var authorizationStatus: CLAuthorizationStatus {
        manager.authorizationStatus
    }

    var accuracyAuthorization: CLAccuracyAuthorization {
        manager.accuracyAuthorization
    }

    var locationServicesEnabled: Bool {
        CLLocationManager.locationServicesEnabled()
    }

    @discardableResult
    func requestWhenInUseAuthorization() -> Bool {
        guard AppRuntime.canRequestLocationAuthorization else {
            return false
        }
        manager.requestWhenInUseAuthorization()
        return true
    }

    @discardableResult
    func requestAlwaysAuthorization() -> Bool {
        guard AppRuntime.canRequestLocationAuthorization else {
            return false
        }
        manager.requestAlwaysAuthorization()
        return true
    }

    func configureLocationUpdates(sceneActive: Bool, backgroundEnabled: Bool) {
        let shouldRun = sceneActive || backgroundEnabled
        guard shouldRun, locationServicesEnabled else {
            manager.stopUpdatingLocation()
            manager.stopMonitoringSignificantLocationChanges()
            manager.allowsBackgroundLocationUpdates = false
            manager.showsBackgroundLocationIndicator = false
            return
        }

        let backgroundCapable = backgroundEnabled && AppRuntime.supportsBackgroundLocation
        manager.allowsBackgroundLocationUpdates = backgroundCapable
        manager.showsBackgroundLocationIndicator = backgroundCapable
        manager.startUpdatingLocation()
        if backgroundCapable {
            manager.startMonitoringSignificantLocationChanges()
        } else {
            manager.stopMonitoringSignificantLocationChanges()
        }
    }

    func configureDestinationRegion(_ destination: DestinationCoordinate?, enableBackgroundRegion: Bool) {
        currentDestination = destination
        for region in manager.monitoredRegions {
            manager.stopMonitoring(for: region)
        }
        guard enableBackgroundRegion,
              AppRuntime.supportsBackgroundLocation,
              let destination else {
            return
        }
        let region = CLCircularRegion(
            center: CLLocationCoordinate2D(latitude: destination.lat, longitude: destination.lng),
            radius: AppConstants.arrivalThresholdMeters,
            identifier: "destination_geofence"
        )
        region.notifyOnEntry = true
        region.notifyOnExit = true
        manager.startMonitoring(for: region)
    }

    func startHeading(mode: CompassSensorMode) {
        currentCompassMode = mode
        stopHeading()
        guard AppRuntime.canUseMotionServices else {
            return
        }
        switch mode {
        case .rotationVector:
            if motionManager.isDeviceMotionAvailable {
                motionManager.deviceMotionUpdateInterval = 1.0 / 10.0
                // LocationCoordinator is MainActor-isolated. Receiving Core Motion
                // callbacks on a private queue violates that isolation in Swift 6
                // and aborts with swift_task_reportUnexpectedExecutor.
                motionManager.startDeviceMotionUpdates(using: .xMagneticNorthZVertical, to: .main) { [weak self] motion, _ in
                    guard let self, let motion else { return }
                    let heading = GeoMath.normalizeTo360((-motion.attitude.yaw) * 180 / .pi)
                    guard heading.isFinite else { return }
                    self.delegate?.locationCoordinator(self, didUpdateHeading: heading)
                }
            } else {
                manager.startUpdatingHeading()
            }
        case .legacyOrientation:
            manager.startUpdatingHeading()
        }
    }

    func stopHeading() {
        manager.stopUpdatingHeading()
        motionManager.stopDeviceMotionUpdates()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        delegate?.locationCoordinatorDidChangeAuthorization(self)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        delegate?.locationCoordinator(self, didUpdateLocation: location)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        delegate?.locationCoordinator(self, didFail: error)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        guard value >= 0 else { return }
        delegate?.locationCoordinator(self, didUpdateHeading: GeoMath.normalizeTo360(value))
    }

    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        delegate?.locationCoordinator(self, didFail: error)
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        delegate?.locationCoordinatorDidEnterDestinationRegion(self)
    }

    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        delegate?.locationCoordinatorDidExitDestinationRegion(self)
    }
}
