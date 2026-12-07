import MapKit

enum Venue {
    static let name = "Volt Strike"
    static let address = "200 Voltage Avenue"
    static let city = "Bay City, CA 94100"
    static let phone = "+1 (555) 010-2040"
    /// Placeholder coordinate. Replace with the real venue's location before release.
    static let coordinate = CLLocationCoordinate2D(latitude: 37.7793, longitude: -122.4193)
    static let hours: [(String, String)] = [
        ("Gaming floor", "Open 24 hours"),
        ("Club Desk", "9:00 AM – 2:00 AM"),
        ("The Copper Coil", "5:00 PM – 11:00 PM"),
        ("Static Bar", "4:00 PM – 3:00 AM"),
    ]
    static let amenities: [(String, String)] = [
        ("square.grid.3x3.fill", "1,200 slots"),
        ("suit.spade.fill", "60 tables"),
        ("fork.knife", "4 restaurants"),
        ("car.fill", "Free parking"),
        ("bed.double.fill", "Hotel"),
        ("music.mic", "Live arena"),
    ]
}

