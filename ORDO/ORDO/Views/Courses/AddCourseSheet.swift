import SwiftUI
import SwiftData

struct AddCourseSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var professor = ""
    @State private var selectedColor = Theme.coursePalette[0]
    @State private var slots: [SlotEntry] = []
    @State private var showingAddSlot = false

    struct SlotEntry: Identifiable {
        let id = UUID()
        var dayOfWeek: Int = 1
        var startHour: Int = 9
        var startMinute: Int = 0
        var endHour: Int = 11
        var endMinute: Int = 0
        var location: String = ""
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Course Info") {
                    TextField("Course Name", text: $name)
                        .accessibilityLabel("Course name")
                    TextField("Professor (optional)", text: $professor)
                        .accessibilityLabel("Professor name")
                }

                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(Theme.coursePalette, id: \.self) { color in
                            Circle()
                                .fill(Color(hex: color))
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Circle()
                                        .stroke(.white, lineWidth: selectedColor == color ? 3 : 0)
                                )
                                .overlay(
                                    Circle()
                                        .stroke(Color(hex: color), lineWidth: selectedColor == color ? 1 : 0)
                                        .padding(3)
                                )
                                .onTapGesture {
                                    selectedColor = color
                                    HapticService.selection()
                                }
                                .accessibilityLabel("Color \(color)")
                        }
                    }
                }

                Section("Weekly Schedule") {
                    ForEach($slots) { $slot in
                        slotRow(slot: $slot)
                    }
                    .onDelete { indexSet in
                        slots.remove(atOffsets: indexSet)
                    }

                    Button(action: { slots.append(SlotEntry()) }) {
                        Label("Add Time Slot", systemImage: "plus.circle")
                    }
                    .accessibilityLabel("Add weekly time slot")
                }
            }
            .navigationTitle("Add Course")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { saveCourse() }
                        .fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func slotRow(slot: Binding<SlotEntry>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Day", selection: slot.dayOfWeek) {
                Text("Mon").tag(1)
                Text("Tue").tag(2)
                Text("Wed").tag(3)
                Text("Thu").tag(4)
                Text("Fri").tag(5)
                Text("Sat").tag(6)
                Text("Sun").tag(7)
            }
            .pickerStyle(.segmented)

            HStack {
                Text("Start")
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Picker("Hour", selection: slot.startHour) {
                    ForEach(6...22, id: \.self) { h in Text("\(h)").tag(h) }
                }
                Text(":")
                Picker("Minute", selection: slot.startMinute) {
                    ForEach([0, 15, 30, 45], id: \.self) { m in Text(String(format: "%02d", m)).tag(m) }
                }
            }

            HStack {
                Text("End")
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Picker("Hour", selection: slot.endHour) {
                    ForEach(6...22, id: \.self) { h in Text("\(h)").tag(h) }
                }
                Text(":")
                Picker("Minute", selection: slot.endMinute) {
                    ForEach([0, 15, 30, 45], id: \.self) { m in Text(String(format: "%02d", m)).tag(m) }
                }
            }

            TextField("Location (optional)", text: slot.location)
                .font(Theme.captionFont)
        }
        .padding(.vertical, 4)
    }

    private func saveCourse() {
        let course = Course(
            name: name.trimmingCharacters(in: .whitespaces),
            professor: professor.nilIfEmpty,
            color: selectedColor
        )
        context.insert(course)

        for slot in slots {
            let startDate = Date.timeFromComponents(hour: slot.startHour, minute: slot.startMinute)
            let endDate = Date.timeFromComponents(hour: slot.endHour, minute: slot.endMinute)
            let weeklySlot = WeeklySlot(
                dayOfWeek: slot.dayOfWeek,
                startTime: startDate,
                endTime: endDate,
                location: slot.location.nilIfEmpty,
                course: course
            )
            context.insert(weeklySlot)
            course.weeklySlots.append(weeklySlot)
        }

        try? context.save()
        HapticService.success()
        dismiss()
    }
}
