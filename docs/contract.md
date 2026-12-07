# Contract, schema version 2

The reader returns one JSON object. Schema: `schema/receipt.v2.schema.json` (JSON Schema 2020-12).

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

Rules:
- All seven keys are always present. No other keys.
- A missing field is `"value": null, "confidence": 0`.
- `date.value` is `YYYY-MM-DD`.
- Money (`total`, `tax`) is a decimal string with exactly two decimals, `.` separator, no thousands separator, no currency sign. Never a JSON number, so iOS and Android give the same bytes.
- `confidence` is a number from 0 to 1, rounded to 2 decimals.
- `lineItems` is always an array, `[]` when none are found. Each item is `{"name", "price", "confidence"}`: `price` follows the money rule, `confidence` the confidence rule.
- `paymentMethod` is always `null`.
- Change this shape only with a `schemaVersion` bump.
