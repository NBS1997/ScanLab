import Foundation
import Testing

@testable import ScanLabCore

struct BoxedSweepCoverageTests {
    @Test func onlyPicturesThatUpdateTheVolumeCountTowardsCoverage() throws {
        let region = Box(minimum: Vec3(-0.03, -0.03, -0.35), maximum: Vec3(0.03, 0.03, -0.25))
        let fusion = DepthFusion(settings: .boxed, region: region)
        var dome = CoverageDome(centre: region.centre)
        let blank = SyntheticDepth.wall(depth: 0.3, confidence: 0)
        let background = SyntheticDepth.wall(depth: 0.7)
        let good = SyntheticDepth.wall(depth: 0.3)
        let position = good.cameraPosition
        let direction = try #require(dome.direction(of: position))

        for picture in [blank, background, good, blank, background] {
            fusion.integrate(picture)
            dome.record(picture, contributedDepth: fusion.lastPictureUpdatedVolume)
        }
        #expect(dome.counts[direction] == 1)
        #expect(dome.summary(cameraAt: position).coveredCount == 0)

        for _ in 0..<2 {
            fusion.integrate(good)
            dome.record(good, contributedDepth: fusion.lastPictureUpdatedVolume)
        }
        #expect(dome.summary(cameraAt: position).covered[direction])
    }

    @Test func readingsRefusedByTheVolumeCapDoNotCountTowardsCoverage() {
        var settings = FusionSettings.boxed
        settings.maximumBlocks = 0
        let region = Box(minimum: Vec3(-0.03, -0.03, -0.35), maximum: Vec3(0.03, 0.03, -0.25))
        let fusion = DepthFusion(settings: settings, region: region)
        var dome = CoverageDome(centre: region.centre)
        let picture = SyntheticDepth.wall(depth: 0.3)

        for _ in 0..<3 {
            fusion.integrate(picture)
            dome.record(picture, contributedDepth: fusion.lastPictureUpdatedVolume)
        }
        #expect(fusion.stats.readingsUsed > 0 && fusion.stats.isFull)
        #expect(dome.counts.allSatisfy { $0 == 0 })
    }
}
