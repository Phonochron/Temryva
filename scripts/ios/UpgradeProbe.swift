// Appended to the hosted test source in disposable CI checkouts.
extension PersistenceTests {
  func testSeedUpgradeFixture() throws {
    guard Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == "0.1.0" else {
      return XCTFail("The seed must run in the 0.1.0 test host.")
    }
    let evidence = URL.documentsDirectory.appending(path: "upgrade-before.json")
    guard !FileManager.default.fileExists(atPath: evidence.path) else {
      return XCTFail("Upgrade evidence already exists.")
    }
    let store = try openUpgradeStore()
    guard store.state == PlannerState() else {
      return XCTFail("The upgrade fixture requires a fresh simulator store.")
    }

    let start = Date(timeIntervalSince1970: 1_893_484_800)
    let context = PlanningContext(start: start, timeZoneID: "UTC")
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    let day = calendar.component(.weekday, from: start)
    var input = PlannerInput()
    var course = Course(name: "Fixture Astronomy")
    course.id = try XCTUnwrap(UUID(uuidString: "00000000-0000-4000-8000-000000000041"))
    var task = AcademicTask(courseID: course.id, title: "Fixture star chart",
                            deadline: start.addingTimeInterval(86_400), minutes: 60)
    task.id = try XCTUnwrap(UUID(uuidString: "00000000-0000-4000-8000-000000000042"))
    input.courses = [course]
    input.tasks = [task]
    input.availability = [WeeklyWindow(weekday: day, startMinute: 600, endMinute: 720)]
    try store.setTimeZone("UTC")
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.scheduledMinutes, 60)
    XCTAssertFalse(report.sessions.isEmpty)
    var draft = ScenarioDraft(state: store.state, context: context)
    draft.input = input
    try store.apply(draft)

    let reopened = try openUpgradeStore().state
    XCTAssertEqual(reopened, store.state)
    try writeUpgradeEvidence(reopened, to: evidence)
  }

  func testVerifyUpgradeFixture() throws {
    XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String, "0.2.0")
    let beforeURL = URL.documentsDirectory.appending(path: "upgrade-before.json")
    let before = try JSONDecoder().decode(PlannerState.self, from: Data(contentsOf: beforeURL))
    XCTAssertEqual(before.input.courses.count, 1)
    XCTAssertEqual(before.input.tasks.count, 1)
    XCTAssertEqual(before.input.availability.count, 1)
    XCTAssertEqual(before.approvedPlan?.report.scheduledMinutes, 60)
    let after = try openUpgradeStore().state
    XCTAssertEqual(after, before)
    try writeUpgradeEvidence(after, to: URL.documentsDirectory.appending(path: "upgrade-after.json"))
  }

  private func openUpgradeStore() throws -> PlannerStore {
    let configuration = ModelConfiguration(cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: configuration)
    return try PlannerStore(container: container)
  }

  private func writeUpgradeEvidence(_ state: PlannerState, to url: URL) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    try encoder.encode(state).write(to: url, options: .atomic)
  }
}
