import AVFoundation
import Accelerate

/// AudioAnalyzer sets up audio playback and real-time frequency analysis using AVAudioEngine.
class AudioAnalyzer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var bufferSize: AVAudioFrameCount = 1024
    private var fftSetup: vDSP.FFT!
    private var frequencyData: [Float] = []
    private let analysisQueue = DispatchQueue(label: "AudioAnalyzer.AnalysisQueue")
    
    init(bufferSize: AVAudioFrameCount = 1024) {
        self.bufferSize = bufferSize
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: nil)
        
        let log2n = vDSP_Length(log2(Double(bufferSize)))
        fftSetup = vDSP.FFT(log2n: log2n, radix: .radix2, ofType: DSPSplitComplex.self)
        
        // Install a tap on the main mixer node to capture audio buffers for analysis
        engine.mainMixerNode.installTap(onBus: 0, bufferSize: bufferSize, format: nil) { [weak self] buffer, _ in
            self?.analyze(buffer: buffer)
        }
    }
    
    /// Starts playback and analysis of the audio file at the given URL
    func start(fileURL: URL) throws {
        let file = try AVAudioFile(forReading: fileURL)
        player.scheduleFile(file, at: nil, completionHandler: nil)
        try engine.start()
        player.play()
    }
    
    /// Analyzes the audio buffer to extract frequency data using FFT
    private func analyze(buffer: AVAudioPCMBuffer) {
        analysisQueue.async {
            guard let channelData = buffer.floatChannelData?[0] else { return }
            let frameCount = Int(buffer.frameLength)
            
            // Prepare real and imaginary arrays for FFT input and output
            var real = [Float](repeating: 0, count: frameCount)
            var imag = [Float](repeating: 0, count: frameCount)
            for i in 0..<frameCount {
                real[i] = channelData[i]
            }
            
            var splitComplex = DSPSplitComplex(realp: &real, imagp: &imag)
            
            // Perform forward FFT
            fftSetup.forward(input: &splitComplex, output: &splitComplex)
            
            // Calculate magnitudes from real and imaginary parts
            let magnitudes = vDSP.absolute(splitComplex)
            
            // Store half the spectrum (Nyquist limit)
            self.frequencyData = Array(magnitudes.prefix(frameCount / 2))
        }
    }
    
    /// Call this on the main thread to get the latest frequency data.
    func getFrequencyData() -> [Float] {
        return frequencyData
    }
}

