import SwiftUI

struct DayColumnView: View {
    let date: Date
    let lectures: [WeeklySlot]
    let sessions: [StudySession]
    let lifeBlocks: [LifeBlock]
    let deadlines: [Assignment]
    let courses: [Course]
    let hourRange: ClosedRange<Int>
    let hourHeight: CGFloat
    let onBlockTap: (BlockType) -> Void

    private let calendar = Calendar.current

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(lectures, id: \.id) { slot in
                if let course = slot.course {
                    let startY = yPosition(for: slot.startTime.timeOnDate(date))
                    let h = blockHeight(start: slot.startTime.timeOnDate(date), end: slot.endTime.timeOnDate(date))
                    TimeBlockView(
                        blockType: .lecture(slot, course),
                        height: h,
                        onTap: { onBlockTap(.lecture(slot, course)) }
                    )
                    .offset(y: startY)
                }
            }

            ForEach(sessions, id: \.id) { session in
                let startY = yPosition(for: session.scheduledStart)
                let h = blockHeight(start: session.scheduledStart, end: session.scheduledEnd)
                TimeBlockView(
                    blockType: .studySession(session),
                    height: h,
                    onTap: { onBlockTap(.studySession(session)) }
                )
                .offset(y: startY)
            }

            ForEach(lifeBlocks, id: \.id) { block in
                let effectiveStart = block.startTime.timeOnDate(date)
                let effectiveEnd = block.endTime.timeOnDate(date)
                let startY = yPosition(for: effectiveStart)
                let h = blockHeight(start: effectiveStart, end: effectiveEnd)
                TimeBlockView(
                    blockType: .lifeBlock(block),
                    height: h,
                    onTap: { onBlockTap(.lifeBlock(block)) }
                )
                .offset(y: startY)
            }

            ForEach(deadlines, id: \.id) { assignment in
                let startY = yPosition(for: assignment.dueDate)
                TimeBlockView(
                    blockType: .deadline(assignment),
                    height: 24,
                    onTap: { onBlockTap(.deadline(assignment)) }
                )
                .offset(y: startY)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func yPosition(for date: Date) -> CGFloat {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let hour = CGFloat(components.hour ?? 0)
        let minute = CGFloat(components.minute ?? 0)
        let startHour = CGFloat(hourRange.lowerBound)
        return (hour - startHour + minute / 60.0) * hourHeight
    }

    private func blockHeight(start: Date, end: Date) -> CGFloat {
        let duration = end.timeIntervalSince(start) / 3600.0
        return max(CGFloat(duration) * hourHeight, 24)
    }
}
