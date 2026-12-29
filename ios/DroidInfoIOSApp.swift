import SwiftUI
import UIKit
import CoreMotion
import Darwin

@main
struct DroidInfoIOSApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

private enum Page: String, CaseIterable, Identifiable {
    case overview = "Обзор", device = "Устройство", system = "Система"
    case display = "Экран", battery = "Батарея", sensors = "Датчики"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .overview: return "square.grid.2x2.fill"
        case .device: return "iphone.gen3"
        case .system: return "gearshape.2.fill"
        case .display: return "rectangle.inset.filled"
        case .battery: return "battery.100percent"
        case .sensors: return "gyroscope"
        }
    }
}

private struct Spec: Identifiable {
    let name: String
    let value: String
    var id: String { name }
}

private struct ContentView: View {
    @State private var page: Page = .overview
    @State private var batteryTick = 0
    @AppStorage("palette") private var palette = 0
    @Environment(\.colorScheme) private var scheme

    private let hues: [Double] = [0.72, 0.44, 0.91, 0.08]
    private let names = ["Лаванда", "Мята", "Роза", "Персик"]
    private var accent: Color { Color(hue: hues[palette % hues.count], saturation: 0.52, brightness: scheme == .dark ? 0.90 : 0.52) }
    private var surface: Color { Color(hue: hues[palette % hues.count], saturation: scheme == .dark ? 0.18 : 0.07, brightness: scheme == .dark ? 0.19 : 0.97) }
    private var container: Color { Color(hue: hues[palette % hues.count], saturation: scheme == .dark ? 0.28 : 0.18, brightness: scheme == .dark ? 0.31 : 0.92) }
    private var canvas: Color { Color(hue: hues[palette % hues.count], saturation: scheme == .dark ? 0.16 : 0.035, brightness: scheme == .dark ? 0.12 : 0.99) }

    var body: some View {
        ZStack {
            canvas.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                navigation
                HStack {
                    Spacer()
                    Button { batteryTick += 1; refreshBattery() } label: {
                        Label("Обновить", systemImage: "arrow.clockwise")
                    }
                    ShareLink(item: reportText) { Label("Поделиться", systemImage: "square.and.arrow.up") }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(accent)
                .padding(.horizontal, 20).padding(.bottom, 8)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if page == .overview { overview }
                        else { detailPage }
                        Text("DroidInfo · Сведения об устройстве")
                            .font(.caption).foregroundStyle(.secondary).padding(.bottom, 24)
                    }
                    .padding(.horizontal, 16).padding(.top, 16)
                }
            }
        }
        .tint(accent)
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true; refreshBattery() }
        .onReceive(Timer.publish(every: 8, on: .main, in: .common).autoconnect()) { _ in
            batteryTick += 1
            refreshBattery()
        }
    }

    private var header: some View {
        HStack {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 42, height: 42)
                .background(container, in: RoundedRectangle(cornerRadius: 15))
            Text("DroidInfo").font(.system(size: 24, weight: .semibold, design: .rounded))
            Spacer()
            Menu {
                ForEach(names.indices, id: \.self) { i in
                    Button { palette = i } label: {
                        if palette == i { Label(names[i], systemImage: "checkmark") }
                        else { Text(names[i]) }
                    }
                }
            } label: {
                Image(systemName: "paintpalette.fill").font(.system(size: 18))
                    .foregroundStyle(accent).frame(width: 44, height: 44)
                    .background(container, in: Circle())
            }.accessibilityLabel("Цветовая палитра")
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
    }

    private var navigation: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Page.allCases) { item in
                    Button { page = item } label: {
                        Label(item.rawValue, systemImage: item.symbol)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(page == item ? accent : .secondary)
                            .padding(.horizontal, 16).frame(height: 40)
                            .background(page == item ? container : surface, in: Capsule())
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 16)
        }.frame(height: 48)
    }

    private var reportText: String {
        let specs: [Spec]
        switch page {
        case .overview: specs = deviceSpecs + systemSpecs + displaySpecs + batterySpecs + sensorSpecs
        case .device: specs = deviceSpecs + processorSpecs + storageSpecs
        case .system: specs = systemSpecs + runtimeSpecs
        case .display: specs = displaySpecs
        case .battery: specs = batterySpecs
        case .sensors: specs = sensorSpecs
        }
        return "DroidInfo · \(page.rawValue)\n" + specs.map { "\($0.name): \($0.value)" }.joined(separator: "\n")
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("ОБЗОР УСТРОЙСТВА").font(.system(size: 10, weight: .bold)).tracking(1.3).foregroundStyle(accent)
                Text(UIDevice.current.localizedModel).font(.system(size: 25, weight: .bold, design: .rounded)).foregroundStyle(.primary)
                Text("\(hardwareIdentifier) · iOS \(UIDevice.current.systemVersion)").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            section("Устройство", symbol: "iphone.gen3", specs: deviceSpecs.prefix(4).map{$0})
            section("Система", symbol: "gearshape.2.fill", specs: systemSpecs.prefix(4).map{$0})
            section("Экран", symbol: "rectangle.inset.filled", specs: displaySpecs.prefix(4).map{$0})
            section("Батарея", symbol: "battery.100percent", specs: batterySpecs.prefix(3).map{$0})
            section("Датчики", symbol: "gyroscope", specs: sensorSpecs.prefix(4).map{$0})
        }
    }

    @ViewBuilder private var detailPage: some View {
        switch page {
        case .overview: overview
        case .device: section("Идентификация и ресурсы", symbol: "iphone.gen3", specs: deviceSpecs + processorSpecs + storageSpecs)
        case .system: section("Операционная система", symbol: "gearshape.2.fill", specs: systemSpecs + runtimeSpecs)
        case .display: section("Параметры экрана", symbol: "rectangle.inset.filled", specs: displaySpecs)
        case .battery: section("Аккумулятор", symbol: "battery.100percent", specs: batterySpecs + [Spec(name: "Состояние аккумулятора", value: "iOS не предоставляет сторонним приложениям"), Spec(name: "Расчётная ёмкость", value: "Недоступно через публичный API")])
        case .sensors: section("Доступные датчики", symbol: "gyroscope", specs: sensorSpecs)
        }
    }

    private func section(_ title: String, symbol: String, specs: [Spec]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: symbol).foregroundStyle(accent)
                Text(title).foregroundStyle(.primary).font(.system(size: 13, weight: .bold))
                Spacer()
                Text("\(specs.count) параметров").foregroundStyle(.secondary).font(.system(size: 9))
            }.padding(.bottom, 8)
            ForEach(Array(specs.enumerated()), id: \.element.id) { index, spec in
                HStack(alignment: .top, spacing: 12) {
                    Text(spec.name).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                    Text(spec.value).foregroundStyle(.primary).multilineTextAlignment(.trailing).frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.system(size: 11)).padding(.vertical, 9)
                if index < specs.count - 1 { Rectangle().fill(accent.opacity(0.16)).frame(height: 1) }
            }
        }
        .padding(18).background(surface, in: RoundedRectangle(cornerRadius: 24))
    }

    private var deviceSpecs: [Spec] { [
        Spec(name: "Производитель", value: "Apple"),
        Spec(name: "Модель", value: UIDevice.current.localizedModel),
        Spec(name: "Идентификатор", value: hardwareIdentifier),
        Spec(name: "Имя устройства", value: UIDevice.current.name),
        Spec(name: "Семейство", value: UIDevice.current.model),
        Spec(name: "Архитектура", value: "\(MemoryLayout<Int>.size * 8)-bit")
    ] }
    private var processorSpecs: [Spec] { [
        Spec(name: "Логических ядер", value: "\(ProcessInfo.processInfo.activeProcessorCount) активных / \(ProcessInfo.processInfo.processorCount) всего"),
        Spec(name: "Физическая память", value: bytes(Int64(ProcessInfo.processInfo.physicalMemory))),
        Spec(name: "Модель процессора", value: "Не раскрывается публичным API iOS"),
        Spec(name: "Графический процессор", value: "Точная модель недоступна приложению")
    ] }
    private var storageSpecs: [Spec] {
        guard let values = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let total = values[.systemSize] as? NSNumber,
              let free = values[.systemFreeSize] as? NSNumber else { return [Spec(name: "Хранилище", value: "Недоступно")] }
        return [Spec(name: "Общий объём", value: bytes(total.int64Value)), Spec(name: "Свободно", value: bytes(free.int64Value))]
    }
    private var systemSpecs: [Spec] { [
        Spec(name: "Операционная система", value: UIDevice.current.systemName),
        Spec(name: "Версия iOS", value: UIDevice.current.systemVersion),
        Spec(name: "Сборка ОС", value: ProcessInfo.processInfo.operatingSystemVersionString),
        Spec(name: "Язык", value: Locale.current.identifier),
        Spec(name: "Часовой пояс", value: TimeZone.current.identifier),
        Spec(name: "Имя хоста", value: ProcessInfo.processInfo.hostName)
    ] }
    private var runtimeSpecs: [Spec] { [
        Spec(name: "Режим энергосбережения", value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "Включён" : "Выключен"),
        Spec(name: "Термальное состояние", value: thermalState),
        Spec(name: "Среда выполнения", value: "iOS / Darwin"),
        Spec(name: "Память приложения", value: "Ограничена iOS; системный объём не раскрывается")
    ] }
    private var displaySpecs: [Spec] {
        let screen = UIScreen.main
        let bounds = screen.nativeBounds
        let points = screen.bounds
        return [
            Spec(name: "Физическое разрешение", value: "\(Int(bounds.width)) × \(Int(bounds.height)) px"),
            Spec(name: "Логическое разрешение", value: "\(Int(points.width)) × \(Int(points.height)) pt"),
            Spec(name: "Масштаб пикселей", value: String(format: "%.0f×", screen.scale)),
            Spec(name: "Частота обновления max", value: "\(screen.maximumFramesPerSecond) Гц"),
            Spec(name: "Яркость", value: "\(Int(screen.brightness * 100))%")
        ]
    }
    private var batterySpecs: [Spec] {
        let device = UIDevice.current
        let level = device.batteryLevel
        let charge = level < 0 ? "Не предоставляется" : "\(Int(level * 100))%"
        let state: String
        switch device.batteryState {
        case .charging: state = "Заряжается"
        case .full: state = "Полностью заряжена"
        case .unplugged: state = "Не заряжается"
        default: state = "Недоступно"
        }
        return [Spec(name: "Уровень заряда", value: charge), Spec(name: "Состояние", value: state), Spec(name: "Мониторинг", value: "Обновляется автоматически")]
    }
    private var sensorSpecs: [Spec] {
        let manager = CMMotionManager()
        return [
            Spec(name: "Акселерометр", value: manager.isAccelerometerAvailable ? "Доступен" : "Недоступен"),
            Spec(name: "Гироскоп", value: manager.isGyroAvailable ? "Доступен" : "Недоступен"),
            Spec(name: "Магнитометр", value: manager.isMagnetometerAvailable ? "Доступен" : "Недоступен"),
            Spec(name: "Слияние датчиков", value: manager.isDeviceMotionAvailable ? "Доступно" : "Недоступно"),
            Spec(name: "Барометр", value: CMAltimeter.isRelativeAltitudeAvailable() ? "Доступен" : "Недоступен"),
            Spec(name: "Шагомер", value: CMPedometer.isStepCountingAvailable() ? "Доступен (нужно разрешение)" : "Недоступен"),
            Spec(name: "Серийный номер / IMEI", value: "Не раскрываются сторонним приложениям")
        ]
    }

    private var hardwareIdentifier: String {
        var size = 0
        guard sysctlbyname("hw.machine", nil, &size, nil, 0) == 0, size > 0 else { return "iPhone" }
        var machine = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.machine", &machine, &size, nil, 0) == 0 else { return "iPhone" }
        return String(cString: machine)
    }
    private var thermalState: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return "Нормальное"
        case .fair: return "Умеренное"
        case .serious: return "Повышенное"
        case .critical: return "Критическое"
        @unknown default: return "Неизвестно"
        }
    }
    private func bytes(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: value, countStyle: .file)
    }
    private func refreshBattery() {
        _ = batteryTick
        UIDevice.current.isBatteryMonitoringEnabled = true
    }
}

