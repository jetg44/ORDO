import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct DocumentIngestionSheet: View {
    var preselectedCourse: Course?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Course.name) private var courses: [Course]

    @State private var viewModel = DocumentIngestionVM()
    @State private var showingFilePicker = false
    @State private var selectedCourse: Course?

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.spacing) {
                if viewModel.isProcessing {
                    processingView
                } else if viewModel.showingResults {
                    resultsView
                } else {
                    uploadView
                }
            }
            .padding(Theme.spacing)
            .background(Theme.background)
            .navigationTitle("Upload Material")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .fileImporter(
                isPresented: $showingFilePicker,
                allowedContentTypes: [.pdf, .plainText, .image, .data],
                allowsMultipleSelection: false
            ) { result in
                handleFileSelection(result)
            }
            .onAppear {
                selectedCourse = preselectedCourse
            }
        }
    }

    private var uploadView: some View {
        VStack(spacing: Theme.spacing) {
            Spacer()

            VStack(spacing: Theme.spacing) {
                Image(systemName: "doc.badge.plus")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.accent)

                Text("Upload a Document")
                    .font(Theme.titleFont)

                Text("Upload PDFs, Word docs, or images.\nORDO will scan for deadlines and dates.")
                    .font(Theme.bodyFont)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if !courses.isEmpty {
                Picker("Course", selection: $selectedCourse) {
                    Text("No Course").tag(nil as Course?)
                    ForEach(courses, id: \.id) { course in
                        HStack {
                            Circle().fill(Color(hex: course.color)).frame(width: 8, height: 8)
                            Text(course.name)
                        }
                        .tag(course as Course?)
                    }
                }
                .pickerStyle(.menu)
            }

            Button(action: {
                showingFilePicker = true
                HapticService.light()
            }) {
                Label("Choose File", systemImage: "folder")
                    .font(Theme.headlineFont)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Theme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
            }
            .accessibilityLabel("Choose file to upload")
            .accessibilityHint("Opens file picker")

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.danger)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
    }

    private var processingView: some View {
        VStack(spacing: Theme.spacing) {
            Spacer()
            ProgressView()
                .scaleEffect(1.5)
            Text("Analyzing document...")
                .font(Theme.headlineFont)
                .foregroundStyle(Theme.textSecondary)
            Text("Extracting text and scanning for dates")
                .font(Theme.captionFont)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
        }
    }

    private var resultsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.spacing) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.success)
                    Text("Document Processed")
                        .font(Theme.headlineFont)
                }

                if !viewModel.extractedText.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                        Text("Extracted Text Preview")
                            .font(Theme.captionFont)
                            .foregroundStyle(Theme.textSecondary)
                        Text(String(viewModel.extractedText.prefix(500)))
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(Theme.smallSpacing)
                            .background(Theme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius))
                    }
                }

                if viewModel.extractedDates.isEmpty {
                    VStack(spacing: Theme.smallSpacing) {
                        Image(systemName: "calendar.badge.exclamationmark")
                            .font(.title)
                            .foregroundStyle(Theme.textSecondary)
                        Text("No dates found")
                            .font(Theme.bodyFont)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.spacing)
                } else {
                    Text("Found \(viewModel.extractedDates.count) date\(viewModel.extractedDates.count == 1 ? "" : "s")")
                        .font(Theme.headlineFont)

                    ForEach(Array(viewModel.extractedDates.enumerated()), id: \.offset) { _, result in
                        ExtractedDateCard(
                            result: result,
                            courseName: selectedCourse?.name
                        ) { title in
                            viewModel.createAssignmentFromDate(
                                result,
                                title: title,
                                course: selectedCourse,
                                context: context
                            )
                        }
                    }
                }

                Button(action: { dismiss() }) {
                    Text("Done")
                        .font(Theme.headlineFont)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Theme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                }
                .padding(.top, Theme.spacing)
            }
        }
    }

    private func handleFileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }

            guard url.startAccessingSecurityScopedResource() else {
                viewModel.errorMessage = "Could not access file"
                return
            }
            defer { url.stopAccessingSecurityScopedResource() }

            do {
                let data = try Data(contentsOf: url)
                let fileType = viewModel.fileTypeFromURL(url)
                let fileName = url.lastPathComponent

                Task {
                    await viewModel.processDocument(
                        data: data,
                        fileName: fileName,
                        fileType: fileType,
                        course: selectedCourse,
                        context: context
                    )
                }
            } catch {
                viewModel.errorMessage = "Failed to read file: \(error.localizedDescription)"
            }

        case .failure(let error):
            viewModel.errorMessage = "File selection failed: \(error.localizedDescription)"
        }
    }
}
