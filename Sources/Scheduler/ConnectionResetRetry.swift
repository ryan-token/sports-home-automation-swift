//
//  ConnectionResetRetry.swift
//  sports-home-automation-swift
//

import Foundation
import NIOCore
import SotoCore

/// Soto's default retry policy, plus a quick retry when the connection was reset.
///
/// Lambda freezes the Scheduler between its once-a-minute runs, so the pooled SQS connection can be dead by
/// the time the next run writes to it. The first request then fails with ECONNRESET, which Soto's default
/// policy doesn't retry. A new connection works straight away, so there's no need for a long backoff.
///
/// SQS may have accepted a request before the reset, so only use this where a duplicate is harmless.
struct ConnectionResetRetry: RetryPolicy {
    private let maxResetRetries = 2
    private let resetRetryDelay: TimeAmount = .milliseconds(100)
    private let fallback = RetryPolicyFactory.default.retryPolicy

    func getRetryWaitTime(error: any Error, attempt: Int) -> RetryStatus? {
        if let ioError = error as? IOError, ioError.errnoCode == ECONNRESET {
            return attempt < maxResetRetries ? .retry(wait: resetRetryDelay) : .dontRetry
        }
        return fallback.getRetryWaitTime(error: error, attempt: attempt)
    }
}
