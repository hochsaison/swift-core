//
//  File.swift
//  
//
//  Created by Patricio Tovar on 8/1/25.
//

import Foundation

class AsyncOperation: Operation {
    // State is guarded by a lock instead of a concurrent queue with async barrier writes.
    // Every pending barrier block needed a free GCD worker thread, while the KVO observers
    // triggered by didChangeValue blocked the calling thread reading the value through
    // lockQueue.sync. With about 64 operations starting at once the GCD thread pool was
    // exhausted and all of them waited forever.
    private let stateLock = NSRecursiveLock()
    private var _isExecuting: Bool = false
    private var _isFinished: Bool = false
    
    override var isAsynchronous: Bool { true }
    
    override var isExecuting: Bool {
        get {
            stateLock.lock()
            defer { stateLock.unlock() }
            return _isExecuting
        }
        set {
            // KVO notifications stay outside the lock: observers read the value synchronously
            willChangeValue(forKey: "isExecuting")
            stateLock.lock()
            _isExecuting = newValue
            stateLock.unlock()
            didChangeValue(forKey: "isExecuting")
        }
    }
    
    override var isFinished: Bool {
        get {
            stateLock.lock()
            defer { stateLock.unlock() }
            return _isFinished
        }
        set {
            willChangeValue(forKey: "isFinished")
            stateLock.lock()
            _isFinished = newValue
            stateLock.unlock()
            didChangeValue(forKey: "isFinished")
        }
    }
    
    func completeOperation() {
        isExecuting = false
        isFinished = true
    }
    
    override func start() {
        if isCancelled {
            completeOperation()
            return
        }
        isExecuting = true
        main()
    }
}
