import Foundation
import IOKit.hid

public final class HIDDeviceMonitor: ObservableObject {
    @Published public private(set) var connectedMice: [ConnectedMouse] = []

    private var manager: IOHIDManager?
    private let isPreview: Bool

    public init() {
        self.isPreview = false
        setupManager()
    }

    public init(previewMice: [ConnectedMouse]) {
        self.isPreview = true
        self.connectedMice = previewMice
    }

    deinit {
        if let manager {
            IOHIDManagerUnscheduleFromRunLoop(
                manager,
                CFRunLoopGetMain(),
                CFRunLoopMode.defaultMode.rawValue
            )
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        }
    }

    public func refresh() {
        guard !isPreview else { return }
        guard let manager,
              let deviceSet = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>
        else {
            DispatchQueue.main.async { [weak self] in
                self?.connectedMice = []
            }
            return
        }

        var mice: [ConnectedMouse] = []
        var seenIDs: Set<String> = []

        for device in deviceSet {
            let name = (IOHIDDeviceGetProperty(device, kIOHIDProductKey as CFString) as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? "HID Mouse"
            let manufacturer = (IOHIDDeviceGetProperty(device, kIOHIDManufacturerKey as CFString) as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? "Generic"
            let vendorID = (IOHIDDeviceGetProperty(device, kIOHIDVendorIDKey as CFString) as? Int) ?? 0
            let productID = (IOHIDDeviceGetProperty(device, kIOHIDProductIDKey as CFString) as? Int) ?? 0
            let transport = (IOHIDDeviceGetProperty(device, kIOHIDTransportKey as CFString) as? String) ?? "USB / Wireless"
            let locationID = (IOHIDDeviceGetProperty(device, kIOHIDLocationIDKey as CFString) as? Int) ?? 0

            let uniqueID = "\(vendorID)-\(productID)-\(locationID)-\(name)"
            guard !seenIDs.contains(uniqueID) else { continue }
            seenIDs.insert(uniqueID)

            mice.append(
                ConnectedMouse(
                    id: uniqueID,
                    name: name.isEmpty ? "HID Mouse" : name,
                    manufacturer: manufacturer.isEmpty ? "Generic" : manufacturer,
                    vendorID: vendorID,
                    productID: productID,
                    transport: transport
                )
            )
        }

        mice.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        DispatchQueue.main.async { [weak self] in
            self?.connectedMice = mice
        }
    }

    private func setupManager() {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        self.manager = manager

        let matching: [String: Any] = [
            kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
            kIOHIDDeviceUsageKey: kHIDUsage_GD_Mouse
        ]
        IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)

        let context = Unmanaged.passUnretained(self).toOpaque()
        let callback: IOHIDDeviceCallback = { context, _, _, _ in
            guard let context else { return }
            let monitor = Unmanaged<HIDDeviceMonitor>.fromOpaque(context).takeUnretainedValue()
            monitor.refresh()
        }

        IOHIDManagerRegisterDeviceMatchingCallback(manager, callback, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, callback, context)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        refresh()
    }
}
