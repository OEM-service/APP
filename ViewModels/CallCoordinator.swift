import Foundation
import Combine
import SwiftUI

#if canImport(LiveKit)
import LiveKit
#else
/// Fallback types so the app can build without the LiveKit package.
final class VideoTrack {}

final class TrackPublication {
    var track: AnyObject?
}

class Participant {
    var trackPublications: [String: TrackPublication] = [:]
}

final class LocalParticipant: Participant {
    func setCamera(enabled _: Bool) async throws {}
    func setMicrophone(enabled _: Bool) async throws {}
}

final class Room {
    var remoteParticipants: [String: Participant] = [:]
    var localParticipant = LocalParticipant()

    func connect(url _: String, token _: String) async throws {}
    func disconnect() async {}
}
#endif

/// Входящие звонки (опрос) + активная комната LiveKit.
@MainActor
final class CallCoordinator: ObservableObject {
    @Published private(set) var room: Room?
    @Published var pendingIncoming: CallRow?
    @Published var activeCallId: String?
    @Published var activeRoomName: String?
    @Published var remoteVideoTrack: VideoTrack?
    @Published var localVideoTrack: VideoTrack?
    @Published var lastError: String?

    private var pollTask: Task<Void, Never>?

    var isInCall: Bool { room != nil }

    func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                await self?.pollIncomingOnce()
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func pollIncomingOnce() async {
        guard !AssistantSettings.mobileAccessToken.isEmpty else { return }
        if pendingIncoming != nil || room != nil { return }
        let me = AssistantSettings.registeredClientId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !me.isEmpty else { return }
        do {
            let rows = try await MobileCallsAPI.recent(limit: 40)
            if let c = rows.first(where: { $0.status == "ringing" && $0.calleeClientId == me }) {
                pendingIncoming = c
            }
        } catch {
            // офлайн — пропускаем
        }
    }

    func refreshTracks() {
        guard let room else {
            remoteVideoTrack = nil
            localVideoTrack = nil
            return
        }
        var remote: VideoTrack?
        for p in room.remoteParticipants.values {
            for pub in p.trackPublications.values {
                if let t = pub.track as? VideoTrack {
                    remote = t
                    break
                }
            }
            if remote != nil { break }
        }
        remoteVideoTrack = remote

        var local: VideoTrack?
        for pub in room.localParticipant.trackPublications.values {
            if let t = pub.track as? VideoTrack {
                local = t
                break
            }
        }
        localVideoTrack = local
    }

    private func resetRoomOnly() async {
        if let r = room {
            await r.disconnect()
        }
        room = nil
        remoteVideoTrack = nil
        localVideoTrack = nil
    }

    /// Исходящий звонок: invite → токен → LiveKit.
    func startOutgoingCall(calleeId: String, video: Bool) async {
        lastError = nil
        await resetRoomOnly()
        activeCallId = nil
        activeRoomName = nil
        do {
            let inv = try await MobileCallsAPI.invite(calleeId: calleeId, video: video)
            try await connectLiveKit(roomName: inv.room, video: video)
            activeCallId = inv.callId
            activeRoomName = inv.room
        } catch {
            lastError = error.localizedDescription
            await resetRoomOnly()
            activeCallId = nil
            activeRoomName = nil
        }
    }

    func acceptIncoming() async {
        guard let c = pendingIncoming else { return }
        lastError = nil
        pendingIncoming = nil
        let video = c.video ?? true
        do {
            try await MobileCallsAPI.setStatus(callId: c.id, status: "answered")
            await resetRoomOnly()
            try await connectLiveKit(roomName: c.roomName, video: video)
            activeCallId = c.id
            activeRoomName = c.roomName
        } catch {
            lastError = error.localizedDescription
            try? await MobileCallsAPI.setStatus(callId: c.id, status: "rejected")
            await resetRoomOnly()
            activeCallId = nil
            activeRoomName = nil
        }
    }

    func rejectIncoming() async {
        guard let c = pendingIncoming else { return }
        pendingIncoming = nil
        try? await MobileCallsAPI.setStatus(callId: c.id, status: "rejected")
    }

    func hangUp() async {
        let id = activeCallId
        await resetRoomOnly()
        activeCallId = nil
        activeRoomName = nil
        guard let id else { return }
        let me = AssistantSettings.registeredClientId.trimmingCharacters(in: .whitespacesAndNewlines)
        let rows = (try? await MobileCallsAPI.recent(limit: 50)) ?? []
        guard let row = rows.first(where: { $0.id == id }) else {
            try? await MobileCallsAPI.setStatus(callId: id, status: "ended")
            return
        }
        switch row.status {
        case "ringing":
            if row.initiatorClientId == me {
                try? await MobileCallsAPI.setStatus(callId: id, status: "cancelled")
            } else {
                try? await MobileCallsAPI.setStatus(callId: id, status: "rejected")
            }
        case "answered":
            try? await MobileCallsAPI.setStatus(callId: id, status: "ended")
        default:
            break
        }
    }

    private func connectLiveKit(roomName: String, video: Bool) async throws {
        let tok = try await MobileCallsAPI.livekitToken(room: roomName)
        let r = Room()
        try await r.connect(url: tok.livekitUrl, token: tok.token)
        try await r.localParticipant.setCamera(enabled: video)
        try await r.localParticipant.setMicrophone(enabled: true)
        room = r
        refreshTracks()
    }
}
