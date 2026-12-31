// The goose's ways of resting: neck drawn in a little, honking at the sky, low and cosy, and dozing with its chin
// on its chest. All the same goose (drawGoose): only its neck moves.

import Cocoa

enum GooseRest: CaseIterable { case plump, sky, loaf, chin }

extension Pet {
    /// Which way it settles this time: often one of these, sometimes the plain sit with its neck up.
    func pickGooseRest() {
        gooseRest = nil
        guard species == .goose, !world.musicPlaying, !inAir else { return }
        switch act {
        case .sit: gooseRest = [nil, .plump, .plump, .loaf, .loaf, .chin, .chin].randomElement()!
        case .vocal where outfit.hat == .none && outfit.glasses == .none && chance(0.5): gooseRest = .sky; actDur = 1.6
        default: break
        }
    }
}
