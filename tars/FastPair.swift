//
//  Base.swift
//  FastPair
//

import Foundation

public class FastPair {
  
  var points = [Cluster]()
  var min_points: Int
  var initialized: Bool = false
  //var neighbors = [Cluster: String]()
  var neighbors = Dictionary<Int, Neighbor>()

  public init(min_points: Int = 10) {
    // min_points
    //  The minimum number of points to add before initializing the
    //  data-structure. Queries _before_ `min_points` have been added to
    //  the data-structure will be brute-force.
    self.min_points = min_points
  }

  public func add (rhs: Cluster) {
    // Add a point and find its nearest neighbor.
    // There is some extra logic here to allow us to gradually build up the
    // FastPair data-structure until we reach `min_points`. Once `min_points`
    // has been reached, we initialize the data-structure and start to take
    // advantage of the FastPair efficiencies.
    //
    self.points.append(rhs)
    if self.initialized {
      let neigh = self.find_neighbor(p: rhs)
      self.neighbors[rhs.hashValue] = neigh
    } else if (self.points.count >= self.min_points) {
      self.build()
    }
  }
  
  public func subtract (rhs: Cluster) {
    // Remove a point and update neighbors.//
//    if let i = self.points.index(of: rhs) {
//      self.points.remove(at: i)
//      print("REMOVED", i)
//    }
    
    for (idx, objectToCompare) in self.points.enumerated() {
      if rhs.id == objectToCompare.id {
        self.points.remove(at: idx)
        break
      }
    }
    
    if self.initialized {
      // We must update neighbors of points for (which `p` had been nearest.
      for q in self.points {
        if self.neighbors[q.hashValue]?.neigh.id == rhs.id {
          let neigh = self.find_neighbor(p: q)
          self.neighbors[q.hashValue] = neigh
        }
      }
    }
  }
  
//  static func + (lhs: FastPair, rhs: Cluster) -> FastPair {
//    // Add a point and find its nearest neighbor.
//    // There is some extra logic here to allow us to gradually build up the
//    // FastPair data-structure until we reach `min_points`. Once `min_points`
//    // has been reached, we initialize the data-structure and start to take
//    // advantage of the FastPair efficiencies.
//    //
//    lhs.points.append(rhs)
//    if lhs.initialized {
//      let neigh = lhs.find_neighbor(p: rhs)
//      lhs.neighbors[rhs.hashValue] = neigh
//    } else if (lhs.points.count >= lhs.min_points) {
//      lhs.build()
//    }
//
//    return lhs
//  }

//  static func += ( lhs: inout FastPair, rhs: Cluster) -> FastPair { return lhs + rhs }

//  static func - (lhs: FastPair, rhs: Cluster) -> FastPair {
//    // Remove a point and update neighbors.//
//    for (idx, objectToCompare) in lhs.points.enumerated() {
//      if rhs == objectToCompare {
//        lhs.points.remove(at: idx)
//      }
//    }
//
//    if lhs.initialized {
//      // We must update neighbors of points for (which `p` had been nearest.
//      for q in lhs.points {
//        if lhs.neighbors[q.hashValue]?.neigh == rhs {
//          let neigh = lhs.find_neighbor(p: q)
//          lhs.neighbors[q.hashValue] = neigh
//        }
//      }
//    }
//    return lhs
//  }


//  static func -= ( lhs: inout FastPair, rhs: Cluster) -> FastPair { return lhs - rhs }

  public var count: Int {
    return self.points.count
  }
  
  func build(pts: Array<(Double, Double)>) {
    if pts.count > 0 {
      self.points += pts.map({
        (value: (Double, Double)) -> Cluster in
        return Cluster(x: value.0, y: value.1)
      })
    }
    self.build()
  }
  
  func build(pts: Array<Cluster>) {
    if pts.count > 0 {
      self.points += pts
    }
    self.build()
  }
  
  func build() {
    // Build a FastPairs data-structure from a set of (new) points.
    // Here we use a conga line rather than calling explicitly (re)building
    // the neighbors map multiple times as it is more efficient. This method
    // needs to be called _before_ querying the data-structure or adding/
    // removing any new points. Once it has been called, the internal
    // `initialized` flag will be set to True. Otherwise, simple brute-force
    // versions of queries and calculations will be used.

    let np = self.count-1

    // Go through and find all neighbors, placing then in a conga line
    for i in 0...np-1 {
      // Find neighbor to p[0] to start
      var nbr = i + 1
      var nbd = Double(FLT_MAX)

      for j in i+1...np {
        let d = Euclidean(p1: self.points[i], p2: self.points[j])
        if d < nbd {
          nbr = j
          nbd = d
        }
      }

      // Add that edge, move nbr to points[i+1]
      let neigh: Neighbor = Neighbor(neigh: self.points[nbr], dist: nbd)
      self.neighbors[self.points[i].hashValue] = neigh
      self.points[nbr] = self.points[i + 1]
      self.points[i + 1] = (self.neighbors[self.points[i].hashValue]?.neigh)!

    }
    // No more neighbors, terminate conga line.
    // Last person on the line has no
    let neigh: Neighbor = Neighbor(neigh: self.points[np], dist: Double(FLT_MAX))
    self.neighbors[self.points[np].hashValue] = neigh

    self.initialized = true
  }

  func sdist(p: Cluster) -> [(Double, Cluster)] {
    // Compute distances from input to all other points in data-structure.
    //    This returns an iterator over all other points and their distance
    //    from the input point `p`. The resulting iterator returns tuples with
    //    the first item giving the distance, and the second item giving in
    //    neighbor point. The `min` of this iterator is essentially a brute-
    //    force 'nearest-neighbor' calculation. To do this, supply `itemgetter`
    //    (or a lambda version) as the `key` argument to `min`.
//    return self.points.filter { $0 != p }.map { p2 in return (dist: Euclidean(p1: p, p2: p2), point: p2) }
    
    let arr = self.points.filter { $0 != p }.map { p2 in return (dist: Euclidean(p1: p, p2: p2), point: p2) }
    if arr.count == 0 && self.points.count > 1 {
      // the array is full of duplicates
      if self.points[0].id != p.id {
        return [(0.0, self.points[0])]
      } else {
        return [(0.0, self.points[1])]
      }
    } 
    return arr
  }

  func closest_pair() -> Array<Cluster> {
    // Find closest pair by scanning list of nearest neighbors.
    // If `npoints` is less than `min_points`, a brute-force version
    // of the closest pair algrithm is used.
    //
    if self.count < 2 {
      //raise ValueError("Must have `npoints >= 2` to form a pair.")
    } else if self.initialized == false {
        return self.closest_pair_brute_force()
    }
    var a = self.points[0]  // Start with first point
    var d = Double(FLT_MAX)
    if let dd = self.neighbors[a.hashValue]?.dist {
      d = dd
    }
    for p in self.points {
      if let g = self.neighbors[p.hashValue] {
        if g.dist < d {
          a = p  // Update `a` and distance `d`
          d = g.dist
        }
      }
    }
    let b = self.neighbors[a.hashValue]?.neigh
    return [a,b!]

  }


  func update_point(old: Cluster, new: Cluster) {
    // Update point location, neighbors, and distances.
    //    All distances to point have changed, we need to recompute all aspects
    //    of the data structure that may be affected. Note that although we
    //    completely recompute the neighbors of the original point (`old`), we
    //    don't explicitly rebuild the neighbors map, since that would double the
    //    number of distance computations made by this routine. Also, like
    //    deletion, we don't change any _other_ point's neighbor to the updated
    //    point.
    if let i = self.points.index(of: old) {
      self.points.remove(at: i)
    }

    self.points.append(new)

    if self.initialized {

      self.neighbors[old.hashValue] = nil

      let neigh: Neighbor = Neighbor(neigh: new)

      self.neighbors[new.hashValue] = neigh

      for q in self.points {
        if q.id != new.id {
          let d = Euclidean(p1: new, p2: q)
          if d < (self.neighbors[new.hashValue]?.dist)! {
            let newNeigh: Neighbor = Neighbor(neigh: q, dist: d)
            self.neighbors[new.hashValue] = newNeigh
          }
          if self.neighbors[q.hashValue]?.neigh.id == old.id {
            if d > (self.neighbors[q.hashValue]?.dist)! {
              let neigh = self.find_neighbor(p: q)
              self.neighbors[q.hashValue] = neigh
            } else {
              self.neighbors[q.hashValue]?.neigh = new
              self.neighbors[q.hashValue]?.dist = d
            }
          }
        }
      }
    }
  }



  func find_neighbor(p: Cluster) -> Neighbor {
    // Find and update nearest neighbor of a given point.//
    // If no neighbors available, set flag for (`_update_point` to find
    if self.count < 2 {
      let neigh: Neighbor = Neighbor(neigh: p)
      return neigh
    } else {
      // Find first point unequal to `p` itself
      var first_nbr = 0
      if (p == self.points[first_nbr]) {
        first_nbr = 1
      }


      let new_neigh = self.points[first_nbr]
      var neigh: Neighbor = Neighbor(neigh: new_neigh, dist: Euclidean(p1: p, p2: new_neigh))
      // Now test whether each other point is closer
      for q in self.points[first_nbr+1..<self.points.endIndex] {
        if p.id != q.id {
          let d = Euclidean(p1: p, p2: q)
          if d < neigh.dist {
            neigh = Neighbor(neigh: q, dist: d)
          }
        }
      }
      return neigh
    }
  }

  public func combinations<Cluster>(array: Array<Cluster>, k: Int) -> Array<Array<Cluster>> {
    if k == 0 {
      return [[]]
    }

    if array.isEmpty || array.count == 0 {
      return []
    }
    var array = array
    let head = [array[0]]
    _ = array.remove(at: 0)
    let subcombos = combinations(array: array, k: k - 1)
    var ret = subcombos.map {head + $0}
    ret += combinations(array: array, k: k)
    return ret
  }

  public func minimumDistance(array: Array<Array<Cluster>>) -> Array<Cluster> {
    var d: Double = Double(FLT_MAX)
    var p: Array<Cluster> = []
    for points in array {
      let new = Euclidean(p1: points[0], p2: points[1])
      if (new < d) {
        d = new
        p = points
      }
    }
    return p
  }

  public func closest_pair_brute_force() -> Array<Cluster> {
    return _closest_pair_brute_force(points: self.points)
  }

  private func _closest_pair_brute_force(points: Array<Cluster>) -> Array<Cluster> {
    /* Compute closest pair of points using brute-force algorithm.
    Notes
    Computes all possible combinations of points and compares their distances.
    This is _not_ efficient, nor scalable, but it provides a useful reference
    for (more efficient algorithms. This version is actually pretty fast due
    to its use of fast Python builtins.
    */
    let combos = combinations(array: points, k: 2)
    return minimumDistance(array: combos)
  }

}
