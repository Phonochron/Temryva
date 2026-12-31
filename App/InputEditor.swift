import StudyPlannerCore
import SwiftUI

enum WorkloadSection: String, Identifiable {
  case all = "Edit inputs"
  case courses = "Courses"
  case tasks = "Tasks"
  case availability = "Weekly availability"
  case commitments = "Fixed commitments"

  var id: Self { self }

  func shows(_ section: Self) -> Bool { self == .all || self == section }
}

struct InputEditor: View {
  @Environment(\.dismiss) private var dismiss
  @State var input: PlannerInput
  var section: WorkloadSection = .all
  var deadlineGuidance: DeadlineGuidance? = nil
  let onSave: (PlannerInput) throws -> Void
  @State private var error: String?
  @State private var expandedAvailability: Set<UUID> = []

  var body: some View {
    NavigationStack {
      Form {
        if let deadlineGuidance {
          Section {
            DeadlineGapSummary(guidance: deadlineGuidance, compact: true)
            Text("Try a weekly study window before \(deadlineGuidance.firstTaskDeadlineLabel), then preview the changes.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        }
        if section.shows(.courses) {
          Section("Courses") {
            ForEach($input.courses) { $course in
              DisclosureGroup(course.name.isEmpty ? "Course" : course.name) {
                TextField("Course name", text: $course.name)
              }
            }
            .onDelete { offsets in
              let removedIDs = Set(offsets.map { input.courses[$0].id })
              if input.tasks.contains(where: { removedIDs.contains($0.courseID) }) {
                error = "Move or delete this course's tasks before deleting the course."
              } else {
                input.courses.remove(atOffsets: offsets)
              }
            }
            Button("Add course", systemImage: "plus") {
              input.courses.append(Course(name: "New course"))
            }
          }
        }
        if section.shows(.tasks) {
          Section("Tasks") {
            ForEach($input.tasks) { $task in
              DisclosureGroup {
                TextField("Task title", text: $task.title)
                Picker("Course", selection: $task.courseID) {
                  ForEach(input.courses) { Text($0.name).tag($0.id) }
                }
                DatePicker("Deadline", selection: $task.deadline)
                LabeledContent("Estimated minutes") {
                  TextField("Minutes", value: $task.estimatedMinutes, format: .number)
                    .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    .accessibilityLabel("Estimated minutes for \(task.title)")
                }
                LabeledContent("Remaining minutes") {
                  TextField("Minutes", value: $task.remainingMinutes, format: .number)
                    .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    .accessibilityLabel("Remaining minutes for \(task.title)")
                    .accessibilityIdentifier("task-remaining-minutes")
                }
                Picker("Priority", selection: $task.priority) {
                  ForEach(Priority.allCases, id: \.self) {
                    Text(String(describing: $0).capitalized).tag($0)
                  }
                }
                Button("Mark complete") { task.remainingMinutes = 0 }
              } label: {
                let title = task.title.isEmpty ? "Untitled task" : task.title
                VStack(alignment: .leading, spacing: 4) {
                  Text(title)
                  Text(task.isComplete ? "Complete" :
                         "\(task.remainingMinutes) min left · \(String(describing: task.priority).capitalized) priority")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(task.isComplete ? "Complete" : "\(task.remainingMinutes) minutes remaining")
              }
            }.onDelete { input.tasks.remove(atOffsets: $0) }
            if input.courses.isEmpty && section == .tasks {
              Text("Add a course in Workload before creating a task.").foregroundStyle(.secondary)
            }
            Button("Add task", systemImage: "plus") {
              guard let course = input.courses.first else { return }
              input.tasks.append(
                AcademicTask(
                  courseID: course.id, title: "New assignment",
                  deadline: .now.addingTimeInterval(86400), minutes: 60))
            }.disabled(input.courses.isEmpty)
          }
        }
        if section.shows(.availability) {
          Section {
            ForEach($input.availability) { $window in
              let id = window.id
              DisclosureGroup(
                "\(weekday(window.weekday)) · \(clock(window.startMinute))–\(clock(window.endMinute))",
                isExpanded: Binding(
                  get: { expandedAvailability.contains(id) },
                  set: { expanded in
                    if expanded { expandedAvailability.insert(id) }
                    else { expandedAvailability.remove(id) }
                  })
              ) {
                Picker("Day", selection: $window.weekday) {
                  ForEach(1...7, id: \.self) { Text(weekday($0)).tag($0) }
                }
                .accessibilityIdentifier("availability-weekday")
                Stepper(
                  "Start: \(clock(window.startMinute))", value: $window.startMinute, in: 0...1425,
                  step: 15)
                Stepper(
                  "End: \(clock(window.endMinute))", value: $window.endMinute, in: 15...1440, step: 15
                )
              }
            }.onDelete { input.availability.remove(atOffsets: $0) }
            Button("Add study window", systemImage: "plus") {
              let window = WeeklyWindow(weekday: 2, startMinute: 18 * 60, endMinute: 20 * 60)
              input.availability.append(window)
              if deadlineGuidance != nil { expandedAvailability.insert(window.id) }
            }
          } header: {
            Text("Weekly study availability")
          } footer: {
            Text(
              "Times use your planner time zone. Split overnight windows into two days. Overlapping availability is counted once."
            )
          }
        }
        if section.shows(.commitments) {
          Section {
            ForEach($input.commitments) { $block in
              DisclosureGroup(block.title.isEmpty ? "Commitment" : block.title) {
                TextField("Title", text: $block.title)
                DatePicker("Start", selection: $block.start)
                DatePicker("End", selection: $block.end)
                Toggle("Repeat weekly from this date", isOn: $block.repeatsWeekly)
              }
            }.onDelete { input.commitments.remove(atOffsets: $0) }
            Button("Add commitment", systemImage: "plus") {
              let start = Date.now
              input.commitments.append(
                FixedCommitment(title: "Class", start: start, end: start.addingTimeInterval(3600)))
            }
          } header: {
            Text("Fixed commitments")
          } footer: {
            Text("Weekly commitments must begin and end on the same local calendar day.")
          }
        }
      }
      .navigationTitle(section.rawValue)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button(deadlineGuidance == nil ? "Save" : "Preview changes") {
            do {
              try onSave(input)
              dismiss()
            } catch { self.error = error.localizedDescription }
          }
        }
      }
      .alert(
        "Unable to save",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK") { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
  }

  private func weekday(_ day: Int) -> String { Calendar.current.weekdaySymbols[day - 1] }
  private func clock(_ minute: Int) -> String {
    String(format: "%02d:%02d", minute / 60, minute % 60)
  }
}

struct QuickTaskEditor: View {
  @Environment(\.dismiss) private var dismiss
  let store: PlannerStore
  @State private var title = ""
  @State private var courseID: UUID?
  @State private var deadline = Date.now.addingTimeInterval(86_400)
  @State private var minutes = 60
  @State private var error: String?

  init(store: PlannerStore) {
    self.store = store
    _courseID = State(initialValue: store.state.input.courses.first?.id)
  }

  private var taskTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("Task name", text: $title)
            .textInputAutocapitalization(.sentences)
        }
        Section("Schedule") {
          Picker("Course", selection: $courseID) {
            ForEach(store.state.input.courses) { course in
              Text(course.name).tag(Optional(course.id))
            }
          }
          DatePicker("Due", selection: $deadline)
          Stepper("Estimated time: \(minutes) min", value: $minutes, in: 15...600, step: 15)
        }
      }
      .modifier(PlannerSurface())
      .navigationTitle("Quick Capture")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") { save() }
            .disabled(taskTitle.isEmpty || courseID == nil)
        }
      }
      .alert(
        "Unable to add task",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK") { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
  }

  private func save() {
    guard let courseID, !taskTitle.isEmpty else { return }
    var input = store.state.input
    input.tasks.append(
      AcademicTask(courseID: courseID, title: taskTitle, deadline: deadline, minutes: minutes))
    do {
      try store.save(input: input)
      dismiss()
    } catch {
      self.error = error.localizedDescription
    }
  }
}
