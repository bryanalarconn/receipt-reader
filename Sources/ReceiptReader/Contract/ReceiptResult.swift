import Foundation

public struct ReceiptField: Codable, Sendable, Equatable {
    public let value: String?
    public let confidence: Double

    public static let missing = ReceiptField(value: nil, confidence: 0)

    public init(value: String?, confidence: Double) {
        self.value = value
        self.confidence = value == nil ? 0 : (min(max(confidence, 0), 1) * 100).rounded() / 100
    }

    private enum CodingKeys: String, CodingKey { case value, confidence }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(value: try c.decode(String?.self, forKey: .value),
                  confidence: try c.decode(Double.self, forKey: .confidence))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        if let value { try c.encode(value, forKey: .value) } else { try c.encodeNil(forKey: .value) }
        try c.encode(confidence, forKey: .confidence)
    }
}

public struct ReceiptResult: Codable, Sendable, Equatable {
    public let schemaVersion: Int
    public let vendor, date, total, tax: ReceiptField

    public static let empty = ReceiptResult(vendor: .missing, date: .missing, total: .missing, tax: .missing)

    public init(vendor: ReceiptField, date: ReceiptField, total: ReceiptField, tax: ReceiptField) {
        schemaVersion = 1
        self.vendor = vendor
        self.date = date
        self.total = total
        self.tax = tax
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, vendor, date, total, tax, lineItems, paymentMethod
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        vendor = try c.decode(ReceiptField.self, forKey: .vendor)
        date = try c.decode(ReceiptField.self, forKey: .date)
        total = try c.decode(ReceiptField.self, forKey: .total)
        tax = try c.decode(ReceiptField.self, forKey: .tax)
        guard try c.decodeNil(forKey: .lineItems), try c.decodeNil(forKey: .paymentMethod) else {
            throw DecodingError.dataCorruptedError(forKey: .lineItems, in: c,
                debugDescription: "lineItems and paymentMethod must be null in v1")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(schemaVersion, forKey: .schemaVersion)
        try c.encode(vendor, forKey: .vendor)
        try c.encode(date, forKey: .date)
        try c.encode(total, forKey: .total)
        try c.encode(tax, forKey: .tax)
        try c.encodeNil(forKey: .lineItems)
        try c.encodeNil(forKey: .paymentMethod)
    }

    public func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(self)
    }
}
