/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import CoreLocation
import WebKit

/// Backs `navigator.geolocation` for widgets (see geolocation.js).
@objc(HCLocation)
final class HCLocation: NSObject {
    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var waitingForResponse: [NSNumber: WKScriptMessage] = [:]
    private var currentPosition: String?
    private var serviceStarted = false

    @objc override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }

    private func respond(to callbackId: NSNumber, _ message: WKScriptMessage, with position: String) {
        message.webView?.evaluateJavaScript(
            "__UBCallbacks__.call(\(callbackId), \(position))",
            completionHandler: nil
        )
    }

    private func startService() {
        guard !serviceStarted else { return }

        // needs NSLocationUsageDescription in the Info.plist
        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }
        locationManager.startUpdatingLocation()
        serviceStarted = true
    }

    private func stopService() {
        guard serviceStarted else { return }

        locationManager.stopUpdatingLocation()
        currentPosition = nil
        serviceStarted = false
    }

    private func positionJSON(_ location: CLLocation, _ placemark: CLPlacemark) -> String? {
        let street = [placemark.thoroughfare, placemark.subThoroughfare]
            .compactMap { $0 }
            .joined(separator: " ")
        let coords: [String: Any] = [
            "latitude": location.coordinate.latitude,
            "longitude": location.coordinate.longitude,
            "altitude": location.altitude,
            "accuracy": location.horizontalAccuracy,
            "altitudeAccuracy": location.verticalAccuracy,
            "heading": location.course,
            "speed": location.speed
        ]
        let address: [String: Any] = [
            "street": street,
            "city": placemark.locality ?? "",
            "zip": placemark.postalCode ?? "",
            "country": placemark.country ?? "",
            "state": placemark.administrativeArea ?? "",
            "CountryCode": placemark.isoCountryCode ?? ""
        ]
        let position: [String: Any] = [
            "position": [
                "timestamp": location.timestamp.timeIntervalSince1970 * 1000,
                "coords": coords
            ] as [String: Any],
            "address": address
        ]

        guard
            JSONSerialization.isValidJSONObject(position),
            let data = try? JSONSerialization.data(withJSONObject: position)
        else { return nil }
        return String(decoding: data, as: UTF8.self)
    }
}

extension HCLocation: WKScriptMessageHandler {
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard
            let body = message.body as? [String: Any],
            let callbackId = body["callbackId"] as? NSNumber,
            let type = body["type"] as? String
        else { return }

        switch type {
        case "registerCallback":
            startService()
            waitingForResponse[callbackId] = message
            if let position = currentPosition {
                respond(to: callbackId, message, with: position)
            }
        case "removeCallback":
            waitingForResponse[callbackId] = nil
            if waitingForResponse.isEmpty {
                stopService()
            }
        default:
            break
        }
    }
}

extension HCLocation: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        geocoder.cancelGeocode()
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            guard
                let self = self,
                let placemark = placemarks?.first,
                let position = self.positionJSON(location, placemark)
            else { return }

            self.currentPosition = position
            for (callbackId, message) in self.waitingForResponse {
                self.respond(to: callbackId, message, with: position)
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        NSLog("location error: %@", error.localizedDescription)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // permission was granted after the first request: make sure updates flow
        if serviceStarted {
            manager.startUpdatingLocation()
        }
    }
}
