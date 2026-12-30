import Testing
import Foundation
@testable import QuiddleBot

@Suite("Avatar monograms")
struct MonogramTests {
    @Test("Different initials stay one letter")
    func distinct() {
        #expect(Monogram.make(for: ["Ada", "Ben", "Cy"]) == ["A", "B", "C"])
    }

    @Test("A shared initial becomes two letters, so color isn't the only difference")
    func shared() {
        #expect(Monogram.make(for: ["Ben", "Bo", "Cy"]) == ["Be", "Bo", "C"])
        #expect(Monogram.make(for: ["Ben", "bea"]) == ["B1", "B2"])
    }

    @Test("When two letters still clash, the seat number tells them apart")
    func clashAgain() {
        #expect(Monogram.make(for: ["Ben", "Bennett"]) == ["B1", "B2"])
    }

    @Test("A blank name shows its seat number")
    func blank() {
        #expect(Monogram.make(for: ["", "Ada"]) == ["1", "A"])
    }
}

@Suite("Rounds in progress")
struct DraftPersistenceTests {
    private func temporaryFile() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: "quiddlebot-test-\(UUID().uuidString).json")
    }

    private func counted(_ store: GameStore) -> RoundDraft {
        var draft = RoundDraft(playerCount: 2)
        draft.apply(Hand(words: [Word(["QU", "I", "Z"])], leftovers: []), for: 0)
        return draft
    }

    @Test("A half-counted round survives the app being closed")
    func survivesRelaunch() {
        let url = temporaryFile()
        let store = GameStore(fileURL: url)
        store.start(players: ["Ada", "Ben"], rules: .official(playerCount: 2))
        let draft = counted(store)
        store.saveDrafts([1: draft])

        let reopened = GameStore(fileURL: url)
        #expect(reopened.restoredDrafts() == [1: draft])
        reopened.reset()
    }

    @Test("Submitting the round throws its saved progress away")
    func clearedOnSubmit() {
        let url = temporaryFile()
        let store = GameStore(fileURL: url)
        store.start(players: ["Ada", "Ben"], rules: .official(playerCount: 2))
        store.saveDrafts([1: counted(store)])
        store.submit(Round(scores: [12, 7], longestWord: .player(0)))

        #expect(GameStore(fileURL: url).restoredDrafts().isEmpty)
        store.reset()
    }

    @Test("Progress on another round, or for another table, is ignored")
    func onlyCurrentRound() {
        let url = temporaryFile()
        let store = GameStore(fileURL: url)
        store.start(players: ["Ada", "Ben"], rules: .official(playerCount: 2))
        store.saveDrafts([3: counted(store)])
        #expect(store.restoredDrafts().isEmpty)
        store.reset()
    }
}

@Suite("Setup in progress")
struct SetupPersistenceTests {
    private let url = FileManager.default.temporaryDirectory
        .appending(path: "quiddlebot-test-\(UUID().uuidString).json")

    @Test("Typed names survive the app being closed, until the game starts")
    func survivesRelaunch() {
        let setup = SetupDraft(playerCount: 3, names: ["Ada", "Ben", "", ""], mostWordsForTwo: true)
        let store = GameStore(fileURL: url)
        store.saveSetup(setup)
        #expect(GameStore(fileURL: url).restoredSetup() == setup)

        store.start(players: ["Ada", "Ben", "Cy"], rules: .official(playerCount: 3))
        #expect(GameStore(fileURL: url).restoredSetup() == SetupDraft())
        store.reset()
    }

    @Test("A setup that doesn't fit the screen is ignored")
    func invalidIgnored() {
        let store = GameStore(fileURL: url)
        store.saveSetup(SetupDraft(playerCount: 9, names: ["Ada"]))
        #expect(store.restoredSetup() == SetupDraft())
        store.saveSetup(SetupDraft())
    }
}

@Suite("Unreadable saves")
struct UnreadableSaveTests {
    private let folder = FileManager.default.temporaryDirectory
        .appending(path: "quiddlebot-test-\(UUID().uuidString)", directoryHint: .isDirectory)
    private var url: URL { folder.appending(path: "game.json") }

    private func damage(_ text: String) throws -> Data {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let data = Data(text.utf8)
        try data.write(to: url)
        return data
    }

    @Test("A damaged save is reported, and left alone until a new game starts")
    func reported() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let damaged = try damage("{\"players\":[\"Ada\"")
        let store = GameStore(fileURL: url)
        #expect(store.game == nil)
        #expect(store.hasUnreadableSave)
        #expect(try Data(contentsOf: url) == damaged)
    }

    @Test("Starting a new game keeps every damaged save, and saves the new game")
    func keptAside() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        for (text, name) in [("first", "game-damaged.json"), ("second", "game-damaged-2.json")] {
            let damaged = try damage(text)
            let store = GameStore(fileURL: url)
            store.start(players: ["Ada", "Ben"], rules: .official(playerCount: 2))
            #expect(!store.hasUnreadableSave)
            #expect(try Data(contentsOf: folder.appending(path: name)) == damaged)

            let reopened = GameStore(fileURL: url)
            #expect(reopened.game?.players == ["Ada", "Ben"])
            #expect(!reopened.hasUnreadableSave)
        }
        #expect(try Data(contentsOf: folder.appending(path: "game-damaged.json")) == Data("first".utf8))
    }

    @Test("No save, or a good one, reports nothing")
    func quietOtherwise() {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = GameStore(fileURL: url)
        #expect(!store.hasUnreadableSave)
        store.start(players: ["Ada", "Ben"], rules: .official(playerCount: 2))
        #expect(!GameStore(fileURL: url).hasUnreadableSave)
    }
}

@Suite("Celebration")
struct CelebrationTests {
    @Test("Finishing a game celebrates once; reopening on final scores doesn't")
    func once() {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "quiddlebot-test-\(UUID().uuidString).json")
        let store = GameStore(fileURL: url)
        store.start(players: ["Ada", "Ben"], rules: .official(playerCount: 2))
        store.endEarly()
        #expect(store.takeCelebration())
        #expect(!store.takeCelebration())
        #expect(!GameStore(fileURL: url).takeCelebration())
        store.reset()
    }
}
