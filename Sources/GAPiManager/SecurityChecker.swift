import Foundation
import UIKit
import MachO
import Darwin

@MainActor
final class SecurityValidator {

    /// Call this at app launch or before critical network requests
    static func validateSecurityAndExitIfCompromised() {
        if isSimulator {
            fatalError("Security Check Failed: Running on simulator.")
        }

        if isDebuggerAttached {
            fatalError("Security Check Failed: Debugger is attached.")
        }

        if isJailBroken {
            fatalError("Security Check Failed: Jailbreak detected.")
        }

        if isFridaDetected {
            fatalError("Security Check Failed: Frida/Objection detected.")
        }
    }

    // MARK: - Simulator
    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true // Fail closed in production
        #else
        return ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] != nil
        #endif
    }

    // MARK: - Debugger
    static var isDebuggerAttached: Bool {
        var info = kinfo_proc()
        var mib = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        var size = MemoryLayout<kinfo_proc>.stride

        let result = sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0)
        return result == 0 && (info.kp_proc.p_flag & P_TRACED) != 0
    }

    // MARK: - Jailbreak
    static var isJailBroken: Bool {
        if hasCydiaInstalled() { return true }
        if isContainsSuspiciousApps() { return true }
        if isSuspiciousSystemPathsExists() { return true }
        if canEditSystemFiles() { return true }
        return false
    }

    private static func hasCydiaInstalled() -> Bool {
        guard let url = URL(string: "cydia://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    private static func isContainsSuspiciousApps() -> Bool {
        let suspiciousApps = [
            "/Applications/Cydia.app",
            "/Applications/blackra1n.app",
            "/Applications/FakeCarrier.app",
            "/Applications/Icy.app"
        ]
        return suspiciousApps.contains { FileManager.default.fileExists(atPath: $0) }
    }

    private static func isSuspiciousSystemPathsExists() -> Bool {
        let suspiciousPaths = [
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/bin/bash",
            "/usr/sbin/sshd",
            "/etc/apt",
            "/private/var/lib/apt/"
        ]
        return suspiciousPaths.contains { FileManager.default.fileExists(atPath: $0) }
    }

    private static func canEditSystemFiles() -> Bool {
        let testPath = "/private/jailbreak_test.txt"
        do {
            try "JailbreakTest".write(toFile: testPath, atomically: true, encoding: .utf8)
            try FileManager.default.removeItem(atPath: testPath)
            return true
        } catch {
            return false
        }
    }

    // MARK: - Frida / Objection
    static var isFridaDetected: Bool {
        return checkDYLD() || isFridaRunning()
    }

    private static func checkDYLD() -> Bool {
        // Obfuscate suspicious strings so they don’t appear in binary
        let suspicious: [String] = [
            "RnJpZGE=".base64Decoded ?? "Frida", // decodes to "Frida"
            "ZnJpZGE=".base64Decoded ?? "frida", // lowercase version
            "substrate",
            "cynject",
            "libcycript"
        ]

        for i in 0..<_dyld_image_count() {
            if let name = _dyld_get_image_name(i),
               let lib = String(validatingCString: name) {
                if suspicious.contains(where: { lib.lowercased().contains($0.lowercased()) }) {
                    return true
                }
            }
        }
        return false
    }

    private static func isFridaRunning() -> Bool {
        let ports: [in_port_t] = [27042, 27043, 28042, 28043]
        for port in ports {
            var address = sockaddr_in()
            address.sin_family = sa_family_t(AF_INET)
            address.sin_addr.s_addr = inet_addr("127.0.0.1")
            address.sin_port = port.bigEndian

            let sock = socket(AF_INET, SOCK_STREAM, 0)
            defer { close(sock) }

            let result = withUnsafePointer(to: &address) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    connect(sock, $0, socklen_t(MemoryLayout<sockaddr_in>.stride))
                }
            }
            if result != -1 {
                return true
            }
        }
        return false
    }
}

extension String {
    /// Decode Base64 → String
    var base64Decoded: String? {
        guard let data = Data(base64Encoded: self) else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    /// Encode String → Base64
    var base64Encoded: String? {
        return self.data(using: .utf8)?.base64EncodedString()
    }
}
