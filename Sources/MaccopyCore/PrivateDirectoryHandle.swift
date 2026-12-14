import Darwin
import Foundation

public enum PrivateDirectoryError: Error, Equatable {
    case outsideTrustedRoot
    case invalidComponent(String)
    case symbolicLinkOrNotDirectory(String)
    case system(String, Int32)
}

public final class PrivateDirectoryHandle {
    private let descriptor: Int32

    private init(descriptor: Int32) {
        self.descriptor = descriptor
    }

    deinit {
        close(descriptor)
    }

    public static func open(_ directory: URL, under trustedRoot: URL?) throws -> PrivateDirectoryHandle {
        let target = directory.standardizedFileURL.pathComponents
        guard let trustedRoot else {
            return PrivateDirectoryHandle(descriptor: try openComponent(directory.path, relativeTo: AT_FDCWD))
        }
        let root = trustedRoot.standardizedFileURL.pathComponents
        guard target.count >= root.count, Array(target.prefix(root.count)) == root else {
            throw PrivateDirectoryError.outsideTrustedRoot
        }
        let rootDescriptor = Darwin.open(trustedRoot.path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard rootDescriptor >= 0 else { throw PrivateDirectoryError.system(trustedRoot.path, errno) }
        var current = rootDescriptor
        for component in target.dropFirst(root.count) {
            guard ImageStorage.isSafeFileName(component) else {
                close(current)
                throw PrivateDirectoryError.invalidComponent(component)
            }
            do {
                let next = try openComponent(component, relativeTo: current)
                close(current)
                current = next
            } catch {
                close(current)
                throw error
            }
        }
        return PrivateDirectoryHandle(descriptor: current)
    }

    public func regularFileNames() throws -> [String] {
        let listing = dup(descriptor)
        guard listing >= 0, let stream = fdopendir(listing) else {
            if listing >= 0 { close(listing) }
            throw PrivateDirectoryError.system("readdir", errno)
        }
        defer { closedir(stream) }
        rewinddir(stream)
        var names: [String] = []
        while let entry = readdir(stream) {
            let name = withUnsafeBytes(of: entry.pointee.d_name) { buffer in
                String(decoding: buffer.prefix(Int(entry.pointee.d_namlen)), as: UTF8.self)
            }
            if name != ".", name != "..", isRegularFile(name) {
                names.append(name)
            }
        }
        return names
    }

    public func isRegularFile(_ name: String) -> Bool {
        var info = stat()
        guard fstatat(descriptor, name, &info, AT_SYMLINK_NOFOLLOW) == 0 else { return false }
        return (info.st_mode & S_IFMT) == S_IFREG
    }

    @discardableResult
    public func removeRegularFile(_ name: String) throws -> Bool {
        guard ImageStorage.isSafeFileName(name), isRegularFile(name) else { return false }
        guard unlinkat(descriptor, name, 0) == 0 else {
            if errno == ENOENT { return false }
            throw PrivateDirectoryError.system(name, errno)
        }
        return true
    }

    private static func openComponent(_ path: String, relativeTo parent: Int32) throws -> Int32 {
        let descriptor = openat(parent, path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard descriptor >= 0 else {
            let code = errno
            if code == ELOOP || code == ENOTDIR {
                throw PrivateDirectoryError.symbolicLinkOrNotDirectory(path)
            }
            throw PrivateDirectoryError.system(path, code)
        }
        return descriptor
    }
}
