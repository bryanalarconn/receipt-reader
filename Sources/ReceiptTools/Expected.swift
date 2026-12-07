public struct ExpectedEntry: Codable, Sendable, Equatable {
    public var vendor, date, total, tax: String?
    public init(vendor: String?, date: String?, total: String?, tax: String?) {
        self.vendor = vendor; self.date = date; self.total = total; self.tax = tax
    }
}
public typealias ExpectedFile = [String: ExpectedEntry]  // key = image file name

public struct ExpectedItem: Codable, Sendable, Equatable {
    public var name, price: String
    public init(name: String, price: String) { self.name = name; self.price = price }
}
public typealias ExpectedItemsFile = [String: [ExpectedItem]]  // key = image file name
