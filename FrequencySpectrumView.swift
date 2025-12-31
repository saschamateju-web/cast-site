import SwiftUI

/// A SwiftUI view for visualizing a real-time frequency spectrum as vertical bars.
struct FrequencySpectrumView: View {
    var frequencyData: [Float]
    var barColor: Color = .orange
    
    var body: some View {
        GeometryReader { geo in
            let data = frequencyData
            let maxVal = (data.max() ?? 1)
            let barCount = data.count
            let barWidth = max(1, geo.size.width / CGFloat(max(barCount, 1)))

            HStack(alignment: .bottom, spacing: 1) {
                ForEach(0..<barCount, id: \.self) { i in
                    let normalized = CGFloat(data[i]) / CGFloat(maxVal)
                    Rectangle()
                        .fill(barColor)
                        .frame(width: barWidth, height: geo.size.height * normalized)
                        .cornerRadius(2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .background(Color.black.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .animation(.linear(duration: 0.09), value: frequencyData)
        }
        .frame(height: 64)
    }
}

#Preview {
    // Generate random data for preview
    FrequencySpectrumView(frequencyData: (0..<64).map { _ in Float.random(in: 0...1) })
        .padding()
        .background(Color.gray.opacity(0.2))
}
