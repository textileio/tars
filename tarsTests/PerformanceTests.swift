import XCTest
import RealmSwift

@testable import tars

class PerformanceTests: XCTestCase {
  var realm: Realm!
  var now: Date = Date()
  
  override func setUp() {
    super.setUp()
    self.now = Date()
    // gives each test it's own Realm, keeps from write conflicts etc.
    // https://realm.io/docs/swift/latest/#configuring-the-default-realm
    Realm.Configuration.defaultConfiguration.deleteRealmIfMigrationNeeded = true
    Realm.Configuration.defaultConfiguration.inMemoryIdentifier = self.name
    self.realm = try! Realm()
    try! self.realm.write {
      self.realm.deleteAll()
    }
  }
  
  func testMeasureBinMerge() {
    let uniform = Uniform(0.0, 10.0)
    let binA = Bin(value: uniform.Random(), count: 1, histId: "A")
    measure {
      let binB = Bin(value: uniform.Random(), count: 1, histId: "B")
      binA.merge(binB)
    }
    print(binA.count)
  }
  
  func testHistogramSum() {
    try! realm.write{
      let points = 10000
      let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
      for p in make_uniform(points) {
        h.update(n: p)
      }
      let uniform = Uniform(0.0, 1.0)
      measure {
        for _ in 0..<100{
          _ = h.sum(uniform.Random())
        }
      }
    }
  }
  
  func testHistogramDensity() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    for p in make_uniform(points) {
      h.update(n: p)
    }
    let uniform = Uniform(0.0, 1.0)
    measure {
      for _ in 0..<100{
        _ = h.density(uniform.Random())
      }
    }
  }
  
  
  func testHistogramSortedInsert() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    for p in make_uniform(points) {
      h.update(n: p)
    }
    let uniform = Uniform(0.0, 1.0)
    measure {
      for _ in 0..<100{
        let binB = Bin(value: uniform.Random(), count: 1, histId: "B")
        _ = h.sortedInsert(binB)
      }
    }
  }
  
}
