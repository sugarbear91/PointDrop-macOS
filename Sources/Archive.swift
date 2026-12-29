import Foundation

struct Problem: LocalizedError {
    let message: String
    init(_ text: String = "Invalid or unsupported Point Drop file.") { message = text }
    var errorDescription: String? { message }
}

extension Data {
    mutating func put(_ value: Int, _ count: Int = 2) {
        for i in 0..<count { append(UInt8(truncatingIfNeeded: value >> (8 * i))) }
    }
    func number(_ offset: Int, _ count: Int = 2) throws -> Int {
        guard offset >= 0, offset + count <= self.count else { throw Problem() }
        var result = 0
        for i in 0..<count { result |= Int(self[offset+i]) << (8*i) }
        return result
    }
    var crc: Int {
        withUnsafeBytes { raw in Int(checksum(raw.bindMemory(to: UInt8.self).baseAddress, UInt32(count))) }
    }
}

// Strict subset produced by Point Drop. Decode in memory, never extract paths.
enum Archive {
    static func encode(_ files: [String:Data]) throws -> Data {
        guard files.count <= 2001, files.values.reduce(0, { $0 + $1.count }) <= 100_000_000 else { throw Problem("Collection is too large.") }
        var output = Data(), directory = Data()
        for key in files.keys.sorted() {
            let name = Data(key.utf8), bytes = files[key]!
            var fields = Data()
            for v in [20,0,0,0,33] { fields.put(v) }
            for v in [bytes.crc, bytes.count, bytes.count] { fields.put(v,4) }
            fields.put(name.count); fields.put(0)
            directory.put(0x02014b50,4); directory.put(20); directory += fields
            for _ in 0..<5 { directory.put(0) }
            directory.put(output.count,4); directory += name
            output.put(0x04034b50,4); output += fields; output += name; output += bytes
        }
        let start = output.count
        output += directory
        output.put(0x06054b50,4); output.put(0,4)
        output.put(files.count); output.put(files.count)
        output.put(directory.count,4); output.put(start,4); output.put(0)
        guard output.count <= 100_000_000 else { throw Problem("Collection is too large.") }
        return output
    }
    static func decode(_ d: Data, animation: Bool) throws -> [String:Data] {
        let cap = animation ? 20_000_000 : 100_000_000
        let end = d.count - 22
        guard d.count <= cap, end >= 0, try d.number(end,4) == 0x06054b50,
              try d.number(end+4,4) == 0, try d.number(end+20) == 0 else { throw Problem() }
        let count = try d.number(end+10)
        var pos = try d.number(end+16,4), total = 0
        guard count > 0, count <= (animation ? 35 : 2001), try d.number(end+8) == count,
              try d.number(end+12,4) + pos == end else { throw Problem() }
        let boundary = pos
        var result = [String:Data]()
        for _ in 0..<count {
            guard try d.number(pos,4) == 0x02014b50, try d.number(pos+8) & ~0x800 == 0 else { throw Problem() }
            let method = try d.number(pos+10), length = try d.number(pos+20,4)
            let size = try d.number(pos+24,4), names = try d.number(pos+28)
            let local = try d.number(pos+42,4), mode = try d.number(pos+40) & 0xf000
            total += size
            guard size > 0, total <= cap, length > 0, length <= cap, names <= 100,
                  mode == 0 || mode == 0x8000, pos+46+names <= end,
                  try d.number(local,4) == 0x04034b50, try d.number(local+8) == method,
                  try d.number(local+6) == d.number(pos+8), try d.number(local+26) == names else { throw Problem() }
            let raw = d.subdata(in: pos+46..<pos+46+names)
            let start = try local+30+names+d.number(local+28)
            guard start+length <= boundary, raw == d.subdata(in: local+30..<local+30+names),
                  let name = String(data: raw, encoding: .ascii), result[name] == nil,
                  !name.contains(".."), !name.hasPrefix("/"), name != "manifest.json" || size <= 2_000_000 else { throw Problem() }
            let compressed = d.subdata(in: start..<start+length)
            var bytes = Data()
            if method == 0 && length == size { bytes = compressed }
            else if method == 8 {
                bytes = Data(count: size)
                let ok = bytes.withUnsafeMutableBytes { out in
                    compressed.withUnsafeBytes { input in
                        unpack(input.bindMemory(to: UInt8.self).baseAddress, UInt32(length), out.bindMemory(to: UInt8.self).baseAddress, UInt32(size))
                    }
                }
                guard ok != 0 else { throw Problem() }
            } else { throw Problem() }
            guard try bytes.crc == d.number(pos+16,4) else { throw Problem() }
            result[name] = bytes
            pos += try 46+names+d.number(pos+30)+d.number(pos+32)
        }
        guard pos == end else { throw Problem() }
        return result
    }
}
