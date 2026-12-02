import Foundation

struct ZipEntry {
    let path: String
    let data: Data
}

enum ZipWriter {
    static func make(_ entries: [ZipEntry]) -> Data {
        var local = Data()
        var central = Data()
        var offset: UInt32 = 0

        for entry in entries {
            let name = Data(entry.path.utf8)
            let checksum = crc32(entry.data)
            let size = UInt32(entry.data.count)

            var l = Data()
            l.append(u32(0x04034b50))
            l.append(u16(20))
            l.append(u16(0))
            l.append(u16(0))          // stored
            l.append(u16(0))          // time
            l.append(u16(0))          // date
            l.append(u32(checksum))
            l.append(u32(size))
            l.append(u32(size))
            l.append(u16(UInt16(name.count)))
            l.append(u16(0))
            l.append(name)
            l.append(entry.data)

            var c = Data()
            c.append(u32(0x02014b50))
            c.append(u16(20))
            c.append(u16(20))
            c.append(u16(0))
            c.append(u16(0))
            c.append(u16(0))
            c.append(u16(0))
            c.append(u32(checksum))
            c.append(u32(size))
            c.append(u32(size))
            c.append(u16(UInt16(name.count)))
            c.append(u16(0))
            c.append(u16(0))
            c.append(u16(0))
            c.append(u16(0))
            c.append(u32(0))
            c.append(u32(offset))
            c.append(name)

            local.append(l)
            central.append(c)
            offset += UInt32(l.count)
        }

        var end = Data()
        end.append(u32(0x06054b50))
        end.append(u16(0))
        end.append(u16(0))
        end.append(u16(UInt16(entries.count)))
        end.append(u16(UInt16(entries.count)))
        end.append(u32(UInt32(central.count)))
        end.append(u32(offset))
        end.append(u16(0))

        var result = Data()
        result.append(local)
        result.append(central)
        result.append(end)
        return result
    }

    private static func u16(_ v: UInt16) -> Data {
        var x = v
        return Data(bytes: &x, count: 2)
    }

    private static func u32(_ v: UInt32) -> Data {
        var x = v
        return Data(bytes: &x, count: 4)
    }

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                if (crc & 1) != 0 {
                    crc = (crc >> 1) ^ 0xEDB88320
                } else {
                    crc = crc >> 1
                }
            }
        }
        return crc ^ 0xFFFFFFFF
    }
}
