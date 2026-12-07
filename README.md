# ReceiptReader

An on-device receipt reader for iOS 17+ and macOS 14+ (Swift package, Apple Vision). A receipt photo goes in. Vendor, date, total and tax come out, each with a confidence, as one fixed JSON shape. Nothing leaves the device.

## JSON shape

```json
{"schemaVersion":2,
 "vendor":{"value":"Corner Cafe","confidence":0.92},
 "date":{"value":"2026-03-14","confidence":0.88},
 "total":{"value":"12.34","confidence":0.95},
 "tax":{"value":"0.98","confidence":0.7},
 "lineItems":[{"name":"Cafe Latte","price":"4.50","confidence":0.9},
              {"name":"Blueberry Muffin","price":"3.25","confidence":0.85}],
 "paymentMethod":null}
```

A missing field is `value: null, confidence: 0`. Money is a decimal string. Details: `docs/contract.md`, schema: `schema/receipt.v2.schema.json`.

## Usage

```swift
import ReceiptReader

let result = try await ReceiptReader().read(cgImage)
print(result.total.value ?? "no total", result.total.confidence)
let json = try result.jsonData()
```

## Labeling your own photos

Keep real photos outside the repo (default `~/ReceiptPhotos`, or set `RECEIPT_PHOTOS_DIR`).
`swift run receipt-label --dir ~/ReceiptPhotos` drafts `expected.json` there; correct it by hand.
`swift run receipt-score --dir ~/ReceiptPhotos` then scores the reader against it.

## License

MIT
