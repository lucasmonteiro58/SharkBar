@preconcurrency import AVFoundation
import SwiftUI

/// Cartão no popover: os ajustes do dia a dia à vista; o resto fica no menu e na janela.
struct CameraQuickCard: View {
    @EnvironmentObject var model: AppModel

    private func groupLabel(_ t: String) -> some View {
        Text(t.uppercased()).font(.system(size: 9, weight: .semibold)).foregroundStyle(.secondary).padding(.bottom, -4)
    }

    var body: some View {
        let cam = model.camera
        Card(padding: 12) {
            VStack(alignment: .leading, spacing: 10) {
                header(cam)
                if cam.has(.zoom) {
                    groupLabel("Campo de visão")
                    HStack(spacing: 6) {
                        ForEach(FieldOfView.allCases) { f in
                            OptionPill(title: f.title, selected: cam.fieldOfView == f, tint: Theme.cameraTint) { cam.setFieldOfView(f) }
                        }
                    }
                    slider(cam, .zoom)
                }
                ForEach([CamCtl.brightness, .exposure, .whiteBalance].filter { cam.has($0) && !cam.isLocked($0) }) { slider(cam, $0) }
                let autos = [CamCtl.autoExposure, .autoWhiteBalance, .autoFocus].filter(cam.has)
                if !autos.isEmpty {
                    groupLabel("Automático")
                    HStack(spacing: 6) {
                        ForEach(autos) { c in
                            OptionPill(title: Self.short(c), symbol: Self.symbol(c), selected: cam.value(c) == 1, tint: Theme.cameraTint) {
                                cam.set(c, cam.value(c) == 1 ? 0 : 1)
                            }
                            .help(c.title)
                        }
                    }
                }
                if let err = cam.lastError { Text(err).font(.caption2).foregroundStyle(.red) }
            }
        }
    }

    private func header(_ cam: CameraController) -> some View {
        HStack(spacing: 10) {
            DeviceGlyph(symbol: "web.camera", tint: Theme.cameraTint)
            VStack(alignment: .leading, spacing: 4) {
                Text(cam.name ?? "Câmera").font(.system(size: 13, weight: .semibold)).lineLimit(1)
                if cam.has(.powerLine), let p = PowerLine(rawValue: cam.value(.powerLine)) {
                    Chip(text: p == .off ? "Anti-flicker off" : p.title, symbol: "lightbulb")
                }
            }
            Spacer()
            Menu {
                if cam.has(.powerLine) {
                    Picker("Anti-flicker", selection: Binding(get: { cam.value(.powerLine) }, set: { cam.set(.powerLine, $0) })) {
                        ForEach(PowerLine.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                }
                if cam.has(.pan) { Button("Centralizar imagem") { cam.center() } }
                Divider()
                Button("Restaurar padrão") { cam.resetAll() }
                Button("Mais ajustes…") { model.openWindow(.camera) }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Mais opções da câmera")
        }
    }

    private func slider(_ cam: CameraController, _ c: CamCtl) -> some View {
        let v = cam.values[c] ?? CamValue()
        return HStack(spacing: 8) {
            Text(c.title).font(.caption).foregroundStyle(.secondary).frame(width: 70, alignment: .leading)
            Slider(value: Binding(get: { Double(v.cur) }, set: { cam.set(c, Int($0)) }),
                   in: Double(v.min)...Double(v.max), step: Double(v.step))
                .tint(Theme.cameraTint)
            Text(c.format(v.cur)).font(.caption.monospacedDigit()).frame(width: 46, alignment: .trailing)
        }
    }

    private static func short(_ c: CamCtl) -> String {
        switch c { case .autoExposure: "Exposição"; case .autoWhiteBalance: "Branco"; default: "Foco" }
    }

    private static func symbol(_ c: CamCtl) -> String {
        switch c { case .autoExposure: "sun.max"; case .autoWhiteBalance: "thermometer.medium"; default: "scope" }
    }
}

struct CameraPage: View {
    @EnvironmentObject var model: AppModel
    @State private var preview = false

    /// A prévia fica fixa no topo; só os controles rolam, para ver o efeito enquanto mexe.
    var body: some View {
        let cam = model.camera
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                PageHeader(title: cam.name ?? "Câmera", symbol: "web.camera",
                           subtitle: cam.connected ? "Imagem, cor, foco e enquadramento da webcam USB."
                                                   : "Conecte a webcam Anker pelo USB para ajustar.")
                if cam.connected { previewCard }
            }
            .padding([.horizontal, .top], 24).padding(.bottom, 14)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)

            if cam.connected {
                Divider()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if cam.has(.zoom) { framingCard }
                        section("Imagem", symbol: "camera.filters", [.brightness, .contrast, .saturation, .sharpness, .gamma])
                        lightCard
                        if cam.has(.focus) || cam.has(.autoFocus) { section("Foco", symbol: "scope", [.autoFocus, .focus]) }
                        optionsCard
                        if let err = cam.lastError { Text(err).font(.caption).foregroundStyle(.red) }
                    }
                    .padding(24)
                    .frame(maxWidth: 760, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
            } else {
                Spacer()
            }
        }
        .onAppear { cam.refresh() }
        .onDisappear { preview = false }
    }

    private var previewCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "Prévia", symbol: "eye",
                             trailing: AnyView(Toggle("", isOn: $preview).toggleStyle(.switch).labelsHidden()))
                if preview {
                    CameraPreview()
                        .aspectRatio(16 / 9, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .frame(maxHeight: 300)
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Ligue para ver o efeito dos ajustes em tempo real. A câmera só é usada enquanto a prévia estiver aberta.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var framingCard: some View {
        let cam = model.camera
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "Enquadramento", symbol: "viewfinder")
                HStack(spacing: 8) {
                    Text("Campo de visão").foregroundStyle(.secondary).frame(width: 120, alignment: .leading)
                    ForEach(FieldOfView.allCases) { f in
                        OptionPill(title: f.title, selected: cam.fieldOfView == f, tint: Theme.cameraTint) { cam.setFieldOfView(f) }
                    }
                }
                slider(.zoom)
                if cam.has(.pan) {
                    slider(.pan)
                    slider(.tilt)
                    HStack {
                        Spacer()
                        Button("Centralizar") { cam.center() }.controlSize(.small)
                    }
                    Text("Horizontal e vertical movem o recorte: só fazem efeito com zoom acima de 1×.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var lightCard: some View {
        let cam = model.camera
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "Exposição e cor", symbol: "sun.max")
                ForEach([CamCtl.autoExposure, .exposure, .autoWhiteBalance, .whiteBalance].filter(cam.has)) { control($0) }
                if cam.has(.powerLine) {
                    HStack(spacing: 8) {
                        Text("Anti-flicker").foregroundStyle(.secondary).frame(width: 120, alignment: .leading)
                        Picker("", selection: Binding(get: { cam.value(.powerLine) }, set: { cam.set(.powerLine, $0) })) {
                            ForEach(PowerLine.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                        .pickerStyle(.segmented).labelsHidden().frame(width: 260)
                    }
                    Text("No Brasil a rede é 60 Hz: use 60 Hz se a imagem tremer ou listrar sob lâmpadas.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var optionsCard: some View {
        let cam = model.camera
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "Opções", symbol: "switch.2")
                Toggle("Reaplicar meus ajustes sempre que a câmera conectar",
                       isOn: Binding(get: { cam.reapplyOnConnect }, set: { cam.reapplyOnConnect = $0 }))
                    .toggleStyle(.switch)
                HStack {
                    Button("Restaurar padrão de fábrica") { cam.resetAll() }
                    Button("Reler da câmera") { cam.refresh() }
                }
                Text("Microfone (ângulo de captação e redução de ruído com IA) e atualização de firmware usam um protocolo próprio da Anker que só o AnkerWork fala; ficam como estão.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func section(_ title: String, symbol: String, _ controls: [CamCtl]) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: title, symbol: symbol)
                ForEach(controls.filter(model.camera.has)) { control($0) }
            }
        }
    }

    @ViewBuilder
    private func control(_ c: CamCtl) -> some View {
        let cam = model.camera
        if c.isToggle {
            Toggle(c.title, isOn: Binding(get: { cam.value(c) == 1 }, set: { cam.set(c, $0 ? 1 : 0) }))
                .toggleStyle(.switch)
        } else {
            slider(c)
        }
    }

    private func slider(_ c: CamCtl) -> some View {
        let cam = model.camera
        let v = cam.values[c] ?? CamValue()
        let locked = cam.isLocked(c)
        return HStack(spacing: 8) {
            Text(c.title).foregroundStyle(.secondary).frame(width: 120, alignment: .leading)
            Slider(value: Binding(get: { Double(v.cur) }, set: { cam.set(c, Int($0)) }),
                   in: Double(v.min)...Double(v.max), step: Double(v.step))
                .tint(Theme.cameraTint)
            Text(c.format(v.cur)).font(.callout.monospacedDigit()).frame(width: 64, alignment: .trailing)
            Button { cam.set(c, v.def) } label: { Image(systemName: "arrow.uturn.backward") }
                .buttonStyle(.borderless)
                .help("Padrão: \(c.format(v.def))")
                .disabled(v.cur == v.def)
        }
        .disabled(locked)
        .opacity(locked ? 0.45 : 1)
    }
}

/// Sessão de captura da prévia, com o motivo quando não dá para mostrar a imagem.
@MainActor
private final class PreviewSession: ObservableObject {
    enum Status: Equatable { case starting, running, denied, notFound, failed(String) }

    @Published var status: Status = .starting
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "camera.preview")

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: configure()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async { ok ? self.configure() : (self.status = .denied) }
            }
        default: status = .denied
        }
    }

    private func configure() {
        let session = session
        queue.async {
            let found = AVCaptureDevice.DiscoverySession(deviceTypes: [.external], mediaType: .video, position: .unspecified)
                .devices.first { d in
                    CameraController.productIDs.contains { d.modelID.hasSuffix("VendorID_\(CameraController.vendorID) ProductID_\($0)") }
                }
            var result: Status
            if let dev = found {
                do {
                    let input = try AVCaptureDeviceInput(device: dev)
                    session.beginConfiguration()
                    session.inputs.forEach(session.removeInput)
                    if session.canAddInput(input) { session.addInput(input) }
                    session.commitConfiguration()
                    session.startRunning()
                    result = session.isRunning ? .running : .failed("A câmera não começou a transmitir.")
                } catch {
                    result = .failed(error.localizedDescription)
                }
            } else {
                result = .notFound
            }
            DispatchQueue.main.async { self.status = result }
        }
    }

    func stop() {
        let session = session
        queue.async { session.stopRunning() }
    }
}

/// A camada de vídeo é a própria camada da view, então acompanha o tamanho sozinha.
private final class PreviewNSView: NSView {
    let previewLayer: AVCaptureVideoPreviewLayer

    init(session: AVCaptureSession) {
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        super.init(frame: .zero)
        previewLayer.videoGravity = .resizeAspect
        previewLayer.backgroundColor = NSColor.black.cgColor
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError() }

    override func makeBackingLayer() -> CALayer { previewLayer }
}

private struct PreviewLayerView: NSViewRepresentable {
    let session: AVCaptureSession
    func makeNSView(context: Context) -> PreviewNSView { PreviewNSView(session: session) }
    func updateNSView(_ nsView: PreviewNSView, context: Context) {}
}

/// Imagem ao vivo da webcam Anker (só enquanto a página está aberta com a prévia ligada).
private struct CameraPreview: View {
    @StateObject private var preview = PreviewSession()

    var body: some View {
        ZStack {
            PreviewLayerView(session: preview.session)
            if preview.status != .running { overlay }
        }
        .onAppear { preview.start() }
        .onDisappear { preview.stop() }
    }

    @ViewBuilder private var overlay: some View {
        VStack(spacing: 8) {
            switch preview.status {
            case .starting:
                ProgressView().controlSize(.small)
            case .denied:
                Image(systemName: "video.slash").font(.title2)
                Text("O SharkBar não tem permissão para usar a câmera.")
                Button("Abrir Privacidade › Câmera") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")!)
                }
            case .notFound:
                Image(systemName: "web.camera").font(.title2)
                Text("O macOS ainda não listou a câmera. Tente desligar e ligar a prévia.")
            case .failed(let msg):
                Image(systemName: "exclamationmark.triangle").font(.title2)
                Text(msg).multilineTextAlignment(.center)
            case .running:
                EmptyView()
            }
        }
        .font(.callout)
        .foregroundStyle(.white)
        .padding()
    }
}
