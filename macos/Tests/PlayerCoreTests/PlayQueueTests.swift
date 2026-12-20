import XCTest
@testable import PlayerCore

/// Same cases as core/src/test/.../PlayQueueTest.kt.
final class PlayQueueTests: XCTestCase {
    private let tracks = (0..<5).map { Track(id: "\($0)", sourceId: "t", title: "T\($0)", locator: "\($0)") }

    func testPlaysInOrderAndStopsAtEnd() {
        var q = PlayQueue(); q.set(tracks, startIndex: 3)
        XCTAssertEqual(q.current?.id, "3")
        XCTAssertEqual(q.next()?.id, "4")
        XCTAssertNil(q.next())
    }

    func testRepeatAllWraps() {
        var q = PlayQueue(); q.set(tracks, startIndex: 4); q.repeatMode = .all
        XCTAssertEqual(q.next()?.id, "0")
        XCTAssertEqual(q.previous()?.id, "4")
    }

    func testRepeatOneOnlyAppliesToNaturalEnd() {
        var q = PlayQueue(); q.set(tracks, startIndex: 1); q.repeatMode = .one
        XCTAssertEqual(q.onTrackEnded()?.id, "1")
        XCTAssertEqual(q.next()?.id, "2")
    }

    func testShuffleKeepsCurrentAndVisitsAll() {
        var q = PlayQueue(); q.set(tracks, startIndex: 2); q.setShuffle(true)
        XCTAssertEqual(q.current?.id, "2")
        var seen: Set<String> = [q.current!.id]
        while let t = q.next() { seen.insert(t.id) }
        XCTAssertEqual(seen, Set(tracks.map(\.id)))
    }
}
