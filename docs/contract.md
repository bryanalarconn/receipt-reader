# Contract, schema version 1

The reader returns one JSON object. Schema: `schema/receipt.v1.schema.json` (JSON Schema 2020-12).

```json
{"schemaVersion":1,
 "vendor":{"value":"Corner Cafe","confidence":0.92},
 "date":{"value":"2026-03-14","confidence":0.88},
 "total":{"value":"12.34","confidence":0.95},
 "tax":{"value":"0.98","confidence":0.7},
 "lineItems":null,
 "paymentMethod":null}
```

Rules:
- All seven keys are always present. No other keys.
- A missing field is `"value": null, "confidence": 0`.
- `date.value` is `YYYY-MM-DD`.
- Money (`total`, `tax`) is a decimal string with exactly two decimals, `.` separator, no thousands separator, no currency sign. Never a JSON number, so iOS and Android give the same bytes.
- `confidence` is a number from 0 to 1, rounded to 2 decimals.
- `lineItems` and `paymentMethod` are always `null` in v1.
- Change this shape only with a `schemaVersion` bump.
