//
//  AddCTests.swift
//  tars
//
//  Created by Andrew Hill on 11/22/16.
//  AddC adapted from https://github.com/carsonfarmer/addc
//  FastPair adapted from https://github.com/carsonfarmer/fastpair
//  Licensed under the MIT Licence (http://opensource.org/licenses/MIT).
//

import XCTest

@testable import tars

let Points: Array<(Double, Double, Double)> = [
  ( 0.0 , 0.0 ,0) ,
  ( 0.0 , 0.0 ,0) ,
  ( 0.0 , 0.0 ,0) ,
  ( 0.0 , 0.0 ,0) ,
  ( 0.0 , 0.0 ,0) ,
  ( 0.0 , 0.0 ,0) ,
  ( 0.0 ,  0.0 ,0) ,
  ( 0.0 , 0.0 ,0)
]


class KalmanTests: XCTestCase {
  override func setUp() {
    super.setUp()
    // Put setup code here. This method is called before the invocation of each test method in the class.
  }
  
  override func tearDown() {
    // Put teardown code here. This method is called after the invocation of each test method in the class.
    super.tearDown()
  }
  
  func testInit() {
    let pt = Points[0]
    let kalman = Kalman()
    kalman.process( x: pt.0, y: pt.1, accuracy: 20.0, timeStampMilliSec: pt.2)
    let cp = Points[1]
    kalman.process(x: cp.0, y: cp.1, accuracy: 20.0, timeStampMilliSec: cp.2)
    let MINX = min(pt.0, cp.0)
    let MAXX = max(pt.0, cp.0)
    let MINY = min(pt.1, cp.1)
    let MAXY = max(pt.1, cp.1)
    XCTAssert(MINX <= kalman.x && kalman.x <= MAXX)
    XCTAssert(MINY <= kalman.y && kalman.y <= MAXY)
  }
}
