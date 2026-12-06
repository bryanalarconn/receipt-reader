# Plan: receipt-reader v1, photo to fields (steps 1-5)

Spec: `specs/active/v1-photo-to-fields.md` (approved 2026-12-06). Issue: bryanalarconn/receipt-reader#1
Loadout: ios
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-v1-photo-to-fields` (branch `feat/v1-photo-to-fields`)
GRAPH: `/Users/bryanalarcon/Projects/receipt-reader/graphify-out/graph.json` (the repo has no code yet, so there is nothing to query before step 1)

## Questions for Bryan
None block the build. The plan makes these small calls; say so if any is wrong:
- A1. Restaurant receipt with a tip: `total` is the final printed total, tip included.
- A2. Confidence is rounded to 2 decimals in the JSON, so iOS and Android can produce the same bytes later.
- A3. One Swift target holds the contract, the text layer and the rules, in separate folders. A grep check keeps Vision out of the rules folder. (Two targets would force an extra import on every user of the package.)
- A4. No outside dependencies at all (no swift-argument-parser). The three command-line tools read `--dir` by hand.
- A5. `expected.json` is one object keyed by image file name: `{"grocery.png":{"vendor":"...","date":"2026-11-14","total":"23.47","tax":"1.52"}}`. A field that is not on the receipt is `null`.
- A6. `receipt-label` refuses to run when `--dir` sits inside a Swift package (a `Package.swift` in the folder or any parent). That is how "writes nothing inside the repo" is enforced.

## Goal
Build steps 1-5 of the spec: the package and JSON contract, the Vision text layer, the synthetic set with its scorer, the first rules (synthetic set at 100%), and the labeling helper. Steps 6 and 7 are not built in this run.

## Read
- `CLAUDE.md`
- `decisions.md` (the 2026-12-06 lines)
- `specs/active/v1-photo-to-fields.md`
- `.agents/skills/write-swift/SKILL.md` (§1, §2, §3 "The rule that changed", §4, §11, §15)
- Your own "## Step N" section below, plus "Shared conventions"

## Shared conventions (every step)
- All work in the worktree. Never on `main`. Commit on `feat/v1-photo-to-fields`.
- `Package.swift`: `// swift-tools-version: 6.2`, Swift 6 language mode, `platforms: [.iOS(.v17), .macOS(.v14)]`, no dependencies. Do not use Swift 6.4-only syntax (the skill marks it with a warning sign). Do not set main-actor default isolation: this is a library, its API is `nonisolated`.
- Final target layout (each step adds only its own targets):

  | Target | Kind | Path | May import |
  |---|---|---|---|
  | `ReceiptReader` | library (the only product library) | `Sources/ReceiptReader/` | Foundation, CoreGraphics, Vision (Vision only in `TextLayer/`) |
  | `SyntheticRender` | internal library | `Sources/SyntheticRender/` | Foundation, CoreGraphics, CoreText, ImageIO |
  | `ReceiptTools` | internal library | `Sources/ReceiptTools/` | Foundation, CoreGraphics, ImageIO, `ReceiptReader` |
  | `receipt-synth` | executable | `Sources/receipt-synth/` | `SyntheticRender` |
  | `receipt-score` | executable | `Sources/receipt-score/` | `ReceiptTools` |
  | `receipt-label` | executable | `Sources/receipt-label/` | `ReceiptTools` |
  | `ReceiptReaderTests` | test | `Tests/ReceiptReaderTests/` | all libraries above |

- Executables hold almost no logic: a `@main struct` with `static func main() async` in a file not named `main.swift`, calling into a library. The logic lives in the libraries so tests can reach it.
- Tests use Swift Testing (`@Test`, `#expect`, `try #require`), not XCTest. Tests find repo files (schema, fixtures) by walking up from `#filePath`; `Tests/Fixtures/` is outside the test target folder, so it cannot be a SwiftPM resource.
- No network code anywhere in `Sources/`. No `print` of receipt contents from the library; the tools may print to the terminal.
- Public types are explicitly `Sendable`. Value types only.
- GATE for every step: the matching numbered item under "## Steps" in `v1-photo-to-fields.md`.

## Step 1
Package skeleton and the contract.
GATE: `v1-photo-to-fields.md`, "## Steps" item 1 (and "## Settled" for the shape rules).
SKILLS: .agents/skills/write-swift/SKILL.md

Create:
- `Package.swift` (targets `ReceiptReader` and `ReceiptReaderTests` only, product `.library(name: "ReceiptReader", ...)`), `.gitignore` (`.build/`, `.swiftpm/`, `*.xcodeproj`, `.DS_Store`).
- `Sources/ReceiptReader/Contract/ReceiptResult.swift`
- `Sources/ReceiptReader/Contract/MoneyString.swift`
- `Sources/ReceiptReader/ReceiptReader.swift`
- `docs/contract.md`, `schema/receipt.v1.schema.json`, `LICENSE` (MIT, "Copyright (c) 2026 Bryan Alarcon"), `README.md` (what it is, the JSON shape, a 5-line usage example; no images).
- `Tests/ReceiptReaderTests/ContractTests.swift`, `Tests/ReceiptReaderTests/RepoPaths.swift` (helper: repo root from `#filePath`).

Key types:
```swift
public struct ReceiptField: Codable, Sendable, Equatable {
  public let value: String?        // vendor name, "YYYY-MM-DD", or "12.34"
  public let confidence: Double    // 0...1, rounded to 2 decimals; 0 when value is nil
  public static let missing: ReceiptField
  public init(value: String?, confidence: Double)   // clamps, rounds, forces 0 when value is nil
}
public struct ReceiptResult: Codable, Sendable, Equatable {
  public let schemaVersion: Int    // always 1
  public let vendor, date, total, tax: ReceiptField
  public static let empty: ReceiptResult             // all four fields missing
  public func jsonData() throws -> Data              // JSONEncoder with .sortedKeys
}
public struct ReceiptReader: Sendable {
  public init()
  public func read(_ image: CGImage) async throws -> ReceiptResult   // step 1: returns .empty
}
enum MoneyString { static func format(_ amount: Decimal) -> String }  // "12.34", "0.50", "1234.00"
```

Pitfalls:
- Synthesized `Codable` drops `nil` keys. Write `encode(to:)` by hand so `value`, `lineItems` and `paymentMethod` are written as explicit `null` (`encodeNil(forKey:)`). `lineItems` and `paymentMethod` have no stored value in v1; decoding accepts `null` for them.
- Never let a `Decimal` or `Double` reach the encoder for money: `Decimal` encodes as a JSON number. Money is a `String` in the contract. `MoneyString.format` gives exactly two decimals, `.` separator, no thousands separator, no currency sign, rounding half-up (`NSDecimalRound` / `.plain`), locale-free.
- Schema: JSON Schema draft 2020-12, `additionalProperties: false`, all seven keys `required`, `schemaVersion` `const 1`, `lineItems` and `paymentMethod` `{"type":"null"}`, date pattern `^\d{4}-\d{2}-\d{2}$`, money pattern `^\d+\.\d{2}$`, confidence `minimum 0` `maximum 1`.
- `docs/contract.md` states: the shape, the null rule (`value: null, confidence: 0`), money as a decimal string, confidence rounded to 2 decimals, and "change only with a `schemaVersion` bump".

Tests (`ContractTests`):
- `ReceiptResult.empty` encodes to exactly `{"date":{"confidence":0,"value":null},"lineItems":null,"paymentMethod":null,"schemaVersion":1,"tax":{...},"total":{...},"vendor":{...}}`.
- Round trip: encode then decode gives an equal value.
- `MoneyString.format`, parameterized: `12.3 -> "12.30"`, `0.5 -> "0.50"`, `1234 -> "1234.00"`, `2.005 -> "2.01"`.
- `ReceiptField(value: nil, confidence: 0.9).confidence == 0`; out-of-range confidence is clamped.
- Schema conformance helper `assertMatchesSchema(_ json: Data)` (in the test target, reused in step 4): loads the schema file, checks the object's keys equal the schema's `required` list, and checks the date and money values against the `pattern` strings read from the schema file.

Done when:
- [ ] CHECK: `cd /Users/bryanalarcon/Projects/receipt-reader-v1-photo-to-fields && swift build 2>&1 | tail -1`
  EXPECT: `Build complete!`
- [ ] CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] CHECK: `ls docs/contract.md schema/receipt.v1.schema.json LICENSE README.md | wc -l`
  EXPECT: `4`

## Step 2
Text layer: Vision in, ordered text lines out.
GATE: `v1-photo-to-fields.md`, "## Steps" item 2.
SKILLS: .agents/skills/write-swift/SKILL.md

Create / touch:
- `Sources/ReceiptReader/Rules/TextLine.swift` (the plain data type lives on the rules side, so the rules never need Vision)
- `Sources/ReceiptReader/TextLayer/TextRecognizer.swift` (the only file that imports Vision)
- `Sources/SyntheticRender/TextImage.swift` (new internal target; step 3 builds on it)
- `Package.swift` (add `SyntheticRender`; test target depends on it)
- `Tests/ReceiptReaderTests/TextRecognizerTests.swift`

Key types:
```swift
struct Box: Sendable, Equatable { var x, y, width, height: Double }   // 0...1, origin TOP-left
struct TextLine: Sendable, Equatable { var text: String; var box: Box; var confidence: Double }

struct TextRecognizer: Sendable {
  func recognize(_ image: CGImage) throws -> [TextLine]   // top to bottom, then left to right
}

// SyntheticRender
public struct RenderRow: Sendable { public var left: String; public var right: String? }  // right is right-aligned
public func renderTextImage(rows: [RenderRow], width: Int = 1000, fontSize: Double = 34) -> CGImage
```

How:
- `VNRecognizeTextRequest`: `recognitionLevel = .accurate`, `usesLanguageCorrection = true`, `recognitionLanguages = ["en-US"]`. Run it with `VNImageRequestHandler(cgImage:options:)` and `perform([request])`, synchronously, inside one function. Take `topCandidates(1).first` for string and confidence.
- Vision boxes are normalized with the origin at the bottom-left. Convert to top-left: `y = 1 - box.maxY`.
- Sort: by vertical center; two lines count as the same row when their vertical centers differ by less than half the smaller height, then by `x`.
- Do not merge a label and its amount here. Vision often returns `TOTAL` and `23.47` as two observations on one row; the rules join rows in step 4.

Pitfalls:
- Vision on macOS needs a `CGImage`. No `UIImage`, no `NSImage`, no AppKit, no display.
- Vision request and observation classes are not `Sendable`. Create, perform and read them inside the one synchronous function and return only `[TextLine]`; nothing from Vision crosses an `await`. No `@unchecked Sendable`, no `Task.detached`.
- `renderTextImage` draws with CoreGraphics and CoreText only: a bitmap `CGContext` (sRGB, 8 bits, white fill, black text), `CTFontCreateWithName("Menlo" as CFString, size, nil)`, `CTLineCreateWithAttributedString`, `CTLineDraw`. Attribute keys are `kCTFontAttributeName` and `kCTForegroundColorAttributeName` (a `CGColor`), not `NSFont` / `NSColor`. The bitmap origin is bottom-left, so the first row is drawn at the highest `y`. Right column: right-align with the width from `CTLineGetTypographicBounds`.
- Keep the image big and plain (1000 px wide, 34 px font, 60 px margins, 1.5 line spacing) or Vision misreads it.

Tests (`TextRecognizerTests`, real Vision, runs on the Mac with no simulator):
- Render 4 rows (`ACME MARKET`, `11/14/2026`, `TAX` + `1.52`, `TOTAL` + `23.47`). Expect each of those six strings in the result (compare case-insensitively, trimmed), in top-to-bottom order, every box inside 0...1, every confidence in 0...1, and `TOTAL` on the same row as and left of `23.47`.
- A blank white image returns an empty list and does not throw.

Done when:
- [ ] CHECK: `swift test --filter TextRecognizerTests 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] Vision stays out of the rules folder.
  CHECK: `grep -rn "import Vision" Sources | grep -v "Sources/ReceiptReader/TextLayer/" | wc -l`
  EXPECT: `0`

## Step 3
Synthetic set and scorer.
GATE: `v1-photo-to-fields.md`, "## Steps" item 3.
SKILLS: .agents/skills/write-swift/SKILL.md

Create / touch:
- `Sources/SyntheticRender/SyntheticReceipts.swift` (the 5 receipts as data: rows plus the four expected values), `Sources/SyntheticRender/PNGWriter.swift` (ImageIO `CGImageDestination`, type `public.png`)
- `Sources/receipt-synth/ReceiptSynth.swift` (`swift run receipt-synth --out Tests/Fixtures/synthetic` writes 5 PNGs and `expected.json`)
- `Sources/ReceiptTools/Expected.swift`, `ImageLoader.swift`, `FieldMatch.swift`, `Scorer.swift`, `ToolArguments.swift`
- `Sources/receipt-score/ReceiptScore.swift`
- `Package.swift` (add `ReceiptTools`, `receipt-synth`, `receipt-score`)
- `Tests/Fixtures/synthetic/{grocery,gas,restaurant,hardware,no-tax}.png` and `expected.json` (generated, then committed)
- `Tests/ReceiptReaderTests/FieldMatchTests.swift`, `ScorerTests.swift`

Key types:
```swift
public struct ExpectedEntry: Codable, Sendable, Equatable { public var vendor, date, total, tax: String? }
public typealias ExpectedFile = [String: ExpectedEntry]          // key = image file name (A5)

public enum FieldMatch {
  public static func money(expected: String?, got: String?) -> Bool    // Decimal equality; nil == nil
  public static func date(expected: String?, got: String?) -> Bool     // exact string; nil == nil
  public static func vendor(expected: String?, got: String?) -> Bool   // normalized equal, or got contains expected
}
public enum ImageLoader { public static func load(_ url: URL) throws -> CGImage }   // jpg, jpeg, heic, png
public struct ScoreReport: Sendable { public var misses: [String]; public var correct: Int; public var total: Int
  public var passed: Bool; public var summaryLines: [String] }
public func scoreFolder(_ dir: URL, read: (CGImage) async throws -> ReceiptResult) async throws -> ScoreReport
```

Rules for the scorer:
- Fields counted = entries in `expected.json` × 4. An expected `null` is correct only when the result is also `null`.
- An entry whose image is missing or unreadable: 4 misses. An image with no entry: one warning line, not counted.
- Output, in order: one line per miss (`MISS <file> <field>: expected <x> got <y>`), then `score: X/Y (Z%)` with Z rounded down to a whole number, then `PASS` or `FAIL`. Pass rule is exact: `correct * 10 >= total * 9`. Exit code 0 on PASS, 1 on FAIL, 2 on a bad folder or bad arguments.
- Vendor normalize: lowercase, drop everything that is not a letter, digit or space, collapse spaces, trim.
- `scoreFolder` takes the reader as a closure, so `ScorerTests` can pass a fake reader and need no Vision.

The 5 receipts (all text made up; no real store names, addresses or card digits):
grocery with tax; gas station (gallons and price per gallon lines, tax line); restaurant with subtotal, tax, tip, then total (total includes the tip, A1); hardware store; one receipt with no tax line (`tax: null`). Vary the layout: different header lengths, a different date format on each (`11/14/2026`, `11-02-26`, `Oct 9, 2026`, `2026-09-21`, and one more), total labeled `TOTAL`, `AMOUNT DUE` and `BALANCE` across the set.

Pitfalls:
- Every date is before 2026-12-06 (the rules reject future dates). Every day number is above 12 or equal to the month where the format is ambiguous only if you want no doubt; otherwise month-first applies.
- Vendor names: plain dictionary words in capitals (language correction is on and will "fix" odd names). Avoid `O`/`0` and `l`/`1` look-alikes in names.
- `ImageLoader` must apply the photo's EXIF orientation: iPhone photos are stored sideways with a rotation tag, and `CGImageSourceCreateImageAtIndex` ignores it. Use `CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceCreateThumbnailWithTransform: true`, `kCGImageSourceCreateThumbnailFromImageAlways: true`, `kCGImageSourceThumbnailMaxPixelSize: 4032`.
- `ToolArguments.directory(from:)` reads `--dir`; expand a leading `~` with `NSString.expandingTildeInPath` (the shell does not always do it). No outside argument library (A4).
- The generator is deterministic and is not run by the tests; the PNGs are committed. Image files go only under `Tests/Fixtures/synthetic/`.
- The reader still returns `.empty` here, so the score is low and `FAIL` is the right result for this step (only the `no-tax` tax field can match).

Tests:
- `FieldMatchTests`, parameterized: `"12.30"` vs `"12.3"` true; `"12.34"` vs `"12.35"` false; `nil` vs `nil` true; `nil` vs `"1.00"` false; vendor `"Acme Market"` vs `"ACME  MARKET, INC."` true (contained); vendor `"Acme Market"` vs `"ACME"` false; date `"2026-11-14"` exact only.
- `ScorerTests` with a fake reader and a temp folder: all right gives `score: 8/8 (100%)` and `PASS`; 17/20 gives `(85%)` and `FAIL`; 18/20 gives `(90%)` and `PASS`; a missing image costs 4.
- `expected.json` in the fixtures folder decodes as `ExpectedFile` and has exactly the 5 PNG names present on disk.

Done when:
- [ ] CHECK: `ls Tests/Fixtures/synthetic/*.png | wc -l`
  EXPECT: `5`
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: a line of the form `score: N/20 (P%)` then `FAIL`
- [ ] CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] CHECK: `git ls-files | grep -iE '\.(jpe?g|heic|png)$' | grep -v '^Tests/Fixtures/synthetic/' | wc -l`
  EXPECT: `0`

## Step 4
Rules, first version, wired into the reader. The synthetic set scores 100%.
GATE: `v1-photo-to-fields.md`, "## Steps" item 4.
SKILLS: .agents/skills/write-swift/SKILL.md

Create / touch (all rules under `Sources/ReceiptReader/Rules/`, Foundation only):
- `Rows.swift`, `Amounts.swift`, `TotalRule.swift`, `TaxRule.swift`, `DateRule.swift`, `VendorRule.swift`, `RuleStrength.swift`, `FieldRules.swift`
- `Sources/ReceiptReader/ReceiptReader.swift` (wire: recognize, then rules)
- `Tests/ReceiptReaderTests/Rules/{TotalRule,TaxRule,DateRule,VendorRule}Tests.swift`, `PlainText.swift` (test helper), `SyntheticSetTests.swift`

Key types:
```swift
struct Candidate: Sendable, Equatable { var value: String; var confidence: Double }
enum Rows { static func group(_ lines: [TextLine]) -> [[TextLine]] }       // same-row lines, left to right
enum Amounts { static func find(in text: String) -> [Decimal] }             // "$1,234.56" -> 1234.56
enum RuleStrength { static let labeled = 0.95, fallback = 0.6, vendor = 0.8, date = 0.9 }
enum TotalRule  { static func pick(_ lines: [TextLine]) -> Candidate? }
enum TaxRule    { static func pick(_ lines: [TextLine]) -> Candidate? }
enum DateRule   { static func pick(_ lines: [TextLine], today: Date) -> Candidate? }
enum VendorRule { static func pick(_ lines: [TextLine]) -> Candidate? }
enum FieldRules { static func extract(from lines: [TextLine], today: Date) -> ReceiptResult }

// ReceiptReader gains an internal init for tests:
init(today: @escaping @Sendable () -> Date)     // public init() uses Date.init
```

Rule details:
- Row join: a label's amount is on the label's own line, or on another line of the same row to its right (use `Rows.group`).
- Total: label matches `TOTAL`, `AMOUNT DUE`, `BALANCE` (also `BALANCE DUE`), case-insensitive. Skip `SUBTOTAL`, `SUB TOTAL`, `SUB-TOTAL`, and a row that is a tax row (`TOTAL TAX`). If several rows match, take the lowest one on the page. Fallback when no label matches: the largest amount in the bottom half. Confidence = the amount line's Vision confidence × `labeled` or `fallback`.
- Tax: a row with `TAX`, `HST`, `GST` or `VAT` as a whole word (not `TAXI`, `TAXABLE`, `TAX ID`). No such row gives a missing field. No fallback.
- Date: `M/D/YYYY`, `M-D-YY` (and the `/` and `-` variants of both), `Mon D, YYYY`, `YYYY-MM-DD`. Two-digit year means 20YY. Month first when ambiguous. Drop impossible dates and dates after `today`. First valid one from the top wins. Output `YYYY-MM-DD`.
- Vendor: among the top 30% of the page (at least the first 3 rows), the first line with 3 or more letters and Vision confidence of 0.5 or more that is not an address (leading street number, or `City, ST 12345`), a phone number, a URL or email, a date, or mostly digits. Value is the line trimmed, original case.
- Money values go through `MoneyString.format`.
- `read(_:)`: `let lines = try TextRecognizer().recognize(image)` then `FieldRules.extract(from: lines, today: today())`. Keep `read` `nonisolated`; do not add `@concurrent` or a task (skill §3: no offloading without a measured hang).

Pitfalls:
- Fixed calendar and locale everywhere: Gregorian, `en_US_POSIX`, and a fixed time zone for both parsing and the "not in the future" compare. Never the system locale. Find dates with Swift Regex, then validate with `DateComponents` / `Calendar` (do not trust the regex for month lengths).
- Parse amounts with `Decimal(string:locale:)` using `en_US_POSIX` after stripping `$` and thousands commas. Never go through `Double`.
- Word boundaries on every label, or `VAT` matches inside other words and `TOTAL` matches `SUBTOTAL`.
- The rules folder imports no Vision and no CoreGraphics. `Box` is the only geometry.
- Tests must not use the wall clock: pass `today` (for example 2026-12-06) explicitly.
- If a synthetic receipt misses, fix the rule. Change a fixture only when the image itself is the problem (for example a name Vision's language correction rewrites), then re-run `receipt-synth` and commit the new PNG with its `expected.json`.

Tests:
- `PlainText.lines(_ rows: [String])` helper: one string per row, `|` splits a row into a left and a right line, boxes are spaced evenly down the page, confidence 1.0 unless given.
- Per rule, parameterized, plain text only (no image): total on the label line, total on the same row to the right, `SUBTOTAL` skipped, `AMOUNT DUE` and `BALANCE`, tip then total takes the last, fallback picks the largest bottom amount and has lower confidence than a labeled match; tax for each of the four labels, `TAXABLE` ignored, no tax row gives missing; each date format, `01/02/2026` reads as January 2, a future date is dropped, `13/45/2026` is dropped; vendor skips an address, a phone, a URL and a date above the name, and an empty page gives missing.
- Confidence: labeled total at Vision confidence 0.8 gives 0.76.
- `SyntheticSetTests`: for each of the 5 fixtures, `ReceiptReader(today:).read` matches `expected.json` on all four fields using `FieldMatch`; and one fixture's `jsonData()` passes `assertMatchesSchema` from step 1.

Done when:
- [ ] CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: `score: 20/20 (100%)` then `PASS`
- [ ] CHECK: `grep -rnE "import (Vision|CoreGraphics|AppKit|UIKit)" Sources/ReceiptReader/Rules | wc -l`
  EXPECT: `0`
- [ ] CHECK: `grep -rnE "URLSession|Network\.framework|import Network" Sources | wc -l`
  EXPECT: `0`

## Step 5
Labeling helper for the private folder.
GATE: `v1-photo-to-fields.md`, "## Steps" item 5 (and "## Settled", the privacy line).
SKILLS: .agents/skills/write-swift/SKILL.md

Create / touch:
- `Sources/ReceiptTools/Labeler.swift`
- `Sources/receipt-label/ReceiptLabel.swift`
- `Package.swift` (add `receipt-label`)
- `README.md` (3 lines: how to run `receipt-label` and `receipt-score` on a private folder)
- `Tests/ReceiptReaderTests/LabelerTests.swift`

Key types:
```swift
public struct LabelReport: Sendable { public var added: [String]; public var kept: Int; public var failed: [String] }
public enum LabelError: Error { case notADirectory(URL), insidePackage(URL), unreadableExpected(URL) }
public func labelFolder(_ dir: URL, read: (CGImage) async throws -> ReceiptResult) async throws -> LabelReport
```

Behavior:
- Folder: `--dir`, else `RECEIPT_PHOTOS_DIR`, else `~/ReceiptPhotos` (add this fallback to `ToolArguments`; `receipt-score` gets it too).
- Read `<dir>/expected.json` if it exists. For each image in the folder (jpg, jpeg, heic, png, any letter case, top level only, sorted by name) that has no entry, run the reader and add an `ExpectedEntry` from the result's four values. Existing entries are never changed, even when the reader now disagrees.
- Write `<dir>/expected.json` once at the end: pretty-printed, sorted keys, atomic write. If nothing was added, write nothing.
- Print one line per added photo with the four draft values and their confidences, then `added N, kept M`, then a reminder that the draft must be corrected by hand.
- A photo that fails to load or read is listed under `failed`, gets no entry, and does not stop the run.

Pitfalls:
- The only file this tool ever creates or changes is `<dir>/expected.json`. No cache, no log, no temp file outside `<dir>`, nothing in the repo or the working directory.
- Guard (A6): resolve symlinks, then refuse with `LabelError.insidePackage` when `dir` or any parent holds a `Package.swift`. Exit code 2 and a one-line message.
- If `expected.json` exists but does not decode, stop with `unreadableExpected` and write nothing. Never overwrite Bryan's hand-corrected file with a fresh draft.
- Do not print or log file contents anywhere but the terminal. Tests use only the synthetic PNGs.

Tests (`LabelerTests`, temp folders outside the repo via `FileManager.default.temporaryDirectory`):
- Two synthetic PNGs copied in, no `expected.json`: after the run the file has 2 entries and the folder holds exactly the 2 images plus `expected.json`.
- An existing entry with a deliberately wrong value is kept byte-for-byte in meaning; only the new photo is added.
- All photos already labeled: the file's modification date does not change.
- A broken `expected.json` throws and the file is unchanged.
- `labelFolder` on `Tests/Fixtures/synthetic` throws `insidePackage`, and `git status --porcelain` semantics hold: the fixture `expected.json` is unchanged.
- One test with a fake reader, so the write logic is covered without Vision.

Done when:
- [ ] CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] The guard works and the repo stays clean.
  CHECK: `swift run receipt-label --dir Tests/Fixtures/synthetic; echo "exit $?"; git status --porcelain | wc -l`
  EXPECT: `exit 2` then `0` (run on a clean tree, after committing)
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: `score: 20/20 (100%)` then `PASS`

## Step 6
Placeholder, not built in this run: Bryan photographs about 30 receipts into `~/ReceiptPhotos/`, runs `receipt-label`, and corrects the draft `expected.json` by hand.

## Step 7
Placeholder, not built in this run: tune the rules against the private set until `receipt-score` passes 90%, one made-up plain-text test per fix, synthetic set stays at 100%. Planned after step 6.

## Done when (this run, steps 1-5)
- [ ] CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: `score: 20/20 (100%)` then `PASS`
- [ ] CHECK: `grep -rnE "URLSession|Network\.framework|import Network" Sources | wc -l`
  EXPECT: `0`
- [ ] CHECK: `git ls-files | grep -iE '\.(jpe?g|heic|png)$' | grep -v '^Tests/Fixtures/synthetic/' | wc -l`
  EXPECT: `0`
- [ ] CHECK: `ls docs/contract.md schema/receipt.v1.schema.json LICENSE README.md | wc -l`
  EXPECT: `4`
- [ ] A synthetic sample output passes the schema check (`SyntheticSetTests`, covered by `swift test`).
- [ ] Spec steps 1-5 are ticked in `specs/active/v1-photo-to-fields.md`. The spec's third "Done when" box (private set passes) stays open: it needs steps 6 and 7.

## Out of scope
- Steps 6 and 7.
- Everything in the spec's "Out of scope": line items, payment method, currency detection, handwriting, Android, QuickInvoice v2, a trained model, making the repo public.
- Any outside dependency, any UI, any iOS app or simulator run.
- Reading or touching `~/ReceiptPhotos/` during the build. Builders use only the synthetic set.

## Close-out
After step 5 passes: tick steps 1-5 in the spec, leave the spec in `specs/active/` (steps 6-7 are open), open the PR from `feat/v1-photo-to-fields` without "Closes #1" (the issue stays open until the private set passes), and note in `STATUS.md` that step 6 is waiting on Bryan.
