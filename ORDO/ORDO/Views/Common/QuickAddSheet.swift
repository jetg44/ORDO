import SwiftUI
import SwiftData

struct QuickAddSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Course.name) private var courses: [Course]

    @State private var selectedAction: QuickAction?
    @State private var naturalLanguageInput = ""
    @State private var parsedTitle = ""
    @State private var parsedDueDate = Date().adding(days: 7)
    @State private var parsedPriority: Priority = .medium
    @State private var selectedCourse: Course?
    @State private var estimatedMinutes = 60

    @State private var lifeBlockTitle = ""
    @State private var lifeBlockCategory: LifeCategory = .personal
    @State private var lifeBlockStart = Date()
    @State private var lifeBlockEnd = Date().adding(minutes: 60)
    @State private var lifeBlockFlexible = false

    @State private var showingDocIngestion = false
    @State private var showingAddCourse = false

    enum QuickAction: String, CaseIterable {
        case assignment = "Assignment"
        case lifeBlock = "Life Block"
        case material = "Material"
        case course = "Course"

        var icon: String {
            switch self {
            case .assignment: return "doc.text"
            case .lifeBlock: return "calendar.badge.clock"
            case .material: return "doc.badge.plus"
            case .course: return "book.closed"
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.spacing) {
                if selectedAction == nil {
                    actionSelector
                } else {
                    switch selectedAction {
                    case .assignment:
                        assignmentForm
                    case .lifeBlock:
                        lifeBlockForm
                    case .material, .course, .none:
                        EmptyView()
                    }
                }
            }
            .padding(Theme.spacing)
            .background(Theme.background)
            .navigationTitle(selectedAction?.rawValue ?? "Quick Add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if selectedAction != nil {
                        Button("Back") {
                            withAnimation(Theme.springAnimation) {
                                selectedAction = nil
                            }
                        }
                    } else {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
            .sheet(isPresented: $showingDocIngestion) {
                DocumentIngestionSheet()
            }
            .sheet(isPresented: $showingAddCourse) {
                AddCourseSheet()
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var actionSelector: some View {
        VStack(spacing: Theme.smallSpacing) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Theme.smallSpacing) {
                ForEach(QuickAction.allCases, id: \.rawValue) { action in
                    Button(action: {
                        HapticService.light()
                        switch action {
                        case .material:
                            showingDocIngestion = true
                        case .course:
                            showingAddCourse = true
                        default:
                            withAnimation(Theme.springAnimation) {
                                selectedAction = action
                            }
                        }
                    }) {
                        VStack(spacing: Theme.smallSpacing) {
                            Image(systemName: action.icon)
                                .font(.system(size: 28))
                                .foregroundStyle(Theme.accent)
                            Text(action.rawValue)
                                .font(Theme.bodyFont)
                                .foregroundStyle(Theme.textPrimary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .cardStyle()
                    }
                    .accessibilityLabel("Add \(action.rawValue)")
                }
            }
        }
    }

    private var assignmentForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.spacing) {
                VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                    Text("Quick Input")
                        .font(Theme.captionFont)
                        .foregroundStyle(Theme.textSecondary)
                    TextField("e.g. ERP assignment due June 20 high priority", text: $naturalLanguageInput)
                        .textFieldStyle(.plain)
                        .padding(Theme.smallSpacing)
                        .background(Theme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius))
                        .onChange(of: naturalLanguageInput) { _, newValue in
                            parseNaturalLanguage(newValue)
                        }
                }

                Divider()

                VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                    TextField("Assignment Title", text: $parsedTitle)
                        .font(Theme.headlineFont)

                    if !courses.isEmpty {
                        Picker("Course", selection: $selectedCourse) {
                            Text("No Course").tag(nil as Course?)
                            ForEach(courses, id: \.id) { course in
                                Text(course.name).tag(course as Course?)
                            }
                        }
                    }

                    DatePicker("Due Date", selection: $parsedDueDate, displayedComponents: [.date])

                    Picker("Priority", selection: $parsedPriority) {
                        ForEach(Priority.allCases, id: \.rawValue) { p in
                            Text(p.label).tag(p)
                        }
                    }

                    Stepper("Estimated: \(estimatedMinutes) min", value: $estimatedMinutes, in: 15...480, step: 15)
                }

                Button(action: saveAssignment) {
                    Text("Create Assignment")
                        .font(Theme.headlineFont)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(parsedTitle.isEmpty ? Theme.textSecondary : Theme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                }
                .disabled(parsedTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Create assignment")
            }
        }
    }

    private var lifeBlockForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.spacing) {
                TextField("Title (e.g. Gym — Upper Body)", text: $lifeBlockTitle)
                    .font(Theme.headlineFont)

                Picker("Category", selection: $lifeBlockCategory) {
                    ForEach(LifeCategory.allCases, id: \.rawValue) { cat in
                        Label(cat.label, systemImage: cat.iconName).tag(cat)
                    }
                }

                DatePicker("Start", selection: $lifeBlockStart, displayedComponents: [.date, .hourAndMinute])
                DatePicker("End", selection: $lifeBlockEnd, displayedComponents: [.date, .hourAndMinute])

                Toggle("Flexible (scheduler can move)", isOn: $lifeBlockFlexible)

                Button(action: saveLifeBlock) {
                    Text("Create Life Block")
                        .font(Theme.headlineFont)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(lifeBlockTitle.isEmpty ? Theme.textSecondary : Theme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                }
                .disabled(lifeBlockTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Create life block")
            }
        }
    }

    private func parseNaturalLanguage(_ input: String) {
        let lowered = input.lowercased()

        let words = input.components(separatedBy: " ")
        let titleWords = words.filter { word in
            let low = word.lowercased()
            return !["due", "by", "high", "medium", "low", "critical", "priority"].contains(low)
        }
        if let filtered = titleWords.joined(separator: " ").nilIfEmpty {
            parsedTitle = filtered
        }

        if lowered.contains("critical") { parsedPriority = .critical }
        else if lowered.contains("high") { parsedPriority = .high }
        else if lowered.contains("medium") { parsedPriority = .medium }
        else if lowered.contains("low") { parsedPriority = .low }

        let dates = NLPDateExtractor.shared.extractDates(from: input)
        if let firstDate = dates.first {
            parsedDueDate = firstDate.date
        }

        for course in courses {
            if lowered.contains(course.name.lowercased()) {
                selectedCourse = course
                parsedTitle = parsedTitle.replacingOccurrences(of: course.name, with: "", options: .caseInsensitive).trimmingCharacters(in: .whitespaces)
                break
            }
        }
    }

    private func saveAssignment() {
        let assignment = Assignment(
            title: parsedTitle.trimmingCharacters(in: .whitespaces),
            course: selectedCourse,
            dueDate: parsedDueDate,
            estimatedMinutes: estimatedMinutes,
            priority: parsedPriority
        )
        context.insert(assignment)

        if let course = selectedCourse {
            course.assignments.append(assignment)
        }

        let reminder = ReminderConfig(type: .daysBefore(1), assignment: assignment)
        context.insert(reminder)
        assignment.reminders.append(reminder)

        try? context.save()
        HapticService.success()
        dismiss()
    }

    private func saveLifeBlock() {
        let block = LifeBlock(
            title: lifeBlockTitle.trimmingCharacters(in: .whitespaces),
            category: lifeBlockCategory,
            startTime: lifeBlockStart,
            endTime: lifeBlockEnd,
            isFlexible: lifeBlockFlexible
        )
        context.insert(block)
        try? context.save()
        HapticService.success()
        dismiss()
    }
}
