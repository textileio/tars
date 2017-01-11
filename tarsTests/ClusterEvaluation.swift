import XCTest
import RealmSwift
import SwiftyJSON

@testable import tars

class ClusterEvaluation: XCTestCase {
  var realm: Realm!
  var now: Date = Date()

  override func setUp() {
    super.setUp()
    // gives each test it's own Realm, keeps from write conflicts etc.
    // https://realm.io/docs/swift/latest/#configuring-the-default-realm
    Realm.Configuration.defaultConfiguration.inMemoryIdentifier = self.name
    self.realm = try! Realm()
    try! self.realm.write {
      self.realm.deleteAll()
    }
    self.now = Date()
  }

  func testAddCMeanCentroids() {
    let tars = Tars(realm: realm, clusterCentroidType: .mean)
    let input = getTestPointsInput(forTest: self)
    var count = 0

    for i in 0..<min(input.count, 1000) {
      let point = input[i]
      _ = tars.update(
        x: point["location"]["coordinates"][0].double!,
        y: point["location"]["coordinates"][1].double!,
        datetime: Date(timeIntervalSince1970: TimeInterval(Int(point["id"][1]["epoch_time"].double!))),
        motionType: point["motion_type"].int!)
      count += 1
    }

    print("addc.kmax:", tars.addc.kmax)
    print("addc.count:", tars.addc.count)
    print("input total count:", count)
  }

  func testAddCMedianCentroids() {
    let tars = Tars(realm: realm, clusterCentroidType: .median)
    let input = getTestPointsInput(forTest: self)
    var count = 0

    for i in 0..<min(input.count, 10) {
      let point = input[i]
      _ = tars.update(
        x: point["location"]["coordinates"][0].double!,
        y: point["location"]["coordinates"][1].double!,
        datetime: Date(timeIntervalSince1970: TimeInterval(Int(point["id"][1]["epoch_time"].double!))),
        motionType: point["motion_type"].int!)
      count += 1
    }

    print("addc.kmax:", tars.addc.kmax)
    print("addc.count:", tars.addc.count)
    print("input total count:", count)
  }

}
