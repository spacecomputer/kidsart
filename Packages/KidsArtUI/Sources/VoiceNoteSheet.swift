import AudioEngine
import CanvasEngine
import KidsArtCore
import SwiftUI

/// Friendly macOS sheet for recording, playing, and saving a voice note attached to a `.kidart` drawing.
public struct VoiceNoteSheet: View {
    public let session: CanvasSession
    public let audioEngine: KidsArtAudioEngine

    @Environment(\.dismiss) private var dismiss
    @State private var recorder = VoiceRecorder()
    @State private var infoMessage: String?

    public init(session: CanvasSession, audioEngine: KidsArtAudioEngine) {
        self.session = session
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(spacing: 16) {
            HStack {
                Label("Drawing Voice Note", systemImage: "mic.circle.fill")
                    .font(.title2.bold())
                    .foregroundStyle(.pink)
                Spacer()
                Button("Done") {
                    if recorder.isRecording, let wav = recorder.stopRecording() {
                        session.voiceNoteWAV = wav
                    }
                    audioEngine.stopVoicePlayback()
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }

            Text("Record up to 15 seconds of your voice to save right inside your .kidart drawing!")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Live input level meter & duration readout
            VStack(spacing: 8) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.18))
                        Capsule()
                            .fill(recorder.isRecording ? Color.pink : Color.accentColor)
                            .frame(width: max(8, geo.size.width * CGFloat(recorder.inputLevel)))
                            .animation(.easeOut(duration: 0.08), value: recorder.inputLevel)
                    }
                }
                .frame(height: 14)

                HStack {
                    if recorder.isRecording {
                        Label(
                            String(format: "Recording… %.1fs / %.0fs", recorder.elapsedSeconds, VoiceRecorder.maxDurationSeconds),
                            systemImage: "record.circle.fill"
                        )
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(.red)
                    } else if let wav = session.voiceNoteWAV {
                        let secs = PCM16WavCodec.durationSeconds(of: wav)
                        Label(
                            String(format: "Saved voice note (%.1fs)", secs),
                            systemImage: "waveform"
                        )
                        .font(.caption.bold())
                        .foregroundStyle(.green)
                    } else {
                        Text("No voice note recorded yet.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))

            if let infoMessage {
                Text(infoMessage)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 10) {
                Button {
                    toggleRecording()
                } label: {
                    Label(
                        recorder.isRecording ? "Stop Recording" : "Record Voice",
                        systemImage: recorder.isRecording ? "stop.circle.fill" : "mic.fill"
                    )
                    .frame(minWidth: 130)
                }
                .buttonStyle(.borderedProminent)
                .tint(recorder.isRecording ? .red : .pink)

                Button {
                    if let wav = session.voiceNoteWAV {
                        audioEngine.playWAVData(wav)
                    }
                } label: {
                    Label("Play", systemImage: "play.fill")
                }
                .buttonStyle(.bordered)
                .disabled(session.voiceNoteWAV == nil || recorder.isRecording)

                Button(role: .destructive) {
                    audioEngine.stopVoicePlayback()
                    session.voiceNoteWAV = nil
                    infoMessage = "Voice note cleared."
                } label: {
                    Label("Clear", systemImage: "trash")
                }
                .buttonStyle(.bordered)
                .disabled(session.voiceNoteWAV == nil || recorder.isRecording)

                Spacer()
            }
        }
        .padding(20)
        .frame(width: 440)
        .onChange(of: recorder.permissionState) { _, state in
            switch state {
            case .denied:
                infoMessage = "Microphone access denied — enable it in System Settings to record voice notes."
            case .missingUsageDescription:
                infoMessage = "Launch via KidsArt.app (Scripts/build_app.sh) to enable live Microphone recording."
            case .unavailable:
                infoMessage = "No microphone input detected."
            default:
                break
            }
        }
        .onDisappear {
            if recorder.isRecording, let wav = recorder.stopRecording() {
                session.voiceNoteWAV = wav
            }
            audioEngine.stopVoicePlayback()
        }
    }

    private func toggleRecording() {
        if recorder.isRecording {
            if let wav = recorder.stopRecording() {
                session.voiceNoteWAV = wav
                infoMessage = "Voice note saved to drawing!"
                audioEngine.playCue(.cameraShutter)
            }
        } else {
            audioEngine.stopSpeaking()
            infoMessage = nil
            recorder.startRecording { wav in
                session.voiceNoteWAV = wav
                infoMessage = "Reached 15s limit — voice note saved!"
                audioEngine.playCue(.cameraShutter)
            }
        }
    }
}
