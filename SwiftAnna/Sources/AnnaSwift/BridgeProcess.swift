import Foundation

enum BridgeRuntime {
    static let port = Int.random(in: 18_000...24_000)
    static var baseURL: URL {
        URL(string: "http://127.0.0.1:\(port)/v1")!
    }
}

@MainActor
final class BridgeProcess: ObservableObject {
    @Published var status = "Starting Python bridge..."

    private var process: Process?

    func start() {
        guard process == nil else { return }

        let root = repoRoot()
        let script = root.appendingPathComponent("Webversion/swift_bridge.py")
        let python = pythonExecutable(for: root)
        let proc = Process()
        proc.executableURL = python.executable
        proc.arguments = python.arguments + [script.path]
        proc.currentDirectoryURL = root
        proc.environment = ProcessInfo.processInfo.environment.merging(
            bridgeEnvironment(for: root)
        ) { _, new in new }

        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe

        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            Task { @MainActor in
                self?.status = text.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        do {
            try proc.run()
            process = proc
        } catch {
            status = "Could not start Python bridge: \(error.localizedDescription)"
        }
    }

    func stop() {
        process?.terminate()
        process = nil
    }
}

func repoRoot() -> URL {
    let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let candidates = [
        Bundle.main.resourceURL,
        Bundle.main.bundleURL.appendingPathComponent("Contents/Resources"),
        cwd,
        cwd.deletingLastPathComponent(),
        cwd.deletingLastPathComponent().deletingLastPathComponent(),
    ].compactMap { $0 }

    for candidate in candidates {
        let script = candidate.appendingPathComponent("Webversion/swift_bridge.py")
        if FileManager.default.fileExists(atPath: script.path) {
            return candidate
        }
    }

    return cwd
}

func pythonExecutable(for root: URL) -> (executable: URL, arguments: [String]) {
    let fileManager = FileManager.default
    let bundledPython = root.appendingPathComponent("venv/bin/python3")
    if fileManager.isExecutableFile(atPath: bundledPython.path) {
        return (bundledPython, [])
    }

    let localPython = root.appendingPathComponent("venv/bin/python3")
    if fileManager.isExecutableFile(atPath: localPython.path) {
        return (localPython, [])
    }

    return (URL(fileURLWithPath: "/usr/bin/env"), ["python3"])
}

func bridgeEnvironment(for root: URL) -> [String: String] {
    var env = ProcessInfo.processInfo.environment
    env["ANNA_SWIFT_BRIDGE_PORT"] = String(BridgeRuntime.port)
    env["PYTHONNOUSERSITE"] = "1"

    let venv = root.appendingPathComponent("venv")
    if FileManager.default.fileExists(atPath: venv.path) {
        env["VIRTUAL_ENV"] = venv.path
        let binPath = venv.appendingPathComponent("bin").path
        let existingPath = env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        env["PATH"] = "\(binPath):\(existingPath)"
    }

    return env
}
