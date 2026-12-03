import AppKit
import Foundation
import IOKit
import IOKit.usb
import IOKit.usb.IOUSBLib

/// Controles UVC padrão expostos pela Anker PowerConf C200 (e por outras webcams UVC da Anker).
/// Os seletores e tamanhos vêm da especificação UVC 1.1; a câmera foi sondada para confirmar
/// faixas e quais existem (ela anuncia isso nos descritores, então controles ausentes somem da tela).
enum CamCtl: String, CaseIterable, Codable, Identifiable {
    case brightness, contrast, saturation, sharpness, gamma
    case autoWhiteBalance, whiteBalance, powerLine
    case autoExposure, exposure
    case autoFocus, focus
    case zoom, pan, tilt

    var id: String { rawValue }

    enum Unit { case camera, processing }

    var unit: Unit {
        switch self {
        case .autoExposure, .exposure, .autoFocus, .focus, .zoom, .pan, .tilt: .camera
        default: .processing
        }
    }

    /// Seletor de controle (UVC 1.1, tabelas A-12 e A-13).
    var selector: UInt8 {
        switch self {
        case .brightness: 0x02
        case .contrast: 0x03
        case .saturation: 0x07
        case .sharpness: 0x08
        case .gamma: 0x09
        case .whiteBalance: 0x0A
        case .autoWhiteBalance: 0x0B
        case .powerLine: 0x05
        case .autoExposure: 0x02
        case .exposure: 0x04
        case .focus: 0x06
        case .autoFocus: 0x08
        case .zoom: 0x0B
        case .pan, .tilt: 0x0D
        }
    }

    /// Bit em bmControls que diz se a câmera tem o controle.
    var bit: Int {
        switch self {
        case .brightness: 0
        case .contrast: 1
        case .saturation: 3
        case .sharpness: 4
        case .gamma: 5
        case .whiteBalance: 6
        case .powerLine: 10
        case .autoWhiteBalance: 12
        case .autoExposure: 1
        case .exposure: 3
        case .focus: 5
        case .zoom: 9
        case .pan, .tilt: 11
        case .autoFocus: 17
        }
    }

    var size: Int {
        switch self {
        case .autoWhiteBalance, .powerLine, .autoExposure, .autoFocus: 1
        case .exposure: 4
        case .pan, .tilt: 8 // os dois juntos: pan (int32) + tilt (int32)
        default: 2
        }
    }

    var isToggle: Bool { [.autoWhiteBalance, .autoExposure, .autoFocus].contains(self) }

    var title: String {
        switch self {
        case .brightness: "Brilho"
        case .contrast: "Contraste"
        case .saturation: "Saturação"
        case .sharpness: "Nitidez"
        case .gamma: "Gama"
        case .autoWhiteBalance: "Balanço de branco automático"
        case .whiteBalance: "Temperatura"
        case .powerLine: "Anti-flicker"
        case .autoExposure: "Exposição automática"
        case .exposure: "Exposição"
        case .autoFocus: "Foco automático"
        case .focus: "Foco"
        case .zoom: "Zoom"
        case .pan: "Horizontal"
        case .tilt: "Vertical"
        }
    }

    func format(_ v: Int) -> String {
        switch self {
        case .whiteBalance: "\(v) K"
        case .exposure: v >= 100 ? String(format: "%.0f ms", Double(v) / 10) : String(format: "%.1f ms", Double(v) / 10)
        case .zoom: String(format: "%.1f×", Double(v) / 100)
        case .pan, .tilt: String(format: "%+.0f°", Double(v) / 3600)
        case .gamma: String(format: "%.1f", Double(v) / 100)
        default: "\(v)"
        }
    }

    /// Ordem para reaplicar: os automáticos antes dos valores manuais que dependem deles.
    static let applyOrder: [CamCtl] = [.autoExposure, .autoWhiteBalance, .autoFocus, .powerLine,
                                       .brightness, .contrast, .saturation, .sharpness, .gamma,
                                       .exposure, .whiteBalance, .focus, .zoom, .pan, .tilt]
}

/// Valor de um controle com a faixa que a câmera informa.
struct CamValue: Equatable {
    var min = 0, max = 1, step = 1, def = 0, cur = 0
}

enum PowerLine: Int, CaseIterable, Identifiable {
    case off = 0, hz50 = 1, hz60 = 2
    var id: Int { rawValue }
    var title: String { self == .off ? "Desligado" : self == .hz50 ? "50 Hz" : "60 Hz" }
}

/// Campo de visão do AnkerWork: a C200 tem lente de 95° e faz 78° e 65° com recorte digital,
/// o mesmo que o zoom UVC. Zoom = tan(95°/2) / tan(fov/2).
enum FieldOfView: Int, CaseIterable, Identifiable {
    case wide = 95, medium = 78, narrow = 65
    var id: Int { rawValue }
    var title: String { "\(rawValue)°" }
    var zoom: Int {
        Int((tan(95.0 / 2 * .pi / 180) / tan(Double(rawValue) / 2 * .pi / 180) * 100).rounded())
    }
}

// MARK: - Acesso USB

/// Fala com a interface VideoControl da câmera por requisições de controle no endpoint 0.
/// Não precisa abrir o aparelho com exclusividade: funciona com a câmera em uso por outro app.
final class UVCDevice: @unchecked Sendable {
    let service: io_service_t
    let name: String
    private(set) var vcInterface: UInt8 = 0
    private(set) var cameraTerminal: UInt8 = 0
    private(set) var processingUnit: UInt8 = 0
    private(set) var ctControls: UInt32 = 0
    private(set) var puControls: UInt32 = 0
    private var dev: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceInterface>>?

    private static let userClientType = CFUUIDGetConstantUUIDWithBytes(nil,
        0x9D, 0xC7, 0xB7, 0x80, 0x9E, 0xC0, 0x11, 0xD4, 0xA5, 0x4F, 0x00, 0x0A, 0x27, 0x05, 0x28, 0x61)
    private static let plugInInterface = CFUUIDGetConstantUUIDWithBytes(nil,
        0xC2, 0x44, 0xE8, 0x58, 0x10, 0x9C, 0x11, 0xD4, 0x91, 0xD4, 0x00, 0x50, 0xE4, 0xC6, 0x42, 0x6F)
    private static let deviceInterface = CFUUIDGetConstantUUIDWithBytes(nil,
        0x5C, 0x81, 0x87, 0xD0, 0x9E, 0xF3, 0x11, 0xD4, 0x8B, 0x45, 0x00, 0x0A, 0x27, 0x05, 0x28, 0x61)

    init?(service: io_service_t) {
        var plug: UnsafeMutablePointer<UnsafeMutablePointer<IOCFPlugInInterface>?>?
        var score: Int32 = 0
        guard IOCreatePlugInInterfaceForService(service, Self.userClientType, Self.plugInInterface, &plug, &score) == kIOReturnSuccess,
              let plug, let p = plug.pointee else { return nil }
        defer { _ = p.pointee.Release(plug) }
        var raw: UnsafeMutableRawPointer?
        let kr = withUnsafeMutablePointer(to: &raw) {
            p.pointee.QueryInterface(plug, CFUUIDGetUUIDBytes(Self.deviceInterface), $0)
        }
        guard kr == S_OK, let raw else { return nil }
        dev = raw.assumingMemoryBound(to: UnsafeMutablePointer<IOUSBDeviceInterface>.self)
        IOObjectRetain(service)
        self.service = service
        name = IORegistryEntryCreateCFProperty(service, "USB Product Name" as CFString, nil, 0)?
            .takeRetainedValue() as? String ?? "Webcam Anker"
        guard parseDescriptors() else { return nil }
    }

    deinit {
        if let dev { _ = dev.pointee.pointee.Release(dev) }
        IOObjectRelease(service)
    }

    private func request(_ type: UInt8, _ req: UInt8, value: UInt16, index: UInt16, _ buf: inout [UInt8]) -> Int? {
        guard let dev else { return nil }
        let len = buf.count
        return buf.withUnsafeMutableBytes { b -> Int? in
            var r = IOUSBDevRequest(bmRequestType: type, bRequest: req, wValue: value, wIndex: index,
                                    wLength: UInt16(len), pData: b.baseAddress, wLenDone: 0)
            return dev.pointee.pointee.DeviceRequest(dev, &r) == kIOReturnSuccess ? Int(r.wLenDone) : nil
        }
    }

    /// Acha a interface VideoControl, o Camera Terminal e a Processing Unit no descritor de configuração.
    private func parseDescriptors() -> Bool {
        var buf = [UInt8](repeating: 0, count: 4096)
        guard let n = request(0x80, 6, value: 0x0200, index: 0, &buf) else { return false }
        var i = 0, ifClass: UInt8 = 0, ifSub: UInt8 = 0, found = false
        func bits(_ at: Int, _ count: Int) -> UInt32 {
            (0..<min(count, 4)).reduce(0) { $0 | UInt32(buf[at + $1]) << (8 * $1) }
        }
        while i + 2 < n {
            let len = Int(buf[i]); guard len > 0, i + len <= n else { break }
            if buf[i + 1] == 4 { // interface
                ifClass = buf[i + 5]; ifSub = buf[i + 6]
                if ifClass == 14 && ifSub == 1 && !found { vcInterface = buf[i + 2]; found = true }
            } else if buf[i + 1] == 0x24 && ifClass == 14 && ifSub == 1 && len > 7 {
                switch buf[i + 2] {
                case 2 where len >= 15 && (UInt16(buf[i + 4]) | UInt16(buf[i + 5]) << 8) == 0x0201:
                    cameraTerminal = buf[i + 3]; ctControls = bits(i + 15, Int(buf[i + 14]))
                case 5:
                    processingUnit = buf[i + 3]; puControls = bits(i + 8, Int(buf[i + 7]))
                default: break
                }
            }
            i += len
        }
        return found && (cameraTerminal != 0 || processingUnit != 0)
    }

    func has(_ c: CamCtl) -> Bool {
        let bm = c.unit == .camera ? ctControls : puControls
        return (c.unit == .camera ? cameraTerminal : processingUnit) != 0 && bm & (1 << UInt32(c.bit)) != 0
    }

    private func index(_ c: CamCtl) -> UInt16 {
        UInt16(c.unit == .camera ? cameraTerminal : processingUnit) << 8 | UInt16(vcInterface)
    }

    /// GET_CUR (0x81), GET_MIN, GET_MAX, GET_RES, GET_DEF (0x87). Pan/tilt vêm juntos.
    func get(_ c: CamCtl, _ req: UInt8) -> [Int]? {
        var buf = [UInt8](repeating: 0, count: c.size)
        guard let got = request(0xA1, req, value: UInt16(c.selector) << 8, index: index(c), &buf), got == c.size else { return nil }
        func int32(_ o: Int) -> Int { Int(Int32(bitPattern: (0..<4).reduce(UInt32(0)) { $0 | UInt32(buf[o + $1]) << (8 * $1) })) }
        switch c.size {
        case 1: return [Int(buf[0])]
        case 2: return [Int(Int16(bitPattern: UInt16(buf[0]) | UInt16(buf[1]) << 8))]
        case 4: return [int32(0)]
        default: return [int32(0), int32(4)]
        }
    }

    @discardableResult
    func set(_ c: CamCtl, _ values: [Int]) -> Bool {
        var buf: [UInt8] = []
        for v in values {
            let width = c.size == 8 ? 4 : c.size
            for b in 0..<width { buf.append(UInt8(truncatingIfNeeded: v >> (8 * b))) }
        }
        return request(0x21, 0x01, value: UInt16(c.selector) << 8, index: index(c), &buf) != nil
    }
}

// MARK: - Controlador

/// Detecta a webcam Anker e guarda/reaplica os ajustes dela.
@MainActor
final class CameraController: ObservableObject {
    /// 0x291A também é o fabricante do dongle do Attack Shark, por isso casa pelo produto.
    nonisolated static let vendorID = 0x291A
    nonisolated static let productIDs = [0x3369] // PowerConf C200

    @Published private(set) var name: String?
    @Published private(set) var values: [CamCtl: CamValue] = [:]
    @Published private(set) var lastError: String?
    @Published var reapplyOnConnect: Bool {
        didSet { UserDefaults.standard.set(reapplyOnConnect, forKey: Self.reapplyKey) }
    }

    var connected: Bool { device != nil }
    func has(_ c: CamCtl) -> Bool { values[c] != nil }
    func value(_ c: CamCtl) -> Int { values[c]?.cur ?? 0 }

    private var device: UVCDevice?
    private let io = DispatchQueue(label: "camera.uvc")
    private var port: IONotificationPortRef?
    private var iterators: [io_iterator_t] = []
    private var pending: [CamCtl: [Int]] = [:]
    private var draining = false
    /// Valores escolhidos pelo usuário, reaplicados quando a câmera conecta.
    private var saved: [String: Int] {
        didSet { UserDefaults.standard.set(saved, forKey: Self.savedKey) }
    }
    private static let savedKey = "camera.saved.v1"
    private static let reapplyKey = "camera.reapply"

    init() {
        saved = UserDefaults.standard.dictionary(forKey: Self.savedKey) as? [String: Int] ?? [:]
        reapplyOnConnect = UserDefaults.standard.object(forKey: Self.reapplyKey) as? Bool ?? true
    }

    func start() {
        guard port == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        self.port = port
        IONotificationPortSetDispatchQueue(port, .main)
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        for (type, added) in [(kIOFirstMatchNotification, true), (kIOTerminatedNotification, false)] {
            var it: io_iterator_t = 0
            let cb: IOServiceMatchingCallback = added
                ? { ctx, it in MainActor.assumeIsolated { Unmanaged<CameraController>.fromOpaque(ctx!).takeUnretainedValue().arrived(it) } }
                : { ctx, it in MainActor.assumeIsolated { Unmanaged<CameraController>.fromOpaque(ctx!).takeUnretainedValue().left(it) } }
            for pid in Self.productIDs {
                let match = IOServiceMatching("IOUSBHostDevice") as NSMutableDictionary
                match["idVendor"] = Self.vendorID
                match["idProduct"] = pid
                guard IOServiceAddMatchingNotification(port, type, match, cb, ctx, &it) == kIOReturnSuccess else { continue }
                iterators.append(it)
                added ? arrived(it) : left(it)
            }
        }
    }

    private func arrived(_ it: io_iterator_t) {
        while case let s = IOIteratorNext(it), s != 0 {
            defer { IOObjectRelease(s) }
            guard device == nil, let dev = UVCDevice(service: s) else { continue }
            device = dev
            name = dev.name
            lastError = nil
            // A câmera ainda está enumerando logo após conectar; espera um pouco antes de falar com ela.
            io.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                let snapshot = Self.readAll(dev)
                DispatchQueue.main.async { self?.loaded(dev, snapshot) }
            }
        }
    }

    private func left(_ it: io_iterator_t) {
        while case let s = IOIteratorNext(it), s != 0 {
            if let d = device, IOObjectIsEqualTo(d.service, s) != 0 {
                device = nil; name = nil; values = [:]; pending = [:]
            }
            IOObjectRelease(s)
        }
    }

    nonisolated private static func readAll(_ dev: UVCDevice) -> [CamCtl: CamValue] {
        var out: [CamCtl: CamValue] = [:]
        for c in CamCtl.allCases where dev.has(c) {
            guard let cur = dev.get(c, 0x81) else { continue }
            let lane = c == .tilt ? 1 : 0
            var v = CamValue(cur: cur[lane])
            if c.isToggle {
                v.min = 0; v.max = 1
                v.def = dev.get(c, 0x87)?[0] ?? 1
                if c == .autoExposure { v.cur = cur[0] == 1 ? 0 : 1; v.def = v.def == 1 ? 0 : 1 } // 1 = manual
            } else {
                v.min = dev.get(c, 0x82)?[lane] ?? 0
                v.max = dev.get(c, 0x83)?[lane] ?? v.min
                v.step = max(1, dev.get(c, 0x84)?[lane] ?? 1)
                v.def = dev.get(c, 0x87)?[lane] ?? v.cur
                guard v.max > v.min else { continue }
            }
            out[c] = v
        }
        return out
    }

    private func loaded(_ dev: UVCDevice, _ snapshot: [CamCtl: CamValue]) {
        guard dev === device else { return }
        values = snapshot
        if snapshot.isEmpty { lastError = "A câmera não respondeu aos controles UVC." }
        guard reapplyOnConnect, !saved.isEmpty else { return }
        for c in CamCtl.applyOrder {
            if let v = saved[c.rawValue], has(c), values[c]?.cur != v, !isLocked(c) { set(c, v, remember: false) }
        }
    }

    /// Relê os valores (outro app pode ter mudado alguma coisa).
    func refresh() {
        guard let dev = device else { return }
        io.async { [weak self] in
            let snapshot = Self.readAll(dev)
            DispatchQueue.main.async {
                guard let self, dev === self.device, !snapshot.isEmpty else { return }
                self.values = snapshot
            }
        }
    }

    /// Valor manual travado pelo modo automático correspondente.
    func isLocked(_ c: CamCtl) -> Bool {
        switch c {
        case .exposure: value(.autoExposure) == 1
        case .whiteBalance: value(.autoWhiteBalance) == 1
        case .focus: value(.autoFocus) == 1
        default: false
        }
    }

    func set(_ c: CamCtl, _ v: Int, remember: Bool = true) {
        guard var cv = values[c] else { return }
        cv.cur = min(max(v, cv.min), cv.max)
        values[c] = cv
        if remember { saved[c.rawValue] = cv.cur }
        switch c {
        case .autoExposure: pending[c] = [cv.cur == 1 ? 8 : 1] // 8 = prioridade de abertura (auto), 1 = manual
        case .pan, .tilt: pending[.pan] = [value(.pan), value(.tilt)]
        default: pending[c] = [cv.cur]
        }
        drain()
    }

    /// Escreve na câmera fora da main thread; durante o arraste do slider só o último valor vale.
    private func drain() {
        guard !draining, let dev = device, let (c, raw) = pending.first else { return }
        pending[c] = nil
        draining = true
        io.async { [weak self] in
            var ok = dev.set(c, raw)
            if !ok, c == .autoExposure, raw == [8] { ok = dev.set(c, [2]) } // algumas câmeras só aceitam "auto" (2)
            // Ao voltar para manual, a câmera mantém o valor que o automático estava usando: relê.
            let follow: (CamCtl, Int)? = switch (c, raw.first) {
            case (.autoExposure, 1): dev.get(.exposure, 0x81).map { (.exposure, $0[0]) }
            case (.autoWhiteBalance, 0): dev.get(.whiteBalance, 0x81).map { (.whiteBalance, $0[0]) }
            case (.autoFocus, 0): dev.get(.focus, 0x81).map { (.focus, $0[0]) }
            default: nil
            }
            DispatchQueue.main.async {
                guard let self else { return }
                self.draining = false
                self.lastError = ok ? nil : "A câmera recusou o ajuste de \(c.title.lowercased())."
                if let (fc, fv) = follow, self.pending[fc] == nil { self.values[fc]?.cur = fv }
                self.drain()
            }
        }
    }

    var fieldOfView: FieldOfView? {
        FieldOfView.allCases.first { abs($0.zoom - value(.zoom)) <= 2 }
    }

    func setFieldOfView(_ f: FieldOfView) {
        set(.zoom, f.zoom)
        if f == .wide { center() }
    }

    func center() {
        if has(.pan) { set(.pan, 0); set(.tilt, 0) }
    }

    /// Volta tudo ao padrão de fábrica e esquece os ajustes salvos.
    func resetAll() {
        saved = [:]
        for c in CamCtl.applyOrder { if let d = values[c]?.def { set(c, d, remember: false) } }
    }
}
