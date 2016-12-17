//
//  StreamHist.swift
//  tars
//
//  Created by Andrew Hill on 12/15/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation

/*
 A streaming approximate histogram based on the algorithms found in Ben-Haim &
 Tom-Tov's Streaming Parallel Decision Tree Algorithm [1]_. Histogram bins do
 not have a preset size. As values stream into the histogram, bins are
 dynamically added && merged.
 
 The accurate method of calculating quantiles (like percentiles) requires data
 to be sorted. Streaming histograms make it possible to approximate quantiles
 without sorting (or even individually storing) values.
 
 A maximum bin size is passed as an argument to the init methods. A larger bin
 size yields more accurate approximations at the cost of increased memory
 utilization && performance. There is no "optimal" bin count, but somewhere
 between 20 && 80 bins should be sufficient.
 
 The historgram class implented here is based on VividCortex's "Streaming
 approximate histograms in Go" [2]_, which is released under the MIT Open
 Source license. Additional algorithmic adjustments && methods were adapted from
 BigLM's "Streaming Histograms for Clojure/Java" [3]_, which is released under
 the Apache License, Version 2.0.
 
 References
 ----------
 .. [1] http://jmlr.org/papers/volume11/ben-haim10a/ben-haim10a.pdf
 .. [2] https://github.com/VividCortex/gohistogram
 .. [3] https://github.com/bigmlcom/histogram
 .. [4] https://vividcortex.com/blog/2013/07/08/streaming-approximate-histograms/
 
 
 # Copyright © 2015 Carson Farmer <carsonfarmer@gmail.com>
 # Copyright © 2013 VividCortex
 # All rights reserved. MIT Licensed.
 # Copyright © 2013, 2014, 2015 BigML
 # Licensed under the Apache License, Version 2.0
 
 */


public class Bin {
  /*Histogram bin object.
   
   This class implements a simple (value, count) histogram bin pair with
   several added features such as the ability to merge two bins, comparison
   methods, && the ability to export && import from dictionaries . The Bin
   class should be used in conjunction with the StreamHist.
   */
  public var value: Double = 0
  public var count: Int = 1
  
  public init(value: Double, count: Int=1){
    /*Create a Bin with a given mean && count.
     
     Parameters
     ----------
     value : float
     The mean of the bin.
     count : int (default=1)
     The number of points in this bin. It is assumed that there are
     `count` points surrounding `value`, of which `count/2` points are
     to the left && `count/2` points are to the right.
     */
    self.value = value
    self.count = count
  }
  
//  func from_dict(cls, d){
//    /*Create a bin instance from a dictionary.
//     
//     Parameters
//     ----------
//     d : dict
//     The dictionary must at a minimum a `mean` or `value` key. In
//     addition, it may contain a `count` key which contains the number
//     of points in the bin.
//     */
//    value = d.get("mean", d.get("value", None), None)
//    if value is None{
//      raise ValueError("Dictionary must contain a mean or value key.")
//    }
//    return cls(value=value, count=d.get("count", 1))
//  }
  
//  public func get(_ index: Int) {
//    /*Alternative method for getting the bin's mean && count.
//     
//     Parameters
//     ----------
//     index : int
//     The index must be either 0 or 1, where 0 gets the mean (value),
//     && 1 gets the count.
//     */
//    if index == 0 {
//      return self.value
//    } elif index == 1{
//      return self.count
//    }
//    raise IndexError("Invalid index (must be 0 or 1).")
//  }
  public var string: String {
    /*Simple representation of a histogram bin.
     
     Returns
     -------
     Bin(value=`value`, count=`count`) where value && count are the bin's
     stored mean && count.
     */
    return"Bin(value=\(self.value),  count=\(self.count))"
  }
  
  func merge(_ rhs: Bin){
    /*Merge another bin into this one.
     
     Parameters
     ----------
     rhs : Bin
     The bin that will be merged into this bin.
     */
    let count = self.count + rhs.count // Summed heights
    var value = 0.0
    if count >= 0 {
      // Weighted average
      value = (self.value * Double(self.count) + rhs.value * Double(rhs.count)) / Double(count)
    } else {
      value = 0.0
    }
    self.count = count
    self.value = value
  }
  
  func merge(value: Double, count: Int){
    /*Merge another bin into this one.
     
     Parameters
     ----------
     rhs : Bin
     The bin that will be merged into this bin.
     */
    let newCount = self.count + count // Summed heights
    var newValue = 0.0
    if newCount >= 0 {
      // Weighted average
      newValue = (self.value * Double(self.count) + value * Double(count)) / Double(newCount)
    } else {
      newValue = 0.0
    }
    self.count = newCount
    self.value = newValue
  }
}

extension Array where Element: Bin {
  // maybe do fancy sutff here
  public func bisect (value: Double) -> Int {
    return self.index(where: {$0.value >= value})!
  }
  public func bisect_left(value: Double) -> Int {
    return self.index(where: {$0.value >= value})!
  }
  public func bisect_right(value: Double) -> Int {
    return self.index(where: {$0.value > value})!
  }
  public mutating func sortedInsert (_ new: Element){
    if self.count <= 1 {
      self.append(new)
    } else {
      var y = 0
      while y < self.count && self[y].value < new.value {
        y += 1
      }
      self.insert(new, at: y)
    }
  }
  public mutating func resort (at: Int){
    guard self.count > 1 else { return } // nothing to sort
    guard at < self.count - 1 else { return } // it's already max
    var y = at + 1
    var update = false
    while y < self.count && self[y].value < self[at].value {
      y += 1
      update = true
    }
    if update {
      // the old binswitcheroo
      let element = self.remove(at: at)
      self.insert(element, at: y - 1)
    }
  }
}

//extension Collection {
  /// Finds such index N that predicate is true for all elements up to
  /// but not including the index N, and is false for all elements
  /// starting with index N.
  /// Behavior is undefined if there is no such N.

//}

/*Tests for equality of two bins.*/
public func == (lhs: Bin, rhs: Bin) -> Bool {
  return lhs.value == rhs.value }
public func != (lhs: Bin, rhs: Bin) -> Bool {
  return !(lhs.value == rhs.value)
}
public func < (lhs: Bin, rhs: Bin) -> Bool {
  return !(lhs.value < rhs.value)
}
public func > (lhs: Bin, rhs: Bin) -> Bool {
  return !(lhs.value > rhs.value)
}
public func + (lhs: Bin, rhs: Bin) -> Bin {
  let count = lhs.count + rhs.count // Summed heights
  var value = 0.0
  if count >= 0 {
    // Weighted average
    value = (lhs.value * Double(lhs.count) + rhs.value * Double(rhs.count)) / Double(count)
  } else {
    value = 0.0
  }
  return Bin(value: value, count: count)
}


class StreamHist {
  /* A StreamHist implementation. */
  
  public var bins: Array<Bin> = []
  public var maxbins: Int
  public var freeze: Int?
  public var weighted: Bool
  public var _min: Double?
  public var _max: Double?
  public var total: Int = 0
  public var missing_count: Int = 0
  
  public init (maxbins: Int = 64, weighted: Bool = false) {
    /*Create a Histogram with a max of n bins. */
//    super(StreamHist, self).__init__()
    // self.bins = []
    // self.bins = [] //SortedListWithKey(key=lambda b: b.value)
    self.maxbins = maxbins  // A useful property
    self.weighted = weighted
  }
  
  public func update(_ mm: Array<Double?>, count: Int = 1) {
    for m in mm {
      self.update(n: m, count: count)
    }
  }
  
  public func update(n: Double?, count: Int = 1) {
    /*Add a point to the histogram.*/
    if let newN = n {
      self.insert(n: newN, count: count)
    } else if n == nil {
      // We simply keep a count of the number of missing values
      self.missing_count += count
    }
    self.trim()
  }
  
  public func insert(n: Double, count: Int = 1) {
    /*Inserts a point to the histogram.
     
     This method implements Steps 1-4 from Algorithm 1 (Update) in ref [1].
     
     Notes
     -----
     It is better to use `update` when inserting data into the histogram,
     as `insert` does not automatically update the total point count, or
     call `trim` after the insertion. For large batches of inserts, insert
     may be more efficient, but you are responsible for updating counts
     && trimming the bins 'manually'.
     
     Examples
     --------
     >>> # Using insert
     >>> h = StreamHist().insert(1).insert(2).insert(3)
     >>> h.update_total(3)
     >>> h.trim()
     
     >>> # Using update
     >>> h = StreamHist().update([1, 2, 3])
     */
    
    self.update_total(count)
    
    if self._min == nil || self._min! > n {
      self._min = n
    }
    
    if self._max == nil || self._max! < n {
      self._max = n
    }
    
    if let idx = self.bins.index(where: {$0.value == n}) {
      self.bins[idx].count += count
    } else {
      let b = Bin(value: n, count: count)
      if self.freeze != nil && self.total >= self.freeze! {
        let idx = self.bins.bisect(value: n)
        var next_dist = DBL_MAX
        var prev_dist = DBL_MAX
        if idx > 0 {
          prev_dist = n - self.bins[idx-1].value
        }
        if idx > 0 && idx < self.bins.count {
          next_dist = self.bins[idx].value - n
        }
        if prev_dist < next_dist {
          self.bins[idx-1].count += count
        }else{
          self.bins[idx].count += count
        }
      }else{
        self.bins.sortedInsert(b)
      }
    }
  }
  
  func cdf(_ x: Double) -> Double {
    /*Return the value of the cumulative distribution function at x.*/
    return self.sum(x) / Double(self.total)
  }
  
  func pdf(_ x: Double) -> Double {
    /*Return the value of the probability density function at x.*/
    return self.density(x) / Double(self.total)
  }
  
  func bounds() -> (Double?, Double?) {
    /*Return the upper (max( && lower (min) bounds of the distribution.*/
    if self.count > 0 {
      return (self._min, self._max)
    }
    return (nil, nil)
  }
  
  public var count: Int {
    /*Return the number of bins in this histogram.*/
    return self.total
  }
  public var median: Double? {
    /*Return a median for the points inserted into the histogram.
     
     This will be the true median whenever the histogram has less than
     the maximum number of bins, otherwise it will be an approximation.
     */
    if self.total == 0 {
      return nil
    }
    if self.bins.count >= self.maxbins {
      // Return the approximate median
      return self.quantiles(0.5)
    } else{
      // Return the 'exact' median when possible
      let mid = (self.total)/2
      if self.total % 2 == 0 {
        return (self.bins[mid-1] + self.bins[mid]).value
      }
      return self.bins[mid].value
    }
  }
  
  public var mean: Double? {
    /*Return the sample mean of the distribution.*/
    if self.total == 0{
      return nil
    }
    var s = 0.0  // Sum
    for b in self.bins {
      s += b.value * Double(b.count)
    }
    return s / Double(self.total)
  }
  
  public var variance: Double? {
    /*Return the variance of the distribution.*/
    if self.total < 2 {
      return nil
    }
    var s = 0.0
    for b in self.bins {
      s += Double(b.count) * pow((b.value - self.mean!), 2.0 )
      
      
      
    }
    return s / Double(self.total)
  }
  public var min: Double? {
    /*Return the minimum value in the histogram.*/
    return self._min
  }
  public var max: Double? {
    /*Return the maximum value in the histogram.*/
    return self._max
  }
  func trim(){
    /*Merge adjacent bins to decrease bin count to the maximum value.
     
     This method implements Steps 5-6 from Algorithm 1 (Update) in ref [1].
     */
    while self.bins.count > self.maxbins {
      let diffs = bin_diff(bins: self.bins, weighted: self.weighted)
      let min = diffs.min()
      let idx = diffs.index(where: {$0 == min})
      let value = self.bins[idx!].value
      let count = self.bins[idx!].count
      self.bins.remove(at: idx!)
      self.bins[idx!].merge(value: value, count: count)
      self.bins.resort(at: idx!)
    }
  }
  
  func report() -> String{
    /*Return a string reprentation of the histogram.*/
    let fingerprint = "\(self.bins.count)-\(self.missing_count)-\(self.total)-\(self.mean)-\(self.density)"
    if self.bins.count > 0 {
      print("Mean\tCount\n----\t-----\n")
      for b in self.bins{
        print("bin: ", b.value, b.count)
      }
      print("Missing values:",  self.missing_count)
      print("Total count:", self.total)
    }
    print( "Empty histogram")
    return fingerprint
  }
  
//  public var count: Int {
//    /*Return the number of bins in this histogram.*/
//    return self.bins.count
//  }
  public func update_total(_ size: Int = 1){
    /*Update the internally-stored total number of points.*/
    self.total += size
  }
  
  func sum(_ x: Double) -> Double {
    /* Return the estimated number of points in the interval [−∞, b].*/
    var ss = 0.0
    if x >= self._max!{
      ss = Double(self.total)
    } else if x == self.bins.last?.value {
      // Shortcut for when i == max bin (see Steps 3-6)
      let last = self.bins.last
      ss = Double(self.total) - (Double((last?.count)!) / 2.0)
      
    } else if x >= self._min! {
      var bin_i = self.floor(x)
      if bin_i == nil {
        bin_i = Bin(value: self._min!, count: 0)
      }
      var bin_i1 = self.higher(x)
      if bin_i1 == nil {
        bin_i1 = Bin(value: self._max!, count: 0)
      }
      
      var prev_sum = Double(self.bins[0].count) / 2.0
      if bin_i?.value != self._min {
        let temp = bin_sums(bins: self.bins, less: x)
        if temp.count > 0 {
          prev_sum = temp.reduce(0, +)
          
        }else{
          prev_sum = 0.0
        }
      }
      ss = _compute_sum(x: x, bin_i: bin_i!, bin_i1: bin_i1!, prev_sum: prev_sum)
    }
    return ss
    
    
  }
  
  func density(_ p: Double) -> Double {
    var dd = 0.0
    if p < self._min! || p > self._max!{
      dd = 0.0
    } else if p == self._min && p == self._max {
      dd = DBL_MAX
    } else if let _ = self.bins.index(where: {$0.value == p}) {
//        if self.bins.contains(where: Bin(value: p, count: 0)) {
      let high = p.nextUp // next_after(p, DBL_MAX)
      let low = p.nextDown  //next_after(p, DBL_MIN)
      dd = (self.density(low) + self.density(high)) / 2.0
    } else {
      var bin_i = self.lower(p)
      if bin_i == nil {
        bin_i = Bin(value: self._min!, count: 0)
      }
      var bin_i1 = self.higher(p)
      if bin_i1 == nil {
        bin_i1 = Bin(value: self._max!, count: 0)
      }
      dd = _compute_density(p: p, bin_i: bin_i!, bin_i1: bin_i1!)
    }
    return dd
  }
  
  func quantiles(quants: Array<Double>) -> Array<Double> {
    var result: Array<Double> = []
    for x in quants {
        result.append(self.quantiles(x))
    }
    return result
  }
  
  func quantiles(_ q: Double) -> Double {
    // modified this to be the single quantile variant
    /*
     Return the estimated data value for the given quantile(s).
     
     The requested quantile(s) must be between 0 && 1. Note that even if a
     single quantile is input, a list is always returned.
     */
    let temp = bin_sums(bins: self.bins, less: nil)
//    var sums = list(accumulate(temp))
    var sum = 0.0
    let sums = temp.map { (sum += $0, sum).1 }
    
    let target_sum = q * Double(self.total)
    
    if q <= 0 {
      return self._min!
    } else if q >= Double(self.total) {
      return self._max!
    } else {
//      let idx = sums.bisect_left(target_sum)
      let idx = sums.index(where: {$0 >= target_sum})! 
      let bin_i = self.bins[idx]
      var bin_i1 = self.bins[idx]
      if idx < sums.count {
        bin_i1 = self.bins[idx+1]
      }
      
      var prev_sum = 0.0
      if idx > 0 {
        prev_sum = sums[idx-1]
      }
      return _compute_quantile(x: target_sum, bin_i: bin_i, bin_i1: bin_i1, prev_sum: prev_sum+1)
    }
  }
  
  func floor(_ p: Double) -> Bin? {
    var idx = -1
//    var idx = self.bins.bisect_left(value: p)
    
    if let _ = self.bins.index(where: {$0.value == p}) {
      idx = self.bins.bisect_left(value: p)
    } else {
      idx = self.bins.bisect_left(value: p) - 1
    }
    
    if idx >= 0 {
      return self.bins[idx]
    }
    return nil
  }
  
  func ceiling(_ p: Double) -> Bin? {
    var idx = self.bins.bisect_right(value: p)
    if let _ = self.bins.index(where: {$0.value == p}) {
      idx = idx - 1
    }
    if idx < self.bins.count {
      return self.bins[idx]
    }
    return nil
  }
  
  func lower(_ p: Double ) -> Bin? {
    let idx = self.bins.bisect_left(value: p) - 1
    if idx >= 0 {
      return self.bins[idx]
    }
    return nil
  }
  func higher(_ p: Double ) -> Bin? {
    let idx = self.bins.bisect_right(value: p)
    if idx < self.bins.count {
      return self.bins[idx]
    }
    return nil
  }
  
  func compute_breaks(n: Int = 50) -> Array<Double> {
    /*Return output like that of numpy.histogram.*/
    var last = 0.0
    var counts: Array<Double> = []
    let Lbounds = self.bounds()
    var bounds = linspace(start: Lbounds.0!, stop: Lbounds.1!, num: n)
    for e in bounds[1..<bounds.count] {
      let new = self.sum(e)
      counts.append(new-last)
      last = new
    }
    return counts
  }
}

func _compute_density(p: Double, bin_i: Bin, bin_i1: Bin) -> Double {
  /*Finding the density starting from the sum.
   
   s = p + (1/2 + r - r^2/2)*i + r^2/2*i1
   r = (x - m) / (m1 - m)
   s_dx = i - (i1 - i) * (x - m) / (m1 - m)
   */
  let b_diff = p - bin_i.value
  let p_diff = bin_i1.value - bin_i.value
//  if p_diff == 0 {
//    return 0.0
//  }
  let bp_ratio = b_diff / p_diff
  
  let inner = Double(bin_i1.count - bin_i.count) * bp_ratio
  return (Double(bin_i.count) + inner) * (1.0 / p_diff)
}

func _compute_quantile(x: Double, bin_i: Bin, bin_i1: Bin, prev_sum: Double) -> Double {
  let d = x - prev_sum
  let a = bin_i1.count - bin_i.count
  var u = -1.0
  if a == 0 {
    let offset = d / (Double(bin_i.count + bin_i1.count) / 2.0)
    u = bin_i.value + (offset * (bin_i1.value - bin_i.value))
  } else {
    let b = 2.0 * Double(bin_i.count)
    let c = -2.0 * d
    let z = _find_z(a: Double(a), b: b, c: c)
    u = (bin_i.value + (bin_i1.value - bin_i.value) * z!)
  }
  return u
}

func _compute_sum(x: Double, bin_i: Bin, bin_i1: Bin, prev_sum: Double) -> Double{
  let b_diff = x - bin_i.value
  let p_diff = bin_i1.value - bin_i.value
  let bp_ratio = b_diff / p_diff
  
  let i1Term = 0.5 * pow(bp_ratio, 2.0)
  let iTerm = bp_ratio - i1Term
  
  let first = prev_sum + Double(bin_i.count) * iTerm
  let ss = first + Double(bin_i1.count) * i1Term
  return ss
}

func _find_z(a: Double, b: Double, c: Double) -> Double? {
  let candidate_roots = roots(a: a, b: b, c: c)
  for candidate_root in candidate_roots {
    if candidate_root >= 0 && candidate_root <= 1{
      return candidate_root
    }
  }
  return nil
}

func roots(a: Double, b: Double, c: Double) -> Array<Double> {
  // Super simple quadratic solver.
  var d = pow(b,2.0) - (4.0 * a * c)
  if d >= 0 {
    d = sqrt(d)
    let x1 = (-b + d)/(2.0*a)
    let x2 = (-b - d)/(2.0*a)
    return [x1, x2]
  }
  return []
}

func bin_sums(bins: Array<Bin>, less: Double?) -> Array<Double> {
  let max = bins.count
  var results: Array<Double> = []
  for i in 0..<max {
    let a = bins[i]
    if i + 1 < bins.count {
      let b = bins[i+1]
      if less == nil || b.value <= less! {
        results.append((Double(a.count) + Double(b.count))/2)
      }
    }
  }
  return results
}

func bin_diff(bins: Array<Bin>, weighted: Bool = false) -> Array<Double> {
  let max = bins.count
  var results: Array<Double> = []
  for i in 0..<max {
    let a = bins[i]
    if i + 1 < bins.count {
      let b = bins[i+1]
      results.append(diff(a: a, b: b, weighted: weighted))
    }
  }
  return results
}

public var _E = 2.718281828459045 // should replace with swift builtin

func diff(a: Bin, b: Bin, weighted: Bool) -> Double {
  var diff = b.value - a.value
  if weighted {
    diff *= log(_E + min(Double(a.count), Double(b.count)))
  }
  return diff
}

func linspace(start: Double, stop: Double, num: Int) -> Array<Double> {
  let itr = (stop - start) / Double(num)
  var result: Array<Double> = []
  var curr = start
  result.append(start)
  while curr < stop {
    curr += itr
    result.append(curr)
  }
  return result
}




//
//  func describe(quantiles=[0.25, 0.50, 0.75]){
//    /*Generate various summary statistics.*/
//    data = [self.count(), self.mean(), self.var(), self.min()]
//    data += self.quantiles(*quantiles) + [self.max()]
//    names = ["count", "mean", "var", "min"]
//    names += ["%i%%" % round(q*100., 0) for q in quantiles] + ["max"]
//    return dict(zip(names, data))
//  }

//  func print_breaks(num=50){
//    /*Print a string reprentation of the histogram.*/
//    string = ""
//    for c, b in zip(*self.compute_breaks(num)){
//      bar = str()
//      for i in range(int(c/float(self.total)*200)){
//        bar += "."
//      }
//      string += str(b) + "\t" + bar + "\n"
//    }
//    print(string)
//  }

class WeightedHist: StreamHist {
  /*Exponentially weighted streaming histogram.
   WeightedHist implements bin values as exponentially-weighted moving
   averages. This allows the histogram to be used for long periods of time
   with many values without worrying too much about overflows. Moving
   averages also give more recent values more weight (via the alpha
   parameter), which in turn means we can approximate quantiles with recency
   factored in.
   */
  public var alpha: Double = 2/31
  
  public convenience init(maxbins: Int = 50, weighted: Bool = false, alpha: Double = 2/31) {
    /*Create a histogram with a max of n bins and a decay factor of alpha.
     Alpha should be set to 2 / (N+1), where N represents the average age of
     the moving window. For example, a 60-second window with an average age
     of 30 seconds would yield an alpha of 0.064516129.
     */
    self.init(maxbins: maxbins, weighted: weighted)
    self.alpha = alpha
  }
  
  func scale_down(exclude: Int) {
    // Not a very optimal way to implement this...
    for (i, b) in self.bins.enumerated() {
      if i != exclude {
        b.count = ewma(old: b.count, new: 0, alpha: self.alpha)
      }
    }
  }
  
  func update_total() {
    // Not a very optimal way to implement this...
    var total = 0
    for b in self.bins {
      total += b.count
    }
    self.total = total
  }
}

func ewma(old: Int, new: Int, alpha: Double) -> Int {
  return Int(Double(new)*(1 - alpha) + Double(old)*alpha)
}

func _estimate_alpha(_ N: Double) -> Double {
  return 2.0 / (N + 1)
}


