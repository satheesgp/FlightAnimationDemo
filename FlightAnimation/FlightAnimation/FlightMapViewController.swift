//  FlightMapViewController.swift
//  FlightAnimation
//
//  Created by the Satheesh on 12/10/25.

import UIKit
import MapKit

class FlightMapViewController: UIViewController, UITextFieldDelegate {
    let mapView = MKMapView()
    let fromTextField = UITextField()
    let toTextField = UITextField()
    let showFlightButton = UIButton(type: .system)
    var flightImageView: UIImageView?

    // Store coordinates for animation
    var fromCoordinate: CLLocationCoordinate2D?
    var toCoordinate: CLLocationCoordinate2D?
    
    var shouldAnimateFlightIcon = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        // Configure text fields
        fromTextField.placeholder = "From City"
        fromTextField.borderStyle = .roundedRect
        fromTextField.delegate = self
        fromTextField.translatesAutoresizingMaskIntoConstraints = false

        toTextField.placeholder = "To City"
        toTextField.borderStyle = .roundedRect
        toTextField.delegate = self
        toTextField.translatesAutoresizingMaskIntoConstraints = false

        // Configure button
        showFlightButton.setTitle("Show Flight", for: .normal)
        showFlightButton.addTarget(self, action: #selector(showFlightTapped), for: .touchUpInside)
        showFlightButton.translatesAutoresizingMaskIntoConstraints = false

        // Configure map view
        mapView.translatesAutoresizingMaskIntoConstraints = false
        mapView.delegate = self

        // Add subviews
        view.addSubview(fromTextField)
        view.addSubview(toTextField)
        view.addSubview(showFlightButton)
        view.addSubview(mapView)

        // Layout
        NSLayoutConstraint.activate([
            fromTextField.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            fromTextField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            fromTextField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            fromTextField.heightAnchor.constraint(equalToConstant: 40),

            toTextField.topAnchor.constraint(equalTo: fromTextField.bottomAnchor, constant: 12),
            toTextField.leadingAnchor.constraint(equalTo: fromTextField.leadingAnchor),
            toTextField.trailingAnchor.constraint(equalTo: fromTextField.trailingAnchor),
            toTextField.heightAnchor.constraint(equalToConstant: 40),

            showFlightButton.topAnchor.constraint(equalTo: toTextField.bottomAnchor, constant: 14),
            showFlightButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            mapView.topAnchor.constraint(equalTo: showFlightButton.bottomAnchor, constant: 20),
            mapView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mapView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    @objc func showFlightTapped() {
        guard let fromCity = fromTextField.text, !fromCity.isEmpty,
              let toCity = toTextField.text, !toCity.isEmpty else {
            showAlert("Please enter both cities.")
            return
        }
        geocodeCityPair(from: fromCity, to: toCity)
    }

    func geocodeCityPair(from: String, to: String) {
        let geocoder = CLGeocoder()
        let group = DispatchGroup()
        var fromCoordinate: CLLocationCoordinate2D?
        var toCoordinate: CLLocationCoordinate2D?
        var errorMessage: String?

        group.enter()
        geocoder.geocodeAddressString(from) { placemarks, error in
            if let coordinate = placemarks?.first?.location?.coordinate {
                fromCoordinate = coordinate
            } else {
                errorMessage = "Could not find location for 'From' city."
            }
            group.leave()
        }

        group.enter()
        geocoder.geocodeAddressString(to) { placemarks, error in
            if let coordinate = placemarks?.first?.location?.coordinate {
                toCoordinate = coordinate
            } else {
                errorMessage = "Could not find location for 'To' city."
            }
            group.leave()
        }

        group.notify(queue: .main) {
            if let errorMessage = errorMessage {
                self.showAlert(errorMessage)
            } else if let fromCoord = fromCoordinate, let toCoord = toCoordinate {
                self.fromCoordinate = fromCoord
                self.toCoordinate = toCoord
                self.showFlightPath(from: fromCoord, to: toCoord)
            }
        }
    }

    func showFlightPath(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) {
        mapView.removeAnnotations(mapView.annotations)
        mapView.removeOverlays(mapView.overlays)
        flightImageView?.removeFromSuperview()

        // Add pins
        let fromAnnotation = MKPointAnnotation()
        fromAnnotation.coordinate = from
        fromAnnotation.title = "From"

        let toAnnotation = MKPointAnnotation()
        toAnnotation.coordinate = to
        toAnnotation.title = "To"
        mapView.addAnnotations([fromAnnotation, toAnnotation])

        // Add line
        let polyline = MKGeodesicPolyline(coordinates: [from, to], count: 2)
        mapView.addOverlay(polyline)

        // Zoom
        let region = MKCoordinateRegion(center: midpoint(from, to), latitudinalMeters: 2000000, longitudinalMeters: 2000000)
        mapView.setRegion(region, animated: true)
        mapView.layoutIfNeeded()

        shouldAnimateFlightIcon = true
    }

    func midpoint(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        let lat = (a.latitude + b.latitude) / 2
        let lon = (a.longitude + b.longitude) / 2
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    func animateFlightIcon(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) {
        // Remove existing icon
        flightImageView?.removeFromSuperview()

        let airplaneImage = UIImage(systemName: "airplane")?.withRenderingMode(.alwaysTemplate) ?? UIImage(systemName: "circle.fill")
        let flightIcon = UIImageView(image: airplaneImage)
        flightIcon.tintColor = .systemBlue
        flightIcon.frame = CGRect(x: 0, y: 0, width: 36, height: 36)
        flightIcon.center = mapView.convert(from, toPointTo: mapView)
        mapView.addSubview(flightIcon)
        self.flightImageView = flightIcon

        // Animate along line
        let duration: TimeInterval = 2.0
        let fromPoint = mapView.convert(from, toPointTo: mapView)
        let toPoint = mapView.convert(to, toPointTo: mapView)
        flightIcon.center = fromPoint
        UIView.animate(withDuration: duration, delay: 0, options: [.curveEaseInOut], animations: {
            flightIcon.center = toPoint
        }, completion: nil)
    }

    func showAlert(_ message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

extension FlightMapViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        if overlay is MKPolyline {
            let renderer = MKPolylineRenderer(overlay: overlay)
            renderer.strokeColor = .systemBlue
            renderer.lineWidth = 3
            renderer.lineDashPattern = [6, 6]
            return renderer
        }
        return MKOverlayRenderer(overlay: overlay)
    }
    
    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        if shouldAnimateFlightIcon, let from = fromCoordinate, let to = toCoordinate {
            shouldAnimateFlightIcon = false
            animateFlightIcon(from: from, to: to)
        }
    }
}
