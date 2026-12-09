//
//  SelectStationLocationViewModelTests.swift
//  WeatherXMTests
//
//  Created by Pantelis Giazitsis on 3/4/25.
//

import Testing
import Toolkit
@testable import WeatherXM
import DomainLayer
import CoreLocation

private class LocationDelegate: SelectStationLocationViewModelDelegate {
	var locationUpdatedCalled = false

	func locationUpdated(with device: DeviceDetails) {
		locationUpdatedCalled = true
	}
}

@Suite(.serialized)
@MainActor
struct SelectStationLocationViewModelTests {
	let viewModel: SelectStationLocationViewModel
	let deviceLocationUseCase: MockDeviceLocationUseCase
	let meUseCase: MockMeUseCase
	private let delegate: LocationDelegate
	let cancellableWrapper: CancellableWrapper = .init()

	init() {
		let device = DeviceDetails.mockDevice
		delegate = LocationDelegate()
		deviceLocationUseCase = .init()
		meUseCase = .init()
		viewModel = .init(device: device,
						  deviceLocationUseCase: deviceLocationUseCase,
						  meUseCase: meUseCase,
						  delegate: delegate)
	}

	@Test func initialSelectedCoordinate() {
		// Must be available right away, without waiting for the map to move
		let initialCoordinate = viewModel.locationViewModel.selectedCoordinate
		#expect(viewModel.selectedCoordinate != nil)
		#expect(viewModel.selectedCoordinate?.latitude == initialCoordinate.latitude)
		#expect(viewModel.selectedCoordinate?.longitude == initialCoordinate.longitude)
	}

	@Test func selectedCoordinateFollowsLocationViewModel() {
		let coordinate = CLLocationCoordinate2D(latitude: 37.98, longitude: 23.71)
		viewModel.locationViewModel.selectedCoordinate = coordinate
		#expect(viewModel.selectedCoordinate?.latitude == coordinate.latitude)
		#expect(viewModel.selectedCoordinate?.longitude == coordinate.longitude)
	}

	@Test func handleConfirmTapWithInitialCoordinate() async throws {
		#expect(!delegate.locationUpdatedCalled)
		viewModel.handleConfirmTap()
		try await Task.sleep(for: .seconds(1))
		#expect(delegate.locationUpdatedCalled)
	}

	@Test func handleConfirmTap() async throws {
		let coordinate = CLLocationCoordinate2D(latitude: 0.0, longitude: 0.0)
		viewModel.updatedSelectedCoordinate(coordinate: coordinate)
		#expect(viewModel.selectedCoordinate?.latitude == coordinate.latitude)
		#expect(viewModel.selectedCoordinate?.longitude == coordinate.longitude)

		#expect(!delegate.locationUpdatedCalled)
		viewModel.handleConfirmTap()
		try await Task.sleep(for: .seconds(1))
		#expect(delegate.locationUpdatedCalled)
	}
}

private class LocationMapDelegate: SelectLocationMapViewModelDelegate {
	var coordinate: CLLocationCoordinate2D?
	var resolvedLocation: DeviceLocation?

	func updatedSelectedCoordinate(coordinate: CLLocationCoordinate2D?) {
		self.coordinate = coordinate
	}

	func updatedResolvedLocation(location: DeviceLocation?) {
		self.resolvedLocation = location
	}
}

@Suite(.serialized)
@MainActor
struct SelectLocationMapViewModelTests {
	let viewModel: SelectLocationMapViewModel
	private let delegate: LocationMapDelegate
	/// Differs from the coordinate returned by `MockDeviceLocationUseCase` (0, 0)
	let initialCoordinate = CLLocationCoordinate2D(latitude: 37.98, longitude: 23.71)

	init() {
		delegate = LocationMapDelegate()
		viewModel = .init(useCase: MockDeviceLocationUseCase(),
						  explorerUseCase: MockExplorerUseCase(),
						  initialCoordinate: initialCoordinate,
						  delegate: delegate)
	}

	@Test func initialCoordinateIsSelected() {
		#expect(viewModel.selectedCoordinate.latitude == initialCoordinate.latitude)
		#expect(viewModel.selectedCoordinate.longitude == initialCoordinate.longitude)
	}

	/// The selection must be updated without any map camera callback (the map is never created in this test)
	@Test func handleSearchResultTapUpdatesSelectionImmediately() {
		var mapCenter: CLLocationCoordinate2D?
		viewModel.mapControls.setMapCenter = { mapCenter = $0 }

		viewModel.handleSearchResultTap(result: .init(id: "124", description: "Search result"))

		#expect(viewModel.selectedCoordinate.latitude == 0.0)
		#expect(viewModel.selectedCoordinate.longitude == 0.0)
		#expect(delegate.coordinate?.latitude == 0.0)
		#expect(delegate.coordinate?.longitude == 0.0)
		#expect(viewModel.selectedDeviceLocation?.id == "124")
		#expect(delegate.resolvedLocation?.id == "124")
		#expect(mapCenter?.latitude == 0.0)
		#expect(mapCenter?.longitude == 0.0)
	}

	@Test func moveToUserLocationUpdatesSelection() async throws {
		var mapCenter: CLLocationCoordinate2D?
		viewModel.mapControls.setMapCenter = { mapCenter = $0 }

		viewModel.moveToUserLocation()
		try await Task.sleep(for: .seconds(1))

		#expect(viewModel.selectedCoordinate.latitude == 0.0)
		#expect(viewModel.selectedCoordinate.longitude == 0.0)
		#expect(delegate.coordinate?.latitude == 0.0)
		#expect(delegate.coordinate?.longitude == 0.0)
		#expect(mapCenter?.latitude == 0.0)
		#expect(mapCenter?.longitude == 0.0)
	}
}
