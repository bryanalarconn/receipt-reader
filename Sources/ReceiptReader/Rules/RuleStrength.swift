enum RuleStrength { static let labeled = 0.95, fallback = 0.6, vendor = 0.8, date = 0.9 }

struct Candidate: Sendable, Equatable { var value: String; var confidence: Double }
