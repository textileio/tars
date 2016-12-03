//
//  Kalman.swift
//  tars
//
//  Created by Andrew Hill on 12/3/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation


public class Kalman {
  private var minAccuracy: Double
  private var qMetersSecDecay: Double
  public var timeStampMilliSec: Double
  public var x: Double
  public var y: Double
  public var variance: Double = -1 // P matrix.  Negative means object uninitialised.  NB: units irrelevant, as long as same units used throughout
  
  public func KalmanLatLong(qMetersSecDecay: Double) {
    self.qMetersSecDecay = qMetersSecDecay
    self.variance = -1
  }
  
  public func getAccuracy() -> Double {
    return sqrt(variance)
  }
  
  init( x: Double, y: Double, timeStampMilliSec: Double, qMetersSecDecay: Double = 3.0, minAccuracy: Double = 1.0) {
    self.y=y
    self.x=x
    self.variance = 1.0
    self.timeStampMilliSec = timeStampMilliSec
    self.qMetersSecDecay = qMetersSecDecay
    self.minAccuracy = minAccuracy
  }
  
  public func Process(x: Double, y: Double, accuracy: Double, timeStampMilliSec: Double) {
    var accuracy = accuracy
    if (accuracy < self.minAccuracy) {
      accuracy = self.minAccuracy
    }
    if (self.variance < 0) {
      // if variance < 0, object is unitialised, so initialise with current values
      self.timeStampMilliSec = timeStampMilliSec
      self.y = y
      self.x = x
      self.variance = accuracy*accuracy
    } else {
      // else apply Kalman filter methodology
      let TimeInc_milliseconds = timeStampMilliSec - self.timeStampMilliSec
      
      if (TimeInc_milliseconds > 0) {
        // time has moved on, so the uncertainty in the current position increases
        self.variance += TimeInc_milliseconds * self.qMetersSecDecay * self.qMetersSecDecay / 1000
        self.timeStampMilliSec = timeStampMilliSec
        // TO DO: USE VELOCITY INFORMATION HERE TO GET A BETTER ESTIMATE OF CURRENT POSITION
      }
      // Kalman gain matrix K = Covarariance * Inverse(Covariance + MeasurementVariance)
      // NB: because K is dimensionless, it doesn't matter that variance has different units to lat and lng
      let K: Double = self.variance / (self.variance + accuracy * accuracy)
      // apply K
      self.y += K * (y - self.y)
      self.x += K * (x - self.x)
      // new Covarariance  matrix is (IdentityMatrix - K) * Covarariance
      self.variance = (1 - K) * variance
    }
  }
  
  //  private func SetState( x: Double, y: Double, accuracy: Double, TimeStamp_milliseconds: Double) {
  //    self.y=y
  //    self.x=x
  //    self.variance = accuracy * accuracy
  //    self.TimeStamp_milliseconds = TimeStamp_milliseconds
  //  }
  
}
