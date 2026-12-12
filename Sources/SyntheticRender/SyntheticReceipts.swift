public struct SyntheticReceipt: Sendable {
    public let file: String
    public let rows: [RenderRow]
    public let vendor, date, total: String
    public let tax: String?
    public let items: [SyntheticItem]
}

public struct SyntheticItem: Sendable {
    public let name, price: String
}

private func i(_ n: String, _ p: String) -> SyntheticItem { SyntheticItem(name: n, price: p) }

private func r(_ l: String, _ v: String? = nil) -> RenderRow { RenderRow(left: l, right: v) }

// All text is made up. Expected dates are ISO; rows show a different format each.
public let syntheticReceipts: [SyntheticReceipt] = [
    SyntheticReceipt(
        file: "grocery.png",
        rows: [r("FRESH HARVEST MARKET"), r("Main Street"), r("11/14/2026  10:42 AM"), r(""),
               r("Apples", "4.50"), r("Bread", "3.25"), r("Milk", "2.99"), r("Cheese", "6.80"), r(""),
               r("SUBTOTAL", "17.54"), r("TAX", "1.40"), r("TOTAL", "18.94")],
        vendor: "FRESH HARVEST MARKET", date: "2026-11-14", total: "18.94", tax: "1.40",
        items: [i("Apples", "4.50"), i("Bread", "3.25"), i("Milk", "2.99"), i("Cheese", "6.80")]),
    SyntheticReceipt(
        file: "gas.png",
        rows: [r("SUNRISE FUEL"), r("Highway Exit 9"), r("11-02-26  06:15 PM"), r(""),
               r("Gallons", "10.250"), r("Price/Gal", "3.499"), r("Fuel", "35.86"),
               r("TAX", "2.15"), r("AMOUNT DUE", "38.01")],
        vendor: "SUNRISE FUEL", date: "2026-11-02", total: "38.01", tax: "2.15",
        items: [i("Fuel", "35.86")]),
    SyntheticReceipt(
        file: "restaurant.png",
        rows: [r("GOLDEN SPOON"), r("Table 12"), r("Oct 9, 2026"), r(""),
               r("Soup", "8.00"), r("Pasta", "18.50"), r("Salad", "16.00"), r(""),
               r("SUBTOTAL", "42.50"), r("TAX", "3.40"), r("TIP", "8.00"), r("TOTAL", "53.90")],
        vendor: "GOLDEN SPOON", date: "2026-10-09", total: "53.90", tax: "3.40",
        items: [i("Soup", "8.00"), i("Pasta", "18.50"), i("Salad", "16.00")]),
    SyntheticReceipt(
        file: "hardware.png",
        rows: [r("IRON HAMMER HARDWARE"), r("Supply and Tools"), r("2026-09-21"), r(""),
               r("Nails", "5.99"), r("Paint", "24.99"), r("Brush", "7.50"), r("Gloves", "12.00"), r(""),
               r("TAX", "4.14"), r("BALANCE", "54.62")],
        vendor: "IRON HAMMER HARDWARE", date: "2026-09-21", total: "54.62", tax: "4.14",
        items: [i("Nails", "5.99"), i("Paint", "24.99"), i("Brush", "7.50"), i("Gloves", "12.00")]),
    SyntheticReceipt(
        file: "no-tax.png",
        rows: [r("QUIET CORNER BOOKS"), r("27 Aug 2026"), r(""),
               r("Novel", "14.00"), r("Atlas", "22.50"), r(""), r("TOTAL", "36.50")],
        vendor: "QUIET CORNER BOOKS", date: "2026-08-27", total: "36.50", tax: nil,
        items: [i("Novel", "14.00"), i("Atlas", "22.50")]),
    SyntheticReceipt(
        file: "discount.png",
        rows: [r("TRAIL RUNNER SPORTS"), r("1 Main Road"), r("www.trailrunnersports.com"), r("09/08/25"), r(""),
               r("7615537205885 Cloud 6"), r("1000047771 PRLWH 8.5-B"),
               r("Regular Price:", "$159.95"), r("VIP Discount:", "($16.00)"), r("VIP Price:", "$143.95T"), r(""),
               r("Subtotal", "$143.95"), r("Sales Tax", "$11.16"), r("Total", "$155.11")],
        vendor: "TRAIL RUNNER SPORTS", date: "2025-09-08", total: "155.11", tax: "11.16",
        items: [i("Cloud 6", "143.95")]),
]
