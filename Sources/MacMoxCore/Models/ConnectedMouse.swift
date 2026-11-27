import Foundation

public struct ConnectedMouse: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let manufacturer: String
    public let vendorID: Int
    public let productID: Int
    public let transport: String

    public init(
        id: String,
        name: String,
        manufacturer: String,
        vendorID: Int,
        productID: Int,
        transport: String
    ) {
        self.id = id
        self.name = name
        self.manufacturer = manufacturer
        self.vendorID = vendorID
        self.productID = productID
        self.transport = transport
    }

    public var vendorProductLabel: String {
        String(format: "0x%04X : 0x%04X", vendorID, productID)
    }
}
