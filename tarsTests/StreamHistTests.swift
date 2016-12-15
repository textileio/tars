//
//  StreamHistTests.swift
//  tars
//
//  Created by Andrew Hill on 12/15/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest
@testable import tars

class StreamHistTests: XCTestCase {
  
  override func setUp() {
    super.setUp()
  }
  
  func testInit() {
    let sh = StreamHist()
    XCTAssert(sh.bins.count == 0)
  }
  
  func testBinArray() {
    var bins: Array<Bin> = []
    for _ in 0...5 {
      let bin = Bin(value: drand48())
      bins.sortedInsert(bin)
    }
    XCTAssert(bins.count == 6)
    XCTAssert(bins[4].value > bins[3].value) // all in order
    bins[3].value = (bins[4].value + bins[5].value) / 2.0
    XCTAssert(bins[4].value < bins[3].value) // temporarily out of order
    bins.resort(at: 3)
    XCTAssert(bins[4].value > bins[3].value) // back in order
  }
  
  
  
  
}
