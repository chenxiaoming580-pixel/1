//
//  CryptoService.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  备份文件的加解密。满足检查清单：「导出备份时加密敏感数据（如收入记录）」。
//
//  方案：
//   1. 用户提供口令（passphrase）。
//   2. 通过 PBKDF2(SHA-256, 10万次迭代) + 随机盐 派生 256 位对称密钥。
//   3. 使用 CryptoKit 的 AES-GCM 对整份 JSON 明文做认证加密。
//   4. 输出包含 版本号 / 盐 / 密文 的信封 JSON，整体再 Base64，写入 .mbdiary 文件。
//
//  全部使用系统框架（CryptoKit + CommonCrypto），无任何第三方/付费 SDK。
//

import Foundation
import CryptoKit
import CommonCrypto
import Security

enum CryptoError: LocalizedError {
    case keyDerivationFailed
    case encryptionFailed
    case decryptionFailed
    case wrongPasswordOrCorrupted
    case unsupportedVersion

    var errorDescription: String? {
        switch self {
        case .keyDerivationFailed:      return "密钥派生失败。"
        case .encryptionFailed:         return "加密失败。"
        case .decryptionFailed:         return "解密失败。"
        case .wrongPasswordOrCorrupted: return "口令错误或备份文件已损坏。"
        case .unsupportedVersion:       return "不支持的备份文件版本。"
        }
    }
}

/// 加密信封：写入备份文件的最外层结构。
private struct EncryptedEnvelope: Codable {
    /// 信封格式版本，便于未来升级算法时兼容旧文件。
    let version: Int
    /// PBKDF2 盐（Base64）。
    let salt: String
    /// AES-GCM 密文 + nonce + tag 的组合（Base64）。
    let ciphertext: String
}

struct CryptoService {

    private static let currentVersion = 1
    private static let pbkdf2Rounds: UInt32 = 100_000
    private static let saltLength = 16

    // MARK: - 对外接口

    /// 加密明文数据并返回可直接写入文件的信封数据（UTF-8 JSON）。
    static func encrypt(_ plaintext: Data, password: String) throws -> Data {
        let salt = randomBytes(count: saltLength)
        let key = try deriveKey(password: password, salt: salt)

        do {
            let sealed = try AES.GCM.seal(plaintext, using: key)
            // combined 含 nonce + ciphertext + tag，便于一次性存取。
            guard let combined = sealed.combined else { throw CryptoError.encryptionFailed }

            let envelope = EncryptedEnvelope(
                version: currentVersion,
                salt: salt.base64EncodedString(),
                ciphertext: combined.base64EncodedString()
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            return try encoder.encode(envelope)
        } catch {
            throw CryptoError.encryptionFailed
        }
    }

    /// 解密信封数据，返回原始明文。
    static func decrypt(_ envelopeData: Data, password: String) throws -> Data {
        let envelope: EncryptedEnvelope
        do {
            envelope = try JSONDecoder().decode(EncryptedEnvelope.self, from: envelopeData)
        } catch {
            throw CryptoError.wrongPasswordOrCorrupted
        }

        guard envelope.version == currentVersion else { throw CryptoError.unsupportedVersion }
        guard let salt = Data(base64Encoded: envelope.salt),
              let combined = Data(base64Encoded: envelope.ciphertext) else {
            throw CryptoError.wrongPasswordOrCorrupted
        }

        let key = try deriveKey(password: password, salt: salt)
        do {
            let box = try AES.GCM.SealedBox(combined: combined)
            return try AES.GCM.open(box, using: key)
        } catch {
            // GCM 校验失败通常意味着口令错误或数据被篡改。
            throw CryptoError.wrongPasswordOrCorrupted
        }
    }

    // MARK: - 私有工具

    /// PBKDF2-HMAC-SHA256 派生 256 位密钥。
    private static func deriveKey(password: String, salt: Data) throws -> SymmetricKey {
        let passwordData = Data(password.utf8)
        var derived = Data(count: 32) // 256 bit

        let status = derived.withUnsafeMutableBytes { derivedBytes in
            salt.withUnsafeBytes { saltBytes in
                passwordData.withUnsafeBytes { passwordBytes in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBytes.bindMemory(to: Int8.self).baseAddress,
                        passwordData.count,
                        saltBytes.bindMemory(to: UInt8.self).baseAddress,
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        pbkdf2Rounds,
                        derivedBytes.bindMemory(to: UInt8.self).baseAddress,
                        32
                    )
                }
            }
        }

        guard Int(status) == kCCSuccess else { throw CryptoError.keyDerivationFailed }
        return SymmetricKey(data: derived)
    }

    /// 生成密码学安全的随机字节（用作盐）。
    private static func randomBytes(count: Int) -> Data {
        var bytes = [UInt8](repeating: 0, count: count)
        _ = SecRandomCopyBytes(kSecRandomDefault, count, &bytes)
        return Data(bytes)
    }
}
