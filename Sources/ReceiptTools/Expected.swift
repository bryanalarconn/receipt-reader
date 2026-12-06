public struct ExpectedEntry: Codable, Sendable, Equatable {
    public var vendor, date, total, tax: String?
    public init(vendor: String?, date: String?, total: String?, tax: String?) {
        self.vendor = vendor; self.date = date; self.total = total; self.tax = tax
    }
}
public typealias ExpectedFile = [String: ExpectedEntry]  // key = image file name
