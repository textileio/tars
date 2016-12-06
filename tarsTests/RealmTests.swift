//
//  tarsTests.swift
//  tarsTests
//
//  Created by Andrew Hill on 11/22/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest
import RealmSwift
@testable import tars


class RealmClusterTests: XCTestCase {

  
  func testStoreCluster() {
//    let tests = RealmTest()
//    tests.delete()
    let cluster = Cluster(x: Double(10.0), y: Double(10.0))
  
    let realm = try! Realm()
    
    try! realm.write {
      realm.delete(realm.objects(Cluster.self))
    }
    
    let lazyClusters = realm.objects(Cluster.self)
    XCTAssert(lazyClusters.count == 0)
    
    try! realm.write {
      realm.add(cluster)
    }
    
    XCTAssert(cluster.x == 10.0)
    XCTAssert(lazyClusters.count == 1)
  }
}

