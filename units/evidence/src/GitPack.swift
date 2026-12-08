// clear-implements: evidence#2.2
import Foundation
import zlib

/// A pack and its index (`.idx`, version 1 or 2), read through memory-mapped files (evidence#2.2).
nonisolated final class GitPack {
    private let index: Data
    private let packFile: URL
    private var pack: Data?
    /// Where the fan-out table starts: after the magic number and version in version 2.
    private let fanout: Int
    private let isVersion2: Bool
    private let count: Int

    init?(index url: URL) {
        guard let index = try? Data(contentsOf: url, options: .mappedIfSafe) else { return nil }
        self.index = index
        packFile = url.deletingPathExtension().appendingPathExtension("pack")
        isVersion2 = index.starts(with: [0xff, 0x74, 0x4f, 0x63])
        fanout = isVersion2 ? 8 : 0
        guard index.count >= fanout + 1024, !isVersion2 || Self.uint32(index, at: 4) == 2 else { return nil }
        count = Int(Self.uint32(index, at: fanout + 255 * 4))
        let tables = isVersion2 ? 8 + 1024 + count * 28 : 1024 + count * 24
        guard index.count >= tables + 40 else { return nil }
    }

    /// Where the object is in the pack, or nil when the pack doesn't hold it.
    func offset(of id: ObjectID) -> Int? {
        let first = Int(id.bytes[0])
        var low = first == 0 ? 0 : Int(Self.uint32(index, at: fanout + (first - 1) * 4))
        var high = Int(Self.uint32(index, at: fanout + first * 4))
        guard low <= high, high <= count else { return nil }
        while low < high {
            let middle = (low + high) / 2
            let start = isVersion2 ? 8 + 1024 + middle * 20 : 1024 + middle * 24 + 4
            let name = index[start..<(start + 20)]
            if name.elementsEqual(id.bytes) {
                return entryOffset(middle)
            } else if name.lexicographicallyPrecedes(id.bytes) {
                low = middle + 1
            } else {
                high = middle
            }
        }
        return nil
    }

    private func entryOffset(_ entry: Int) -> Int? {
        guard isVersion2 else { return Int(Self.uint32(index, at: 1024 + entry * 24)) }
        let offsets = 8 + 1024 + count * 24
        let offset = Self.uint32(index, at: offsets + entry * 4)
        guard offset & 0x8000_0000 != 0 else { return Int(offset) }
        let large = offsets + count * 4 + Int(offset & 0x7fff_ffff) * 8
        guard large + 8 <= index.count else { return nil }
        return Int(exactly: UInt64(Self.uint32(index, at: large)) << 32 | UInt64(Self.uint32(index, at: large + 4)))
    }

    /// The object at `offset`, with its chain of deltas applied: each against a base named by its offset in this
    /// pack, or by its object name, which `repository` finds wherever it is.
    func object(at offset: Int, in repository: GitRepository) throws -> GitObject {
        let pack = try packData()
        var deltas: [Data] = []
        var position = offset
        for _ in 0..<10_000 {
            let entry = try Self.entry(in: pack, at: position)
            let data = try Inflate.data(pack, from: entry.dataStart, expected: entry.size)
            var base: GitObject?
            switch entry.kind {
            case 1...4:
                base = GitObject(kind: GitObjectKind(rawValue: entry.kind)!, data: data)
            case 6:
                deltas.append(data)
                position = entry.baseOffset
            case 7:
                deltas.append(data)
                if let found = self.offset(of: entry.baseID) {
                    position = found
                } else {
                    base = try repository.object(entry.baseID)
                }
            default:
                throw GitReadError.damaged
            }
            if var object = base {
                for delta in deltas.reversed() {
                    object = GitObject(kind: object.kind, data: try Delta.apply(delta, to: object.data))
                }
                return object
            }
        }
        throw GitReadError.damaged
    }

    private func packData() throws -> Data {
        if let pack {
            return pack
        }
        guard let data = try? Data(contentsOf: packFile, options: .mappedIfSafe), data.count >= 32,
              data.starts(with: Array("PACK".utf8)) else { throw GitReadError.damaged }
        pack = data
        return data
    }

    private struct Entry {
        var kind: UInt8
        var size: Int
        var dataStart: Int
        var baseOffset = 0
        var baseID = ObjectID(bytes: [])
    }

    /// An entry's header: its kind and size, then, for a delta, its base's offset or name.
    private static func entry(in pack: Data, at offset: Int) throws -> Entry {
        let end = pack.count - 20
        var position = offset
        func next() throws -> UInt8 {
            guard position >= 0, position < end else { throw GitReadError.damaged }
            defer { position += 1 }
            return pack[position]
        }
        var byte = try next()
        var entry = Entry(kind: byte >> 4 & 7, size: Int(byte & 0x0f), dataStart: 0)
        var shift = 4
        while byte & 0x80 != 0 {
            guard shift < 57 else { throw GitReadError.damaged }
            byte = try next()
            entry.size |= Int(byte & 0x7f) << shift
            shift += 7
        }
        if entry.kind == 6 {
            byte = try next()
            var back = Int(byte & 0x7f)
            while byte & 0x80 != 0 {
                guard back < 1 << 48 else { throw GitReadError.damaged }
                byte = try next()
                back = (back + 1) << 7 | Int(byte & 0x7f)
            }
            guard back > 0, back <= offset else { throw GitReadError.damaged }
            entry.baseOffset = offset - back
        } else if entry.kind == 7 {
            guard position + 20 <= end else { throw GitReadError.damaged }
            entry.baseID = ObjectID(bytes: Array(pack[position..<(position + 20)]))
            position += 20
        }
        entry.dataStart = position
        return entry
    }

    private static func uint32(_ data: Data, at offset: Int) -> UInt32 {
        data[offset..<(offset + 4)].reduce(0) { $0 << 8 | UInt32($1) }
    }
}

/// zlib streams, as git compresses objects.
nonisolated enum Inflate {
    /// The most any one object may inflate to.
    static let limit = 256 << 20

    /// The zlib stream at `offset` in `data`, inflated; `expected`, when given, is its exact size.
    static func data(_ data: Data, from offset: Int, expected: Int? = nil) throws -> Data {
        guard offset >= 0, offset < data.count, (expected ?? 0) <= limit else { throw GitReadError.damaged }
        return try data.withUnsafeBytes { raw throws -> Data in
            guard let base = raw.baseAddress else { throw GitReadError.damaged }
            var stream = z_stream()
            guard inflateInit_(&stream, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK else {
                throw GitReadError.damaged
            }
            defer { inflateEnd(&stream) }
            stream.next_in = UnsafeMutablePointer(mutating: base.advanced(by: offset).assumingMemoryBound(to: Bytef.self))
            stream.avail_in = uInt(min(raw.count - offset, Int(uInt.max)))
            var output = Data()
            var chunk = [UInt8](repeating: 0, count: min(max(expected ?? 65_536, 1), 1 << 20))
            var status = Z_OK
            repeat {
                status = chunk.withUnsafeMutableBufferPointer { buffer in
                    stream.next_out = buffer.baseAddress
                    stream.avail_out = uInt(buffer.count)
                    let result = zlib.inflate(&stream, Z_NO_FLUSH)
                    output.append(buffer.baseAddress!, count: buffer.count - Int(stream.avail_out))
                    return result
                }
                guard output.count <= (expected ?? limit) else { throw GitReadError.damaged }
            } while status == Z_OK
            guard status == Z_STREAM_END, expected.map({ output.count == $0 }) ?? true else {
                throw GitReadError.damaged
            }
            return output
        }
    }
}

/// git's deltas: the sizes of the base and the result, then instructions to copy from the base or insert bytes.
nonisolated enum Delta {
    static func apply(_ delta: Data, to base: Data) throws -> Data {
        let delta = Array(delta)
        var position = 0
        func size() throws -> Int {
            var value = 0
            var shift = 0
            while true {
                guard position < delta.count, shift < 57 else { throw GitReadError.damaged }
                let byte = delta[position]
                position += 1
                value |= Int(byte & 0x7f) << shift
                shift += 7
                if byte & 0x80 == 0 {
                    return value
                }
            }
        }
        guard try size() == base.count else { throw GitReadError.damaged }
        let resultSize = try size()
        guard resultSize <= Inflate.limit else { throw GitReadError.damaged }
        var result = Data(capacity: resultSize)
        while position < delta.count {
            let instruction = delta[position]
            position += 1
            if instruction & 0x80 != 0 {
                var from = 0
                var length = 0
                for (bit, shift) in [(0x01, 0), (0x02, 8), (0x04, 16), (0x08, 24)] where Int(instruction) & bit != 0 {
                    guard position < delta.count else { throw GitReadError.damaged }
                    from |= Int(delta[position]) << shift
                    position += 1
                }
                for (bit, shift) in [(0x10, 0), (0x20, 8), (0x40, 16)] where Int(instruction) & bit != 0 {
                    guard position < delta.count else { throw GitReadError.damaged }
                    length |= Int(delta[position]) << shift
                    position += 1
                }
                if length == 0 {
                    length = 0x10000
                }
                guard from + length <= base.count else { throw GitReadError.damaged }
                result.append(base[(base.startIndex + from)..<(base.startIndex + from + length)])
            } else if instruction != 0 {
                let length = Int(instruction)
                guard position + length <= delta.count else { throw GitReadError.damaged }
                result.append(contentsOf: delta[position..<(position + length)])
                position += length
            } else {
                throw GitReadError.damaged
            }
        }
        guard result.count == resultSize else { throw GitReadError.damaged }
        return result
    }
}
