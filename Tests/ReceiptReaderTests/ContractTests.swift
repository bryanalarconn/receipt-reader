import Foundation
import Testing
@testable import ReceiptReader

/// Checks keys against the schema's `required` list and values against its `pattern`s.
func assertMatchesSchema(_ json: Data, sourceLocation: SourceLocation = #_sourceLocation) throws {
    let schemaURL = RepoPaths.root().appendingPathComponent("schema/receipt.v1.schema.json")
    let schema = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: schemaURL)) as? [String: Any])
    let defs = try #require(schema["$defs"] as? [String: [String: Any]])
    func pattern(_ def: String) throws -> String {
        let props = try #require(defs[def]?["properties"] as? [String: [String: Any]])
        return try #require(props["value"]?["pattern"] as? String)
    }
    let object = try #require(JSONSerialization.jsonObject(with: json) as? [String: Any])
    let required = try #require(schema["required"] as? [String])
    #expect(Set(object.keys) == Set(required), sourceLocation: sourceLocation)
    for (key, def) in [("date", "dateField"), ("total", "moneyField"), ("tax", "moneyField")] {
        let field = try #require(object[key] as? [String: Any])
        if let value = field["value"] as? String {
            #expect(value.range(of: try pattern(def), options: .regularExpression) != nil, sourceLocation: sourceLocation)
        }
    }
}

struct ContractTests {
    @Test func emptyEncodesExactly() throws {
        let field = #"{"confidence":0,"value":null}"#
        let expected = #"{"date":\#(field),"lineItems":null,"paymentMethod":null,"schemaVersion":1,"tax":\#(field),"total":\#(field),"vendor":\#(field)}"#
        #expect(String(decoding: try ReceiptResult.empty.jsonData(), as: UTF8.self) == expected)
        try assertMatchesSchema(try ReceiptResult.empty.jsonData())
    }

    @Test func roundTrip() throws {
        let result = ReceiptResult(
            vendor: ReceiptField(value: "Cafe", confidence: 0.9),
            date: ReceiptField(value: "2026-03-14", confidence: 0.8),
            total: ReceiptField(value: "12.34", confidence: 0.95),
            tax: .missing)
        let data = try result.jsonData()
        try assertMatchesSchema(data)
        #expect(try JSONDecoder().decode(ReceiptResult.self, from: data) == result)
    }

    @Test(arguments: [("12.3", "12.30"), ("0.5", "0.50"), ("1234", "1234.00"), ("2.005", "2.01")])
    func money(input: String, expected: String) throws {
        #expect(MoneyString.format(try #require(Decimal(string: input, locale: Locale(identifier: "en_US_POSIX")))) == expected)
    }

    @Test func fieldRules() {
        #expect(ReceiptField(value: nil, confidence: 0.9).confidence == 0)
        #expect(ReceiptField(value: "x", confidence: 1.5).confidence == 1)
        #expect(ReceiptField(value: "x", confidence: -1).confidence == 0)
        #expect(ReceiptField(value: "x", confidence: 0.456).confidence == 0.46)
    }
}
