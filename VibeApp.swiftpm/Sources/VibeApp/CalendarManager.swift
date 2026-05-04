import Foundation
import EventKit

class CalendarManager: ObservableObject {
    static let shared = CalendarManager()
    let eventStore = EKEventStore()
    
    @Published var events: [EKEvent] = []
    @Published var authorizationStatus: EKAuthorizationStatus = EKEventStore.authorizationStatus(for: .event)
    
    init() {}
    
    func requestAccess() {
        if #available(iOS 17.0, *) {
            eventStore.requestFullAccessToEvents { [weak self] granted, error in
                DispatchQueue.main.async {
                    self?.authorizationStatus = EKEventStore.authorizationStatus(for: .event)
                    if granted {
                        self?.fetchEvents()
                    }
                }
            }
        } else {
            eventStore.requestAccess(to: .event) { [weak self] granted, error in
                DispatchQueue.main.async {
                    self?.authorizationStatus = EKEventStore.authorizationStatus(for: .event)
                    if granted {
                        self?.fetchEvents()
                    }
                }
            }
        }
    }
    
    func fetchEvents() {
        let calendars = eventStore.calendars(for: .event)
        
        let now = Date()
        // Fetch events for the past month and next 11 months
        let startDate = Calendar.current.date(byAdding: .month, value: -1, to: now)!
        let endDate = Calendar.current.date(byAdding: .month, value: 11, to: now)!
        
        let predicate = eventStore.predicateForEvents(withStart: startDate, end: endDate, calendars: calendars)
        
        let fetchedEvents = eventStore.events(matching: predicate)
        
        DispatchQueue.main.async {
            self.events = fetchedEvents.sorted { $0.startDate < $1.startDate }
        }
    }
    
    func events(for date: Date) -> [EKEvent] {
        return events.filter { event in
            Calendar.current.isDate(event.startDate, inSameDayAs: date) ||
            Calendar.current.isDate(event.endDate, inSameDayAs: date) ||
            (event.startDate <= date && event.endDate >= date && !Calendar.current.isDate(event.startDate, inSameDayAs: event.endDate))
        }
    }
    
    func addEvent(title: String, date: Date) {
        let status = EKEventStore.authorizationStatus(for: .event)
        let isAuthorized: Bool
        if #available(iOS 17.0, *) {
            isAuthorized = status == .fullAccess || status == .writeOnly
        } else {
            isAuthorized = status == .authorized
        }
        
        guard isAuthorized else {
            print("Calendar access not authorized. Current status: \(status)")
            return
        }
        
        guard let defaultCalendar = eventStore.defaultCalendarForNewEvents else {
            print("No default calendar found.")
            return
        }
        
        let newEvent = EKEvent(eventStore: eventStore)
        newEvent.title = title
        newEvent.startDate = date
        newEvent.endDate = date.addingTimeInterval(3600) // 1시간으로 설정
        newEvent.isAllDay = true
        newEvent.calendar = defaultCalendar
        
        do {
            try eventStore.save(newEvent, span: .thisEvent)
            fetchEvents() // 캘린더 새로고침
            print("Successfully added event: \(title)")
        } catch {
            print("Failed to save event: \(error)")
        }
    }
}
