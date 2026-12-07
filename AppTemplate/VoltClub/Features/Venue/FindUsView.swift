import SwiftUI
import MapKit

struct FindUsView: View {
    @State private var camera: MapCameraPosition = .camera(MapCamera(centerCoordinate: Venue.coordinate, distance: 1800, heading: 0, pitch: 55))
    @State private var pulse = false
    @State private var cardUp = true
    @State private var callUnavailable = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $camera) {
                Annotation(Venue.name, coordinate: Venue.coordinate, anchor: .bottom) {
                    VStack(spacing: 0) {
                        ZStack {
                            Circle().fill(Volt.gold.opacity(0.25))
                                .frame(width: pulse ? 76 : 40, height: pulse ? 76 : 40)
                                .opacity(pulse ? 0 : 1)
                            Circle().fill(Volt.goldGradient).frame(width: 44, height: 44)
                                .overlay(Circle().strokeBorder(Volt.ink, lineWidth: 2))
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Volt.ink)
                        }
                        Triangle().fill(Volt.gold).frame(width: 12, height: 8)
                    }
                    .onTapGesture { withAnimation(.spring) { cardUp = true } }
                }
                .annotationTitles(.hidden)
            }
            .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
            .preferredColorScheme(.dark)
            .ignoresSafeArea()

            if cardUp {
                infoCard
                    .padding(.horizontal, 14)
                    .padding(.bottom, 96)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .navigationTitle("Find Us")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Calling is unavailable", isPresented: $callUnavailable) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This device couldn’t open a call to \(Venue.phone).")
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { pulse = true }
        }
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(Venue.name).font(.system(size: 24, weight: .semibold, design: .serif)).foregroundStyle(.white)
                    Text("\(Venue.address), \(Venue.city)").font(.subheadline).foregroundStyle(Volt.text2)
                }
                Spacer()
                Pill(text: "Open now", tint: Volt.ok)
            }

            VStack(spacing: 6) {
                ForEach(Venue.hours, id: \.0) { h in
                    HStack {
                        Text(h.0).foregroundStyle(Volt.text3)
                        Spacer()
                        Text(h.1).foregroundStyle(.white).monospacedDigit()
                    }
                    .font(.footnote)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Venue.amenities, id: \.1) { a in Pill(text: a.1, icon: a.0, tint: Volt.goldLight) }
                }
            }

            ActionButtonRow(widths: [2, 1]) {
                Button {
                    let item = MKMapItem(placemark: MKPlacemark(coordinate: Venue.coordinate))
                    item.name = Venue.name
                    item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
                } label: { Label("Directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill") }
                .buttonStyle(PrimaryButtonStyle())
                Button {
                    callVenue()
                } label: { Label("Call", systemImage: "phone.fill") }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.ultraThinMaterial))
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Volt.ink.opacity(0.75)))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Volt.gold.opacity(0.3), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.5), radius: 24, y: 10)
    }

    private func callVenue() {
        let number = Venue.phone.filter { $0.isASCII && ($0.isNumber || $0 == "+") }
        guard !number.isEmpty, let url = URL(string: "tel:" + number) else {
            callUnavailable = true
            return
        }
        UIApplication.shared.open(url) { opened in
            if !opened { callUnavailable = true }
        }
    }
}

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
            p.closeSubpath()
        }
    }
}
