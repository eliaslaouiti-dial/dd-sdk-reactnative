/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2016-Present Datadog, Inc.
 */

import DatadogCore
import DatadogLogs
import DatadogRUM
import DatadogTrace
import DatadogCrashReporting
import DatadogInternal
import Foundation


#if os(iOS)
import DatadogWebViewTracking
#endif

public typealias OnSdkInitializedListener = (DatadogCoreProtocol) -> Void

/// Wrapper around the Datadog SDK. Use DatadogSDKWrapper.shared to access the instance.
public class DatadogSDKWrapper {
    // Singleton
    public static var shared = DatadogSDKWrapper()

    // Initialization callbacks
    internal var onSdkInitializedListeners: [OnSdkInitializedListener] = []

    internal private(set) var loggerConfiguration = DatadogLogs.Logger.Configuration()

    /// Name of the Datadog core instance used by the React Native SDK.
    public internal(set) var instanceName: String = CoreRegistry.defaultInstanceName

    /// The Datadog core instance used by the React Native SDK.
    /// Use it instead of `CoreRegistry.default`, so that the SDK never reads from or writes to
    /// another instance (for example the host app's default instance in a brownfield app).
    public var core: DatadogCoreProtocol {
        CoreRegistry.instance(named: instanceName)
    }

    /// Returns true if the core instance used by the React Native SDK is initialized.
    public var isInitialized: Bool {
        Datadog.isInitialized(instanceName: instanceName)
    }

    /// True once the React Native SDK initialized its own core instance.
    internal var hasInitializedCore = false

    /// True while the core instance initialized by the React Native SDK is running.
    /// A later initialization (for example from JS after `initializeFromNative`) keeps this instance.
    internal var isCoreBound: Bool {
        hasInitializedCore && isInitialized
    }

    private init() { }

    public func addOnSdkInitializedListener(listener: @escaping OnSdkInitializedListener) {
        onSdkInitializedListeners.append(listener)
    }

    // SDK Wrapper
    internal func initialize(
        coreConfiguration: Datadog.Configuration,
        loggerConfiguration: DatadogLogs.Logger.Configuration,
        trackingConsent: TrackingConsent
    ) -> Void {
        let core = Datadog.initialize(
            with: coreConfiguration,
            trackingConsent: trackingConsent,
            instanceName: instanceName
        )
        hasInitializedCore = true

        for listener in onSdkInitializedListeners {
            listener(core)
        }

        self.loggerConfiguration = loggerConfiguration
    }

#if os(iOS)
    // Webview
    private var webviewMessageEmitter: InternalExtension<WebViewTracking>.AbstractMessageEmitter?

    internal func enableWebviewTracking() {
        webviewMessageEmitter = WebViewTracking._internal.messageEmitter(in: core)
    }

    internal func sendWebviewMessage(body: NSString) throws {
        try self.webviewMessageEmitter?.send(body: body)
    }
#endif
}
