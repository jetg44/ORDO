import CloudKit
import SwiftUI

final class CloudSyncService: ObservableObject {
    static let shared = CloudSyncService()
    @Published var isSyncEnabled: Bool
    @Published var lastSyncDate: Date?
    @Published var syncStatus: SyncStatus = .idle

    enum SyncStatus: Equatable {
        case idle
        case syncing
        case success
        case error(String)
    }

    private let container = CKContainer.default()
    private let defaults = UserDefaults.standard

    private init() {
        self.isSyncEnabled = defaults.bool(forKey: AppConstants.iCloudSyncEnabledKey)
    }

    func toggleSync(_ enabled: Bool) {
        isSyncEnabled = enabled
        defaults.set(enabled, forKey: AppConstants.iCloudSyncEnabledKey)
        if enabled {
            checkiCloudStatus()
        }
    }

    func checkiCloudStatus() {
        container.accountStatus { [weak self] status, error in
            DispatchQueue.main.async {
                switch status {
                case .available:
                    self?.syncStatus = .idle
                case .noAccount:
                    self?.syncStatus = .error("No iCloud account found")
                    self?.isSyncEnabled = false
                case .restricted:
                    self?.syncStatus = .error("iCloud access restricted")
                    self?.isSyncEnabled = false
                case .couldNotDetermine:
                    self?.syncStatus = .error("Could not determine iCloud status")
                case .temporarilyUnavailable:
                    self?.syncStatus = .error("iCloud temporarily unavailable")
                @unknown default:
                    self?.syncStatus = .error("Unknown iCloud status")
                }
            }
        }
    }

    func performSync() {
        guard isSyncEnabled else { return }
        syncStatus = .syncing

        container.accountStatus { [weak self] status, _ in
            DispatchQueue.main.async {
                if status == .available {
                    self?.syncStatus = .success
                    self?.lastSyncDate = Date()
                } else {
                    self?.syncStatus = .error("iCloud not available")
                }
            }
        }
    }
}
