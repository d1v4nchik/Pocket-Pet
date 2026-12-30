// Music in the menu and on the pet. Spotify and Apple Music give the song, artwork and full controls straight from the
// app (no setup); any other player (YouTube Music in a browser, Tidal, Deezer, VLC...) gets play/pause and skip through
// the keyboard's media keys, which needs Accessibility. Up next and adding songs are Spotify-only and need your Spotify
// account (Spotify's Web API, a free developer app, client ID only).

import Cocoa
import CryptoKit

struct Song: Identifiable, Equatable {
    let id: String          // spotify:track:…, or Apple Music's persistent id
    let name: String
    let artist: String
    var art: String?
    var duration = 0.0      // seconds
}

enum PlayerApp { case spotify, music, other }

/// The keyboard's play/pause and skip keys: they control whatever is playing (posting them needs Accessibility).
enum MediaKey {
    static let playPause: Int32 = 16, next: Int32 = 17, previous: Int32 = 18

    static func press(_ key: Int32) {
        for down in [true, false] {
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xa00 : 0xb00)
            let data1 = Int((key << 16) | ((down ? 0xa : 0xb) << 8))
            NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0,
                               context: nil, subtype: 8, data1: data1, data2: -1)?.cgEvent?.post(tap: .cghidEventTap)
        }
    }
}

final class MusicPlayer {
    static let spotifyID = "com.spotify.client", musicID = "com.apple.Music"
    static let port: UInt16 = 43117
    static let redirect = "http://127.0.0.1:43117/callback"
    static let scopes = "user-read-playback-state user-modify-playback-state user-read-currently-playing"

    // MARK: What's playing

    private(set) var app: PlayerApp = .spotify
    private(set) var song: Song?
    private(set) var playing = false, shuffle = false, repeating = false
    private(set) var permission: OSStatus = noErr
    private var position = 0.0, positionAt = Date()
    private var asked = Set<String>(), pending = false
    private var artCache: [String: String] = [:]     // song id -> cover address, once found
    private var artTries: [String: Int] = [:]
    private let q = DispatchQueue(label: "pocketpet.music", qos: .userInitiated)
    var onChange: (() -> Void)?
    /// Where the music log goes (World.musicLog, off unless switched on).
    var log: ((String) -> Void)?

    /// Set by World from what's actually making sound, for players that can't be asked directly.
    var otherName = "", otherPlaying = false
    /// A video is playing: the media keys would pause that instead of the music.
    var videoOn = false

    var appName: String { app == .spotify ? "Spotify" : app == .music ? "Music" : (otherName.isEmpty ? "your player" : otherName) }
    /// Song info, shuffle and repeat (Spotify and Apple Music); other players only get the three buttons.
    var full: Bool { app != .other }
    var bid: String { app == .music ? Self.musicID : Self.spotifyID }

    var running: Bool { previewing || isRunning(Self.spotifyID) || isRunning(Self.musicID) || otherPlaying }
    /// Asked once: a Launch Services lookup is too slow for every redraw.
    lazy var spotifyInstalled = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.spotifyID) != nil

    /// Looked up at most once a second per app (the menu asks on every redraw).
    private func isRunning(_ id: String) -> Bool {
        if let c = runningCache[id], Date().timeIntervalSince(c.at) < 1 { return c.on }
        let on = !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty
        runningCache[id] = (on, Date())
        return on
    }
    private var runningCache: [String: (on: Bool, at: Date)] = [:]
    private var previewing = false, previewConnected = false

    /// Sample data for the offscreen menu render (`PocketPet --panel out.png 2|20`).
    func preview(connected: Bool, art: String = "preview:cover") {
        previewing = true; previewConnected = connected
        app = .spotify
        song = Song(id: "spotify:track:x", name: "Espresso", artist: "Sabrina Carpenter", art: art, duration: 175)
        playing = true; shuffle = true; position = 70; positionAt = Date()
        upNext = [Song(id: "a", name: "Birds of a Feather", artist: "Billie Eilish"), Song(id: "b", name: "Good Luck, Babe!", artist: "Chappell Roan"),
                  Song(id: "c", name: "Apple", artist: "Charli xcx")]
    }
    /// Sample data: the next song starts, with a cover still to download (`PocketPet --card-swap`).
    func previewNext(art: String) {
        song = Song(id: "spotify:track:y", name: "Sofia", artist: "Clairo", art: art, duration: 188)
        changed()
    }
    var elapsed: Double { min(song?.duration ?? 0, playing ? position + Date().timeIntervalSince(positionAt) : position) }

    private struct Reading {
        var app: PlayerApp, permission: OSStatus, song: Song? = nil, playing = false, position = 0.0, shuffle = false, repeating = false, viaWeb = false
    }

    /// Asks Spotify and Apple Music (whichever are open) what's playing; the one that's playing wins.
    /// The first time per app, macOS asks you once whether Pocket Pet may control it. That question is asked on a
    /// thread of its own: macOS can take forever to answer it (it never did on sonik's Mac), and the song, the
    /// time and the buttons must never wait on it.
    /// `quiet`: a look in the background (the song changed while the menu is closed), never asking for permission.
    func refresh(quiet: Bool = false) {
        guard !previewing else { return }
        let s = isRunning(Self.spotifyID), m = isRunning(Self.musicID)
        guard s || m else {
            if song != nil || app != .other || playing != otherPlaying { song = nil; app = .other; playing = otherPlaying; changed() }
            return
        }
        if pending {
            // a look that hasn't come back within a couple of seconds: show what the player last announced meanwhile
            if let at = readStarted, Date().timeIntervalSince(at) > 2.5 {
                applyOrAskWeb(s ? Reading(app: .spotify, permission: AE.notAsked) : Reading(app: .music, permission: AE.notAsked))
            }
            return
        }
        if !quiet {
            if s { askOnce(Self.spotifyID) }
            if m { askOnce(Self.musicID) }
        }
        // Spotify won't answer Pocket Pet (each try costs ~2 s of waiting): go straight to your account, and give
        // Spotify itself another try every few minutes
        if s && !m && connected && spotifyRefuses && Date() < retrySpotifyAt {
            applyOrAskWeb(Reading(app: .spotify, permission: AE.notAsked))
            return
        }
        pending = true
        readStarted = Date()
        q.async { [self] in
            let rs = s ? Self.read(.spotify) : nil
            let rm = m ? Self.read(.music) : nil
            let pick = [rs, rm].compactMap { $0 }.first { $0.playing } ?? rs ?? rm
            DispatchQueue.main.async {
                self.pending = false
                self.readStarted = nil
                if let r = pick { self.applyOrAskWeb(r) }
            }
        }
    }
    private var readStarted: Date?
    private var spotifyRefuses = false, retrySpotifyAt = Date.distantPast

    /// macOS's "may Pocket Pet control Spotify?" question, once per app per launch, on its own thread (it blocks
    /// until answered). Once answered, the song is looked at again straight away.
    private func askOnce(_ bid: String) {
        guard !asked.contains(bid) else { return }
        if bid == Self.spotifyID && connected { return }     // your account covers it all: no macOS question needed
        asked.insert(bid)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard AE.permission(bid, ask: false) == AE.notAsked else { return }
            let answer = AE.permission(bid, ask: true)
            DispatchQueue.main.async {
                guard let self else { return }
                if answer == AE.notAsked { self.asked.remove(bid) }     // closed without an answer: ask next time
                self.refresh(quiet: true)
            }
        }
    }

    /// Ask macOS again (the card's and menu's Allow link): the question if it was never answered, else its settings.
    func askAgain() {
        asked.remove(bid)
        if permission == AE.notAllowed {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
        } else {
            askOnce(bid)
        }
    }

    /// Spotify won't answer Pocket Pet itself (macOS hasn't let it): with your Spotify account connected, the song,
    /// its cover, the time and the state come from there instead. One small request, only when something looks.
    private func applyOrAskWeb(_ r: Reading) {
        if r.app == .spotify {
            if r.permission == noErr { spotifyRefuses = false }
            else if !spotifyRefuses || Date() >= retrySpotifyAt { spotifyRefuses = true; retrySpotifyAt = Date().addingTimeInterval(300) }
        }
        guard r.app == .spotify, r.permission != noErr, connected else { apply(r); return }
        guard !webLooking else { return }        // its answer is on the way: nothing half-known in between
        webLooking = true
        api("GET", "/v1/me/player") { [weak self] json, _ in
            guard let self else { return }
            self.webLooking = false
            guard let json, let item = json["item"] as? [String: Any], var song = Self.song(item) else { self.apply(r); return }
            let images = (item["album"] as? [String: Any])?["images"] as? [[String: Any]] ?? []
            if let u = (images.dropFirst().first ?? images.first)?["url"] as? String { song.art = u }   // the 300 px one
            var w = r
            w.permission = noErr                 // nothing for you to allow: it all works through your account
            w.viaWeb = true
            w.song = song
            w.playing = json["is_playing"] as? Bool ?? false
            w.position = Double(json["progress_ms"] as? Int ?? 0) / 1000
            w.shuffle = json["shuffle_state"] as? Bool ?? false
            w.repeating = (json["repeat_state"] as? String ?? "off") != "off"
            // your account's answer can lag a second or two behind Spotify itself: right after a skip it still
            // names the last song. What Spotify just announced wins, so the card never jumps back to it
            if let b = self.broadcast[.spotify], Date().timeIntervalSince(b.at) < 5 {
                if b.song.id != song.id {
                    var bs = b.song
                    bs.art = bs.art ?? self.artCache[bs.id] ?? (self.song?.id == bs.id ? self.song?.art : nil)
                    w.song = bs
                } else if let art = song.art {
                    self.artCache[song.id] = art             // remembered for when Spotify announces it again
                }
                w.playing = b.playing
                w.position = b.position + (b.playing ? Date().timeIntervalSince(b.at) : 0)
            }
            self.apply(w)
        }
    }
    private var webLooking = false
    /// The song came through your Spotify account (Spotify itself won't take Pocket Pet's buttons either).
    private(set) var viaWeb = false

    private func apply(_ reading: Reading) {
        var r = reading
        fillFromHeard(&r)
        if !r.playing && otherPlaying {          // something else is the one actually playing
            app = .other; song = nil; playing = true; changed(); return
        }
        log?("player \(r.app) perm=\(r.permission) web=\(r.viaWeb) song=\(r.song?.name ?? "-") playing=\(r.playing) at=\(Int(r.position))/\(Int(r.song?.duration ?? 0)) art=\(r.song?.art != nil)")
        app = r.app
        permission = r.permission
        viaWeb = r.viaWeb
        var song = r.song
        let reported = song?.art.flatMap { $0.isEmpty ? nil : Self.https($0) }      // "" is no cover at all
        song?.art = reported
        if let id = song?.id, song?.art == nil { song?.art = artCache[id] }
        // Spotify can hand over the new song with the last song's cover for a moment: the same album, or
        // stale. Show it, but look again quickly until the cover settles
        let stale = song != nil && song?.id != self.song?.id && song?.art != nil && song?.art == self.song?.art
        self.song = song
        if stale, let s = song { recheckCover(s.id) }
        ArtCache.prefetch([song?.art])
        if Date().timeIntervalSince(commandAt) > 1.0 {
            playing = r.playing
            position = r.position
            positionAt = Date()
        }
        shuffle = r.shuffle
        repeating = r.repeating
        changed()
        if let s = song, s.art == nil { coverMissing(s) }
    }

    /// What Spotify and Apple Music last said in their own "playback changed" broadcasts. Hearing those needs no
    /// permission, so when Pocket Pet can't ask the app directly (Automation not allowed yet, or the app not
    /// answering) the card and the menu still show the song, its time and its cover instead of an empty player.
    private var broadcast: [PlayerApp: (song: Song, playing: Bool, position: Double, at: Date)] = [:]

    func heard(_ info: [AnyHashable: Any]?, from name: String) {
        guard let info else { return }
        let spotify = name == "Spotify"
        let app: PlayerApp = spotify ? .spotify : .music
        func num(_ k: String) -> Double { (info[k] as? NSNumber)?.doubleValue ?? 0 }
        let id = spotify ? info["Track ID"] as? String ?? ""
                         : (info["PersistentID"] as? NSNumber).map { String(format: "%016llX", $0.uint64Value) } ?? ""
        let title = info["Name"] as? String ?? ""
        guard !id.isEmpty || !title.isEmpty else { broadcast[app] = nil; return }
        let key = id.isEmpty ? "\(name):\(title)" : id
        let ms = spotify ? num("Duration") : num("Total Time")              // both in milliseconds
        let song = Song(id: key, name: title, artist: info["Artist"] as? String ?? "", art: artCache[key], duration: ms / 1000)
        let now = (song, info["Player State"] as? String == "Playing", spotify ? num("Playback Position") : 0, Date())
        broadcast[app] = now
        // show it right away (the card and menu don't wait for a look at the player): same song keeps its cover
        guard !previewing, self.app == app || self.song == nil else { return }
        var shown = song
        let same = self.song?.id == shown.id
        if shown.art == nil, same { shown.art = self.song?.art }
        self.app = app
        self.song = shown
        playing = now.1
        if spotify { position = now.2; positionAt = Date() } else if !same { position = 0; positionAt = Date() }
        commandAt = .distantPast             // the player has spoken: believe it over the button's guess
        changed()
    }

    /// Fills a reading the app itself couldn't give from what it last broadcast.
    private func fillFromHeard(_ r: inout Reading) {
        guard r.song == nil, let h = broadcast[r.app] else { return }
        r.song = h.song
        if r.permission != noErr {                    // nothing came back at all: the broadcast's state and time too
            r.playing = h.playing
            r.position = h.position + (h.playing ? Date().timeIntervalSince(h.at) : 0)
        }
    }

    /// Never asks macOS anything that waits for you (that's askOnce's job), so it always comes back quickly.
    private static func read(_ app: PlayerApp) -> Reading {
        let bid = app == .music ? musicID : spotifyID
        // no separate permission check (macOS's can hang): the first question's own answer says if it's allowed
        let (state, status) = AE.get(bid, AE.prop("pPlS"))
        var r = Reading(app: app, permission: status)
        guard status == noErr else { return r }
        let trk = AE.prop("pTrk")
        func get(_ c: String, track: Bool = true) -> NSAppleEventDescriptor? { AE.get(bid, AE.prop(c, of: track ? trk : .null())).0 }
        r.playing = state?.enumCodeValue == AE.code("kPSP")
        r.position = get("pPos", track: false)?.doubleValue ?? 0
        if app == .spotify {
            r.shuffle = get("pShu", track: false)?.booleanValue ?? false
            r.repeating = get("pRep", track: false)?.booleanValue ?? false
            let id = get("ID  ")?.stringValue ?? ""
            if !id.isEmpty {
                r.song = Song(id: id, name: get("pnam")?.stringValue ?? "", artist: get("pArt")?.stringValue ?? "",
                              art: get("aUrl")?.stringValue, duration: Double(get("pDur")?.int32Value ?? 0) / 1000)
            }
        } else {
            r.shuffle = get("pShE", track: false)?.booleanValue ?? false
            r.repeating = (get("pRpt", track: false)?.enumCodeValue).map { $0 != AE.code("kRpO") } ?? false
            let id = get("pPIS")?.stringValue ?? ""
            if !id.isEmpty {
                r.song = Song(id: id, name: get("pnam")?.stringValue ?? "", artist: get("pArt")?.stringValue ?? "",
                              duration: get("pDur")?.doubleValue ?? 0)
            }
        }
        return r
    }

    /// Covers over https, and Spotify's in the 300 px size instead of 640 px: plenty for the card, a third of the download.
    private static func https(_ u: String) -> String {
        cover300(u.hasPrefix("http://") ? "https://" + u.dropFirst(7) : u)
    }

    /// A Spotify album cover in its 300 px size, from the 64 px (lists) or 640 px one: the card always shows this one
    /// address, so a song picked from your queue keeps the same cover when Spotify reports it a moment later.
    static func cover300(_ u: String) -> String {
        u.replacingOccurrences(of: "i.scdn.co/image/ab67616d0000b273", with: "i.scdn.co/image/ab67616d00001e02")
            .replacingOccurrences(of: "i.scdn.co/image/ab67616d00004851", with: "i.scdn.co/image/ab67616d00001e02")
    }

    /// No cover yet. Spotify often reports a new song a moment before its cover, so it's asked again shortly; after
    /// that the cover is looked up: through your Spotify account if it's connected, otherwise Apple's song search
    /// (Apple Music never hands out cover links, so it goes straight there).
    private func coverMissing(_ s: Song) {
        let tries = artTries[s.id, default: 0]
        guard tries < 6 else { return }
        artTries[s.id] = tries + 1
        if artTries.count > 300 { artTries.removeAll() }
        if s.id.hasPrefix("spotify:") && tries < 4 {
            // asked again quickly at first: the cover usually turns up within a second
            later([0.35, 0.7, 1.5, 3][tries]) { [weak self] in if self?.song?.id == s.id { self?.refresh(quiet: true) } }
        } else if s.id.hasPrefix("spotify:track:") && connected {
            spotifyCover(s)
        } else {
            findArtwork(s)
        }
    }

    /// Looks again a few times over the next couple of seconds in case a newer cover turns up for this song.
    private func recheckCover(_ id: String) {
        for d in [0.4, 1.0, 2.2] { later(d) { [weak self] in if self?.song?.id == id { self?.refresh(quiet: true) } } }
    }

    private func spotifyCover(_ s: Song) {
        let id = String(s.id.dropFirst("spotify:track:".count)).filter { $0.isLetter || $0.isNumber }
        api("GET", "/v1/tracks/\(id)") { [weak self] json, _ in
            guard let self else { return }
            let images = (json?["album"] as? [String: Any])?["images"] as? [[String: Any]] ?? []
            // largest first: the 300 px one is plenty
            if let url = (images.dropFirst().first ?? images.first)?["url"] as? String { self.setCover(url, for: s) } else { self.findArtwork(s) }
        }
    }

    private func setCover(_ url: String, for s: Song) {
        artCache[s.id] = url
        if artCache.count > 300 { artCache.removeAll() }
        ArtCache.prefetch([url])
        if song?.id == s.id { song?.art = url; changed() }
    }

    /// Apple's public song search: title without "(feat. ...)" or trailing dots, and the first artist.
    private func findArtwork(_ s: Song) {
        let name = s.name.replacingOccurrences(of: #"\s*[\(\[].*?[\)\]]"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .punctuationCharacters.union(.whitespaces))
        let artist = s.artist.components(separatedBy: ",").first ?? s.artist
        var c = URLComponents(string: "https://itunes.apple.com/search")!
        c.queryItems = [URLQueryItem(name: "term", value: "\(artist) \(name)"), URLQueryItem(name: "entity", value: "song"),
                        URLQueryItem(name: "limit", value: "1")]
        guard let url = c.url else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            let json = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            guard let art = ((json?["results"] as? [[String: Any]])?.first?["artworkUrl100"] as? String)?
                .replacingOccurrences(of: "100x100", with: "300x300") else { return }
            DispatchQueue.main.async { self?.setCover(art, for: s) }
        }.resume()
    }

    func playPause() {
        playing.toggle()
        position = elapsed; positionAt = Date()
        changed()
        command("PlPs", MediaKey.playPause)
    }
    func next() { command("Next", MediaKey.next) }
    func previous() { command("Prev", MediaKey.previous) }

    func setShuffle(_ on: Bool) {
        guard full else { return }
        shuffle = on; changed()
        if viaWeb { api("PUT", "/v1/me/player/shuffle", ["state": on ? "true" : "false"]) { [weak self] _, c in self?.log?("button shuffle via account: \(c)") }; return }
        let bid = self.bid, music = app == .music
        q.async { AE.set(bid, AE.prop(music ? "pShE" : "pShu"), NSAppleEventDescriptor(boolean: on)) }
    }

    func setRepeat(_ on: Bool) {
        guard full else { return }
        repeating = on; changed()
        if viaWeb { api("PUT", "/v1/me/player/repeat", ["state": on ? "context" : "off"]) { [weak self] _, c in self?.log?("button repeat via account: \(c)") }; return }
        let bid = self.bid, music = app == .music
        q.async {
            AE.set(bid, AE.prop(music ? "pRpt" : "pRep"),
                   music ? NSAppleEventDescriptor(enumCode: AE.code(on ? "kAll" : "kRpO")) : NSAppleEventDescriptor(boolean: on))
        }
    }

    /// Plays this song now, then carries on with what you were listening to: through your Spotify account it joins
    /// the front of your queue and is skipped to (Spotify's own "play track" would play its whole album instead).
    /// A song from your Apple Music library plays from your library.
    func play(_ s: Song) {
        if s.id.hasPrefix("music:") {
            let id = String(s.id.dropFirst(6)).filter { $0.isHexDigit }        // persistent ids are hex, nothing else gets in
            q.async { Self.runScript("tell application id \"\(Self.musicID)\" to play (some track of library playlist 1 whose persistent ID is \"\(id)\")") }
        } else if connected {
            api("POST", "/v1/me/player/queue", ["uri": s.id]) { [weak self] _, code in
                guard let self else { return }
                if code == 200 || code == 204 {
                    self.api("POST", "/v1/me/player/next") { _, _ in self.later(0.5) { self.refresh(); self.refreshUpNext() } }
                } else {
                    self.playTrack(s)                                         // no Premium: Spotify's own way
                    self.later(0.6) { self.refresh(); self.refreshUpNext() }
                }
            }
            return
        } else {
            playTrack(s)
        }
        later(0.6) { self.refresh(); self.refreshUpNext() }
    }

    private func playTrack(_ s: Song) {
        q.async { AE.send(Self.spotifyID, "spfy", "PCtx", direct: NSAppleEventDescriptor(string: s.id)) }
    }

    /// Jumps ahead to a song in Up next, keeping the rest of the queue (skips there, like pressing next a few times).
    func skip(to index: Int) {
        guard index >= 0, index < upNext.count else { return }
        var target = upNext[index]
        target.art = target.art.map(Self.cover300)
        upNext.removeFirst(index + 1)
        song = target; playing = true; position = 0; positionAt = Date()
        changed()
        if viaWeb {
            // through your account: one skip after another, each once the last has gone through
            func step(_ n: Int) { guard n > 0 else { return }; api("POST", "/v1/me/player/next") { _, _ in step(n - 1) } }
            step(index + 1)
        } else {
            cmdQ.async { for _ in 0...index { AE.send(Self.spotifyID, "spfy", "Next"); usleep(120_000) } }
        }
        later(0.8) { self.refresh(); self.refreshUpNext() }
    }

    /// The music card's search: your Spotify account if it's connected, otherwise your Apple Music library.
    func quickSearch(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { clearResults(); return }
        if connected { search(t); return }
        guard NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.musicID) != nil else {
            status = "Connect Spotify in the Music tab to search"; changed(); return
        }
        q.async {
            let found = Self.searchMusic(t)
            DispatchQueue.main.async {
                self.results = found
                self.status = found.isEmpty ? "Nothing found in your Music library" : ""
                self.changed()
            }
        }
    }

    func clearResults() { results = []; status = ""; changed() }

    private static func searchMusic(_ text: String) -> [Song] {
        let q = text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        let out = runScript("""
            tell application id "\(musicID)"
                set out to ""
                set found to search library playlist 1 for "\(q)"
                repeat with i from 1 to (count of found)
                    if i > 8 then exit repeat
                    set t to item i of found
                    set out to out & (persistent ID of t) & (character id 31) & (name of t) & (character id 31) & (artist of t) & (character id 30)
                end repeat
                return out
            end tell
            """) ?? ""
        return out.components(separatedBy: "\u{1E}").compactMap { row in
            let f = row.components(separatedBy: "\u{1F}")
            return f.count == 3 ? Song(id: "music:" + f[0], name: f[1], artist: f[2]) : nil
        }
    }

    @discardableResult
    private static func runScript(_ src: String) -> String? {
        var err: NSDictionary?
        let r = NSAppleScript(source: src)?.executeAndReturnError(&err)
        return err == nil ? r?.stringValue : nil
    }

    /// The buttons go out on their own queue, never behind a look at what's playing, and fall back to the
    /// keyboard's media keys if the app won't take them (not allowed to control it yet). What changed comes back
    /// through the player's own announcement within about a second; the look afterwards is only a backup.
    private func command(_ id: String, _ key: Int32) {
        commandAt = Date()
        switch app {
        case .spotify where viaWeb:
            // through your account: play/pause/next/previous (needs Premium; otherwise the media keys)
            let (method, path) = id == "PlPs" ? ("PUT", playing ? "/v1/me/player/play" : "/v1/me/player/pause")
                               : ("POST", id == "Next" ? "/v1/me/player/next" : "/v1/me/player/previous")
            api(method, path) { [weak self] _, code in
                self?.log?("button \(id) via account: \(code)")
                if !(200..<300).contains(code) { self?.pressKey(key) }
            }
        case .spotify, .music:
            let bid = self.bid, cls = app == .music ? "hook" : "spfy"
            cmdQ.async {
                let (_, status) = AE.send(bid, cls, id, timeout: 1)
                DispatchQueue.main.async { self.log?("button \(id) via app: \(status)") }
                if status == AE.notAllowed || status == AE.notAsked { DispatchQueue.main.async { self.pressKey(key) } }
            }
        case .other: pressKey(key)
        }
        later(1.2) { self.refresh(); self.refreshUpNext() }
    }
    /// The keyboard's media keys. They go to whatever played last, so never while a video is on.
    private func pressKey(_ key: Int32) {
        guard !videoOn else { log?("media key skipped: it would control the video"); return }
        MediaKey.press(key)
    }
    private let cmdQ = DispatchQueue(label: "pocketpet.music.buttons", qos: .userInteractive)
    /// Just pressed play/pause: a look that set off before the press mustn't flip the button back.
    private var commandAt = Date.distantPast

    private func later(_ s: Double, _ f: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f) }
    private func changed() { onChange?() }

    // MARK: Your account (Web API): up next, search, add to queue

    private(set) var clientID = UserDefaults.standard.string(forKey: "spotifyClientID") ?? ""
    private var refreshToken: String?
    private var accessToken: String?, expiry = Date.distantPast
    private(set) var upNext: [Song] = []
    private(set) var results: [Song] = []
    private(set) var signingIn = false
    private var waiting: LoopbackServer?         // listening for the browser to come back
    private var attempt = 0                      // a newer try makes the older one's answer count for nothing
    var status = ""

    var connected: Bool { previewConnected || (refreshToken != nil && !clientID.isEmpty) }

    /// After `Secrets.load()`.
    func loadSecrets() { refreshToken = Secrets.get("spotifyRefresh") }

    func connect(clientID raw: String, _ done: @escaping (Bool) -> Void) {
        let id = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard id.count >= 20, id.allSatisfy({ $0.isHexDigit }) else {
            status = "That doesn't look like a Client ID (32 letters and numbers)"
            done(false)
            return
        }
        waiting?.cancel(); waiting = nil; signingIn = false     // pressed again (the browser tab was closed): start over
        guard let server = LoopbackServer(port: Self.port) else { status = "Couldn't start sign-in, try again"; done(false); return }
        waiting = server
        attempt += 1
        let mine = attempt
        signingIn = true
        status = "Finish in your browser. Closed it, or got an error there? Check the Client ID and press the button again."
        let verifier = Google.randomString(64)
        let challenge = Google.base64url(Data(SHA256.hash(data: Data(verifier.utf8))))
        let state = Google.randomString(24)
        var c = URLComponents(string: "https://accounts.spotify.com/authorize")!
        c.queryItems = [
            URLQueryItem(name: "client_id", value: id),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: Self.redirect),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "scope", value: Self.scopes),
            URLQueryItem(name: "state", value: state),
        ]
        server.waitForCode(timeout: 300) { [weak self] result in
            DispatchQueue.main.async {
                guard let self, self.attempt == mine else { return }
                self.waiting = nil
                guard case .success(let (code, st)) = result, st == state else {
                    self.signingIn = false
                    self.status = "Didn't connect. Check the Redirect URI in your Spotify app matches exactly."
                    done(false)
                    return
                }
                self.tokenRequest(["grant_type": "authorization_code", "code": code, "redirect_uri": Self.redirect,
                                   "client_id": id, "code_verifier": verifier]) { ok in
                    guard self.attempt == mine else { return }
                    self.signingIn = false
                    if ok {
                        self.clientID = id
                        UserDefaults.standard.set(id, forKey: "spotifyClientID")
                        self.status = ""
                        self.refreshUpNext()
                    } else {
                        self.status = "Spotify didn't accept the sign-in, try again"
                    }
                    done(ok)
                }
            }
        }
        NSWorkspace.shared.open(c.url!)
    }

    func disconnect() {
        refreshToken = nil; accessToken = nil
        upNext = []; results = []
        Secrets.set(nil, "spotifyRefresh")
        changed()
    }

    func refreshUpNext() {
        guard connected else { return }
        api("GET", "/v1/me/player/queue") { [weak self] json, _ in
            guard let self, let json else { return }
            self.upNext = (json["queue"] as? [[String: Any]] ?? []).prefix(20).compactMap(Self.song)
            ArtCache.prefetch(self.upNext.map(\.art))
            ArtCache.prefetch(self.upNext.prefix(3).map { $0.art.map(Self.cover300) })   // the card's size, for what's next
            self.changed()
        }
    }

    func search(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard connected, !t.isEmpty else { results = []; changed(); return }
        api("GET", "/v1/search", ["q": t, "type": "track", "limit": "6"]) { [weak self] json, _ in
            guard let self else { return }
            self.results = ((json?["tracks"] as? [String: Any])?["items"] as? [[String: Any]] ?? []).compactMap(Self.song)
            ArtCache.prefetch(self.results.map(\.art))
            self.changed()
        }
    }

    func addToQueue(_ s: Song) {
        api("POST", "/v1/me/player/queue", ["uri": s.id]) { [weak self] _, code in
            guard let self else { return }
            switch code {
            case 200, 204: self.status = "Added “\(s.name)”"
            case 403: self.status = "Adding to the queue needs Spotify Premium"
            case 404: self.status = "Start playing something in Spotify first"
            default: self.status = "Couldn't add it (error \(code))"
            }
            self.changed()
            self.later(0.6) { self.refreshUpNext() }
            self.later(4) { if self.status.hasPrefix("Added") { self.status = ""; self.changed() } }
        }
    }

    private static func song(_ d: [String: Any]) -> Song? {
        guard let uri = d["uri"] as? String, let name = d["name"] as? String else { return nil }
        let artists = (d["artists"] as? [[String: Any]])?.compactMap { $0["name"] as? String } ?? []
        let show = (d["show"] as? [String: Any])?["name"] as? String
        let images = ((d["album"] as? [String: Any])?["images"] ?? d["images"]) as? [[String: Any]] ?? []
        return Song(id: uri, name: name, artist: artists.isEmpty ? (show ?? "") : artists.joined(separator: ", "),
                    art: images.last?["url"] as? String, duration: Double(d["duration_ms"] as? Int ?? 0) / 1000)
    }

    private func token(_ done: @escaping (String?) -> Void) {
        if let a = accessToken, Date() < expiry { done(a); return }
        guard let rt = refreshToken, !clientID.isEmpty else { done(nil); return }
        tokenRequest(["grant_type": "refresh_token", "refresh_token": rt, "client_id": clientID]) { [weak self] ok in
            done(ok ? self?.accessToken : nil)
        }
    }

    private func tokenRequest(_ form: [String: String], _ done: @escaping (Bool) -> Void) {
        var req = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        req.httpBody = form.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }
            .joined(separator: "&").data(using: .utf8)
        URLSession.shared.dataTask(with: req) { [weak self] data, _, _ in
            let json = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            DispatchQueue.main.async {
                guard let self, let json, let access = json["access_token"] as? String else { done(false); return }
                self.accessToken = access
                self.expiry = Date().addingTimeInterval(Double(json["expires_in"] as? Int ?? 3600) - 60)
                if let rt = json["refresh_token"] as? String {      // Spotify may hand out a new one
                    self.refreshToken = rt
                    Secrets.set(rt, "spotifyRefresh")
                }
                done(true)
            }
        }.resume()
    }

    private func api(_ method: String, _ path: String, _ query: [String: String] = [:], body: [String: Any]? = nil,
                     _ done: @escaping ([String: Any]?, Int) -> Void) {
        token { token in
            guard let token else { done(nil, 401); return }
            var c = URLComponents(string: "https://api.spotify.com" + path)!
            if !query.isEmpty { c.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) } }
            var req = URLRequest(url: c.url!)
            req.httpMethod = method
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            if let body {
                req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                req.httpBody = try? JSONSerialization.data(withJSONObject: body)
            }
            req.timeoutInterval = 8
            URLSession.shared.dataTask(with: req) { data, resp, _ in
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                let json = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
                DispatchQueue.main.async { done(json, code) }
            }.resume()
        }
    }
}
