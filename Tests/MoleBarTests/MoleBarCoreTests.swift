import Foundation
import XCTest
@testable import MoleBarCore

final class MoleBarCoreTests: XCTestCase {
    func testMoleHistoryParserDecodesSessionsAndDeletions() throws {
        let json = """
        {
          "logs": {"operations": "/tmp/ops.log", "deletions": "/tmp/del.log"},
          "limit": 20,
          "sessions": [
            {
              "command": "clean",
              "run_id": "20261225111603-10242",
              "started_at": "2026-12-25 11:16:03",
              "ended_at": "2026-12-25 11:17:06",
              "items": 523,
              "size": "4.03GB",
              "operation_count": 685,
              "failed_tasks": 0
            },
            {
              "command": "uninstall",
              "started_at": "2026-12-25 11:15:04",
              "items": 1,
              "size": null
            }
          ],
          "deletions": [
            {
              "timestamp": "2026-12-25T11:15:53-0600",
              "mode": "trash",
              "status": "ok",
              "size_kb": null,
              "path": "/Applications/Example.app"
            }
          ]
        }
        """.data(using: .utf8)!

        let parsed = try MoleHistoryParser.parse(json)
        XCTAssertEqual(parsed.sessions.count, 2)
        XCTAssertEqual(parsed.sessions[0].command, "clean")
        XCTAssertEqual(parsed.sessions[0].size, "4.03GB")
        XCTAssertEqual(parsed.sessions[0].items, 523)
        XCTAssertEqual(parsed.sessions[0].id, "20261225111603-10242")
        XCTAssertNotNil(parsed.sessions[0].parsedStartDate)

        XCTAssertEqual(parsed.sessions[1].id, "uninstall-2026-12-25 11:15:04")
        XCTAssertNil(parsed.sessions[1].size)

        XCTAssertEqual(parsed.deletions.count, 1)
        XCTAssertNil(parsed.deletions[0].sizeKB)
        XCTAssertEqual(parsed.deletions[0].path, "/Applications/Example.app")
    }

    func testMoleHistoryParserHandlesEmptyObject() throws {
        let parsed = try MoleHistoryParser.parse(Data("{}".utf8))
        XCTAssertTrue(parsed.sessions.isEmpty)
        XCTAssertTrue(parsed.deletions.isEmpty)
    }

    func testMoleVersionParserExtractsVersion() {
        let sample = """

        Mole version 1.78.0
        macOS: 27.3
        Architecture: arm64
        """
        XCTAssertEqual(MoleVersionParser.parse(sample), "1.78.0")
        XCTAssertNil(MoleVersionParser.parse("No version here"))
    }

    func testShellCommandBuilderEscapingAndPause() {
        XCTAssertEqual(ShellCommandBuilder.shellEscape("/opt/homebrew/bin/mo"), "'/opt/homebrew/bin/mo'")
        XCTAssertEqual(ShellCommandBuilder.shellEscape("it's/mo"), "'it'\\''s/mo'")

        let pausedScript = ShellCommandBuilder.buildScript(
            executablePath: "/opt/homebrew/bin/mo",
            arguments: ["clean", "--dry-run"],
            title: "Clean",
            pauseOnExit: true
        )
        XCTAssertTrue(pausedScript.hasPrefix("#!/bin/zsh\n"))
        XCTAssertTrue(pausedScript.contains("trap 'rm -f \"$0\"' EXIT"))
        XCTAssertTrue(pausedScript.contains("'/opt/homebrew/bin/mo' 'clean' '--dry-run'"))
        XCTAssertTrue(pausedScript.contains("read -rk 1"))

        let nonPausedScript = ShellCommandBuilder.buildScript(
            executablePath: "/opt/homebrew/bin/mo",
            arguments: ["status"],
            title: "Status",
            pauseOnExit: false
        )
        XCTAssertFalse(nonPausedScript.contains("read -rk 1"))
    }

    func testMoleToolEffectiveArguments() {
        XCTAssertEqual(MoleTool.clean.effectiveArguments(dryRun: false), ["clean"])
        XCTAssertEqual(MoleTool.clean.effectiveArguments(dryRun: true), ["clean", "--dry-run"])
        XCTAssertEqual(MoleTool.analyze.effectiveArguments(dryRun: true), ["analyze"])
        XCTAssertEqual(MoleTool.status.effectiveArguments(dryRun: true), ["status"])
        XCTAssertEqual(MoleTool.mainMenu.effectiveArguments(dryRun: true), [])
    }

    func testSystemMetricsProviderReadsDiskMemoryAndComputesCPU() {
        let provider = SystemMetricsProvider()
        let first = provider.sample()
        XCTAssertGreaterThan(first.diskTotalBytes, 0)
        XCTAssertGreaterThan(first.diskFreeBytes, 0)
        XCTAssertGreaterThan(first.memoryTotalBytes, 0)
        XCTAssertGreaterThan(first.memoryUsedBytes, 0)
        XCTAssertLessThanOrEqual(first.memoryUsedBytes, first.memoryTotalBytes)

        let prev = CPUTicks(user: 100, system: 50, idle: 850, nice: 0)
        let curr = CPUTicks(user: 130, system: 70, idle: 900, nice: 0)
        let usage = SystemMetricsProvider.computeCPUUsage(previous: prev, current: curr)
        XCTAssertNotNil(usage)
        XCTAssertEqual(usage ?? 0, 50.0, accuracy: 0.01)
    }
}
