import Foundation
import SwiftData

@Model
final class Subtask {
    var id: UUID
    var title: String
    var isDone: Bool
    var assignment: Assignment?

    init(
        id: UUID = UUID(),
        title: String,
        isDone: Bool = false,
        assignment: Assignment? = nil
    ) {
        self.id = id
        self.title = title
        self.isDone = isDone
        self.assignment = assignment
    }
}
