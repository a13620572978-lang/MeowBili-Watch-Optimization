#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 ]] || { echo "Usage: $0 /path/to/patched/Darock-Bili" >&2; exit 2; }
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
python3 - "$1/MeowBili/Video/VideoPlayerView.swift" "$work/test.swift" <<'PY'
from pathlib import Path
import sys
s=Path(sys.argv[1]).read_text()
start=s.index("private struct WatchDanmakuEntry")
end=s.index("private final class WatchDanmakuXMLParser", start)
Path(sys.argv[2]).write_text("import Foundation\n"+s[start:end])
PY
cat >> "$work/test.swift" <<'SWIFT'
private func runTests() {
    func varint(_ input: UInt64) -> [UInt8] {
        var value = input
        var output = [UInt8]()
        while value >= 128 {
            output.append(UInt8(value & 127) | 128)
            value >>= 7
        }
        output.append(UInt8(value))
        return output
    }
    func scalar(_ field: UInt64, _ value: UInt64) -> [UInt8] {
        varint(field << 3) + varint(value)
    }
    func bytes(_ field: UInt64, _ value: [UInt8]) -> [UInt8] {
        varint((field << 3) | 2) + varint(UInt64(value.count)) + value
    }
    func item(_ ms: UInt64, _ content: String, _ weight: UInt64, _ attr: UInt64 = 0) -> [UInt8] {
        var value = scalar(2, ms)
        value += scalar(3, 1)
        value += scalar(5, 0xffffff)
        value += bytes(7, Array(content.utf8))
        value += scalar(9, weight)
        value += scalar(13, attr)
        return bytes(1, value)
    }
    let fixture = Data(item(100, "low", 1) + item(200, "high", 9)
        + item(1600, "high", 9) + item(1700, "different", 5)
        + item(120000, "later", 2))
    let first = WatchDanmakuProto.parse(fixture, segment: 1)!
    precondition(first.map(\.text) == ["high", "different", "later"])
    let late = Data(item(360100, "late low", 2) + item(360200, "late liked", 1, 4)
        + item(719000, "ending", 3))
    let second = WatchDanmakuProto.parse(late, segment: 2)!
    precondition(second.map(\.text) == ["late liked", "ending"])
    precondition(WatchDanmakuProto.parse(late, segment: 1)?.isEmpty == true)
    precondition(WatchDanmakuProto.parse(Data([0x0a, 0xff]), segment: 1) == nil)
    precondition(WatchDanmakuProto.parse(Data([0x10, 0x01]), segment: 1)?.isEmpty == true)
    var crowded = [WatchDanmakuCandidate]()
    for t in 0..<360 {
        for j in 0..<8 {
            crowded.append(WatchDanmakuCandidate(time: Double(t) + Double(j) / 10,
                color: 0xffffff, text: "t\(t) candidate \(j)", weight: j, liked: false))
        }
    }
    let picked = WatchDanmakuSelection.select(crowded)
    precondition(picked.count <= 240 && picked.count > 200)
    precondition(picked.first!.time < 2 && picked.last!.time > 355)
    for lane in 0..<4 {
        let times = picked.filter { $0.lane == lane }.map(\.time)
        for (a,b) in zip(times, times.dropFirst()) {
            precondition(b-a >= WatchDanmakuSelection.travelSeconds - 0.00001)
        }
    }
    print("Watch danmaku selection and protobuf fixtures passed")
}
runTests()
SWIFT
swift "$work/test.swift"
